# Wiederkehrende Buchungen & Catch-up-Auto-Eintrag

Type: grilling
Status: resolved
Blocked by: 06

## Question

Wie werden wiederkehrende Buchungen modelliert, erzeugt und verwaltet, sodass fällige Vorkommen beim App-Start/Resume zuverlässig nachgezogen werden – ohne exakte Hintergrundgarantie?

## Decision areas

- **RecurringRule:** Felder, Typen (`expense`/`income`/`transfer`, kein `adjustment`), Betrag, Konto/Zielkonto, Kategorie, Titel, Payee, Notiz, Frequenz, Intervall, Start-/Enddatum, nächste Fälligkeit, Pause, Soft Delete.
- **Frequenzen:** monatlich zuerst; wöchentlich/jährlich? Verhalten am Monatsende (31. → letzter Tag), Schaltjahr, „letzter Tag des Monats“ als eigene Option?
- **Erzeugung:** Catch-up beim App-Start/Resume; optional täglicher Best-Effort-Worker; Idempotenz über eindeutiges `(rule_id, occurrence_date)`; `occurred_at` der erzeugten Buchung = Fälligkeitsdatum/Uhrzeit, nicht der Zeitpunkt des App-Starts.
- **Verpasste Vorkommen:** alle nachziehen vs. nur letztes vs. bestätigen lassen; Obergrenze bei vielen verpassten Vorkommen; Reihenfolge.
- **Editieren/Löschen:** Regeländerungen nur zukünftig; vergangene erzeugte Buchungen bleiben unverändert; gelöschte erzeugte Buchung darf nicht erneut erzeugt werden; einzelnes Vorkommen überspringen; Pause/Resume (kein Backfill?).
- **Auto-Post vs. Bestätigung:** pro Regel automatisch oder „fällig, bitte bestätigen“? Lokale Notification?
- **UI:** Wo werden Regeln angelegt/editiert/pausiert/gelöscht; Liste der kommenden/fälligen Vorkommen; Kennzeichnung erzeugter Buchungen.
- **Interaktionen:** Budgets (erzeugte Buchungen zählen normal), Prognose (nutzt weiterhin historischen Cashflow; Regeln nicht separat modelliert?), archivierte Konten/Kategorien, Backup/Restore, CSV-Import (keine Recurrence), manuelle Doppelbuchung.
- **Edge Cases:** Startdatum in der Vergangenheit, Enddatum, Betrags-/Konto-/Kategorieänderung, Zeitzonenwechsel, Uhrzeit der Fälligkeit, Regel mit 0 Vorkommen, Löschen der Regel.
- **Tests:** Recurrence-Mathematik, Idempotenz, Catch-up, Edit/Skip/Pause, Backup/Restore.

## Notes

- **Scope-Änderung:** Wiederkehrende Buchungen sind jetzt in v1 (vorher Out of Scope v1.1+). Minimaler Umfang: Catch-up beim App-Start/Resume; **keine** exakte Hintergrundgarantie. Ein Best-Effort-Worker und eine lokale Notification können ergänzt werden, sind aber nicht die Quelle der Wahrheit.
- Erzeugte Buchungen sind normale **Transactions** und zählen in Salden, Budgets, Reports und Prognose wie jede andere Buchung.
- Kein Audit: UUIDv7 und Soft Delete; `RecurringRule` braucht funktionale Lifecycle-Felder (`next_due_at`, Pause, `deleted_at`).
- Fundament: Ticket 06 (Domänenmodell); Schema: Ticket 17; Spec: Ticket 18.

## Answer

**Ergebnis:** Verbindliche Spezifikation für wiederkehrende Buchungen im lokalen v1: monatsbasierte Regeln mit Kalenderanker, automatischem Catch-up beim App-Start/Resume, atomarer idempotenter Erzeugung, Schutz vor Wiedererzeugung gelöschter Vorkommen und schlanker Verwaltung unter „Mehr → Verwalten → Wiederkehrende Buchungen“. Grundlage für Schema ([Ticket 17](17-sqlite-schema.md)) und Spec ([Ticket 18](18-spec-consolidation.md)).

**Artefakte:**
- Begriffe: [GLOSSARY.md](../../../GLOSSARY.md) (Recurring Rule, Occurrence)
- ADR: [0007 – Recurring rules catch up on open and never regenerate an occurrence](../../../docs/adr/0007-recurring-catchup-and-occurrence-tombstones.md)
- Map: [map.md](../map.md)

### 1. Modell & Felder

#### RecurringRule

