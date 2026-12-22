# App-Architektur & Teststrategie

Type: grilling
Status: resolved
Blocked by:

## Question

Welche App-Architektur, State-Management-Struktur, Fehlerbehandlung und Teststrategie machen das MVP wartbar, testbar und für spätere Sync-/Premium-Erweiterungen offen?

## Decision areas

- Folder-Struktur (feature-first) und Schichtung: UI, Provider, Repository, DB.
- Riverpod-Provider-Granularität; `AsyncValue`/Fehlerbehandlung; Result-Typ?
- drift-Tabellen vs. Domänenmodelle/Mapper; freezed.
- Navigation mit go_router; Modal-Routen für Erfassung; Deep Links?
- Localization (ARB/gen_l10n), Formatting (intl), Theme.
- Testpyramide: Unit-Tests für Berechnungen, Widget-Tests für Kernflows, Golden-Tests, Integrationstests (Backup/Restore, CSV-Import), drift-In-Memory.
- CI: `flutter analyze`, `flutter test`, Formatierung; Lints.
- Logging/Diagnostics ohne Telemetrie.
- Migrationsstrategie und Schema-Versionierung (Verweis auf Schema-Ticket).

## Answer

**Ergebnis:** Verbindliche Architektur- und Testleitplanken für das lokale Android-Kern-MVP. Grundlage für Tickets 08–19 und die Spec-Konsolidierung in 18. Keine Implementierung.

### 1. Schichtung & Ordnerstruktur

- **Feature-first:** `lib/features/<feature>/{data,domain,presentation}`; `lib/core/` nur für Querschnitt (DB, Router, Theme, l10n, Fehler, Logging, Utils).
- Features: `transactions`, `accounts`, `categories`, `budgets`, `reports`, `import`, `backup`, `settings`, `onboarding`.
- **Abhängigkeitsrichtung:** Präsentation → Domäne ← Daten. Präsentation importiert nie drift; Daten implementieren Repository-Interfaces aus der Domäne; fachübergreifender Zugriff nur über Repositories.
- **Keine Use-Case-Klasse pro CRUD-Operation.** Reine Funktionen/Services für Berechnungen (Budgetverbrauch, Cashflow, Prognose, Recurring-Termine); Repositories für Persistenz.

### 2. Domänenmodelle & Persistenz

- drift-Tabellen und generierte Rows bleiben in `data/`; Domänenentitäten sind `freezed`-Klassen in `domain/`; Mapper in `data/mappers/`.
- `Transaction` bleibt **eine** Entität mit `TransactionType`-Enum (`expense`/`income`/`transfer`/`adjustment`) und validierter Factory – keine sealed Varianten, damit Bearbeiten und drift-Mapping flach bleiben.
- Report-/Aggregat-Viewmodels sind immutable (`freezed` oder Records) und werden von Domänen-Services berechnet.
- Die Validierungsregeln aus [Ticket 06](06-domain-model.md) leben in Domänen-Factories/Validatoren und sind ohne DB testbar.

### 3. State Management

- **Riverpod + `riverpod_generator`** (`@riverpod`, Codegen); `build_runner` läuft wegen freezed/drift ohnehin.
- Repositories/Services als einfache Provider; Screen-Controller als `AsyncNotifier`/`StreamNotifier`; `family` für ID-abhängige Abfragen.
- UI konsumiert `AsyncValue` nur an der Oberfläche; kein Provider greift direkt auf drift zu. Tests überschreiben Provider (DB, Clock, Platform-Channels) über `ProviderScope(overrides: …)`.

### 4. Fehlerbehandlung

- **Typisierte sealed `AppFailure`-Exceptions:** `ValidationFailure`, `NotFoundFailure`, `CryptoFailure`, `ImportFailure`, `StorageFailure`; geworfen an Repository-/Service-Grenzen, getragen von `AsyncValue`, zentral in deutsche UI-Texte gemappt.
- Formularvalidierung liefert Feld-Fehler direkt aus puren Validatoren – **kein** generisches `Result<T>`.
- Unerwartete Fehler werden geloggt und als generische Meldung angezeigt.

