# Konten & Saldenabgleich

Type: grilling
Status: resolved
Blocked by: 06

## Question

Wie werden Konten angelegt, bewertet, abgeglichen und archiviert, und wie funktionieren Umbuchungen mit Vermögens- und Verbindlichkeitskonten?

## Decision areas

- Account-Felder: Name, `kind` (`asset`/`liability`), EUR, Icon/Farbe, Sortierung, Archivierung.
- Anfangsbestand: Feld vs. Saldenkorrektur-Buchung; Datum; Auswirkung auf Reports.
- Saldenabgleich: tatsächlichen Kontostand eingeben → Differenz als Saldenkorrektur; ausgeschlossen von Cashflow/Budget.
- Verbindlichkeiten: negative Salden; Kreditkarten-Zahlung als Umbuchung; Darlehen; Nettovermögen.
- Umbuchung: eine Buchung, Quell-/Zielkonto, keine Kategorie, keine Budgetwirkung; Validierung.
- Archivierung/Löschung: Nur bei Nullsaldo? Archivierte Konten in Nettovermögen? Historie.
- Account-Detail: Saldo, Buchungsliste, Abgleich, Bearbeiten, Archivieren.
- Default-Konto beim Onboarding.

## Answer

> **Revision 2026-12-19:** Optionales `iban`-Feld am Konto durch [Ticket 15](15-csv-import-design.md) ergänzt (CSV-Import-Matching und Umbuchungserkennung). Die Aussage „keine Kontonummer/IBAN/Bank“ in §1 ist insoweit überholt.

**Ergebnis:** Das verbindliche Kontenmodell für v1. Konten sind reine Ledger-Container: Der Saldo ergibt sich immer aus den Buchungen, es gibt keinen gespeicherten Kontostand und keine Sonderlogik für Verbindlichkeiten. Anfangsbestand und Saldenkorrekturen sind normale, editierbare Adjustments; die Korrektur eines falschen Abgleichs erfolgt durch Editieren oder einen neuen Abgleich, nicht durch Löschen. Die Antwort präzisiert [Ticket 06](06-domain-model.md) für UI, Lifecycle und Saldenabgleich und ist Grundlage für 11–15, 17 und 18.

**Artefakte:**
- Begriffe: [GLOSSARY.md](../../../GLOSSARY.md)
- ADR: [0001 – Ledger-only balances](../../../docs/adr/0001-ledger-only-balances.md) (um die Editierbarkeit von Adjustments ergänzt)
- Map: [map.md](../map.md)

### 1. Kontomodell & Felder

| Feld | Typ | Regeln |
|---|---|---|
| `id` | UUIDv7 (TEXT) | Primärschlüssel |
| `name` | TEXT | Pflicht, getrimmt nicht leer, case-insensitiv eindeutig über **alle** Konten inkl. archivierter |
| `type` | `asset` \| `liability` | Pflicht, nach Anlage **unveränderlich** |
| `icon` | TEXT | Pflicht, kuratiertes Set; Default `bank` für Vermögen, `card` für Verbindlichkeiten |
| `sort_order` | INTEGER ≥ 0 | Manuelle Reihenfolge **innerhalb der Typ-Gruppe**; neue Konten hängen hinten an |
| `iban` | TEXT, nullable | Optional; normalisiert (Großbuchstaben, ohne Leerzeichen), Format/Mod-97 validiert (Länge 15–34); eindeutig über alle Konten inkl. archivierter, soweit gesetzt; im Kontoformular/editierbar, sichtbar im Kontodetail; für CSV-Zielkonto-Matching und Umbuchungsskip ([Ticket 15](15-csv-import-design.md)) |
| `archived_at` | UTC-Zeitstempel, nullable | Archivierung, kein Hard Delete |

