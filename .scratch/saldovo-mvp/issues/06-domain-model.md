# Domänenmodell, Begriffe & Berechnungsregeln

Type: grilling
Status: resolved
Blocked by:

## Question

Wie sieht das Domänenmodell für das lokale Kern-MVP aus, inklusive Buchungen, Konten, Kategorien, Budgets, Salden, Metriken und der Begriffe, die UI, Code und Spec teilen?

## Decision areas

- Entitäten und Beziehungen: Account, Transaction, Category, Budget; IDs als UUID; Soft Delete; Timestamps.
- Buchungstypen: `expense`, `income`, `transfer`; Transfer mit Quell-/Zielkonto; eine Buchung; keine Kategorie bei Transfer.
- Konten: `asset`/`liability`; EUR only; Verbindlichkeiten negativ; Saldenformel; Anfangsbestand als Saldenkorrektur oder Feld; Saldenabgleich.
- Kategorien: `expense`/`income`, flach, Icon/Farbe, Archivierung; Default-Set.
- Budgets: Kategorie + Monat + Betrag; kein Rollover; Gültigkeit/Historie.
- Metriken: Cashflow, Ausgaben, Einnahmen, Budgetverbrauch, Kontostand, Nettovermögen, Vermögensdelta, Prognose-Grundlagen.
- Perioden: Kalendermonat, lokale Zeitzone, Transaktionsdatum vs. `created_at`.
- Sonderfälle: Erstattungen, negative Kontostände, Kreditkarten-Umbuchungen, gelöschte/archivierte Objekte.
- Begriffe: Buchung/Transaktion, Konto, Vermögenskonto, Verbindlichkeit, Kategorie, Budget, Umbuchung, Saldenkorrektur, Cashflow, Nettovermögen, Monatsrückblick.
- Artefakte: `GLOSSARY.md` und ggf. ADRs (Single-Entry, Kontenmodell, Sync-ready Felder).

## Notes

- Skill `domain-modeling` nutzen; Begriffe sofort ins Glossar schreiben.
- Keine Implementierung; das Ergebnis ist die Entscheidungsgrundlage für Schema, Metrics, Accounts, Budgets, Startseite und Reports.

## Answer

**Ergebnis:** Verbindliches Domänenmodell für das lokale Kern-MVP. Grundlage für Tickets 09–17 und 19; die Spec-Konsolidierung erfolgt in 18.

**Artefakte:**
- Begriffe: [GLOSSARY.md](../../../GLOSSARY.md)
- ADRs: [0001 – Ledger-only balances](../../../docs/adr/0001-ledger-only-balances.md), [0002 – Untyped categories & net budgets](../../../docs/adr/0002-untyped-categories-net-budgets.md), [0003 – Local wall-clock timestamps](../../../docs/adr/0003-local-wall-clock-timestamps.md)
- Map: [map.md](../map.md)
- Recurring: [Ticket 19](19-recurring-transactions.md)

### 1. Entitäten & Felder

#### Account

- `id`: UUIDv7 (TEXT)
- `name`: TEXT, nicht leer, case-insensitiv eindeutig über alle Konten
- `type`: `asset` | `liability`, nach Anlage unveränderlich
- `archived_at`: UTC-Zeitstempel, nullable
- Kein `opening_balance`-Feld, kein gespeicherter Saldo.

Regeln:
- Vermögenskonten können positiv oder negativ sein (Dispo).
- Verbindlichkeiten tragen negative Salden (z. B. Kreditkarte `-500,00 €`).
- Konten werden archiviert, nie objektweise hart gelöscht; Unarchive ist möglich.
- Archivierte Konten bleiben im Nettovermögen und in historischen Reports; sie verschwinden nur aus Pickern und der aktiven Kontoliste. Bei Archivierung mit RestSaldo warnt die UI.

#### Category

- `id`: UUIDv7
- `name`: TEXT, nicht leer, case-insensitiv eindeutig über alle Kategorien
- `icon`: TEXT, nullable (UI-Default)
- `color`: TEXT, nullable (UI-Default)
- `archived_at`: UTC-Zeitstempel, nullable
- Kein `expense`/`income`-Typ.

