# Budgetmodell & Budgetverwaltung

Type: grilling
Status: resolved
Blocked by: 06

> **Hinweis:** Die Decision Areas unten sind der ursprüngliche Fragebogen. Die Antwort revidiert das Monatsbudget-Modell; maßgeblich ist der Abschnitt „Answer“.

## Question

Wie funktionieren Monatsbudgets pro Kategorie im v1 – Anlage, Gültigkeit über Monate, Vergleich mit Ist, Monatswechsel, Historie und Löschung – ohne Rollover und ohne Ampel?

## Decision areas

- Budget = Ausgabenkategorie + Monat + Betrag; kein Rollover; keine Einkommensbudgets.
- Wiederkehr: Wird ein Budget automatisch in den nächsten Monat kopiert, gilt es dauerhaft, oder wird es pro Monat angelegt? Historie muss erhalten bleiben.
- Actual = Summe der Ausgaben der Kategorie im Monat; Transfers/Saldenkorrekturen ausgeschlossen.
- Anzeige: Ist, Budget, Differenz, Prozent; neutral, keine Ampel.
- Verwaltung: Wo werden Budgets angelegt/geändert? Monatsauswahl, Kopieren aus Vormonat, Mehrfachbearbeitung.
- Kategorien archivieren/löschen: Budget-Historie.
- Default: keine Budgets; Nutzer entscheidet.
- Zusammenspiel mit Startseite und Monatsrückblick.

## Answer

**Ergebnis:** Das Budget ist kein Monatsdatensatz mehr, sondern ein **stehender Betrag pro Kategorie**. Es gilt ab dem Monat seiner Setzung oder Änderung, bis es geändert oder gelöscht wird; der Verbrauch wird pro Kalendermonat neu berechnet. Die Verwaltung ist monatslos. Vergangene Monatsberichte bleiben durch effektive Monatsversionen stabil. Das ersetzt den Budgetteil von [Ticket 06](06-domain-model.md) und die `month`-Annahmen aus [Research 03](../research/03-sqlite-performance-50k.md).

**Artefakte:**
- Begriffe: [GLOSSARY.md](../../../GLOSSARY.md)
- ADR: [0006 – Standing category budgets with effective-month history](../../../docs/adr/0006-standing-category-budgets.md)
- Map: [map.md](../map.md)

### 1. Modell

- Ein **aktives Budget pro Kategorie**, nicht pro Monat. Es ist ein Vergleichswert, kein blockierendes Limit; Über-Budget ist erlaubt.
- Felder: `id` UUIDv7 (TEXT), `category_id` FK, `amount_cents` INTEGER > 0, `effective_month` TEXT `YYYY-MM`, `deleted_at` UTC-Zeitstempel nullable.
- `effective_month` ist die funktionale Historie: der Monat, ab dem der Betrag gilt. Die UI zeigt und verwaltet nur den aktuellen Betrag.
- Der **für einen Monat gültige Betrag** ist die jüngste aktive Version mit `effective_month <= Monat`. Existiert keine solche Version, hat die Kategorie in diesem Monat kein Budget.
- Invarianten: höchstens ein aktives Budget pro Kategorie (aufgelöst) und höchstens eine aktive Version pro `(category_id, effective_month)`; Soft Delete über `deleted_at`.
- Kein `month`-Feld im Sinne eines Monatsbudgets, kein Rollover, keine wiederkehrenden Templates, keine automatische Kopie.
- Kategorien bleiben untypisiert; ein Budget ist für jede Kategorie möglich. Verbrauch = Ausgaben − Einnahmen der Kategorie im Monat; Transfers und Saldenkorrekturen ausgeschlossen; negativ erlaubt.
- Kein `created_at`/`updated_at`; `effective_month` und `deleted_at` sind funktionale Felder. Schema-Details: [Ticket 17](17-sqlite-schema.md).

### 2. Historie & Änderungen