- **Kein** `color`, keine Währung, keine Bank, kein gespeicherter Saldo, kein `opening_balance`-Feld; `iban` ist ein optionales Identifikationsfeld, kein Pflichtfeld (siehe Revision).
- **Icon-Set:** `bank` (Bank), `savings` (Sparkonto), `cash` (Bargeld), `card` (Karte), `loan` (Kredit), `wallet` (Geldbeutel), `piggy` (Sparschwein), `safe` (Tresor), `home` (Zuhause), `other` (Sonstiges). Material-Symbols; UI-Labels deutsch, Codes englisch.
- **Typ ist Nutzerabsicht, keine Vorzeichen-Invariante.** Ein Vermögenskonto ist normalerweise positiv, kann aber ins Minus (Dispo) gehen; eine Verbindlichkeit ist normalerweise negativ, kann aber durch Überzahlung ein Guthaben werden. Beides ist erlaubt.
- Umbenennen ist erlaubt; historische Reports und Buchungen zeigen den aktuellen Namen (wie bei Kategorien). Der Typ kann nicht gewechselt werden.

### 2. Konto anlegen & Anfangsbestand

**Einstiege:** „Mehr → Verwalten → Konten → +“ und der blockierende Empty State der Erfassung („Lege zuerst ein Konto an“).

**Formular in einem Schritt:**
1. **Name** (Pflicht, inline validiert).
2. **Typ** als Segmented Control „Vermögenskonto“ / „Verbindlichkeit“, Default Vermögenskonto.
3. **Icon** aus dem kuratierten Set; Default folgt dem Typ, bis der Nutzer ein Icon wählt.
4. **Kontostand** (optional; signierter Betrag mit ±-Toggle; bei Verbindlichkeit ist das Minus vorausgewählt, bei Vermögen das Plus). Leer oder 0 = kein Anfangsbestand.
5. **„Gültig ab“** nur sichtbar, wenn ein Kontostand ≠ 0 eingegeben wurde; Default heute, Vergangenheit erlaubt, Zukunft gesperrt.

**Beim Speichern:**
- Konto und ggf. Anfangsbestand werden atomar angelegt.
- Bei Betrag ≠ 0 entsteht eine **Adjustment-Buchung** mit Titel **„Anfangsbestand“**, `amount_cents` = eingegebener signierter Betrag, `occurred_at` = gewähltes Datum um **00:00 lokal**, `category_id`/`payee` = `null`.
- Bei Betrag 0/leer entsteht **keine** Buchung; das Konto startet bei 0, das Datumsfeld ist gegenstandslos.
- Der Anfangsbestand ist die **erste Adjustment-Buchung** des Kontos. Es gibt höchstens einen pro Konto; er wird nur bei der Anlage erzeugt. Wird später ein Startbestand gebraucht, geschieht das über einen Saldenabgleich mit passendem Datum.
- Wurde die Anlage aus dem Empty State der Erfassung geöffnet, kehrt die App nach dem Speichern dorthin zurück und wählt das neue Konto vor.

**Wirkung:** Der Anfangsbestand zählt ab „gültig ab“ zum Kontostand und Nettovermögen, ist aber **nie** Einnahme/Ausgabe, Cashflow- oder Budgetposten. Im Monatsbericht erscheint er unter „Saldenkorrekturen“.

### 3. Salden & Verbindlichkeiten