Regeln:
- Eine Kategorie kann an Ausgaben und Einnahmen hängen.
- Umbenennen erlaubt; Reports zeigen den aktuellen Namen.
- Nur archivieren, kein Hard Delete; Unarchive möglich.
- Archivierte Kategorien bleiben auf historischen Buchungen und in Reports, verschwinden aber aus Pickern und Budget-Neuanlagen.
- Standard-Set wird beim ersten Start einmalig geseedet; die exakte Liste klärt das Onboarding-Ticket.

#### Budget (revised 2026-12-12)

Das Budgetmodell wurde durch [Ticket 11](11-budget-model.md) ersetzt. Maßgeblich:
- Ein **stehender Betrag pro Kategorie**, nicht pro Monat; `effective_month` versioniert Änderungen für die Historie.
- Der für einen Monat gültige Betrag ist die jüngste aktive Version mit `effective_month <= Monat`.
- Änderungen gelten ab dem laufenden Monat; vergangene Berichte bleiben stabil. Löschen entfernt das Budget überall.
- Verbrauch = Ausgaben − Einnahmen der Kategorie im Monat; Transfers/Adjustments ausgeschlossen; negativ erlaubt.
- Kein Rollover, keine Templates, keine monatliche Kopie; archivierte Kategorien behalten bestehende Budgets, bekommen aber keine neuen.
- Details, UI und Validierung: [Ticket 11](11-budget-model.md); [ADR 0006](../../../docs/adr/0006-standing-category-budgets.md).

#### Transaction

- `id`: UUIDv7
- `type`: `expense` | `income` | `transfer` | `adjustment`
- `occurred_at`: TEXT `YYYY-MM-DDTHH:mm`, lokale Wanduhrzeit, Minutenpräzision; nicht in der Zukunft (kleine Clock-Skew-Toleranz); bestimmt die Monatszuordnung.
- `amount_cents`: INTEGER, ≠ 0. Bei `expense`/`income`/`transfer` positiv; bei `adjustment` vorzeichenbehaftet.
- `account_id`: FK, required. Bei `transfer` das Quellkonto.
- `target_account_id`: FK, nullable. Nur bei `transfer`, dann Pflicht und ≠ `account_id`.
- `category_id`: FK, nullable. Erlaubt bei `expense`/`income`; bei `transfer`/`adjustment` immer `null`.
- `title`: TEXT, nicht leer, Pflicht für alle Typen. Beschreibt die Buchung.
- `payee`: TEXT, nullable. Nur bei `expense`/`income`; externe Gegenpartei, kein eigenes Konto. Bei `transfer`/`adjustment` immer `null`.
- `note`: TEXT, nullable.
- `import_batch_id`: FK, nullable (Details Ticket 15).
- `import_hash`: TEXT, nullable (Details Ticket 15).
- `import_occurrence`: INTEGER, nullable (Details Ticket 15).
- `deleted_at`: UTC-Zeitstempel, nullable (Soft Delete/Undo).
- Kein `created_at`, kein `updated_at`, keine Währungsspalte, kein `cleared`-Flag, keine Splits/Belege.
- Suche über `title`, `payee`, `note` (FTS5-Details Ticket 17).
- Vorgesehene Erweiterung für recurring: `recurring_rule_id` und `occurrence_date` (eindeutig mit Regel); Details Ticket 19.

Regeln:
- `expense`: ein Konto, optional Kategorie/Payee; senkt den Kontostand.
- `income`: ein Konto, optional Kategorie/Payee; erhöht den Kontostand. Eine Erstattung ist eine `income`-Buchung in der Originalkategorie.
- `transfer`: eine Buchung, Quell- und Zielkonto, keine Kategorie, kein Payee; senkt Quelle und erhöht Ziel; für das Nettovermögen neutral.
- `adjustment`: vorzeichenbehaftet, kein Zielkonto, keine Kategorie, kein Payee; korrigiert den Kontostand, zählt nicht als Einnahme/Ausgabe.
- Bewegungen zwischen eigenen Konten sind immer `transfer`, nie `expense`/`income`.
- Titel ist Pflicht; der Erfassungsflow ist Betrag → Enter → Titel mit Autocomplete/Vorschlägen. Payee liegt unter „Mehr“.
- Kategorie ist nullable; die UI füllt Last-Used/Default vor; Reports zeigen sonst „Ohne Kategorie“.
- Gelöschte Buchungen sind überall ausgeschlossen; Undo stellt sie wieder her.

