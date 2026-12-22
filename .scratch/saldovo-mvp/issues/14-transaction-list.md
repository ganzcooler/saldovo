# Transaktionsliste, Suche & Filter

Type: prototype
Status: resolved
Blocked by: 06

## Question

Wie sieht die Transaktionsliste aus, und welche Suche, Filter, Gruppierung und Aktionen braucht sie, um auch bei 50k Buchungen schnell zu bleiben?

## Prototype brief

- Gruppierung nach Tag; Monatsabschnitte mit Summen? Entscheiden.
- Zeile: Kategorie-Icon/Farbe, Bezeichnung, Konto, Betrag vorzeichenbehaftet; Umbuchung mit Quell→Ziel; Saldenkorrektur neutral.
- Suche: Text (Bezeichnung/Notiz/Kategorie/Konto), Debounce, FTS5 vs. LIKE (Research 03).
- Filter: Zeitraum (dieser/letzter Monat, benutzerdefiniert), Konto, Kategorie, Typ; Filter-Chips, Clear All.
- Pagination: Keyset/Infinite Scroll, 50er-Seiten; kein Voll-Load.
- Aktionen: Tap → Detail/Edit; Swipe/Delete mit Undo; kein Bulk-Edit in v1.
- Empty State, No-Results-State, Fehlerzustand.
- Performance: 60fps, 50k Buchungen.
- Output: klickbarer Prototyp + Filterregeln; Link im Ticket.

## Prototype

Klickbarer Prototyp: [`prototype/14-transaction-list.html`](../prototype/14-transaction-list.html)  
Lokal öffnen: `python3 -m http.server 8765` in `.scratch/saldovo-mvp/prototype/`, dann <http://localhost:8765/14-transaction-list.html>.

Drei Strukturen auf denselben Demo-Daten (18.12.2026, 139 Buchungen Okt–Dez 2026, 3 Keyset-Seiten à 50), umschaltbar über die schwebende Leiste, `←`/`→` oder `?variant=A|B|C`:

- **A · Chronik** — Suche + Filter-Sheet + aktive Filter-Chips; Monatssummen oben; Tageskarten; ruhig und nah an Startseite/Monatsbericht.
- **B · Filterbrett** — Filter immer sichtbar (Typ-Tabs, Zeitraum-Chips, Konto-/Kategorie-Schalter, Suche); sticky Monatsleiste; flache Tageszeilen in einer Monatskarte.
- **C · Kontoauszug** — Papierfläche, Monatskopf mit Trennlinien, Tageszeilen mit laufendem Kontostand je Buchung (Umbuchung: Quelle/Ziel); Monatssumme nur als Fußzeile, wenn im Labor aktiviert (gewählt: aus).

Das **Prüf-Labor** rechts schaltet Szenarien (Normal, 50k-Historie mit Skeleton/Latenzsimulation, Drill-down Lebensmittel + November, Leer, Keine Treffer, Fehler, Archiviert), Suche FTS5/LIKE, Monatssummen an/aus, Light/Dark und Textgröße. Interaktionen: Suche mit 250 ms Debounce und Prefix-/Diakritika-Matching, Filter-Sheet mit Zeitraum/Konto/Kategorie/Typ, Chips entfernen/„Alle löschen“, Infinite Scroll + „Weitere 50 laden“, Zeile antippen → Detail/Bearbeiten (Adjustments eingeschränkt und nicht löschbar), nach links wischen → Löschen mit 5 s Undo.

**Gewählt (2026-12-18):** **C · Kontoauszug** mit **laufenden Kontoständen je Buchung**; **Monatssummen aus**; **Suche FTS5 mit 250 ms Debounce**. Default `?variant=C`; A und B bleiben als Explorationsstand im selben Artefakt.

## Answer

**Gewählt:** **C · Kontoauszug** (2026-12-18) mit **laufenden Kontoständen je Buchung**. **Monatssummen sind aus** (keine Einnahmen-/Ausgaben-/Cashflow-Zeile in der Liste), und die Suche nutzt **FTS5 mit 250 ms Debounce**.