### 5. Navigation

- `go_router` + `go_router_builder` mit typisierten Routen; Parameterfehler werden Compile-Fehler.
- `StatefulShellRoute.indexedStack` mit drei Branches: Start, Buchungen, Auswertungen (Tab-Zustand bleibt erhalten).
- Erfassung als Vollbild-Modal über den Root-Navigator; Settings und Detailseiten als Kindrouten.
- Keine Deep-Link-Implementierung in v1; Routenstruktur schließt sie später nicht aus.

### 6. Lokalisierung & Theme

- `gen_l10n` mit ARB ab Tag 1, Deutsch als Vorlage, Englisch später; `intl` für Währung/Datum über `de_DE`.
- Material 3, Light/Dark nach Systemeinstellung, **fester Seed statt Dynamic Color**; Abstands-/Typografie-Tokens in `core/theme`; tabellarische Ziffern für Beträge.
- Accessibility (Touch-Ziele, Kontrast, TalkBack, Dynamic Type) ist Teil von [Ticket 08](08-design-system-navigation.md).

### 7. Teststrategie

- **Unit:** jede Domänenregel aus Ticket 06, Validatoren, Mapper, Berechnungen (Budgetverbrauch, Cashflow, Prognose, Recurring-Termine). Kein prozentuales Coverage-Gate.
- **Repository:** drift-In-Memory, Queries/Constraints/Soft-Delete-Verhalten.
- **Widget:** Kernflows mit überschriebenen Providern und Fake-Repositories (Erfassung, Liste/Filter, Budget, Monatsbericht).
- **E2E (`integration_test`, Emulator):** echte DB, echter Router, echte Krypto; Plattformränder (Dateiauswahl, Biometrie, Share) über Channel-Mocks; injizierte Uhr für deterministische Recurring-Fälle. Jede Kernreise bekommt eine eigene Datei:
  1. Onboarding: erster Start, erstes Konto mit Anfangsbestand, Seed-Kategorien
  2. Ausgabe betrag-first erfassen, Undo, Erscheinen auf Startseite und Liste
  3. Einnahme und Umbuchung (Vermögen ↔ Verbindlichkeit)
  4. Buchung bearbeiten und löschen
  5. Konto anlegen, archivieren, Saldenabgleich
  6. Budget anlegen, Vormonat übernehmen, Verbrauch nach Buchung
  7. Liste: Suche, Filter, Gruppierung, Pagination
  8. Monatsbericht: Kennzahlen, Budgetabschnitt, Prognose (mit und ohne genug Daten)
  9. CSV-Import: Mapping, Vorschau, Import, Duplikat-Skip, Undo
  10. Backup/Restore: Export, Restore ersetzt Daten, falsche Passphrase, korrupte Datei
  11. Wiederkehrende Buchung: Regel anlegen, Uhr vorstellen, Catch-up beim Resume, keine Duplikate
  12. App-Sperre: PIN/Biometrie aktivieren, Hintergrund/Vordergrund, Entsperren
- **Smoke-Split:** 2, 10 und 11 laufen bei jedem Branch-Push; der Rest in der manuellen Full-Suite.
- **Golden-Tests:** in v1 zunächst keine. Nach [Ticket 08](08-design-system-navigation.md) kommt ein fokussierter Satz für Design-System-Komponenten plus Startseite, Erfassung und Monatsbericht – lokal mit gepinnter Flutter-Version und gebündelten Fonts.

### 8. Logging & Diagnose