#### ImportBatch

- Wird von Transaktionen über `import_batch_id` referenziert.
- Felder, Datei-Hash, Mapping-Snapshot, Zähler, Problemliste und Undo-Verhalten werden in Ticket 15 festgelegt.
- Undo eines Batches soft-deleted seine Transaktionen.

#### RecurringRule (Grenze zu Ticket 19)

- Wiederkehrende Buchungen sind ab v1 im Scope, werden aber als eigenes Entscheidungsticket 19 modelliert.
- `RecurringRule` erzeugt normale `Transaction`s; fällige Vorkommen werden beim App-Start/Resume per Catch-up nachgezogen.
- Keine exakte Hintergrundgarantie; ein Best-Effort-Worker ist optional.
- Die konkreten Felder, Frequenzen, Skip-/Edit-Regeln und Idempotenzbedingungen klärt Ticket 19.

### 2. Ledger & Salden

- Der Anfangsbestand ist die **erste Adjustment-Buchung** eines Kontos; beim Anlegen wird ein Konto mit Anfangsbestand und „gültig ab“-Datum erzeugt.
- Jeder Saldenabgleich erzeugt eine weitere Adjustment-Buchung über die Differenz zum tatsächlichen Saldo.
- `Kontostand(t) = Summe aller nicht gelöschten Buchungen mit occurred_at <= t`. Der Anfangsbestand ist darin enthalten.
- Da zukünftige Buchungen in v1 nicht erlaubt sind, ist der aktuelle Kontostand die Summe aller Buchungen.
- `Nettovermögen(t) = Summe aller Kontostände(t)`; Verbindlichkeiten negativ; archivierte Konten zählen mit.
- Transfers sind für das Nettovermögen neutral, verändern aber Quell- und Zielsaldo.
- Kreditkartenzahlungen sind Transfers von einem Vermögenskonto auf ein Verbindlichkeitskonto.
- Negative Kontostände sind erlaubt; es gibt keine Sperre.
- Kein gespeicherter Saldo und keine Summary-Tabelle in v1; gefilterte Summen sind bei 50k Buchungen schnell genug. Monatliche Checkpoints wären später eine reine Implementierungsoptimierung.

### 3. Zeit & Lifecycle

- `occurred_at` ist lokale Wanduhrzeit ohne Zeitzonenumrechnung; die Monatszuordnung kommt aus dem lokalen Datum.
- Zukünftige `occurred_at`-Werte sind nicht erlaubt (kleine Clock-Skew-Toleranz).
- Kein Audit: `created_at`/`updated_at` entfallen. UUIDv7 trägt die Erstellreihenfolge; Sortierung ist `occurred_at DESC, id DESC`.
- `deleted_at` (Transaktionen, Budgets) und `archived_at` (Konten, Kategorien) sind funktionale Lifecycle-Felder, kein Audit.
- Transaktionen: Soft Delete + Undo, kein Papierkorb, Tombstones bleiben; gelöschte Objekte sind überall ausgeschlossen.
- Konten/Kategorien: nur archivieren; Historie und Reports bleiben; Unarchive möglich.
- Hard Delete nur über einen späteren vollständigen Daten-Reset.
- Sync-Ready reduziert sich auf UUIDs + Soft Deletes; `updated_at` kommt erst mit echtem Sync.

### 4. Metriken