**Prototyp:** [`prototype/14-transaction-list.html`](../prototype/14-transaction-list.html), Default `?variant=C`; A und B bleiben als Explorationsstand (`?variant=A|B`), `?sums=1` zeigt die verworfene Summenzeile. Die hier beschriebene Struktur C und die Regeln sind verbindlich.

**Leitentscheidung:** Die Buchungsliste ist ein ruhiges, dichtes **Kontoauszug-artiges Ledger** über alle Konten: Tagesgruppen, Monatsabschnitte, kompakte Zeilen mit laufendem Kontostand direkt unter dem Betrag. Suche und Filter sind jederzeit oben erreichbar; aktive Filter stehen als Chips. Monatliche Summen stehen bewusst nicht in der Liste – diese Geschichte erzählen Startseite und Monatsbericht. Kein Bulk-Edit.

### 1. Aufbau & Navigation

- **Ort:** Tab **„Buchungen“** der 5-Slot-Shell ([Ticket 08](08-design-system-navigation.md)); der mittlere Erfassen-FAB bleibt unverändert.
- **Kopf:** Titel „Buchungen“, lokaler Pill, **Filter-Button** mit Anzahl aktiver Filter, darunter das Suchfeld; aktive Filter als entfernbare Chips plus **„Alle löschen“**.
- **Liste:** eine scrollende Papierfläche mit Monatsabschnitten; Monatskopf mit Monat/Jahr und Badge **„laufend“** nur beim aktuellen Monat. Innerhalb des Monats Tagesgruppen („Heute · 18. Dezember“, „Gestern · 17. Dezember“, sonst Wochentag + Datum), getrennt durch gestrichelte Linien.
- **Sortierung:** fest `occurred_at DESC, id DESC` ([Ticket 06](06-domain-model.md)); kein Sortier- oder Gruppierungs-Schalter. Monatszuordnung und Tagesgruppen aus lokalem Kalenderdatum.
- **Pagination:** 50er-Weise per Infinite Scroll (Keyset, §5), zusätzlich Button **„Weitere 50 laden“** und Footer-Zeile („50 geladen · Seite 1 · noch mehr verfügbar“ bzw. „Alle X Buchungen geladen“). Kein Voll-Load.
- **Zeile:**
  - links Kategorie-Icon/-Farbe (Umbuchung: Tausch-Icon; Saldenkorrektur: Waage-Icon in warmem Akzent),
  - Bezeichnung (`title`, Pflicht) und darunter Kategorie · Konto bzw. bei Umbuchung **Quellkonto → Zielkonto**, bei Saldenkorrektur nur das Konto,
  - rechts Betrag und darunter der laufende Kontostand (§3),
  - **Badges:** „Saldenkorrektur“ an Adjustments; „Archiviert“ auf Zeilen mit archiviertem Konto oder archivierter Kategorie (ein Badge je Zeile in der Liste, Feldbezug im Detail); „Ohne Kategorie“ als Text, wenn `category_id = null` bei Ausgabe/Einnahme.
  - **Beträge:** Ausgabe `−`, Einnahme `+` in Positiv-Grün, Umbuchung ohne Vorzeichen neutral, Saldenkorrektur vorzeichenbehaftet neutral; tabellarische Ziffern. Farbe ist nie das einzige Unterscheidungsmerkmal (Vorzeichen, Icon, Badge, Text).
- **Suchfeld:** Platzhalter „Bezeichnung, Notiz, Kategorie, Konto“; Lupe, Clear-Button, Debounce-Spinner.
- **Keine** Monatssummen in der Liste (entschieden aus); **kein** Unter-Tab, **kein** Bulk-Edit, **keine** Monatswahl im Screen (Zeitraumfilter übernimmt das).

### 2. Suche