- **Kontostand(t)** = Summe aller nicht gelöschten Buchungen mit `occurred_at <= t`: Einnahmen + eingehende Umbuchungen − Ausgaben − ausgehende Umbuchungen + signierte Adjustments (inkl. Anfangsbestand). Es gibt keinen gespeicherten Saldo und keine Summary-Tabelle.
- **Anzeige überall mit Vorzeichen** (Kontokarten, Picker, Detail, Reports): Verbindlichkeiten typischerweise negativ, positive Verbindlichkeit = **Guthaben**; negative Vermögenskonten = **Dispo**. Keine Sperre, keine automatische Vorzeichenumrechnung im Datenmodell.
- **Verbindlichkeitskonten haben keine Sonderlogik.** Eine Kreditkarten-Abbuchung ist eine Ausgabe auf dem Verbindlichkeitskonto und macht den Saldo negativ; der Ausgleich ist eine Umbuchung vom Vermögens- auf das Verbindlichkeitskonto und erhöht den Saldo in Richtung 0. Ein Darlehen funktioniert genauso; es gibt keinen eigenen Typ „Kreditkarte“ oder „Darlehen“.
- Umbuchungen sind zwischen **allen** Konten erlaubt, auch Verbindlichkeit → Verbindlichkeit (z. B. Umschuldung); sie sind für das Nettovermögen neutral, haben keine Kategorie und keinen Payee. Validierung: Quelle und Ziel Pflicht, verschieden und aktiv; Betrag > 0.
- **Nettovermögen** = Summe aller Kontostände inkl. archivierter Konten; Verbindlichkeiten reduzieren es durch ihr negatives Vorzeichen.

**Eingabekonvention für Kontostände:** Das Betragsfeld ist signiert und hat einen ±-Toggle. Bei Verbindlichkeiten ist Minus vorausgewählt (Schulden), bei Vermögen Plus; ein Guthaben auf einer Verbindlichkeit oder ein Dispo auf einem Vermögenskonto wird durch Umschalten eingegeben. Das ist reine Eingabehilfe, keine zweite Saldenlogik.

### 4. Saldenabgleich

**Einstieg:** Kontodetail → primäre Aktion **„Saldo abgleichen“**. Archivierte Konten sind finanziell schreibgeschützt und bieten keinen Abgleich an.

**Ablauf im Bottom-Sheet:**
1. Anzeige des **berechneten Kontostands am Ende des gewählten Tages** (bei heute: bis jetzt).
2. Eingabe des **tatsächlichen Kontostands** (signiert, ±-Toggle, Verbindlichkeit default negativ).
3. **Datum** default heute, Vergangenheit erlaubt, Zukunft gesperrt. Eine Datumsänderung berechnet den berechneten Saldo für dieses Datum neu.
4. Vorschau **„Differenz: tatsächlich − berechnet“**.
5. Button **„Saldenkorrektur buchen“**.

**Verhalten:**
- Differenz **0**: keine Buchung, Hinweis „Keine Differenz“, Sheet schließt.
- Differenz **≠ 0**: Es entsteht eine Adjustment-Buchung mit Titel **„Saldenabgleich“**, `amount_cents` = signierte Differenz, `occurred_at` = gewähltes Datum; bei heute die aktuelle lokale Uhrzeit, bei einem Vergangenheitsdatum **23:59**. Keine Kategorie, kein Payee. Danach Snackbar „Saldenkorrektur gebucht“ mit Aktion **„Bearbeiten“**; **kein Undo**.
- Jede Saldenkorrektur erscheint in der Konto- und globalen Buchungsliste mit Badge **„Saldenkorrektur“**. Sie zählt nicht zu Cashflow, Ausgaben/Einnahmen, Budget oder Prognose, aber zum Nettovermögen und zum Vermögensdelta; der Monatsbericht weist sie separat aus.
- Mehrere Abgleiche pro Konto und Tag sind erlaubt; jeder erzeugt eine eigene Korrektur.
- Der Abgleich ändert nie den Anfangsbestand und legt keine Kategorie an.

### 5. Anfangsbestand & Saldenkorrekturen bearbeiten

Anfangsbestand und Saldenkorrekturen sind **normale Adjustments und editierbar** (Entscheidung des Nutzers, abweichend von der ursprünglichen Empfehlung).

**Editierbar:** Betrag (signiert, ±-Toggle), Datum (nicht in der Zukunft) und Notiz.
**Fest:** Titel („Anfangsbestand“ bzw. „Saldenabgleich“), Typ `adjustment`, Konto; `category_id` und `payee` bleiben `null`. Ein Adjustment kann nicht auf ein anderes Konto verschoben, nicht in einen anderen Typ umgewandelt und **nicht gelöscht** werden.