- **Änderung im laufenden Monat M:** Existiert eine aktive Version für M, wird deren Betrag aktualisiert; sonst wird eine neue Version mit `effective_month = M` angelegt. Der neue Betrag gilt für den ganzen Monat M und alle folgenden Monate, bis zur nächsten Änderung.
- **Keine rückwirkende Änderung:** Monate vor M behalten ihre damalige Version. Es gibt keine UI, um einen vergangenen Monat direkt zu bearbeiten; Änderungen gelten immer ab dem laufenden Monat.
- **Löschen entfernt das Budget überall:** Alle aktiven Versionen der Kategorie werden soft-deleted; auch vergangene Berichte zeigen es nicht mehr. Eine Neuanlage startet mit `effective_month = aktueller Monat` eine neue Historie.
- **Kein Änderungslog/Audit:** Die effektiven Monate sind die Historie; es gibt keine sichtbare Versionsliste. Soft-Delete-Tombstones bleiben technisch erhalten.
- **Monatswechsel:** Der Betrag bleibt unverändert stehen; der Verbrauch startet bei 0. Keine monatliche Bestätigung, kein Anpassungsvorschlag, keine Notification.

### 3. Verwaltung

- **Einstieg:** „Mehr → Verwalten → Budgets“; der Startseiten-Link „Alle“ öffnet denselben Screen.
- **Kein Monatsselektor.** Die Liste zeigt die Kategorien mit aktivem Budget; pro Zeile Kategorie, Betrag, laufender Monatsverbrauch (Ist), Verbleibend und Prozent. Tippen = bearbeiten; Overflow = löschen.
- **„Budget hinzufügen“:** Bottom-Sheet mit Kategorie-Picker (alle aktiven Kategorien ohne aktives Budget) und Betrag (> 0). Kein Mehrfach-/Bulk-Setup, keine prozentuale Sammelanpassung.
- **Bearbeiten:** nur `amount_cents`; die Kategorie ist fixed. Falsche Kategorie = löschen und neu anlegen. Eine Änderung gilt ab dem laufenden Monat.
- **Löschen:** sofort, ohne Bestätigungsdialog und ohne Undo; die Zeile verschwindet. Neuanlage derselben Kategorie ist im selben Monat möglich.
- **Keine „aus Vormonaten übernehmen“-Aktion:** Im stehenden Modell gibt es keine Monatsbudgets zu kopieren; der Betrag gilt bereits weiter.
- **Archivierte Kategorien:** Bestehende Budgets bleiben mit Hinweis „Archiviert“ sichtbar und ihr Betrag bleibt editierbar/löschbar; neue Budgets sind nicht möglich. Nach Wiederherstellen ist die Kategorie wieder voll wählbar.

### 4. Anzeige & Berechnung

- **Ist** = Netto-Verbrauch der Kategorie im Monat: Ausgaben − Einnahmen, gelöschte Buchungen ausgeschlossen, Transfers/Adjustments ausgeschlossen. Negative Werte (Erstattungen > Ausgaben) sind erlaubt.
- **Budget** = für den Monat gültige Version (siehe §1).
- **Differenz** = Budget − Ist; negativ bedeutet Über-Budget.
- **Prozent** = `round(Ist / Budget × 100)`, ganzzahlig kaufmännisch gerundet; > 100 und negativ erlaubt; kein Clamping.
- **Keine Ampel:** Über-Budget wird nur im warmen Akzent dargestellt; normale Budgets bleiben im Primary-Grün. Prozent ist abgeleitet, nicht gespeichert.
- **Reihenfolge:** Verwaltung alphabetisch nach Kategoriename; Startseite Top 3 nach Ist absteigend, bei Gleichstand Budgetbetrag absteigend, dann Name; Monatsbericht nach Ist absteigend. Keine manuelle Sortierung in v1.
- Balken/Platzierung der Prozentanzeige gestalten die Prototyp-Tickets [Startseite](12-start-page.md) und [Monatsbericht](13-monthly-report.md).

### 5. Startseite

- Zeigt Budgets nur für den **laufenden Monat** und nur, wenn mindestens ein aktives Budget existiert.
- Top 3 + „Alle“ (bei mehr als 3); „Alle“ öffnet die Budgetverwaltung.
- Kein Monatswechsel-CTA und keine „Aus Vormonat übernehmen“-Aktion. Am Monatsersten ist der Ist 0, der Betrag bleibt stehen.
- Tap auf eine Budgetzeile öffnet die gefilterte Buchungsliste (Kategorie + laufender Monat), nicht den Edit-Dialog. Bearbeitet wird in der Verwaltung.
- Ohne Budgets: ruhiger Empty-State mit Link zur Budgetverwaltung; keine monatlichen Vorschläge.

### 6. Monatsbericht