- **Keine Telemetrie – dauerhaft:** kein Analytics, Crash-Reporting oder Remote-Logging; Release ohne `INTERNET`-Permission. Siehe [ADR 0004](../../../docs/adr/0004-no-telemetry-ever.md).
- `logging`-Package mit benannten Loggern; Debug-Build loggt `info`+ auf die Konsole.
- Release schreibt `warning`/`error` in rotierende lokale Dateien im App-Support-Verzeichnis; **Gesamtbudget 20 MB**, älteste Datei wird überschrieben (genaue Aufteilung bei der Umsetzung).
- **Keine Finanzdaten im Log:** keine Beträge, Titel, Empfänger oder Kontonamen; nur Fehlertyp, Stacktrace, App-/Schema-Version und technische IDs.
- Diagnose-Screen: Logs exportieren/teilen und löschen, Version/Schema/Counts/letzten Fehler anzeigen. Export nur durch ausdrückliche Nutzeraktion.

### 9. Lokale Qualitäts-Pipeline

- **Keine GitHub Actions / kein Hosted-CI.** Alles läuft lokal.
- `.githooks/pre-push` im Repo, aktiviert über `git config core.hooksPath .githooks`; dokumentiert in `AGENTS.md`/README.
- `tool/ci.sh fast`: Format-Check (`dart format --set-exit-if-changed`), `flutter analyze` inkl. `custom_lint`/`riverpod_lint`, Unit- + Widget-Tests; Lints: `flutter_lints`, strict-casts/inference/raw-types.
- `tool/ci.sh full`: fast + komplette E2E-Suite + Release-APK-Build + Check, dass das Release-Manifest keine `INTERNET`-Permission enthält.
- **pre-push (Variante B):** immer `fast` + Smoke-E2E. `full` läuft nur manuell, vor Merge/Release. Es wird nie direkt auf `main` gepusht.
- Flutter-Version wird gepinnt (FVM/Version-File), damit lokale Pipeline und Goldens reproduzierbar sind.

### 10. Migrationsstrategie

- DB-Schema startet bei Version 1; jede Schemaänderung erhält eine neue Version, eine schrittweise Migration und einen Test **von jeder vorherigen Version**.
- Schema-Snapshots werden im Repo eingecheckt (drift `schema dump`); released Migrationen werden nie editiert; additive Änderungen zuerst.
- Dev-Datenbanken dürfen neu erzeugt werden, Release-Daten nie. Backup-Formatversion bleibt unabhängig von der DB-Schema-Version. Details: [Ticket 17](17-sqlite-schema.md).

### 11. App-Start & Bootstrap

- `main()` macht nur Binding, Logging und globale Error-Handler, dann sofort `runApp` – Initialisierungsfehler werden sichtbar statt als schwarzer Screen.
- Bootstrap-State-Machine: `starting → locked → ready | failure`; öffnet die DB im Background-Isolate, führt Migrationen und First-Run-Seeding aus, zeigt einen Splash.
- App-Sperre wird vor der Shell geprüft; Recurring-Catch-up läuft nach dem Entsperren. Andockpunkte: [Ticket 16](16-security-backup-ux.md), [Ticket 19](19-recurring-transactions.md).
- Kein Service Locator; Abhängigkeiten kommen über Riverpod-Provider und werden in Tests überschrieben.

### 12. Referenzen

- Telemetrie-Verbot: [ADR 0004](../../../docs/adr/0004-no-telemetry-ever.md)
- Design-System/Goldens: [Ticket 08](08-design-system-navigation.md)
- Schema/Migrationen: [Ticket 17](17-sqlite-schema.md)
- Sperre/Bootstrap: [Ticket 16](16-security-backup-ux.md)
- Recurring/Catch-up: [Ticket 19](19-recurring-transactions.md)

## Comments

- 2026-12-09: Die Architektur- und Testleitplanken sind Flutter-spezifisch. Bei einem React-Native-Wechsel werden die technischen Teile (Schichtung, State Management, Navigation, Testpyramide, CI, Logging) im Anschluss an [Ticket 21](21-stack-decision-react-native.md) revidiert; die Produkt-/Domänenregeln bleiben gültig.
- 2026-12-09: Revision abgeschlossen. **Flutter bleibt** ([Ticket 21](21-stack-decision-react-native.md)); die Architektur- und Testleitplanken gelten unverändert. E2E bleibt lokal am physischen Gerät.