- Der Anfangsbestand bleibt der erste Adjustment des Kontos; seine Bearbeitung ändert den Startsaldo und ggf. das Startdatum.
- Eine Saldenkorrektur bleibt eine Korrektur; ihre Bearbeitung ändert den Saldo rückwirkend.
- Ein Adjustment kann **nicht auf 0 editiert** werden (`amount_cents ≠ 0`). Eine Fehlbuchung wird durch Editieren oder einen neuen, gegenläufigen Abgleich neutralisiert.
- **Kein Löschen, kein Papierkorb, kein Undo** für Adjustments. Die allgemeine Buchungs-Undo-Logik aus Ticket 09 gilt nur für neu erfasste Ausgaben/Einnahmen/Umbuchungen.
- Bearbeiten ist über das Kontodetail und die globale Buchungsliste (Ticket 14) möglich; das Standard-Bearbeiten-Formular blendet Kategorie/Payee aus und zeigt die festen Felder read-only.
- Änderungen wirken sofort auf Kontostand, Nettovermögen, Reports und den Prognose-Anker; es gibt keine Audit-Timestamps und keine Historienversion. Das ist bewusst und in [ADR 0001](../../../docs/adr/0001-ledger-only-balances.md) festgehalten.
- Bei archivierten Konten sind Adjustments read-only; erst nach Wiederherstellen wieder editierbar.

### 6. Archivierung & Lebenszyklus

- **Archivieren** ist bei jedem Saldo erlaubt. Bei Saldo ≠ 0 warnt ein Bestätigungsdialog: Das Konto bleibt im Nettovermögen und in der Historie, verschwindet aber aus der aktiven Verwaltung und allen Pickern.
- **Wirkung:** archivierte Konten sind aus Startseite, aktiver Kontenliste, Erfassungs-Pickern, Umbuchungszielen, CSV-Zielen und neuen wiederkehrenden Buchungen ausgeschlossen. Ihr Detail ist **finanziell read-only** (keine neuen Buchungen, kein Saldenabgleich, Adjustments gesperrt); Name und Icon bleiben editierbar. Ihre Buchungen bleiben in der globalen Liste und in Reports sichtbar und werden dort als archiviert markiert (Ticket 14).
- **Nettovermögen und Reports** enthalten archivierte Konten weiterhin. Das Archivieren verändert keinen Saldo.
- **Wiederherstellen** ist möglich; das Konto kehrt an seine `sort_order`-Position zurück. Da Namen über alle Konten inkl. archivierter eindeutig sind, gibt es keinen Namenskonflikt.
- **Kein Hard Delete** von Konten; endgültiges Entfernen nur über den späteren vollständigen Daten-Reset.
- Die Kontenverwaltung zeigt **Aktiv** (gruppiert nach Vermögen/Verbindlichkeiten, nach `sort_order`) und **Archiviert** (alphabetisch).

### 7. Kontenverwaltung & Kontodetail

**Kontenverwaltung:** „Mehr → Verwalten → Konten“. Abschnitte Vermögen, Verbindlichkeiten, Archiviert; Plus-Button; Drag-and-drop innerhalb einer aktiven Typ-Gruppe; Tap auf ein Konto öffnet das Detail. Die Startseiten-Kontokarten öffnen dasselbe Detail.