- `id`: UUIDv7 (TEXT), fachliche Identität; kein `created_at`/`updated_at`.
- **Vorlage (Template):** `type` (`expense` | `income` | `transfer`, **kein** `adjustment`), `amount_cents` (INTEGER > 0), `account_id` (Pflicht; bei Transfer Quellkonto), `target_account_id` (nur bei Transfer, Pflicht, ≠ `account_id`), `category_id` (nur bei `expense`/`income`, nullable), `title` (Pflicht, getrimmt nicht leer), `payee` (nur bei `expense`/`income`, nullable), `note` (nullable).
- Kein eigener Regelname: der Titel bezeichnet die Regel.
- **Zeitplan:** `interval_months` (INTEGER 1–12), `start_date` (TEXT `YYYY-MM-DD`, Pflicht; beim Anlegen ≥ heute; danach unveränderlicher Anker und Untergrenze), Anker `anchor_month` (1–12) und `anchor_day` (1–31), abgeleitet aus `start_date`, bei Planänderung editierbar; `end_date` (TEXT `YYYY-MM-DD`, nullable, inklusiv, ≥ `start_date`).
- **Catch-up-Zustand:** `next_due_date` (nächster noch nicht bearbeiteter Termin) und `last_handled_date` (letzter erzeugter oder übersprungener Termin). Daraus folgt die Invariante: bereits behandelte Termine werden nie erneut erzeugt; es gibt keine Skip-/Exception-Tabelle.
- **Lifecycle:** `paused` (Boolean; manuell oder automatisch bei archivierten Referenzen), `deleted_at` (UTC-Zeitstempel, nullable, Soft Delete). `ended` ist abgeleitet (nächster Kandidat > `end_date` bzw. kein Kandidat mehr). Kein Hard Delete außer vollständigem Daten-Reset.

#### Transaction-Erweiterung

- `recurring_rule_id` (nullable FK auf `RecurringRule`, ohne Löschkaskade) und `occurrence_date` (nullable TEXT `YYYY-MM-DD`); bei manuellen/importierten Buchungen beide `null`.
- **Unique-Invariante:** `(recurring_rule_id, occurrence_date)` ist über **alle** Zeilen eindeutig, **inklusive soft-deleted** Buchungen. Ein Tombstone blockiert die Wiedererzeugung desselben Vorkommens.
- Die Referenz bleibt auch erhalten, wenn die Regel soft-deleted oder die erzeugte Buchung bearbeitet wird. Die Indizes/Constraints gestaltet Ticket 17; die Unique-Regel darf nicht auf `deleted_at IS NULL` eingeschränkt werden.

### 2. Wiederholungsmathematik & Zeit

- v1 unterstützt nur monatsbasierte Intervalle: `interval_months` 1–12 (UI: monatlich, alle N Monate, jährlich = 12). Kein wöchentlich/täglich.
- Kandidaten werden aus dem Anker (Jahr von `start_date`, `anchor_month`, `anchor_day`) plus k × `interval_months` berechnet; Kandidaten vor `start_date` werden ignoriert.
- Der Tag wird auf die Monatslänge geklemmt: Tag 31 ergibt in jedem Monat den Monatsletzten; 29. Februar wird in Nicht-Schaltjahren der 28. Februar. Es gibt kein Wegdriften nach dem Klemmen (Anker bleibt erhalten).
- `end_date` ist inklusiv: Vorkommen bis einschließlich `end_date` sind erlaubt; danach ist die Regel beendet.
- Datum ist lokale Wanduhrzeit ohne Zeitzonenumrechnung. `occurred_at` erzeugter Buchungen ist exakt `occurrence_date + "T00:00"`; kein Zeit-Selektor, keine Uhrzeit-Fälligkeit. Zeitzonenwechsel verschieben keine Vorkommen.
- Kein Start in der Vergangenheit: `start_date` muss beim Anlegen heute oder später sein; es wird nicht rückwirkend nachgezogen. Vergangene Buchungen können normal manuell erfasst werden.

### 3. Catch-up, Idempotenz & Fehlerverhalten