- **Engine:** **FTS5** (Research 03), nicht `LIKE`: External Content, `unicode61` + `remove_diacritics 2`, Prefix-Indizes `2 3`. FTS-Query und Treffer-Join laufen im **DB-Isolate**.
- **Suchfelder:** Bezeichnung, Empfänger (`payee`), Notiz, Kategoriename, Quellkonto-Name, Zielkonto-Name; bei Ausgaben/Einnahmen ohne Kategorie greift der UI-Text „Ohne Kategorie“. Gelöschte Buchungen sind ausgeschlossen.
- **Normalisierung:** Eingabe trimmen, in Unicode-Buchstaben/-Ziffern tokenisieren, Tokens `AND`-verknüpfen, jeden Term als FTS-Bareword mit Prefix `*` behandeln; Sonderzeichen (`AND`, `OR`, `NOT`, `*`, `"`, `:`) werden verworfen, nie roh an `MATCH` gegeben. `remove_diacritics` macht `Müller` ~ `Muller`; **keine** Transliteration `ü→ue`/`ß→ss` und **keine** Komposita-Teilwortsuche (`mittel` findet nicht `Lebensmittel`) in v1.
- **Mindestlänge:** erst ab **2 Zeichen** (mindestens ein Buchstabe/eine Ziffer); bei 1 Zeichen oder nur Sonderzeichen wird nicht gefiltert und ein Hinweis angezeigt.
- **Debounce:** **250 ms** (`200–300 ms` aus Research 03); Clear leert sofort; Enter wendet sofort an; Escape leert. Während des Tippens Spinner; eine laufende Suche wird über ein Sequence-Token verworfen, damit keine alte Antwort die neue Liste überschreibt.
- **Kombination:** Suche `AND` aktive Filter; Sortierung bleibt `occurred_at DESC, id DESC`; Pagination nutzt denselben Keyset-Cursor. Kein separater Such-Screen; Suchtext ist kein Filter-Chip, das Suchfeld bleibt sichtbar.
- **FTS5 vs. LIKE:** FTS5 gewählt; LIKE-Worst-Case ohne Treffer ~64–68 ms Host bzw. grob 150–300 ms auf Midrange (Research 03) – verworfen. Der LIKE-Schalter im Labor ist nur Vergleich.

### 3. Laufende Kontostände je Buchung (gewählt)

- **Definition:** Jede Zeile zeigt den **Kontostand des betroffenen Kontos nach dieser Buchung** (Account Balance nach der Buchung). Er wird immer aus dem **gesamten nicht gelöschten Ledger** chronologisch nach `(occurred_at ASC, id ASC)` berechnet – unabhängig von Suche und Filtern. Filter zeigen also weiterhin echte Kontostände, nicht eine Summe der Treffer.
- **Deltas:** Ausgabe `−amount`, Einnahme `+amount`, Saldenkorrektur `±amount` (signiert), Umbuchung: Quellkonto `−amount`, Zielkonto `+amount`. Anfangsbestand ist die erste Adjustment-Buchung und zählt mit; archivierte Konten zählen mit; gelöschte Buchungen zählen nicht.
- **Darstellung in der Liste (C):**
  - Ausgabe/Einnahme/Saldenkorrektur: unter dem Betrag **`Kontostand <Betrag>`** des eigenen Kontos.
  - Umbuchung ohne Kontofilter: zwei Zeilen **`Quelle <Betrag>`** und **`Ziel <Betrag>`** (jeweils Kontostand nach der Umbuchung).
  - **Kontofilter aktiv:** genau eine Zeile **`Kontostand <Betrag>`** des gefilterten Kontos nach der Buchung – auch bei einer Umbuchung die Seite des gefilterten Kontos (z. B. Zielkonto bei eingehender Umbuchung).
  - Format wie übrige Beträge, ohne `+` bei positiven Kontoständen, mit `−` bei negativen; tabellarische Ziffern.