**Kontodetail:**
- Kopf: Icon, Name, Typ-Label, großer Kontostand (signiert), Badge „Archiviert“ falls zutreffend.
- Primäraktion **„Saldo abgleichen“** (nicht bei archivierten Konten).
- Overflow: **„Bearbeiten“** (Name, Icon; Typ read-only), bei aktiven Konten **„Archivieren“**, bei archivierten **„Wiederherstellen“**.
- Buchungsliste des Kontos, nach Monat gruppiert, neueste zuerst, Keyset-Pagination; Anfangsbestand und Saldenkorrekturen mit Badge.
- Tap auf eine normale Buchung öffnet den Standard-Bearbeiten-Flow aus Ticket 14; Tap auf ein Adjustment öffnet das eingeschränkte Adjustment-Formular (§5).
- **Keine eigene Suche, keine Filter und kein Chart** im Kontodetail; Suche/Filter bleiben in der globalen Buchungsliste (Ticket 14), der Vermögenstrend im Monatsbericht (Ticket 13).

### 8. Default-Konto & Onboarding-Schnittstelle

- **Keine** vorangelegten Konten, kein Demo-Konto, keine Demo-Buchungen. Ohne Konto führt die App zur Kontoanlage; die Erfassung zeigt bis dahin den blockierenden Empty State.
- Vorausgewähltes Konto beim Erfassen ist weiterhin das **zuletzt genutzte aktive Konto pro Buchungstyp**, abgeleitet aus der jüngsten nicht gelöschten Buchung dieses Typs (Ticket 09). Kein separates `last_used`-Feld.
- Fallback, wenn dieses Konto archiviert oder nicht mehr vorhanden ist: zuletzt genutztes aktives Konto insgesamt → erstes aktives Konto nach `sort_order` → Empty State.
- Ein separates „Standardkonto“-Setting gibt es in v1 nicht.
- Umbuchung mit nur einem aktiven Konto: Das Zielkonto-Sheet zeigt „Weiteres Konto anlegen“; Speichern bleibt blockiert, bis ein zweites aktives Konto existiert.
- Die übrige Onboarding-Orchestrierung (Begrüßung, Standardkategorien, optionales Demo-Set) bleibt im Map-Abschnitt **Not yet specified**; dieses Ticket entscheidet nur den Konto-Teil.

### 9. Validierungsregeln

- Kontoname: Pflicht, getrimmt nicht leer, case-insensitiv eindeutig über alle Konten inkl. archivierter.
- IBAN: optional; normalisiert, Format/Mod-97 gültig, eindeutig über alle Konten inkl. archivierter (soweit gesetzt).
- Typ: Pflicht, `asset`/`liability`, nach Anlage unveränderlich.
- Icon: Pflicht aus dem kuratierten Set.
- `sort_order`: Integer ≥ 0.
- Anfangsbestand: optional; 0/leer = kein Adjustment; bei ≠ 0 ist ein „gültig ab“-Datum Pflicht, nicht in der Zukunft.
- Adjustment: `amount_cents ≠ 0`, Konto Pflicht, Titel fest, `category_id`/`payee` = `null`, Typ unveränderlich, nicht löschbar, nicht auf 0 editierbar.
- Saldenabgleich: tatsächlicher Saldo beliebig (auch 0), Differenz 0 erzeugt keine Buchung, Datum nicht in der Zukunft.
- Archivieren: jeder Saldo erlaubt, Warnung bei ≠ 0.
- Kein Hard Delete von Konten oder Buchungen; nur Soft Delete bei normalen Buchungen (Ticket 06/09).

### 10. Konsequenzen für andere Tickets