- **Trigger:** beim App-Start nach entsperrtem Bootstrap (`ready`), bei jedem Resume in den Vordergrund und unmittelbar nach Anlegen/Bearbeiten einer Regel. Kein Background-Worker, keine lokale Notification, keine Bestätigungsstufe — Auto-Post ist die einzige Betriebsart.
- **Umfang:** alle fälligen Vorkommen von `next_due_date` bis einschließlich heute (lokal), begrenzt durch `end_date`, chronologisch aufsteigend. Keine künstliche Obergrenze (10 Jahre monatlich = 120 Zeilen).
- **Atomarität:** Catch-up läuft serialisiert (keine parallelen Läufe). Pro Regel werden alle fälligen Inserts und die Pointer-/`last_handled_date`-Fortschreibung in **einer** DB-Transaktion ausgeführt; Regeln werden nacheinander verarbeitet.
- **Idempotenz:** Ein bereits vorhandener Termin (aktiv oder soft-deleted) gilt als bearbeitet und wird übersprungen; die Regel rückt weiter, statt zu scheitern. Die Unique-Invariante aus §1 ist der letzte Schutz gegen Doppelbuchungen.
- **Fehler:** Unerwarteter Fehler rollt nur die betroffene Regel zurück, lässt ihren Pointer unverändert (Retry beim nächsten Catch-up), loggt technische Details ohne Finanzdaten und blockiert andere Regeln nicht.
- **Interaktion mit erzeugten Buchungen:** Catch-up löst nie die manuelle Doppelbuchungswarnung aus. Erzeugte Buchungen sind normale `Transaction`s mit üblicher Bearbeitung/Löschung (5-s-Undo); Löschen setzt nur `deleted_at`, der Tombstone verhindert die Wiedererzeugung, die Regel läuft für künftige Vorkommen weiter. Bearbeiten ändert die Regel nicht; die Regel erzeugt künftig weiter ihre Vorlagenwerte.

### 4. Bearbeiten, Löschen, Pausieren, Überspringen

- **Regel bearbeiten:** Alle Inhaltsfelder inkl. `type` sind editierbar (gleiche Validierung wie beim Anlegen; inkompatible Felder werden beim Typwechsel geleert). Planfelder (`interval_months`, Ankermonat/-tag, `end_date`) sind editierbar; `start_date` bleibt unveränderlich. Reine Inhaltsänderungen lassen `next_due_date` unverändert.
- **Planänderung:** gilt nur zukünftig. Neues `next_due_date` ist der früheste Kandidat, der ≥ heute, ≥ `start_date` und > `last_handled_date` ist. Bereits erzeugte, übersprungene oder soft-deleted Termine werden nie erneut erzeugt. Nach dem Speichern läuft sofort Catch-up; ein heute neu fälliges Vorkommen erscheint unmittelbar (Snackbar nennt ggf. „1 Buchung erstellt“).
- **Regel löschen:** Bestätigungsdialog („Bereits erstellte Buchungen bleiben erhalten“); Soft Delete (`deleted_at`), Regel verschwindet aus der Liste, keine künftigen Vorkommen, erzeugte Buchungen und deren Badge/Referenz bleiben.
- **Pausieren:** stoppt die Erzeugung sofort; pausierte Zeiträume werden **nicht** nachgezogen. **Fortsetzen:** berechnet den nächsten Termin ≥ heute (> `last_handled_date`) gemäß Plan und führt Catch-up aus; vergangene Vorkommen während der Pause bleiben ausgelassen.
- **Nächstes Vorkommen überspringen:** nur bei aktiver Regel mit `next_due_date`; Bestätigung mit Datum; setzt `last_handled_date = next_due_date` und rückt `next_due_date` auf den nächsten Kandidaten vor. Kein Undo, keine Exception-Tabelle. Falls das Datum bereits behandelt/erzeugt wurde, ist die Aktion nicht verfügbar.
- **Enddatum erreicht:** Regel wird nicht gelöscht oder pausiert, sondern als **Beendet** angezeigt; sie erzeugt nichts mehr. Eine Plan-/Enddatum-Bearbeitung kann sie wiederbeleben. Eine Regel mit 0 zukünftigen Vorkommen ist gültig und sofort beendet.
- **Archivierte Referenzen:** Archivieren eines Kontos (Quelle/Ziel) oder einer Kategorie pausiert betroffene aktive Regeln **sofort automatisch**; der Archiv-Dialog nennt die Anzahl pausierter Regeln. Der Pausengrund wird aus den archivierten Referenzen abgeleitet („Pausiert – Konto/Kategorie archiviert“). Wiederherstellen des Kontos/der Kategorie setzt **nicht** automatisch fort. Die Regelbearbeitung verlangt aktive Konten/Kategorien (aktueller archivierter Wert bleibt markiert sichtbar, Speichern blockiert bis Ersatz gewählt); danach manuelles Fortsetzen.

### 5. UI & Kennzeichnung