- **Detail-Sheet:** zeigt **„Kontostand danach“**; bei Umbuchungen **„Kontostand Quellkonto“** und **„Kontostand Zielkonto“**.
- **Aktualität:** keine gespeicherten Salden, keine Snapshot-Tabelle. Nach Bearbeiten, Löschen/Undo oder neuer Buchung werden die Kontostände sofort neu berechnet (alle sichtbaren Zeilen, auch nach Datumsänderung).
- **Performance:** Kontostände werden **pro angezeigter Seite** berechnet, nicht für den ganzen Verlauf geladen und nicht pro Zeile einzeln (kein N+1). Pro Seite werden die betroffenen Konto-IDs gesammelt und eine Bulk-Query mit Window-Funktion/Präfixsumme über die nicht gelöschten Buchungen dieser Konten ausgeführt; bestehende partielle Indizes aus Ticket 03/17 nutzen; falls die 50k-Messung es fordert, in Ticket 17 einen partiellen Covering-Index `(account_id, occurred_at, id, type, amount_cents)` und das Zielkonto-Pendant prüfen. Ergebnis seitenweise cachen, bei jeder Ledger-Mutation invalidieren; im Hintergrund-Isolate ausführen, wenn die Messung es verlangt. Die Liste selbst bleibt beim Scrollen bei 60 fps.
- **Abgrenzung:** A/B zeigen keine laufenden Salden (Explorationsstand); v1 ist C mit Salden. Kein gespeicherter Kontostand, keine neue Tabelle.

### 4. Filter & Regeln

Filter öffnen als Bottom-Sheet (Titel „Buchungen filtern“) mit vier Gruppen; **eine Auswahl je Dimension**, alle Dimensionen `AND`-verknüpft, zusätzlich `AND` zur Suche. Jede aktive Dimension erscheint als entfernbarer Chip; „Alle löschen“ setzt alle Filter zurück (Suche bleibt). Filter-Button zeigt die Anzahl aktiver Dimensionen.

| Dimension | Optionen | Matching-Regel |
|---|---|---|
| **Zeitraum** | Alle Monate (Default), Dieser Monat, Letzter Monat, Zeitraum wählen | Lokale Kalendergrenzen; `this` = aktueller Monat (laufend), `last` = voller Vormonat; `custom` = inklusive Von–Bis-Datum, `from <= to`, keine Zukunft (`max` heute); ungültig → Inline-Fehler, keine stille Korrektur. Ein voller Monat als Custom-Range zeigt den Monatsnamen als Chip. |
| **Konto** | Alle Konten, ein Konto (aktive + archivierte mit Badge) | `account_id = ? OR target_account_id = ?`; eine Umbuchung erscheint bei Quell- **und** Zielkonto. |
| **Kategorie** | Alle Kategorien, eine Kategorie (aktive + archivierte mit Badge), Ohne Kategorie | `category_id = ?`; **Ohne Kategorie** = `type IN ('expense','income') AND category_id IS NULL` (Umbuchungen/Saldenkorrekturen haben keine Kategorie und werden über Typ gefiltert). |
| **Typ** | Alle Typen, Ausgaben, Einnahmen, Umbuchungen, Saldenkorrekturen | Exakter `type`-Vergleich (`expense`/`income`/`transfer`/`adjustment`). |

- **Default:** Alle Monate, kein Konto, keine Kategorie, kein Typ – die Liste startet mit allen Buchungen, neueste zuerst.
- **Archivierte Konten/Kategorien:** im Filter wählbar und in der Liste enthalten, mit Badge markiert.
- **Gelöschte Buchungen:** immer ausgeschlossen.
- **Filterwechsel:** setzt Cursor und geladene Seiten auf Seite 1 zurück, scrollt die Liste nach oben und verwirft laufende Antworten. Das Filter-Sheet bleibt dabei offen; die Liste im Hintergrund aktualisiert sich sofort.
- **Drill-downs:** Startseite Kategorie → `Kategorie + laufender Monat`; Monatsbericht Kategorie/Budget → `Kategorie + gewählter Monat`; „Ohne Kategorie“ → Kategorie `none` + Monat; Monatsbericht „Größte Einzelausgaben“ → direkt Detail/Bearbeiten; Startseite „Alle“ → alle Monate ohne Filter. Übergebene Filter erscheinen als Chips und sind entfernbar.
- **Kein** Filter für Beträge, Empfänger, Notiztext, „nur Einnahmen/Ausgaben zusammen“ oder Mehrfachauswahl; kein Undo für Filterwechsel.

### 5. Pagination & Performance