- Die Budgetsektion erscheint nur, wenn für den gewählten Monat mindestens eine Budgetversion effektiv ist.
- Gezeigt werden alle Kategorien mit einer in diesem Monat effektiven Version – auch ohne Verbrauch, auch archivierte Kategorien mit Badge – mit Budget, Ist, Verbleibend (Budget − Ist), Prozent und Vormonat (= Ist des Vormonats, nicht dessen Budget).
- Tap auf eine Zeile öffnet die gefilterte Buchungsliste (Kategorie + Monat).
- Kein Rollover, keine Hochrechnung, keine Prognose in der Budgetsektion.

### 7. Lifecycle & Sonderfälle

- **Kategorie archivieren:** Budget bleibt in Startseite, Bericht und Verwaltung sichtbar; Betrag editierbar/löschbar; keine Neuanlage. Unarchive stellt die Wählbarkeit wieder her.
- **Kategorie umbenennen:** Budget folgt der ID; überall erscheint der aktuelle Name.
- **Budget löschen:** alle Versionen soft-deleted; überall verschwunden. Neuanlage startet frisch im aktuellen Monat.
- **Nur Einnahmen in einer Kategorie:** Budget erlaubt; Ist kann negativ werden; Prozent wird negativ angezeigt.
- **Ohne Kategorie:** kein Budget möglich (Budget braucht eine Kategorie).
- **Keine Standardbudgets:** Beim ersten Start werden keine Budgets angelegt; Onboarding/Default-Daten bleiben im Map-Abschnitt „Not yet specified“.
- **Keine Zukunft:** Budgets können nicht für zukünftige Monate angelegt oder geändert werden; es gibt keine geplante Budgetänderung.
- **Kein Hard Delete:** Endgültiges Entfernen nur über den vollständigen Daten-Reset.
- **Backup/CSV/Recurring:** Alle Budgetversionen werden mitgesichert; CSV-Import und wiederkehrende Buchungen ändern nur den Verbrauch, nie den Budgetbetrag.

### 8. Validierung

- `amount_cents > 0`; 0 ist kein Löschen, sondern ungültig.
- Höchstens eine aktive Version pro `(category_id, effective_month)`; höchstens ein aufgelöstes aktives Budget pro Kategorie.
- Neue Budgets nur für aktive Kategorien; bestehende Budgets archivierter Kategorien dürfen editiert/gelöscht werden.
- `effective_month` = aktueller lokaler Kalendermonat bei Anlage/Änderung; keine Zukunft.
- Keine doppelten aktiven Budgets pro Kategorie; Löschen/Neuanlage im selben Monat ist über den partiellen Unique-Index erlaubt.

### 9. Nicht in v1

- „Budget aus Vormonaten übernehmen“ oder Budgetvorschläge aus Durchschnittsausgaben.
- Mehrfachbearbeitung, prozentuale Sammelanpassung, manuelle Sortierung.
- Budgets für zukünftige Monate oder geplante Budgetänderungen.
- Rollover, Templates, Ampeln, Hochrechnungen auf der Startseite.
- Sichtbare Budget-Änderungshistorie oder Audit-Log.

### 10. Konsequenzen für andere Tickets

- **03 SQLite-Performance:** Budget-Index und Monatsliste anpassen; `effective_month` statt `month`.
- **06 Domänenmodell:** Budgetabschnitt ist überholt; Verweis auf dieses Ticket.
- **12 Startseite:** laufender Monat, Top 3, kein Monatswechsel-CTA.
- **13 Monatsbericht:** effektives Budget je Monat, Vormonat = Ist, Drill-down.
- **17 SQLite-Schema:** `budgets` mit `effective_month`, partieller Unique-Index, Auflösungsquery; keine Monatsdatensätze.
- **18 Spec:** dieses Modell statt des ursprünglichen Monatsbudgets konsolidieren.
- **04/16 Backup:** alle Budgetversionen sichern und beim Restore ersetzen.

## Comments

- 2026-12-12: Modell gegenüber der ursprünglichen Ticketfrage revidiert: stehender Betrag pro Kategorie statt Monatsdatensatz. Bestätigt: effektive Monate für stabile Historie; Änderungen ab laufendem Monat; Löschen entfernt das Budget überall; Verwaltung ohne Monatsauswahl; keine Übernahme aus Vormonaten.
- 2026-12-13: Startseiten-Konsequenz durch [Ticket 12](12-start-page.md) revidiert: keine separate Top-3-Budgetsektion mehr; Budgets erscheinen inline in der Kategorienübersicht (Top 6 + budgetierte Kategorien, max. 10 Zeilen). Budgetmodell, Verwaltung und Monatsbericht bleiben unverändert.