- **Periode:** lokaler Kalendermonat, halboffen `[Monatsanfang 00:00, Folgemonat 00:00)` auf Basis von `occurred_at`.
- **Cashflow:** Einnahmen − Ausgaben (brutto nach Buchungstyp); Erstattungen zählen als Einnahmen; Transfers und Adjustments ausgeschlossen.
- **Ausgaben/Einnahmen:** global brutto. Der Kategoriereport zeigt Ausgaben, Einnahmen und Netto nebeneinander.
- **Budgetverbrauch:** Ausgaben − Einnahmen der Kategorie im Monat; negativ erlaubt; kein Rollover; Transfers/Adjustments ausgeschlossen.
- **Kontostand:** siehe §2.
- **Nettovermögen:** Summe aller Kontostände zum selben Zeitpunkt; archivierte Konten inklusive; Verbindlichkeiten negativ.
- **Vermögensdelta:** Nettovermögen Ende − Anfang. Es gilt `Vermögensdelta = Cashflow + Saldenkorrekturen`; der Monatsbericht zeigt Saldenkorrekturen separat, damit die Rechnung aufgeht. Transfers sind für das Nettovermögen neutral.
- **Startseiten-Vormonatsvergleich:** gleicher Zeitraum (1. bis heute inkl. vs. 1. bis gleicher Tag im Vormonat, bei kürzerem Monat auf den letzten Tag geklemmt).

### 5. Reports & Prognose

- **Startseite:** laufender Monat bis heute; Kontostände; Budget-Momentaufnahme; Kategorien netto mit Vormonatsvergleich (gleicher Zeitraum); Cashflow; Vermögensdelta; letzte Buchungen.
- **Monatsbericht:** gewählter abgeschlossener Kalendermonat; Screen-Titel = Monat; Einstieg über den Button „Monatsbericht“; Tab „Auswertungen“.
- **Monatsbericht-Inhalt:**
  1. Cashflow: Einnahmen, Ausgaben, Netto.
  2. Kategorien: Netto je Kategorie (Ausgaben − Einnahmen), aktueller Monat vs. voller Vormonat, inkl. „Ohne Kategorie“-Bucket; alle Kategorien mit Aktivität, sortiert nach Netto-Ausgaben; kein Top-N-Cutoff; **kein 3-Monats-Durchschnitt**.
  3. Budgets: nur rendern, wenn für den gewählten Monat mindestens eine Budgetversion effektiv ist; Verbrauch vs. Budget; kein Rollover; Über-/Unterschreitung.
  4. Vermögen: Nettovermögen Anfang/Ende; Vermögensdelta; Saldenkorrekturen separat (nur wenn > 0); 12-Monats-Trend + Prognose.
- **12-Monats-Trend:** Nettovermögen am Monatsende der letzten 12 abgeschlossenen Monate als Linie; Prognose als gestrichelte Fortsetzung.
- **Prognose:** Median des monatlichen Cashflows der letzten 6 abgeschlossenen Monate bis einschließlich des gewählten Monats; Anker = Nettovermögen am Ende des gewählten Monats; Horizont 12 Monate; Punktwert; Transfers und Saldenkorrekturen ausgeschlossen; Erstattungen zählen als Einnahmen.
- **Zu wenig Daten:** unter 3 abgeschlossenen Monaten keine Prognose; bei 3–5 Monaten rechnen, aber als „vorläufig“ kennzeichnen.
- **Prognose-Tooltip:** Info-Icon mit Methode (Median, 6 Monate), Ausschlüssen und bei zu wenig Daten dem konkreten Grund („mindestens 3 abgeschlossene Monate, aktuell X“).

### 6. Begriffe

- UI Deutsch; Code, DB und Glossar Englisch.
- Kanonisch: **Buchung**, **Umbuchung**, **Anfangsbestand**, **Saldenabgleich**, **Saldenkorrektur**, **Konto**, **Vermögenskonto**, **Verbindlichkeit**, **Kategorie**, **Budget**, **Budgetverbrauch**, **Nettovermögen**, **Cashflow**, **Vermögensdelta**, **Monatsbericht**, **Prognose**.
- UI vermeidet „Transaktion“ und „Monatsrückblick“.
- Transfer-Felder: **Quellkonto** / **Zielkonto**. Payee: **Empfänger / Zahlungspartner** (extern, kein Konto).
- Vollständige Definitionen: [GLOSSARY.md](../../../GLOSSARY.md).

### 7. Verbindliche Validierungsregeln