- **09 Add-Flow:** Default-Konto-Fallback nach §8; Umbuchungs-Ziel-Empty-State bei nur einem aktiven Konto; Adjustments werden dort nie erzeugt.
- **11 Budgets:** Adjustments sind weder Ausgabe noch Einnahme und beeinflussen Budgets nicht; Kontotyp ist für Budgets irrelevant.
- **12 Startseite:** aktive Kontokarten mit signiertem Saldo und Tap → Kontodetail; Nettovermögen inkl. archivierter Konten. Ein etwaiger Schnellzugriff „Saldo abgleichen“ öffnet denselben Flow aus §4.
- **13 Monatsbericht:** Anfangsbestände und Saldenabgleiche erscheinen unter „Saldenkorrekturen“; sie sind aus Cashflow und Prognose ausgeschlossen. Die Anlage eines Kontos mit Bestand erzeugt bewusst einen Vermögenssprung außerhalb des Cashflows.
- **14 Buchungsliste:** Adjustments sichtbar und mit Badge markiert; Bearbeiten mit eingeschränkten Feldern erlaubt; Löschen deaktiviert; archivierte Konten kennzeichnen.
- **15 CSV-Import:** nur aktive Konten als Ziel; optionales `iban` für Zielkonto-Matching und Umbuchungsskip ([Ticket 15](15-csv-import-design.md)); importierte Buchungen verändern den Anfangsbestand nicht.
- **16 Backup:** `icon`, `sort_order` und `iban` werden mitgesichert und beim Restore wiederhergestellt.
- **17 Schema:** Spalten `icon` und `sort_order`; Constraints für eindeutige Namen, Typ-Unveränderlichkeit, Adjustment-Regeln; Indizes für Kontostands-Summen.
- **19 Recurring:** Wie Regeln mit archivierten Konten umgehen, entscheidet Ticket 19; dieses Ticket legt nur fest, dass archivierte Konten nicht als neues Ziel erscheinen.
- **18 Spec:** konsolidiert dieses Kontenmodell mit den übrigen Tickets.

### 11. Begriffe

- UI: **Konto**, **Vermögenskonto**, **Verbindlichkeit**, **Kontostand**, **Anfangsbestand**, **Saldenabgleich**, **Saldenkorrektur**, **Guthaben**, **Dispo**.
- Code/DB: `account`, `asset`/`liability`, `opening balance` (Adjustment-Titel), `balance reconciliation`, `balance adjustment`, `credit balance`.
- UI vermeidet „Wallet“, „Schuldenkonto“, „Synchronisieren“ und „Kontosaldo“ als neue Begriffe.
- [GLOSSARY.md](../../../GLOSSARY.md) ist um die Vorzeichen-Semantik von Vermögens-/Verbindlichkeitskonten, den optionalen Anfangsbestand und das Guthaben ergänzt.

### 12. Offene Punkte

- Onboarding-Orchestrierung, Standardkategorien und optionales Demo-Set: Map-Abschnitt **Not yet specified**.
- Vollständiger Daten-Reset und Backup-Erinnerungen: spätere Tickets/Fog.
- Wiederkehrende Buchungen mit archivierten Konten: Ticket 19.
- CSV-Import-Zielkonten, IBAN und Mapping: [Ticket 15](15-csv-import-design.md).
- Bearbeiten/Löschen normaler Buchungen und die genaue Filter-UI: Ticket 14.

## Comments

- 2026-12-12: Q3 präzisiert: Verbindlichkeitskonten haben keine Sonderlogik; ihre Salden ergeben sich aus den Buchungen, ein Kreditkartenausgleich ist eine Umbuchung. Q5: Anfangsbestand und Saldenkorrekturen sind editierbar, aber nicht löschbar; alle übrigen Empfehlungen übernommen.
- 2026-12-19: Revision durch [Ticket 15](15-csv-import-design.md): `Account.iban` ist optional ergänzt (normalisiert, Mod-97, eindeutig inkl. archivierter Konten); §1/§9/§10 entsprechend aktualisiert. Keine Bank-/Kontonummer, kein Währungsfeld.
- 2026-12-19: Zustände/Accessibility durch [Ticket 26](26-empty-states-accessibility.md): Kontenverwaltung/-detail/-formular-Zustände; DnD-Sortierung mit Menü-Alternative „Nach oben verschieben“/„Nach unten verschieben“ (innerhalb Typgruppe, Ränder deaktiviert, Position ansagen); Kontodetail-Empty-State mit CTA „Buchung erfassen“ (Konto vorausgewählt) bei aktiven Konten, ohne CTA bei archivierten.