- **Keyset:** `ORDER BY occurred_at DESC, id DESC`, Cursor `(occurred_at, id)` mit Row-Value-Vergleich `< (?, ?)`, `LIMIT 50` (Tablet 100 gemäß Ticket 03) bzw. `LIMIT 51` zum Erkennen weiterer Zeilen. Filter/Suche wirken vor dem Cursor; Keyset-Cursor zusätzlich zum FTS-Match ([Research 03](../research/03-sqlite-performance-50k.md)).
- **Seitenzustand:** geladene Zeilen werden angehängt, nicht neu geladen; Infinite Scroll lädt bei ≤ ~220 px vor Listenende (in Flutter `ListView.builder`/Sliver + Prefetch), zusätzlich Fallback-Button „Weitere 50 laden“ für Accessibility/Desktop. Während des Nachladens Skeleton-Footer; keine Doppel-Ladung; Sequenz-Token verwirft veraltete Antworten nach Filter-/Suchwechsel.
- **Zählungen:** kein `COUNT(*)` für Listenkopf nötig (Monatssummen sind aus); Footer zeigt geladene Zeilen/Ende. Falls eine Trefferzahl gewünscht wäre, separate gecachte Query – nicht Teil von v1.
- **50k/10 Jahre:** kein Voll-Load, keine Summary-Tabelle, keine gespeicherten Salden; Suche debounced im DB-Isolate; Kontostände pro Seite gebündelt (§3); partielle Soft-Delete-Indizes aus Ticket 03/17; Ziel bleibt 60 fps beim Scrollen, Cold Start < 2 s, Speichern < 100 ms (Map). Das Prototyp-Szenario „50k-Historie“ simuliert Skeleton und Seitenlatenz; die echte Abnahme läuft auf Midrange-Android mit 50k Seed-Daten.
- **Fehler beim Nachladen:** bereits geladene Zeilen bleiben stehen; Footer zeigt „Weitere Buchungen konnten nicht geladen werden“ + „Erneut versuchen“.

### 6. Aktionen: Detail, Bearbeiten, Löschen

- **Tap auf eine Zeile** öffnet das **Detail-Sheet** mit Icon/Typ, Titel, großem Betrag, Badges, Datum, Kategorie/Konten/Empfänger/Notiz (je nach Typ) und laufendem Kontostand; bei archivierten Konten/Kategorien mit Feld-Badge.
- **Bearbeiten** öffnet das Formular im selben Sheet:
  - **Ausgabe/Einnahme:** Bezeichnung (Pflicht, nicht nur Whitespace), Betrag (> 0, Dezimalkomma/-punkt), Datum (nicht in der Zukunft), Kategorie optional („Ohne Kategorie“; aktive Kategorien + aktuelle archivierte), Konto (aktive Konten + aktuelles archiviertes), Empfänger und Notiz optional.
  - **Umbuchung:** Bezeichnung, Betrag > 0, Datum, Quellkonto und Zielkonto (Ziel ≠ Quelle; aktive Konten, aktuelle archivierte sichtbar), Notiz; keine Kategorie/kein Empfänger.
  - **Saldenkorrektur:** Titel, Typ und Konto fest; editierbar sind nur **Betrag (signiert, ≠ 0)**, Datum und Notiz ([Ticket 10](10-accounts-reconciliation.md)); keine Kategorie/kein Empfänger. Bei Konto archiviert ist die Bearbeitung gesperrt, bis das Konto wiederhergestellt ist.
  - Validierung inline am Feld mit Fokus auf den ersten Fehler; Speichern schließt das Sheet und zeigt „Buchung gespeichert“ (kein Undo für Bearbeiten).
- **Löschen (nur normale Buchungen: Ausgabe/Einnahme/Umbuchung):**
  - **Swipe nach links** auf der Zeile legt „Löschen“ frei; ebenso Delete-Button im Detail-Sheet.
  - Soft Delete; Zeile verschwindet sofort; Snackbar **„Buchung gelöscht“** mit **5 s** Countdown und **„Rückgängig“**. Undo stellt die Buchung und alle Kontostände wieder her. Zweites Löschen ersetzt die letzte Undo-Möglichkeit; kein Papierkorb, kein Batch-Löschen.