- Kontoname case-insensitiv eindeutig; Kontotyp unveränderlich.
- Kategoriename case-insensitiv eindeutig.
- `title` nicht leer.
- `amount_cents` ≠ 0; bei `expense`/`income`/`transfer` > 0; bei `adjustment` signed.
- `target_account_id` nur bei `transfer`, dann Pflicht und ≠ `account_id`.
- `category_id`/`payee` nur bei `expense`/`income`; bei `transfer`/`adjustment` `null`.
- `occurred_at` nicht in der Zukunft.
- Budgetbetrag > 0; höchstens eine aktive Version pro `(category_id, effective_month)`; höchstens ein aufgelöstes aktives Budget pro Kategorie.

### 8. Offene Punkte / Delegation

- **Standard-Kategorienliste:** Onboarding-Ticket (Mechanik hier: flach, untypisiert, einmalig geseedet).
- **ImportBatch, CSV-Mapping, Dedupe, Undo:** Ticket 15.
- **SQLite-Schema, Indizes, FTS5, Migrationen:** Ticket 17.
- **Wiederkehrende Buchungen:** Ticket 19 (RecurringRule, Frequenzen, Catch-up, Skip/Edit, UI).
- **UI-Flows, Empty States, Accessibility:** Tickets 08/09/10/12/13/14.
- **Backup/Restore-Details:** Tickets 04/16.
- **Settings-IA, Datenlöschung/Reset, Branding:** spätere Tickets.
- **Spec-Konsolidierung:** Ticket 18.

### 9. Konsequenzen für andere Tickets

- **09 Add-Flow:** Titel Pflicht; Betrag → Enter → Titel mit Autocomplete; Payee unter „Mehr“; Kategorie nullable; keine Future-Dates; keine Audit-Timestamps.
- **10 Accounts:** Anfangsbestand als erste Adjustment-Buchung; Saldenabgleich als Adjustment; Verbindlichkeiten negativ; Archivierung inkl. Nettovermögen.
- **11 Budgets:** untypisierte Kategorien; Netto-Verbrauch; ein stehender Betrag pro Kategorie mit effektivem Monat; Änderungen ab laufendem Monat; kein Rollover. Details: [Ticket 11](11-budget-model.md).
- **12 Startseite:** laufender Monat; Kontostände; Budgets; Kategorien netto vs. gleicher Vormonatszeitraum; Cashflow; Vermögensdelta; letzte Buchungen.
- **13 Monatsbericht:** abgeschlossener Monat; Kategorien vs. voller Vormonat; Budgets nur wenn vorhanden; 12-Monats-Trend + Prognose; kein 3-Monats-Durchschnitt.
- **14 Transaktionsliste:** Sortierung `occurred_at DESC, id DESC`; Suche über Titel/Payee/Notiz; gelöschte ausschließen; archivierte Konten/Kategorien kennzeichnen.
- **15 CSV-Import:** Empfänger → Payee; Verwendungszweck → Note; Import-Metadaten; Dedupe/Undo.
- **16 Backup:** alle Entitäten inkl. RecurringRules; Restore ersetzt alles.
- **17 Schema:** Felder/Constraints/Indizes aus diesem Ticket; FTS5; keine Audit-Timestamps.
- **19 Recurring:** baut auf Transaction/Category/Account auf; erzeugt normale Transaktionen per Catch-up.
- **18 Spec:** konsolidiert dieses Modell mit allen anderen Tickets.

### 10. ADRs

- [0001 – Ledger-only balances with adjustment transactions](../../../docs/adr/0001-ledger-only-balances.md)
- [0002 – Untyped categories with net budget consumption](../../../docs/adr/0002-untyped-categories-net-budgets.md)
- [0003 – Local wall-clock timestamps](../../../docs/adr/0003-local-wall-clock-timestamps.md)

## Comments

- 2026-12-12: Budgetmodell revidiert. Maßgeblich ist [Ticket 11](11-budget-model.md): stehender Betrag pro Kategorie, effektive Monate für die Historie, monatlicher Verbrauch, Löschen entfernt das Budget überall. [ADR 0006](../../../docs/adr/0006-standing-category-budgets.md).
- 2026-12-16: [Ticket 13](13-monthly-report.md) präzisiert die Berichtsdarstellung: eigener Einnahmen-Block im Kategorieblock und Anhang „Größte Einzelausgaben“ (Top 5); die Prognose bleibt unverändert.