- **Einstieg:** **Mehr → Verwalten → Wiederkehrende Buchungen**; der Settings-Eintrag kann die Anzahl aktiver Regeln zeigen. Kein Seed, keine Standardregeln.
- **Liste:** Abschnitte **Aktiv** (sortiert nach `next_due_date` aufsteigend, bei Gleichstand Titel), dann **Pausiert**, dann **Beendet** (nur wenn nicht leer). Zeile: Typ-Icon, Titel, Betrag, Konto (bei Transfer Quelle → Ziel), Kategorie falls vorhanden, Plan-Zusammenfassung, nächste Fälligkeit („Nächste: 1. Jan 2027“) und Status-Badge bzw. Pausengrund. Tap öffnet die Bearbeitung; Overflow: **Bearbeiten**, **Pausieren/Fortsetzen**, **Nächstes Vorkommen überspringen** (nur aktiv), **Löschen**. Skip mit Datums-Bestätigung, kein Undo; Löschen mit Bestätigung. Keine separate Liste kommender/fälliger Vorkommen.
- **Formular:** Vollbild-Formular mit denselben Transaktionsfeldern (Typ-Tabs, Betrag, Bezeichnung, Konto/Zielkonto, Kategorie, Empfänger, Notiz; Validierung wie Erfassung) plus Zeitplan (Turnus/Intervall, Fälligkeitstag 1–31 mit Hinweis „31 = Monatsletzter“, bei Intervall > 1 Ankermonat, Startdatum nur beim Anlegen ≥ heute, optionales Enddatum ≥ Startdatum). Inline-Fehler; Speichern zeigt Snackbar und führt Catch-up aus.
- **Empty State:** ruhiger Empty State „Noch keine wiederkehrenden Buchungen“ mit CTA „Regel anlegen“.
- **Erzeugte Buchungen:** Badge **„Wiederkehrend“** mit Repeat-Icon in der Buchungslisten-Zeile und im Detail-Sheet; kein Link zur Regel in v1. Das Badge bleibt auch nach Bearbeiten/Löschen der Regel oder Bearbeiten der Buchung. Kein eigener Filter/Suchbegriff; sie erscheinen normal in Suche, Filtern und Pagination.

### 6. Interaktionen & Abgrenzung

- Erzeugte Buchungen zählen normal in Salden, Budgets (Verbrauch), Startseite, Reports und Prognose. Die Prognose simuliert Regeln **nicht** separat (sie nutzt weiterhin den historischen Cashflow); Regeln ändern nie Budgetbeträge.
- CSV-Import erzeugt keine Regeln und verknüpft keine Buchungen mit Regeln. manuelle Doppelbuchungswarnung (Ticket 09) gilt weiter nur für manuelles Erfassen, nie für Catch-up.
- Backup (Ticket 16) enthält alle Regeln inkl. pausierter/soft-deleted, `next_due_date`/`last_handled_date`, erzeugte Buchungen und Referenzen; Restore ersetzt alles, soft-deleted Regeln bleiben gelöscht. Nach Restore/`ready` läuft normaler Catch-up.
- Nur ein täglicher Best-Effort-Worker und lokale Notifications sind in v1 **nicht** enthalten; die Catch-up-Quelle der Wahrheit ist Start/Resume.
- Keine weiteren Sonderfälle: mehrere Regeln dürfen am selben Tag unabhängig erzeugen; kein Cross-Rule-Duplikatcheck; Daten-Reset entfernt Regeln und Buchungen vollständig.

### 7. Validierung, Tests & Out of Scope

- **Validierung:** `title` nicht leer; `amount_cents` > 0; `type` in `expense`/`income`/`transfer`; Transfer braucht `target_account_id` ≠ `account_id`; `category_id`/`payee` nur bei `expense`/`income`; `start_date` beim Anlegen ≥ heute; `end_date` ≥ `start_date`; `interval_months` 1–12; Ankertag 1–31, Ankermonat 1–12; aktive Konten/Kategorien beim Anlegen/Bearbeiten.
- **Tests:** Unit für Wiederholungsmathematik (Monatsletzter/Klemme ohne Drift, Schaltjahr 29.2., Intervalle 1/2/3/6/12, Start-/Endgrenzen); Repository/Integration für Catch-up (alle fälligen chronologisch, keine Obergrenze, atomarer Rollback, serialisiert, Unique inkl. Tombstones, gelöschtes Vorkommen nie regeneriert), Edit/Skip/Pause/Resume/Beendet, Archiv-Auto-Pause ohne Auto-Resume, Backup/Restore inkl. Catch-up; E2E-Reise 11 (Regel anlegen, Uhr vorstellen, Catch-up beim Resume, keine Duplikate).
- **Out of Scope v1:** wöchentliche/tägliche Intervalle, Bestätigungsmodus („fällig, bitte bestätigen“), lokale Notifications, Background-Worker, separate Skip-/Exception-Tabelle, Regel-Simulation in der Prognose, Regel-Filter/Suche, Regel-Templates.

## Comments

- 2026-12-19: Ergänzung durch [Ticket 26](26-empty-states-accessibility.md): Catch-up-Fehler bleiben bei Start/Resume still (Log + nächster Trigger), werden bei Nutzeraktion bzw. fortbestehendem Sitzungsfehler als nicht-blockierender Inline-Banner „Vorkommen konnten nicht erstellt werden“ + „Erneut versuchen“ in der Regelverwaltung sichtbar; Catch-up bleibt idempotent und blockiert keine anderen Regeln.