- **Saldenkorrekturen** (inkl. Anfangsbestand) sind **nicht löschbar**: kein Swipe, kein Löschen-Button; Detail erklärt es. Auf archivierten Konten sind Adjustments read-only ([Ticket 10](10-accounts-reconciliation.md)).
- **Archivierte Konten/Kategorien:** bleiben sichtbar und markiert; normale Buchungen bleiben bearbeitbar/löschbar, aktuelle archivierte Werte bleiben in Auswahl/Darstellung erhalten, aber nicht neu wählbar.
- **Kein Bulk-Edit** und keine Mehrfachauswahl in v1.

### 7. Empty States, Fehler & Laden

| Zustand | Verhalten |
|---|---|
| **Erster Start / keine Buchungen** | Zentraler Empty State „Noch keine Buchungen“ mit CTA **„Erste Buchung erfassen“** (öffnet Erfassung Ticket 09); Such-/Filterkontrolle ausgeblendet. |
| **Keine Treffer** | Liste zeigt „Keine Treffer“ mit Suchbegriff-/Filterhinweis, primär **„Suche & Filter zurücksetzen“**, sekundär „Filter anpassen“; Suchfeld und Chips bleiben sichtbar. |
| **Ladefehler Liste** | „Buchungen konnten nicht geladen werden“ + „Erneut versuchen“; Daten unverändert; Such-/Filterkontrolle in diesem Zustand ausgeblendet. |
| **Ladefehler Nachladen** | Geladene Zeilen bleiben; Footer mit Retry (siehe §5). |
| **Laden** | Initiales Skeleton (Monatskopf + Zeilen), Footer-Skeleton beim Nachladen; keine Layoutsprünge. |
| **Archivierte Objekte** | Kein Sonder-Empty-State; Badges in der Zeile, Feldbezug im Detail. |
| **Adjustment im Erfassungs-Empty-State** | Kein Konto → Erfassung bleibt durch den blockierenden Empty State aus Ticket 09/10 gesperrt; die Liste verweist nur auf „Erste Buchung erfassen“. |

### 8. Accessibility & Darstellung

- **Tokens:** Light/Dark und Typografie aus Ticket 08 (D · Gewählt), Systemschrift, tabellarische Ziffern, Textskala 1,0/1,12/1,24; C nutzt die Paper-Fläche mit Trennlinien, keine Ampel, kein Warm-Akzent außer Adjustment-Icon/Badges „Archiviert“.
- **Touch:** Zeilen und Filteroptionen mindestens 48 dp Zielhöhe (Hit-Bereich; visuelle Dichte darf kompakter sein), Filter-Chips/Buttons mit ausreichender Fläche; FAB bleibt unverändert.
- **Screenreader:** Zeile als Button mit sprechendem Label (Typ, Titel, Kategorie/Konten, Betrag, laufender Kontostand, Badges); „laufend“/„Archiviert“/„Saldenkorrektur“ als Text; Filter-Sheet und Detail-Sheet als Dialoge mit Fokusführung, Escape/Backdrop schließt; Suchfeld mit Label, Spinner als Status, Debounce nicht pro Tastendruck ansagen.
- **Swipe-Alternative:** Löschen ist immer auch über Detail-Sheet erreichbar (keine Geste als einziger Weg).
- **Kontrast/Farbe:** Vorzeichen, Badges und Text tragen die Information; Grün/Rot nur zusätzlich.
- **Bewegung:** `prefers-reduced-motion` respektieren (Swipe-Transition/Skeleton reduzieren).

### 9. Konsequenzen für andere Tickets

- **03 SQLite-Performance / 17 Schema:** Laufende Kontostände je Seite gebündelt berechnen (Window/Präfixsumme über betroffene Konten, kein N+1, kein gespeicherter Saldo); partielle Indizes aus 03 nutzen, optionalen Covering-Index `(account_id, occurred_at, id, type, amount_cents)` und Zielkonto-Pendant für 17 prüfen. FTS5-Felder um Kategoriename/Kontonamen erweitern (oder Join/Trigger-Sync bei Umbenennung); Suchquery tokenisiert/prefix, Sequenz-Token; Keyset-Cursor mit Filter/Suche; 50k-Benchmark um Seitenwechsel + Kontostand-Query + Suche erweitern.
- **12 Startseite:** „Alle“ öffnet die Liste mit allen Monaten; Kategorie-Tap → Kategorie + laufender Monat; letzte Buchung → Detail/Bearbeiten.
- **13 Monatsbericht:** Kategorie-/Budget-Tap → Kategorie + gewählter Monat; „Ohne Kategorie“ → Kategorie `none` + Monat; größte Einzelausgabe → Detail/Bearbeiten. Monatssummen der Liste sind aus; der Bericht bleibt die Quelle für Monatssummen.
- **10 Konten:** Adjustments mit Badge, eingeschränkt editierbar, nicht löschbar; archivierte Konten/Kategorien markiert; Adjustments auf archivierten Konten read-only; Salden im Detail.
- **09 Erfassung:** Neue Buchungen erscheinen sofort oben und verschieben laufende Kontostände; Undo 5 s wie gehabt.
- **15 CSV-Import:** Importierte Buchungen erscheinen als normale Zeilen in Suche/Filter/Pagination; Laufende Salden berücksichtigen sie; Import-Batch-UI bleibt Ticket 15.
- **16 Backup:** Keine neue Tabelle/gespeicherten Salden; keine Backup-Änderung.
- **18 Spec:** C · Kontoauszug mit laufenden Kontoständen, Filterregeln, FTS5-Suche, Zuständen und Pagination als Kapitel „Buchungsliste“ übernehmen; Monatssummen in der Liste ausdrücklich als „nicht in v1“.
- **Glossar:** **Kontostand** ist bereits definiert; „laufender Kontostand“ ist die Anzeige des Kontostands nach der jeweiligen Buchung, kein neuer Domänenbegriff.

### 10. Nicht in v1 / Offen

- Monatssummen in der Buchungsliste (Lab-Schalter nur Explorationsstand), Sortier-/Gruppierungswechsel, gespeicherte Filter, Filter-Mehrfachauswahl, Betrags-/Empfängerfilter.
- Bulk-Edit, Mehrfachauswahl, Papierkorb, Batch-Löschen; Undo nur für den letzten Löschvorgang.
- Komposita-Teilwortsuche/Trigram, `ue`-Transliteration; FTS5 mit Prefix ist v1.
- Laufende Salden in A/B (nur Explorationsstand); v1 ist C.
- Kein Länder-/Währungswechsel, keine Cloud, keine Telemetrie.
- **Offen für Ticket 17:** konkreter Indexzuschnitt/Benchmark der Kontostand-Bulk-Query bei 50k; FTS-Synchronisation der Kategorie-/Kontonamen (Trigger vs. Join).
- **Offen (Map-Fog):** Onboarding, Standardkategorien, Demo-Set, Branding, Datenlöschung/Backup-Erinnerungen.

## Comments

- 2026-12-18: Prototyp mit drei Strukturen erstellt und geprüft (A/B/C, Filter-Sheet, Detail/Bearbeiten, Swipe + Undo, Pagination, Empty/No-Results/Fehler/Archiviert/50k-Szenarien). Wartet auf Auswahl bzw. Kombination durch den Menschen; Ticket bleibt bis dahin `claimed`.
- 2026-12-18: Aufgelöst: **C · Kontoauszug** gewählt, ergänzt um **laufende Kontostände je Buchung** (Kontostand des betroffenen Kontos nach der Buchung; Umbuchung Quelle/Ziel; bei Kontofilter dessen Stand). **Monatssummen aus**, Suche **FTS5 mit 250 ms Debounce**. Details im Answer.
- 2026-12-19: Ergänzung durch [Ticket 26](26-empty-states-accessibility.md): Undo-Snackbar bleibt bei aktiver Bedienungshilfe (TalkBack/Switch Access) bis zur Aktion/Schließen/Verdrängen stehen (Accessibility-Ausnahme zu 5 s); globale Fehler-/Fokus-/Semantikregeln gelten zusätzlich.
