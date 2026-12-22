# Saldovo — Build-ready Spec (Lokales Android-Kern-MVP v1)

**Status:** Verbindliche v1-Spec, konsolidiert am 2026-12-22 aus den aufgelösten Wayfinder-Tickets und Research-Dokumenten ([Ticket 18](issues/18-spec-consolidation.md), [Map](map.md)). Keine Implementierung; dieses Dokument ist die einzige Produkt-/technische Entscheidungsquelle für den anschließenden Implementierungs-Effort.

**Verbindlichkeit:** Bei Widersprüchen zwischen älteren Ticket-Texten und späteren Revisionen gilt diese Spec zusammen mit den in [§16 Referenzen](#16-referenzen--traceability) verlinkten Tickets/ADRs. Die wichtigsten Revisionen sind in [§2.3](#23-revisionen-und-verbindliche-reihenfolge) explizit aufgeführt.

**Sprache:** UI Deutsch; Code, Datenbank, Bezeichner und dieses Glossar auf Englisch, UI-Labels deutsch. Währung EUR. Lokale Wanduhrzeit ohne Zeitzonenumrechnung.

**Lizenz:** GPL-3.0. **Keine Telemetrie, dauerhaft** ([ADR 0004](../../docs/adr/0004-no-telemetry-ever.md)).

---

## Inhaltsverzeichnis

1. [Vision, Zielgruppe, Nicht-Ziele, Scope](#1-vision-zielgruppe-nicht-ziele-scope)
2. [Grundsatzentscheidungen & Stack](#2-grundsatzentscheidungen--stack)
3. [Domänenmodell, Glossar & Berechnungsregeln](#3-domänenmodell-glossar--berechnungsregeln)
4. [Datenmodell, Schema, FTS5 & Migrationen](#4-datenmodell-schema-fts5--migrationen)
5. [Design-System, Branding, App-Shell & Navigation](#5-design-system-branding-app-shell--navigation)
6. [Screen-Inventar](#6-screen-inventar)
7. [UX-Flows im Detail](#7-ux-flows-im-detail)
8. [Zustände, Fehlerbehandlung & Accessibility](#8-zustände-fehlerbehandlung--accessibility)
9. [Sicherheit, Backup, Restore, App-Sperre & Data Reset](#9-sicherheit-backup-restore-app-sperre--data-reset)
10. [CSV-Import](#10-csv-import)
11. [Wiederkehrende Buchungen & Catch-up](#11-wiederkehrende-buchungen--catch-up)
12. [Architektur, State Management & lokale Pipeline](#12-architektur-state-management--lokale-pipeline)
13. [Teststrategie & Abnahmekatalog](#13-teststrategie--abnahmekatalog)
14. [Performance-Budgets & Abnahmekriterien](#14-performance-budgets--abnahmekriterien)
15. [Risiken & offene Implementierungsfragen](#15-risiken--offene-implementierungsfragen)
16. [Referenzen & Traceability](#16-referenzen--traceability)

---

## 1. Vision, Zielgruppe, Nicht-Ziele, Scope

### 1.1 Vision & Produktprinzipien

Saldovo ist eine ruhige, schnelle, vollständig lokale persönliche Finanz-App für Android. Der Alltag — erfassen, prüfen, verstehen — muss schneller sein als bei feature-reichen Konkurrenten. Die Differenzierung liegt nicht in Feature-Breite, sondern in einem radikal reduzierten Alltag:

1. **Betrag-first:** Erfassen beginnt mit dem Betrag und dem System-Numpad; Bezeichnung ist Pflicht, alles andere hat gute Defaults.
2. **Wenig Navigation:** 3 Bottom-Tabs (Start, Buchungen, Auswertungen) plus zentraler Erfassen-FAB; Settings über „Mehr“. Kein Drawer, keine konfigurierbare Kachelwand, keine Unter-Tab-Flut.
3. **Ehrliche Momentaufnahme:** Die Startseite zeigt den laufenden Monat bis heute mit „bisher“/Stand-Datum, keine Prognose, keine Ampel, keine Hochrechnung. Der Monatsbericht erzählt den abgeschlossenen Monat vollständig.
4. **Einfache, ehrliche Budgets:** Ein stehender Betrag pro Kategorie, monatlicher Netto-Verbrauch, kein Rollover, keine Ampeln, keine automatische Monatsübernahme.
5. **Vertrauen durch Lokalität:** Keine Cloud, kein Login, keine Werbung, kein Premium/Paywall, keine Telemetrie, kein Netzwerkzugriff im Release. Backups sind explizit, verschlüsselt und vom Nutzer selbst abgelegt.
6. **Datenintegrität vor Bequemlichkeit:** Ledger-only-Salden, berechnete Aggregate, atomare Commits, idempotente Retries, Undo statt Papierkorb, keine stillen Teilimporte.
7. **50k-Buchungen sind der Maßstab:** 10 Jahre Haushaltsbuch auf Midrange-Hardware müssen flüssig bleiben; Performance ist ein Release-Gate.

### 1.2 Zielgruppe & Nutzungskontext

- Deutschsprachige Nutzer:innen (DACH), die ein privates Haushaltsbuch auf einem Android-Gerät führen; Single-User, ein Gerät, offline.
- Nutzer:innen mit großer Historie (bis 50k Buchungen/10 Jahre), die aus einer anderen App oder Bank-CSV-Exporten migrieren wollen.
- Midrange-Android (minSdk 26, API 26–36; 2–3+ GB RAM); kein Tablet-spezifisches Layout (Seitengröße 50, Tablet optional 100 in der Liste laut Research 03), aber Orientierung Hochformat primär und Querformat nicht gesperrt.
- Einhändige Bedienung mit Daumen, System-Tastatur, TalkBack/Switch Access, externe Tastatur möglich.

### 1.3 In Scope (v1.0)

- Lokale Android-App (Flutter, Android-only); UI Deutsch, EUR only.
- Manuelle Erfassung/Bearbeitung/Löschen mit Undo: Ausgaben, Einnahmen, Umbuchungen; Saldenkorrekturen (Anfangsbestand, Saldenabgleich) editierbar, nicht löschbar.
- Betrag-first-Erfassungsflow mit System-Numpad, Vorschlägen, Last-Used-Defaults, Doppelbuchungswarnung, Speichern & Neu, 5-s-Undo.
- Konten: Vermögenskonto/Verbindlichkeit, Icon, manuelle Sortierung, optionales IBAN-Feld, optionaler Anfangsbestand, Saldenabgleich, Archivierung/Wiederherstellung.
- Kategorien: flach, untypisiert, Icon/Farbe, 16 Standardkategorien beim Onboarding, eigene Kategorien, Archivierung/Wiederherstellung, kein Löschen.
- Budgets: stehender Betrag pro Kategorie mit effektiver Monatshistorie, monatlicher Netto-Verbrauch, Verwaltung ohne Monatsauswahl, kein Rollover.
- Startseite (laufender Monat), Monatsbericht (abgeschlossene Monate) mit 12-Monats-Trend und automatischer Vermögensprognose, Transaktionsliste mit FTS5-Suche, Filtern, laufenden Kontoständen, Keyset-Pagination, Detail/Bearbeiten/Löschen mit Undo.
- CSV-Import: generischer 5-Schritt-Wizard, Encoding-/Trenner-/Header-Erkennung, Mapping-Vorlagen pro normalisierter Header-Signatur, IBAN-Matching, SHA-256-Duplikaterkennung mit Occurrence-Slots, persistenter Importverlauf mit Batch-Undo.
- Wiederkehrende Buchungen: monatsbasierte Regeln 1–12 Monate, Kalenderanker + Monatsletzter-Klemme, automatischer Catch-up bei Start/Resume/Regel-Save, Occurrence-Tombstones, Pause/Skip/Ende, Verwaltung unter „Mehr → Verwalten“.
- Verschlüsseltes lokales Backup (Argon2id + AES-256-GCM, JSON-Snapshot) mit Passphrase-Policy, Share-Sheet/In Datei speichern; Restore mit Staging/Rollback und Replace-all; Android Auto-Backup dauerhaft deaktiviert; vollständiger Data Reset.
- Optionale App-Sperre über Android-Gerätesperre (Biometrie/Geräte-PIN), app-weites `FLAG_SECURE`, keine DB-Verschlüsselung.
- Onboarding (Willkommensbildschirm, Konto anlegen, Restore, Überspringen), 16 Standardkategorien, kein Demo-Set.
- Lokale Diagnose-Logs (20 MB Budget, ohne Finanzdaten), Über/Lizenzen/Datenschutz, lokale Qualitäts-Pipeline, 12 E2E-Reisen.
- App-Icon/Logo „Zwei Hälften“, App-Label Saldovo, `de.saldovo.app`, GPL-3.0.

### 1.4 Out of Scope (v1.1+ / explizit verworfen)

- Cloud-Sync, E2EE-Sync, Google Drive/OneDrive, Multi-Device-Konflikte, Change-Log, `updated_at`.
- Premium/IAP/Paywall, Werbung, Konten/Login.
- iOS in v1 (Flutter hält iOS später möglich, aber kein v1-Scope).
- React-Native-Wechsel (geprüft und verworfen, [Ticket 21](issues/21-stack-decision-react-native.md)).
- E2E-Hosting auf dem VPS / Android-Emulator im CI; E2E bleibt lokal am starken Rechner mit physischem Gerät.
- Notification-Import, Bankverbindungen, Benachrichtigungen/aktive Backup-Erinnerungen, lokale Notifications für Fälligkeiten.
- Multi-Währung, Splits, Belege/Fotos, Investments/Depot, Widgets, Web/Desktop, Shared Household/Multi-User.
- CSV-Export, PDF-Reports/Teilen von Reports, App-Store-Release/Compliance.
- Nutzersichtbares Demo-Set/Beispieldaten im Produkt (nur Dev-/E2E-/Benchmark-Fixtures).
- Papierkorb, Bulk-Edit/Mehrfachauswahl, gespeicherte Filter, Komposita-/Transliterationssuche (`ue`), Batch-Restore/Redo eines Undos, Vorlagen-Verwaltungs-UI, Bank-Presets/Parser.
- Monatssummen in der Buchungsliste, Sortier-/Gruppierungsschalter, 3-Monats-Durchschnitt in Reports, Budget-Rollover, Ampeln, Prognose auf der Startseite, manueller Prognose-Input.
- SQLCipher/DB-at-rest-Verschlüsselung (App-Sperre ist ausdrücklich keine DB-Verschlüsselung).
- VPS-Infrastruktur als Produkt-Spec: optionales Upgrade x86_64/4 vCPU/8 GB/80 GB nur für Komfort/Builds, nicht für E2E ([Ticket 21](issues/21-stack-decision-react-native.md), [Ticket 23](issues/23-vps-upgrade-scenario.md)).

### 1.5 Randbedingungen & Leitplanken

- **Plattform:** Android, `minSdk 26`, `compileSdk`/`targetSdk` aktuell zum Buildzeitpunkt; ein Modul/Prozess; `FlutterFragmentActivity`; `USE_BIOMETRIC`-Permission; kein `INTERNET`-Permission im Release (Debug darf sie für Tooling deklarieren).
- **Lokalität:** keine Netzwerkabhängigkeiten in Produktfeatures, keine externen Browser-/URL-Aufrufe für Über/Lizenzen/Datenschutz; alle Inhalte gebündelt.
- **Lizenz:** GPL-3.0; Abhängigkeiten müssen kompatibel sein (Apache-2.0/MIT/BSD-3 geprüft).
- **Speicher:** SQLite via drift + gebündeltem `sqlite3_flutter_libs`, WAL, ein Writer-Isolate, kein `readPool` in v1.
- **Zeit:** lokale Wanduhrzeit, Minutenpräzision für `occurred_at`; keine Future-Dates (kleine Clock-Skew-Toleranz); keine Audit-Timestamps.
- **Geld:** Integer-Cents, nie Floats; negative Vorzeichen nur für Adjustments und Anzeigen/Salden.
- **IDs:** UUIDv7 als fachliche ID (TEXT); UUIDv4 aus importierten/alten Backups bleibt gültig und wird nicht umgeschrieben; keine Auto-Increment-ID als fachliche Identität.
- **Datenminimierung:** keine Finanzdaten (Beträge, Titel, Empfänger, Kontonamen) in Logs, Fehlermeldungen, Backups-Metadaten, Dateinamen oder Crash-Reports.

### 1.6 Verbindliche Leitentscheidungen aus Research

- **Bluecoins-Teardown** ([Ticket 02](issues/02-bluecoins-teardown.md)): Bluecoins ist Benchmark für Tiefe, nicht für Geschwindigkeit; Saldovo gewinnt über Betrag-first, 3 Tabs + FAB, geführte Monatsgeschichte, einfache Budgets, robusten CSV-Import, Vertrauen (keine Ads/Telemetrie/Premium/fake Sync) und bewiesene 50k-Performance.
- **SQLite-Performance** ([Ticket 03](issues/03-sqlite-performance-50k.md), [Research 03](research/03-sqlite-performance-50k.md)): drift, WAL, Keyset-Pagination, partielle Soft-Delete-Indizes, FTS5, Aggregates on-the-fly, ein Background-Isolate; Details in §4/§12/§14.
- **Backup-Krypto** ([Ticket 04](issues/04-encrypted-backup.md), [Research 04](research/04-encrypted-backup.md)): versionierter verschlüsselter JSON-Snapshot, Argon2id 64 MiB/t=3/p=1, AES-256-GCM, Header als AAD, Staging/Rollback; Details in §9.
- **CSV-Formate** ([Ticket 05](issues/05-csv-import-formats.md), [Research 05](research/05-csv-import-formats.md)): generische Engine statt Bank-Presets, Encoding-/Delimiter-/Header-Erkennung, Hash + Occurrence, Batches/Undo; Details in §10.
- **Architektur/Test** ([Ticket 07](issues/07-architecture-testing.md)): feature-first, Repository-Grenze, Riverpod/freezed, typisierte `AppFailure`, 12 E2E-Reisen, lokale Pipeline; Details in §12/§13.
- **Design** ([Ticket 08](issues/08-design-system-navigation.md), [Ticket 26](issues/26-empty-states-accessibility.md)): D · Gewählt (B-Layout mit A-Farben/Typografie); Tokens/Kontrast/Accessibility in §5/§8.
- **Stack** ([Ticket 21](issues/21-stack-decision-react-native.md), [ADR 0005](../../docs/adr/0005-flutter-for-the-android-mvp.md)): **Flutter bleibt**; RN technisch machbar, aber ohne belegbaren Team-/Ökosystem-Grund kein Vorteil; keine RN-Revision.
- **Produktname/Icon** ([Ticket 27](issues/27-branding-identifiers.md), [Ticket 28](issues/28-app-icon-logo.md)): Saldovo, `de.saldovo.app`, Icon **A · Zwei Hälften**, kein eigener Splash; Details in §5.

---

## 2. Grundsatzentscheidungen & Stack

### 2.1 Stack (verbindlich)

| Bereich | Entscheidung | Details / Pakete |
|---|---|---|
| Plattform | Android-only v1, minSdk 26 | `applicationId`/`namespace` **`de.saldovo.app`**, App-Label **`Saldovo`**, Dart-Paket **`saldovo`** |
| UI | Flutter stable, Material 3, Light/Dark nach System, fester Seed (kein Dynamic Color) | Design-Tokens in `core/theme`; System-Sans, tabellarische Ziffern |
| State | Riverpod + `riverpod_generator` | `@riverpod`, `AsyncNotifier`/`StreamNotifier`, `family` für ID-Abfragen |
| Navigation | `go_router` + `go_router_builder` | `StatefulShellRoute.indexedStack`, typisierte Routen, Vollbild-Modal für Erfassung |
| Daten | drift + `sqlite3_flutter_libs` (gebündeltes SQLite mit FTS5), ein Background-Writer-Isolate | WAL, `synchronous=FULL` (Fallback nur mit Messnachweis), `foreign_keys=ON`, `busy_timeout=5000`, `cache_size=-8000`, `temp_store=MEMORY`, kein `mmap_size` |
| Modelle | freezed + json_serializable | Domänenmodelle als freezed-Klassen, drift-Rows/Mapper getrennt |
| Lokalisierung | `gen_l10n`/ARB ab Tag 1, Deutsch als Vorlage, Englisch später | `intl`/`de_DE` für Währung/Datum, Beträge mit tabellarischen Ziffern |
| Krypto | `cryptography` 2.9.0 + `cryptography_flutter` 2.3.4 | Argon2id + AES-GCM; `FlutterCryptography.enable()` in `main()`; `argon2` 1.0.1 nur Fallback; `unorm_dart` 0.3.4 für NFC |
| App-Sperre | `local_auth` 3.0.2 | `FlutterFragmentActivity`, `USE_BIOMETRIC`, Geräte-PIN-Fallback (`biometricOnly: false`) |
| Datei/Share | `file_picker` 13.5.0 (SAF), `share_plus` 13.3.1 (FileProvider/Share-Sheet) | `content://`-Streams, Größenlimits, Lost-Data-Recovery |
| Diagnose | `package_info_plus` 10.2.2, `logging` | lokale Logs, kein Remote-Logging, keine Telemetrie |
| Persistenz Settings | `SharedPreferences` nur für gerätegebundene Einstellungen | `app_lock_enabled`, Timeout, Biometrie-Flags, `last_backup_at`, `reset_pending` |
| Lizenz | GPL-3.0 | keine Telemetrie, Release ohne `INTERNET` |

> **Hinweis:** `cryptography`/`cryptography_flutter` sind die primäre Krypto-Wahl; `pointycastle` ist nicht nötig. Die Paketversionen sind Startpunkt/gepinnt; Versionsupdates nur mit erneuter Prüfung der dokumentierten Fallstricke in [Research 04](research/04-encrypted-backup.md) und ohne Telemetrie-/Netzwerkzugriff.

### 2.2 Architektur- und Qualitätsgrundsätze

- Feature-first: `lib/features/<feature>/{data,domain,presentation}`, `lib/core/` für Querschnitt (DB, Router, Theme, l10n, Fehler, Logging, Utils). Features: `transactions`, `accounts`, `categories`, `budgets`, `reports`, `import`, `backup`, `settings`, `onboarding`.
- Abhängigkeitsrichtung: Präsentation → Domäne ← Daten. Präsentation importiert nie drift; Daten implementieren Repository-Interfaces aus der Domäne; fachübergreifender Zugriff nur über Repositories.
- Keine Use-Case-Klasse pro CRUD-Operation; reine Funktionen/Services für Berechnungen (Budgetverbrauch, Cashflow, Prognose, Recurring-Termine, Vergleich), Repositories für Persistenz.
- Eine `Transaction`-Entität mit `TransactionType`-Enum (`expense`/`income`/`transfer`/`adjustment`) und validierter Factory, keine sealed Varianten. Validierungsregeln aus §3 leben in Domänen-Factories/Validatoren und sind ohne DB testbar.
- Schreibzugriffe über das Writer-Isolate; Suche/Berechnungen/Imports im DB-Isolate; UI bleibt reaktiv über Streams/Provider.
- Kein Service Locator; Abhängigkeiten über Riverpod-Provider, in Tests über `ProviderScope(overrides: …)`.
- DB-Migrationen: `schemaVersion` startet bei 1; released Migrationen nie editieren; Schema-Snapshots (`make-migrations`) einchecken; Migration von jeder Vorgängerversion mit 50k-Daten testen; additive Änderungen zuerst; Tabellen-Rebuilds mit `foreign_key_check`.
- Bootstrap-State-Machine: `starting → locked → ready | failure`; `main()` macht nur Binding/Logging/Error-Handler und `runApp`; DB öffnen/Migration/Seed im Hintergrund; App-Sperre vor der Shell; Catch-up nach Entsperren.
- Logging: benannte `logging`-Logger; Debug `info+` auf Konsole; Release `warning`/`error` in rotierende lokale Dateien, **Gesamtbudget 20 MB**, älteste Datei überschreiben; **keine Finanzdaten** (keine Beträge, Titel, Empfänger, Kontonamen, keine Passphrase), nur Fehlertyp, Stacktrace, App-/Schema-Version, technische IDs.
- Lokale Qualitäts-Pipeline: kein GitHub Actions/Hosted-CI; `.githooks/pre-push` (`git config core.hooksPath .githooks`), `tool/ci.sh fast` (format, analyze inkl. custom_lint/riverpod_lint, Unit+Widget), `tool/ci.sh full` (fast + komplette E2E + Release-APK + Manifest-Check keine `INTERNET`), pre-push immer fast + Smoke-E2E (Reisen 2, 10, 11), full manuell vor Merge/Release; nie direkt auf `main` pushen; Flutter-Version pinnen (FVM/Version-File).

### 2.3 Revisionen und verbindliche Reihenfolge

| Thema | Ältere Aussage | Verbindliche spätere Entscheidung |
|---|---|---|
| Stack | Flutter vorläufig; RN-Prüfung | **Flutter bleibt** ([Ticket 21](issues/21-stack-decision-react-native.md), [ADR 0005](../../docs/adr/0005-flutter-for-the-android-mvp.md)); keine RN-Revision |
| Recurring | ursprünglich out of scope | **In v1** ([Ticket 19](issues/19-recurring-transactions.md)) |
| Timestamps/Sync-ready | `updated_at`, `created_at`; Sync-ready Felder | Keine Audit-Timestamps ([Ticket 06](issues/06-domain-model.md), [ADR 0003](../../docs/adr/0003-local-wall-clock-timestamps.md)); UUIDv7 + Soft-Delete/Archivierung; `updated_at` erst mit echtem Sync |
| Buchungszeit | nur Datum | `occurred_at` lokale Wanduhrzeit inkl. Uhrzeit, Minutenpräzision; keine Future-Dates ([Ticket 06](issues/06-domain-model.md)) |
| Kategorien | typisiert (`expense`/`income`) | **Untypisiert**, für beide nutzbar; nullable ([Ticket 06](issues/06-domain-model.md), [Ticket 09](issues/09-add-transaction-flow.md), [ADR 0002](../../docs/adr/0002-untyped-categories-net-budgets.md)) |
| Budgets | Monatsbudget pro Kategorie (`category_id, month, amount`) | **Stehender Betrag pro Kategorie mit `effective_month`-Versionen** ([Ticket 11](issues/11-budget-model.md), [ADR 0006](../../docs/adr/0006-standing-category-budgets.md)); Verwaltung ohne Monatswahl; Startseite inline in Kategorien ([Ticket 12](issues/12-start-page.md)) |
| UI-Begriff Monatsbericht | „Monatsrückblick“ | **Monatsbericht**, Screen-Titel = Monat ([Ticket 06](issues/06-domain-model.md), [Ticket 13](issues/13-monthly-report.md)) |
| Konten-Felder | keine Kontonummer/IBAN | Optionales `iban` ([Ticket 15](issues/15-csv-import-design.md)) |
| Konten-Schreibschutz | Adjustments ggf. read-only | Anfangsbestand/Saldenkorrekturen **editierbar** (Betrag signiert, Datum, Notiz), aber nicht löschbar ([Ticket 10](issues/10-accounts-reconciliation.md), [ADR 0001](../../docs/adr/0001-ledger-only-balances.md)) |
| SQLite-Synchronität | `synchronous=NORMAL` empfohlen | **`synchronous=FULL`** festgelegt; `NORMAL` nur als dokumentierter Fallback, falls Messung `<100 ms` Speicherziel verletzt ([Ticket 17](issues/17-sqlite-schema.md)) |
| Backup-MIME | Format-MIME `application/vnd.saldovo.backup+json` erwähnt | Share/FileProvider-MIME **`application/octet-stream`** ([Ticket 16](issues/16-security-backup-ux.md)); Format-MIME optional/reserviert |
| Startseite | separate Top-3-Budgetsektion | Budgets inline in Kategorien (Top 6 + budgetierte, max. 10 Zeilen), Nettovermögen-Kachel ganz zuletzt, kein Phasen-Hero im Bericht ([Ticket 12](issues/12-start-page.md), [Ticket 13](issues/13-monthly-report.md)) |
| CSV-Import | Bank-Presets, Warnung bei Zukunftsdatum | **Keine Bank-Presets**, generische Vorlagen; Zukunftsdatum = Zeilenfehler ([Ticket 15](issues/15-csv-import-design.md)) |
| Transaktionsliste | Monatssummen, Varianten A/B/C offen | **C · Kontoauszug** mit laufenden Kontoständen je Buchung; Monatssummen aus; FTS5 mit 250 ms Debounce ([Ticket 14](issues/14-transaction-list.md)) |
| Design-Kontrast | Accent `#B4763B` überall für Text | Neuer Token **`accent-text`** für kleinen Über-Budget-Text; Light-`Muted` abdunkeln; `Faint` nur dekorativ; Textskalierung bis 200 % ([Ticket 26](issues/26-empty-states-accessibility.md)) |
| Demo-Set | optionales Demo-Set offen | **Kein** nutzersichtbares Demo-Set in v1 ([Ticket 25](issues/25-onboarding-default-data.md)) |
| Onboarding | Standardkategorien ggf. | **16 feste Standardkategorien** atomar beim Onboarding-Abschluss; kein Seed in `onCreate` ([Ticket 25](issues/25-onboarding-default-data.md)) |
| App-Icon | offen | **A · Zwei Hälften**, Kit unter `branding/kit/` ([Ticket 28](issues/28-app-icon-logo.md)) |

---

## 3. Domänenmodell, Glossar & Berechnungsregeln

Quelle der Begriffe: [GLOSSARY.md](../../GLOSSARY.md). Änderungen am Domänenmodell nur nach erneutem `/domain-modeling` mit ADR.

### 3.1 Entitäten & Beziehungen

- **Account** 1—n **Transaction** (als Quell-/Buchungskonto `account_id`; bei Transfers zusätzlich Zielkonto `target_account_id`).
- **Category** 0—n **Transaction** (nur bei `expense`/`income`, nullable); 1—n **Budget**-Versionen.
- **RecurringRule** 1—n **Transaction** (erzeugte Vorkommen; `recurring_rule_id`/`occurrence_date`; soft-deleted erzeugte Buchungen bleiben verknüpft).
- **ImportBatch** 1—n **Transaction** (importierte Buchungen, `import_batch_id`/`import_hash`/`import_occurrence`); 1—n **ImportProblem**; **ImportMappingTemplate** speichert Mapping-Snapshot je Header-Signatur.
- **UserPreferences** (Einzelzeile `id=1`): `theme_mode`, `text_scale`, `onboarding_completed`. Gerätegebundene Settings liegen außerhalb der DB in `SharedPreferences`.
- **Keine gespeicherten abgeleiteten Werte:** keine Salden, keine Summary-Tabellen, keine Prognose, keine Monatssummen, keine `updated_at`/`created_at`-Audit-Spalten.

### 3.2 Felder, Regeln & Validierung je Entität

#### 3.2.1 Account

| Feld | Typ | Regeln |
|---|---|---|
| `id` | UUIDv7 TEXT | Primärschlüssel; UUIDv4 bleibt gültig |
| `name` | TEXT | Pflicht, getrimmt nicht leer; Original-Schreibweise; case-insensitiv eindeutig über **alle** Konten inkl. archivierter |
| `name_key` | TEXT | Von Repository berechnet: NFC, trimmen, Whitespace kollabieren, lowercase; `UNIQUE`; nicht UI-editierbar |
| `type` | TEXT | `asset` \| `liability`; Pflicht; nach Anlage **unveränderlich** |
| `icon` | TEXT | Pflicht aus kuratiertem Set `bank`, `savings`, `cash`, `card`, `loan`, `wallet`, `piggy`, `safe`, `home`, `other`; Default `bank` (Vermögen) / `card` (Verbindlichkeit), solange Nutzer keins wählt |
| `sort_order` | INTEGER ≥ 0 | Manuelle Reihenfolge innerhalb der Typ-Gruppe; neue Konten hängen hinten an |
| `iban` | TEXT nullable | Optional; normalisiert (Großbuchstaben, keine Leerzeichen); Format `^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$` (Länge 15–34) + Mod-97-Prüfsumme = 1; eindeutig über alle Konten inkl. archivierter, soweit gesetzt; leer = `null` |
| `archived_at` | UTC-Zeitstempel nullable | Archivierung; kein Hard Delete; Wiederherstellen möglich; bei Archivierung mit Saldo ≠ 0 Warnung |

- **Typ ist Nutzerabsicht, keine Vorzeichen-Invariante:** Vermögenskonten normalerweise positiv, dürfen aber negativ (Dispo) sein; Verbindlichkeiten normalerweise negativ, dürfen aber positiv (Guthaben/Credit Balance) sein. Keine Sonderlogik, keine automatische Vorzeichenumrechnung.
- Kein `color`, keine Währung, keine Bank, kein gespeicherter Saldo, kein `opening_balance`-Feld.
- Umbenennen erlaubt; historische Reports/Buchungen zeigen den aktuellen Namen. Typwechsel verboten.
- Archiv-Effekte: aus Startseite/Kontenliste/Pickern/Transferzielen/CSV-Zielen/neuen Recurring-Regeln ausgeschlossen; Detail finanziell read-only (keine neuen Buchungen, kein Abgleich, Adjustments gesperrt), Name/Icon bleiben editierbar; Buchungen bleiben in globaler Liste/Reports sichtbar und markiert; zählt weiter in Nettovermögen/Reports; Wiederherstellen an alte `sort_order`-Position; kein Hard Delete außer Data Reset.
- **Anfangsbestand:** erste Adjustment-Buchung des Kontos, nur bei Anlage mit Bestand ≠ 0 erzeugt; Titel **„Anfangsbestand“**, `amount_cents` signiert, `occurred_at` gewähltes Datum `T00:00`, `category_id`/`payee` = `null`. Kein späterer Anfangsbestand; späterer Startbestand über Saldenabgleich.
- **Saldenabgleich:** erzeugt bei Differenz ≠ 0 eine Adjustment-Buchung mit Titel **„Saldenabgleich“**, `amount_cents` = tatsächlich − berechnet (signiert), Datum gewählt (heute = aktuelle lokale Uhrzeit; Vergangenheit = `23:59`), keine Kategorie/kein Payee. Differenz 0 = keine Buchung. Mehrere Abgleiche pro Tag erlaubt.
- **Adjustments bearbeiten:** nur `amount_cents` (signiert, ≠ 0), Datum (nicht Zukunft) und Notiz editierbar; Titel (`Anfangsbestand`/`Saldenabgleich`), Typ `adjustment`, Konto fest; `category_id`/`payee` bleiben `null`; nicht löschbar, nicht auf 0 editierbar, kein Undo; auf archivierten Konten read-only; Änderungen wirken sofort/retroaktiv auf Salden, Reports, Prognose-Anker; keine Historie/Audit.

#### 3.2.2 Category

| Feld | Typ | Regeln |
|---|---|---|
| `id` | UUIDv7 TEXT | Primärschlüssel |
| `name` | TEXT | Pflicht, getrimmt nicht leer; case-insensitiv eindeutig über alle Kategorien inkl. archivierter |
| `name_key` | TEXT | NFC, trimmen, Whitespace kollabieren, lowercase; `UNIQUE` |
| `icon` | TEXT nullable | UI-Default; kuratiertes Material-Symbol-Set; Standardkategorien mit festen Icons (§7.1.3); Default `category` im Formular |
| `color` | TEXT nullable | UI-Default; feste Kategorie-Palette aus Ticket 08; Default erste Palettenfarbe; kein freies Hex-Feld/keine freie Farbwahl |
| `archived_at` | UTC-Zeitstempel nullable | Nur archivieren, kein Hard Delete; Wiederherstellen möglich; Standardkategorien sind normale Kategorien |

- Kein `expense`/`income`-Typ; dieselbe Kategorie ist für Ausgaben und Einnahmen nutzbar.
- Umbenennen erlaubt; Reports zeigen aktuellen Namen; historische Buchungen bleiben.
- Archivieren: bleibt auf historischen Buchungen/Reports; verschwindet aus Pickern und Budget-Neuanlagen; bestehende Budgets bleiben sichtbar/editierbar/löschbar mit Badge „Archiviert“; automatische Pause betroffener Recurring-Regeln (§11); Wiederherstellen stellt Wählbarkeit wieder her, setzt Regeln nicht automatisch fort.
- Keine Standardbudgets, keine Standardregeln, keine Standardkonten, keine Standardbuchungen; „Sonstiges“ wird nie automatisch zugewiesen.

#### 3.2.3 Transaction (eine Entität, vier Typen)

| Feld | Typ | Regeln |
|---|---|---|
| `id` | UUIDv7 TEXT | Fachliche ID, `UNIQUE` |
| `type` | TEXT | `expense` \| `income` \| `transfer` \| `adjustment` |
| `amount_cents` | INTEGER | `expense`/`income`/`transfer`: > 0; `adjustment`: ≠ 0 signiert; nie Float |
| `occurred_at` | TEXT `YYYY-MM-DDTHH:mm` | Lokale Wanduhrzeit, Minutenpräzision, keine Zeitzone; nicht in Zukunft (kleine Clock-Skew-Toleranz); bestimmt Monat/Tag; sortiert `occurred_at DESC, id DESC` |
| `account_id` | FK TEXT | Pflicht; bei `transfer` Quellkonto |
| `target_account_id` | FK TEXT nullable | Nur bei `transfer`: Pflicht und ≠ `account_id`; sonst `null` |
| `category_id` | FK TEXT nullable | Nur bei `expense`/`income` erlaubt (nullable); bei `transfer`/`adjustment` immer `null` |
| `title` | TEXT | Pflicht, getrimmt nicht leer, für alle Typen; kurze Bezeichnung |
| `payee` | TEXT nullable | Nur bei `expense`/`income`; externe Gegenpartei, kein Konto; bei `transfer`/`adjustment` `null` |
| `note` | TEXT nullable | Optional, alle Typen |
| `import_batch_id` | FK TEXT nullable | Nur mit `import_hash` + `import_occurrence`; nur `expense`/`income`; Details §10 |
| `import_hash` | TEXT nullable | 64 Hex-Zeichen SHA-256; Details §10 |
| `import_occurrence` | INTEGER nullable | ≥ 0; Occurrence-Slot; Details §10 |
| `recurring_rule_id` | FK TEXT nullable | Nur zusammen mit `occurrence_date`; Typ `expense`/`income`/`transfer`; Details §11 |
| `occurrence_date` | TEXT `YYYY-MM-DD` nullable | Idempotenz-ID des Vorkommens; darf von `occurred_at` abweichen, wenn generierte Buchung später bearbeitet wurde |
| `deleted_at` | UTC-Zeitstempel nullable | Soft Delete + Undo; bei `adjustment` immer `null`; gelöschte überall ausgeschlossen |

- **Regeln:** `expense` senkt Konto; `income` erhöht Konto (Erstattung ist `income` in Originalkategorie, kein eigener Typ); `transfer` bewegt zwischen zwei Konten, keine Kategorie/kein Payee, nettovermögensneutral; `adjustment` korrigiert Saldo, weder Einnahme noch Ausgabe. Bewegungen zwischen eigenen Konten sind immer `transfer`.
- **Titel ist Pflicht:** Erfassung Betrag → Bezeichnung; bei Umbuchung auto-generierbar „Umbuchung {Quelle} → {Ziel}“, editierbar; sobald manuell editiert, nicht mehr automatisch überschrieben.
- **Kategorie optional:** `null` gültig; Reports zeigen „Ohne Kategorie“; zählt nicht in Budgets; UI füllt Last-Used vor, erzwingt keine Auswahl.
- **Bezeichnung/Payee/Notiz** werden von FTS5 durchsucht (§4.5).
- **Uhrzeit-Defaults der UI (Präzisierung für Build-ready):** Die UI zeigt nur das Datum. Neue manuelle Ausgabe/Einnahme/Umbuchung: heute = aktuelle lokale Uhrzeit (Minute), Vergangenheit = `T00:00`; Bearbeiten behält die Uhrzeit bei unverändertem Datum, bei Datumswechsel gilt dasselbe Datum→Uhrzeit-Mapping. Öffnungssaldo immer `T00:00`; Saldenabgleich heute = aktuelle Uhrzeit, Vergangenheit = `T23:59`; Recurring- und CSV-Buchungen immer `T00:00`.
- **Zukunftsverbot:** `occurred_at` in Zukunft (jenseits kleiner Clock-Skew-Toleranz) ist Validierungsfehler; gilt für Anlage/Bearbeiten/Import/Recurring/Saldenabgleich/Anfangsbestand. Die UI blockiert zukünftige Tage im Picker und prüft zusätzlich beim Speichern.

#### 3.2.4 Budget

| Feld | Typ | Regeln |
|---|---|---|
| `id` | UUIDv7 TEXT | Primärschlüssel |
| `category_id` | FK TEXT | Pflicht; Kategorie muss aktiv sein bei Neuanlage; archivierte Kategorie darf bestehendes Budget editieren/löschen |
| `amount_cents` | INTEGER | > 0; 0 ist ungültig, nicht Löschen |
| `effective_month` | TEXT `YYYY-MM` | Funktionaler Gültigkeitsbeginn; bei Anlage/Änderung immer aktueller lokaler Kalendermonat; keine Zukunft, keine rückwirkende Änderung |
| `deleted_at` | UTC-Zeitstempel nullable | Soft Delete; Löschen entfernt alle Versionen der Kategorie überall |

- **Ein stehender Betrag pro Kategorie**, nicht pro Monat. Für einen Monat M gilt die jüngste aktive Version mit `effective_month <= M`; existiert keine, hat die Kategorie in M kein Budget.
- Invarianten: höchstens eine aktive Version pro `(category_id, effective_month)` (partieller Unique-Index); zu jedem Zeitpunkt/je Monat genau eine aufgelöste Version pro Kategorie (Query-Eigenschaft); mehrere aktive Versionen mit unterschiedlichen Monaten sind die Historie.
- **Änderung im laufenden Monat M:** existiert aktive Version für M → deren `amount_cents` aktualisieren; sonst neue Version mit `effective_month = M` anlegen. Monate vor M behalten ihre Version; keine UI für vergangene Monate; keine rückwirkende Änderung.
- **Löschen:** soft-deleted alle aktiven Versionen dieser Kategorie; Budget verschwindet überall, auch aus vergangenen Berichten. Neuanlage im selben Monat erlaubt, startet neue Historie mit `effective_month = aktueller Monat`.
- **Kein Rollover, keine Templates, keine Monatskopie, keine Standardbudgets, keine Mehrfachbearbeitung, keine prozentuale Sammelanpassung, keine manuelle Sortierung, keine sichtbare Versionshistorie, kein Audit.**
- **Verbrauch = Ausgaben − Einnahmen** der Kategorie im Monat (Netto; Transfers/Adjustments ausgeschlossen; gelöschte ausgeschlossen; negativ erlaubt). Budgets sind Vergleichswerte, keine blockierenden Limits; Über-Budget erlaubt.
- **Anzeige:** Differenz = Budget − Ist; Prozent = kaufmännisch gerundet `Ist / Budget × 100`, ganzzahlig, von der Null weg bei ,5 (Dart `round()`), negativ erlaubt, kein Clamping; Über-Budget im warmen Akzent (`accent-text` für kleinen Text, `Accent` für Balken/Flächen), normale Budgets Primary-Grün; **keine Ampel**.
- **Sortierung:** Verwaltung alphabetisch nach Kategoriename (deutsch); Startseite nach Ist absteigend (Kategoriezeilen), Budgets inline; Monatsbericht nach Ist absteigend, bei Gleichstand Kategoriename aufsteigend.
- **Verwaltung:** „Mehr → Verwalten → Budgets“; kein Monatsselektor. Liste aller Kategorien mit aktivem Budget: Kategorie, Betrag, laufender Monatsverbrauch (Ist), Verbleibend, Prozent; Tippen = bearbeiten (nur Betrag), Overflow = löschen (sofort, ohne Dialog/Undo, Zeile verschwindet). „Budget hinzufügen“: Bottom-Sheet mit Kategorie-Picker (alle aktiven Kategorien ohne aktives Budget) + Betrag (> 0). Archivierte Kategorie mit Budget bleibt sichtbar mit Hinweis „Archiviert“, Betrag editierbar/löschbar, keine Neuanlage. „Alle“ auf Startseite öffnet Budgetverwaltung.
- **Kategorie archivieren/umbenennen:** Budget folgt der ID; aktueller Name überall; Budget bleibt. Wiederherstellen ermöglicht wieder Neuanlagen.
- **Backup/CSV/Recurring:** alle Budgetversionen sichern; Import/Regeln ändern nur Verbrauch, nie Budgetbetrag.

#### 3.2.5 RecurringRule (Kurzfelder; Details §11)

- `id` UUIDv7; `type` (`expense`/`income`/`transfer`, **kein** `adjustment`); `amount_cents` > 0; `account_id` Pflicht (bei Transfer Quellkonto); `target_account_id` nur bei Transfer, Pflicht, ≠ `account_id`; `category_id` nur bei `expense`/`income` (nullable); `payee` nur `expense`/`income` (nullable); `title` Pflicht; `note` nullable.
- Zeitplan: `interval_months` 1–12; `start_date` `YYYY-MM-DD` Pflicht, beim Anlegen ≥ heute, danach unveränderlicher Anker und Untergrenze; `anchor_month` 1–12, `anchor_day` 1–31 (aus `start_date` abgeleitet, bei Planänderung editierbar); `end_date` nullable, inklusiv, ≥ `start_date`.
- Catch-up-Zustand: `next_due_date` (nächster unbehandelter Termin, immer Kandidat aus Anker+Intervall, auch > `end_date`), `last_handled_date` (letzter erzeugter oder übersprungener Termin; initial `null`; Invariante `next_due_date > last_handled_date`).
- Lifecycle: `paused` Boolean (manuell oder abgeleitet auto-pausiert bei archivierten Referenzen), `deleted_at` UTC nullable. „Beendet“ wird abgeleitet (`next_due_date > end_date` bzw. kein Kandidat mehr). Kein Hard Delete außer Data Reset.
- Kein eigener Regelname; der Titel bezeichnet die Regel. Keine Skip-/Exception-Tabelle.

#### 3.2.6 ImportBatch / ImportProblem / MappingTemplate (Kurzfelder; Details §10)

- ImportBatch: `id`, `account_id` (nur aktive Konten), `file_name`, `file_sha256` (64 Hex), `file_size` (0–20.971.520), `imported_at` UTC, `status` (`committed`/`undone`/`failed`), `mapping_snapshot` JSON (mit internem `formatVersion`), Zähler (`rows_total`, `rows_imported`, `rows_duplicate`, `rows_skipped`, `rows_warning`, `rows_error`), `date_min`/`date_max`, `sum_expense_cents`/`sum_income_cents`, `undone_at` nullable (genau gesetzt bei `status='undone'`).
- ImportProblem: `id`, `import_batch_id`, `row_number` nullable > 0, `severity` (`error`/`warning`/`duplicate`/`skipped`), `code`, `message`, `raw_excerpt` nullable.
- ImportMappingTemplate: `id`, `header_signature` (kanonisches JSON-Array normalisierter Header, `UNIQUE`), `mapping_snapshot` JSON, `fallback_category_id` FK nullable. Headerlose Dateien speichern keine Vorlage. Kein Soft Delete; Reset entfernt sie.
- Details zu Normalisierung, Hash, Occurrence, Templates, Commit, Undo in §10.

#### 3.2.7 UserPreferences & gerätegebundene Einstellungen

- DB `user_preferences` (Einzelzeile `id=1`, lazy per `INSERT OR IGNORE`): `theme_mode` (`system`/`light`/`dark`, Default `system`), `text_scale` (1.0/1.12/1.24, Default 1.0), `onboarding_completed` (0/1, Default 0). Wird exportiert/restauriert.
- `SharedPreferences` (gerätegebunden, **nicht** Export/Backup): `app_lock_enabled`, App-Lock-Timeout, Biometrie-Flags, `last_backup_at`, `reset_pending` (nur Betriebsmarkierung). Data Reset löscht sie; Restore lässt sie unangetastet. `app_lock_enabled` bleibt nach Restore auf einem anderen Gerät aus, bis dort aktiviert.

### 3.3 Ledger, Salden und Lifecycle

- **Ledger-only:** `Kontostand(t) = Summe aller nicht gelöschten Transaktionen mit occurred_at <= t` je Konto; Anfangsbestand ist erste Adjustment-Buchung. Kein gespeicherter Saldo, keine Summary-Tabelle, keine Checkpoints in v1.
- **Kontostände sind signiert:** Vermögenskonto typischerweise positiv (Dispo negativ); Verbindlichkeit typischerweise negativ, positives Guthaben = **Guthaben** (Credit Balance). Keine Sperre bei negativen Kontoständen.
- **Nettovermögen(t) = Summe aller Kontostände(t)** inkl. archivierter Konten; Verbindlichkeiten negativ; Transfers netto neutral.
- **Zeit/Periode:** Monat ist lokaler Kalendermonat halboffen `[Monatsanfang 00:00, Folgemonat 00:00)` auf Basis `occurred_at`. Monatsgrenzen/Tagesgruppen als lexikografische Bereichsvergleiche auf `occurred_at` (kein `strftime()` im `WHERE`).
- **Lifecycle:** `deleted_at` (Transaktionen, Budgets, Recurring-Regeln) und `archived_at` (Konten, Kategorien) sind funktionale Felder, kein Audit. Soft-Delete/Undo nur für normale Buchungen (expense/income/transfer) und Budgets/Regeln; Adjustments nie soft-deleted. Hard Delete nur über vollständigen Data Reset. Archivierung ist getrennt von Soft Delete: archivierte Konten/Kategorien bleiben in Historie/Reports/Salden, verschwinden nur aus Auswahl/Pickern/Neuanlagen.
- **Sortierung:** Transaktionen `occurred_at DESC, id DESC`; UUIDv7 trägt Erstellreihenfolge; keine Audit-Spalten.

### 3.4 Berechnungsregeln (verbindlich)

| Kennzahl | Formel / Regel | Ausschlüsse / Sonderfälle |
|---|---|---|
| **Kontostand(t)** | Summe aller nicht gelöschten Transaktionen mit `occurred_at <= t` je Konto: Einnahmen + eingehende Transfers − Ausgaben − ausgehende Transfers + signierte Adjustments | Keine gespeicherten Salden; archivierte Konten zählen mit; gelöschte ausgeschlossen |
| **Nettovermögen(t)** | Summe aller Kontostände(t) über alle Konten inkl. archivierter | Verbindlichkeiten negativ; Transfers neutral |
| **Cashflow (Periode)** | `Einnahmen − Ausgaben` brutto nach Buchungstyp | Transfers/Adjustments ausgeschlossen; Erstattungen zählen als Einnahmen |
| **Ausgaben / Einnahmen (Periode)** | Global brutto: Summe `expense` / Summe `income` | Transfers/Adjustments ausgeschlossen; Kategorien untypisiert |
| **Budgetverbrauch (Kategorie, Monat)** | `Ausgaben − Einnahmen` der Kategorie im Monat (Netto) | Transfers/Adjustments ausgeschlossen; negativ erlaubt; `null`-Kategorie zählt nicht in Budgets |
| **Budgetdifferenz** | `Budget − Ist` | Negativ = Über-Budget; kein Clamping |
| **Budgetprozent** | `round_half_away_from_zero(Ist / Budget × 100)` ganzzahlig | Negativ erlaubt; kein Clamping |
| **Sparquote** | `Cashflow / Einnahmen × 100`, eine Nachkommastelle, deutsches Komma | Nur bei Einnahmen > 0; sonst „—“; negative Sparquote erlaubt; nie schätzen |
| **Vermögensdelta** | `Nettovermögen(Ende) − Nettovermögen(Anfang)` | Es gilt `Vermögensdelta = Cashflow + Saldenkorrekturen`; Saldenkorrekturen = Summe aller `adjustment`-Buchungen im Monat; Transfers neutral |
| **Vormonatsvergleich (Monatsbericht)** | Voller Vormonat; Prozent = `(Ist − Vormonat) / |Vormonat| × 100`, eine Nachkommastelle | Vormonat 0: „neu“ (wenn Ist ≠ 0) bzw. „0 %“; kein Vormonat: „—“; leerer Monat: keine „−100 %“-Werte |
| **Vormonatsvergleich (Startseite)** | Gleicher Zeitraum: Tag 1–heute gegen Vormonat Tag 1–`min(heute, letzter Tag Vormonatsmonat)` | Kein voller Vormonat bei laufendem Monat; Einnahmen 0: kein „−100 %“, sondern „noch keine Einnahmen“; fehlender Wert „neu“ oder „0 %“ (beide 0) |
| **Prognose-Cashflow** | Median der monatlichen Cashflows der letzten bis zu 6 abgeschlossenen Monate bis einschließlich gewähltem Monat; bei gerader Anzahl arithmetisches Mittel der beiden mittleren Werte, auf Cent gerundet | Monate ohne Buchungen innerhalb des Verlaufs zählen mit Cashflow 0; Monate vor erstem Ledger-Eintrag nicht; Transfers/Adjustments/Erstattungen wie Cashflow-Regel |
| **Prognose** | `Anker + Median × n` für `n = 1..12`; Anker = Nettovermögen am Ende des gewählten Monats | Unter 3 abgeschlossenen Monaten keine Prognose; bei 3–5 Monaten rechnen, aber „vorläufig“; kein Zinseszins/manueller Input; nicht gespeichert |
| **Anfang/Ende (Monatsbericht)** | Anfang = Nettovermögen mit `occurred_at < Monatsanfang`; Ende = Nettovermögen mit `occurred_at < Folgemonat` | Da keine Zukunftsbuchungen in v1, ist Ende der Stand inkl. aller bis Monatsende |
| **12-Monats-Trend** | Nettovermögen am Monatsende der letzten 12 abgeschlossenen Monate bis einschließlich gewähltem Monat | Kürzere Historie = weniger Punkte; Y-Achse schließt 0 ein, wenn Vermögen negativ |

- **Rundung:** Geldwerte in Integer-Cents; Prozentwerte eine Nachkommastelle (deutsches Komma), Budgetprozent ganzzahlig kaufmännisch von der Null weg bei ,5; Prognose-Median auf Cent gerundet.
- **Keine stillen Korrekturen** an Betrag, Datum, Typ, Vorzeichen oder Kategorie; ungültige Werte sind Fehler.

### 3.5 Glossar (kanonische UI-/Code-Begriffe)

Quelle: [GLOSSARY.md](../../GLOSSARY.md). UI verwendet die deutschen Begriffe; Code/DB die englischen.

| Deutsch (UI) | Englisch (Code/DB) | Definition | Vermeiden |
|---|---|---|---|
| Konto | Account | Einer der Container für Geldbewegungen; entweder Vermögenskonto oder Verbindlichkeit | Wallet, balance, payee |
| IBAN | IBAN | Optionales Identifikationsfeld am Konto; CSV-Matching und Erkennung eigener Umbuchungen | Account number, bank details |
| Vermögenskonto | Asset Account | Konto, das voraussichtlich Wert hält; Saldo normalerweise positiv; negativ = Dispo | Asset, bank account |
| Verbindlichkeit | Liability Account | Konto, das voraussichtlich Schulden trägt; Saldo normalerweise negativ; positiv = Guthaben | Debt, credit card |
| Anfangsbestand | Opening Balance | Erste Balance Adjustment eines Kontos, legt Startsaldo und Stichtag fest; null bei Start mit 0 | Initial balance, starting amount |
| Saldenabgleich | Balance Reconciliation | Vergleich berechneter/ tatsächlicher Kontostand, Differenz als Balance Adjustment | Sync, reconcile |
| Saldenkorrektur | Balance Adjustment | Transaktion, die Kontostand korrigiert, ohne Einnahme/Ausgabe zu sein | Correction, write-off |
| Kontostand | Account Balance | Summe aller nicht gelöschten Transaktionen bis Zeitpunkt, ab 0/Anfangsbestand | Saldo, current value |
| Guthaben | Credit Balance | Positiver Kontostand einer Verbindlichkeit (Überzahlung); erhöht Nettovermögen | Positive debt |
| Transaktion/Buchung | Transaction | Geldbewegung eines von vier Typen: Ausgabe, Einnahme, Umbuchung, Saldenkorrektur | Transaktion (UI), entry |
| Ausgabe | Expense | Transaktion, die Kontostand senkt und als Verbrauch zählt | Payment, debit |
| Einnahme | Income | Transaktion, die Kontostand erhöht und als Einnahme zählt; Erstattung ist Einnahme in Originalkategorie | Credit, deposit, refund as type |
| Umbuchung | Transfer | Transaktion zwischen zwei Konten; weder Einnahme noch Ausgabe | Internal payment, transfer booking |
| Quellkonto | Source Account | Konto, von dem eine Umbuchung abgeht | — |
| Zielkonto | Target Account | Konto, das eine Umbuchung empfängt | — |
| Buchungszeitpunkt | Occurred At | Lokale Wanduhrzeit der Transaktion; bestimmt Kalendermonat | Created at, booking date |
| Empfänger / Zahlungspartner | Payee | Externe Gegenpartei von Ausgabe/Einnahme; optional; kein Konto | Merchant, vendor, account |
| Bezeichnung | Title | Pflicht-Kurzbeschreibung einer Transaktion, getrennt von Payee/Notiz | Description, subject |
| Wiederkehrende Buchung | Recurring Rule | Regel, die automatisch normale Transaktionen für ihre Occurrences erzeugt; Catch-up bei Start/Resume | Subscription, template |
| Vorkommen | Occurrence | Ein geplantes Datum einer Recurring Rule, das höchstens eine Transaktion erzeugt; erzeugt/übersprungen wird nie neu erzeugt | Run, instance |
| Import | Import Batch | Datensatz eines CSV-Imports: Datei-Metadaten, Mapping-Snapshot, Zeilenzähler, Probleme, erzeugte Transaktionen; als Einheit undo-bar | Import job, upload, import file |
| Problem | Import Problem | Zeilenbefund eines Import-Batches (Fehler/Warnung/Duplikat/übersprungen) mit Zeilenbezug, Grund, kurzem Rohtext | Error log, validation error |
| Zuordnung | Mapping Template | Gespeichertes Mapping von CSV-Spalten/Formaten zu Transaktionsfeldern, automatisch bei gleicher Header-Signatur; nur Vorbefüllung | Bank preset, parser |
| Kategorie | Category | Flache Bezeichnung für Ausgaben/Einnahmen; kein eigener Typ; für beide nutzbar | Expense category, income category, category type |
| Budget | Budget | Stehender Betrag für eine Kategorie; gilt ab Setzung/Änderung bis Änderung/Löschung; Bewertung pro Kalendermonat | Limit, envelope, monthly budget |
| Budgetverbrauch | Budget Consumption | Netto-Ausfluss einer Kategorie im Kalendermonat: Ausgaben − Einnahmen; Transfers/Adjustments ausgeschlossen | Spend, usage, rollover |
| Nettovermögen | Net Worth | Summe aller Kontostände, Verbindlichkeiten negativ | Total balance, equity |
| Cashflow | Cashflow | Einnahmen − Ausgaben in einer Periode; Transfers/Adjustments ausgeschlossen | Profit, net income |
| Sparquote | Savings Rate | Cashflow / Einnahmen × 100, nur bei Einnahmen > 0; Startseite Monats-bis-heute, Monatsbericht abgeschlossener Monat | Savings ratio/quote/percentage |
| Vermögensdelta | Wealth Delta | Veränderung des Nettovermögens über eine Periode | Gain, return |
| Monatsbericht | Monthly Report | Bericht für einen abgeschlossenen Kalendermonat; Screen-Titel zeigt gewählten Monat | Monatsrückblick, monthly review |
| Prognose | Forecast | Projiziertes Nettovermögen 12 Monate nach gewähltem Monat auf Basis Median-Cashflow der letzten 6 abgeschlossenen Monate | Prediction, estimate |
| Backup | Backup | Verschlüsselter Snapshot aller Saldovo-Daten außer gerätegebundenen Sicherheitseinstellungen; Restore ersetzt alle lokalen Daten | Export file, cloud backup, sync |
| Backup-Passphrase | Backup Passphrase | Nutzergeheimnis zum Verschlüsseln/Entschlüsseln eines Backups; nie gespeichert, nicht wiederherstellbar | Password, device PIN, app lock code |
| Wiederherstellen | Restore | Ersetzen aller lokalen Daten durch Backup-Inhalt; gerätegebundene Einstellungen wie App-Sperre und letzter Backup-Zeitpunkt bleiben | Import, merge, sync |
| App-Sperre | App Lock | Optionale Sperre über Android-Gerätesperre; keine DB-Verschlüsselung | App password, app PIN, encryption |
| Alle Daten löschen | Data Reset | Löschen aller lokalen Daten, Einstellungen, Logs, Cache-Backups; Rückkehr zum ersten Start | Wipe, clear cache, restart |

---

## 4. Datenmodell, Schema, FTS5 & Migrationen

**Quelle:** [Ticket 17](issues/17-sqlite-schema.md), [Ticket 03](issues/03-sqlite-performance-50k.md), [Research 03](research/03-sqlite-performance-50k.md). Drift-Tabellen/-Spalten bilden dieselben Namen, Typen, Checks und Indizes ab.

### 4.1 Grundkonventionen

- **Stack:** drift auf gebündeltem SQLite (`sqlite3_flutter_libs`), eine `AppDatabase` pro Prozess im Background-Isolate, kein `readPool`. FTS5/Aggregat-/Window-Queries über `customSelect`/`customStatement`; Hot Queries mit `EXPLAIN QUERY PLAN` testen.
- **IDs:** fachliche IDs UUIDv7 als `TEXT`; UUIDv4 aus Bestandsbackups bleibt gültig und wird nicht umgeschrieben. Keine Auto-Increment-ID als fachliche Identität. Nur `transactions` hat zusätzlich `row_id INTEGER PRIMARY KEY` als stabilen internen Schlüssel für FTS5/VACUUM; alle anderen Tabellen `id TEXT PRIMARY KEY`.
- **Geld:** `amount_cents INTEGER`, keine Floats.
- **Zeit:** `occurred_at` = `YYYY-MM-DDTHH:mm` (Minutenpräzision, lokale Wanduhr, keine Zeitzone); reine Datumsfelder `YYYY-MM-DD`; Monate `YYYY-MM`; UTC-Zeitstempel (`deleted_at`, `archived_at`, `imported_at`, `undone_at`) = RFC-3339-UTC `YYYY-MM-DDTHH:mm:ss.sssZ`. Monats-/Tagesgrenzen als lexikografische Bereichsvergleiche auf `occurred_at`, nie `strftime()` im `WHERE`.
- **Enums:** TEXT mit `CHECK` (drift-Enum): Transaktion `expense`/`income`/`transfer`/`adjustment`; Konto `asset`/`liability`; Import-Status `committed`/`undone`/`failed`; Problem-Schwere `error`/`warning`/`duplicate`/`skipped`.
- **Kein Audit:** kein `created_at`, kein `updated_at`, keine Change-Log-Tabelle. Sync-Vorbereitung = UUIDs + Lifecycle-Felder + Batch-Status; ein späterer Sync-Effort ergänzt `updated_at`/Change-Log additiv.
- **Soft Delete/Archivierung:** `deleted_at` nur auf `transactions`, `budgets`, `recurring_rules`; `archived_at` auf `accounts`, `categories`. Kein Hard Delete außer Data Reset. Alle FKs `ON DELETE RESTRICT` (Ausnahme `import_problems → import_batches`: `ON DELETE CASCADE` für Reset-Fall).
- **Unicode-Namen:** `accounts`/`categories` speichern `name` (Original) und vom Repository berechneten `name_key` (NFC, trimmen, Whitespace kollabieren, lowercase) mit `UNIQUE`; SQLite-`lower()`/`NOCASE` ist nur ASCII und reicht für Umlaute nicht.
- **DB vs. Domäne:** DB erzwingt statische Zeilen-Invarianten, Formate, FKs, Eindeutigkeiten per `CHECK`/`UNIQUE`/partiellen Unique-Indizes. Zeitabhängige/relationale Regeln in Dart/Domäne (keine Zukunftsbuchungen, aktive Konten/Kategorien, Unveränderlichkeit von Kontotyp/Adjustment-Konto/-Typ/-Titel, monotone Budget-Historie, IBAN-Mod-97, Auto-Pause bei archivierten Referenzen). Zusätzliche Trigger nur für FTS-Synchronisation.

### 4.2 SQLite-Konfiguration

Beim Öffnen je Verbindung bzw. persistent:

```sql
PRAGMA journal_mode = WAL;      -- persistent
PRAGMA synchronous = FULL;      -- Festlegung: Durability vor Speed
PRAGMA foreign_keys = ON;       -- pro Verbindung, in beforeOpen
PRAGMA busy_timeout = 5000;     -- pro Verbindung
PRAGMA cache_size = -8000;      -- 8 MiB
PRAGMA temp_store = MEMORY;
-- kein mmap_size
```

- `synchronous=FULL` ist verbindlich. Nur falls die Messung auf dem Zielgerät das Speicherziel `<100 ms` (p95) verletzt, darf auf `NORMAL` zurückgefallen werden – nur mit dokumentierter Messung auf Zielhardware.
- `PRAGMA optimize` nach Migrationen, großen Imports und Restores; nicht bei jedem Start. WAL-Auto-Checkpoint nicht deaktivieren. **Ein Writer-Isolate.**
- Backup ist der logische JSON-Snapshot aus §9, kein SQLite-Datei-Snapshot, kein `VACUUM INTO`.

### 4.3 Schema-DDL (SQLite; drift-äquivalent)

Format-Checks: Datum `YYYY-MM-DD` (`length=10` + GLOB), Monat `YYYY-MM` (`length=7` + GLOB), lokaler Buchungszeitpunkt `YYYY-MM-DDTHH:mm` (`length=16` + GLOB), UTC-Zeitstempel `YYYY-MM-DDTHH:mm:ss.sssZ` (`length=24` + GLOB).

```sql
CREATE TABLE accounts (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL CHECK (length(trim(name)) > 0),
  name_key TEXT NOT NULL UNIQUE CHECK (length(name_key) > 0),
  type TEXT NOT NULL CHECK (type IN ('asset','liability')),
  icon TEXT NOT NULL CHECK (icon IN
    ('bank','savings','cash','card','loan','wallet','piggy','safe','home','other')),
  sort_order INTEGER NOT NULL CHECK (sort_order >= 0),
  iban TEXT NULL CHECK (iban IS NULL OR (
    iban = upper(iban)
    AND length(iban) BETWEEN 15 AND 34
    AND iban NOT GLOB '* *'
    AND iban GLOB '[A-Z][A-Z][0-9][0-9]*'
  )),
  archived_at TEXT NULL CHECK (archived_at IS NULL OR (
    length(archived_at) = 24
    AND archived_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
  ))
);
CREATE UNIQUE INDEX idx_accounts_iban ON accounts(iban) WHERE iban IS NOT NULL;

CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL CHECK (length(trim(name)) > 0),
  name_key TEXT NOT NULL UNIQUE CHECK (length(name_key) > 0),
  icon TEXT NULL,
  color TEXT NULL CHECK (color IS NULL OR color GLOB '#[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]'),
  archived_at TEXT NULL CHECK (archived_at IS NULL OR (
    length(archived_at) = 24
    AND archived_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
  ))
);

CREATE TABLE recurring_rules (
  id TEXT PRIMARY KEY,
  type TEXT NOT NULL CHECK (type IN ('expense','income','transfer')),
  amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
  target_account_id TEXT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
  category_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
  title TEXT NOT NULL CHECK (length(trim(title)) > 0),
  payee TEXT NULL,
  note TEXT NULL,
  interval_months INTEGER NOT NULL CHECK (interval_months BETWEEN 1 AND 12),
  start_date TEXT NOT NULL CHECK (
    length(start_date) = 10
    AND start_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
  ),
  anchor_month INTEGER NOT NULL CHECK (anchor_month BETWEEN 1 AND 12),
  anchor_day INTEGER NOT NULL CHECK (anchor_day BETWEEN 1 AND 31),
  end_date TEXT NULL CHECK (end_date IS NULL OR (
    length(end_date) = 10
    AND end_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
    AND end_date >= start_date
  )),
  next_due_date TEXT NOT NULL CHECK (
    length(next_due_date) = 10
    AND next_due_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
    AND next_due_date >= start_date
  ),
  last_handled_date TEXT NULL CHECK (
    last_handled_date IS NULL OR (
      length(last_handled_date) = 10
      AND last_handled_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
      AND next_due_date > last_handled_date
    )
  ),
  paused INTEGER NOT NULL DEFAULT 0 CHECK (paused IN (0,1)),
  deleted_at TEXT NULL CHECK (deleted_at IS NULL OR (
    length(deleted_at) = 24
    AND deleted_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
  )),
  CHECK (type <> 'transfer' OR (target_account_id IS NOT NULL AND target_account_id <> account_id)),
  CHECK (type = 'transfer' OR target_account_id IS NULL),
  CHECK (type IN ('expense','income') OR (category_id IS NULL AND payee IS NULL))
);
CREATE INDEX idx_recurring_due ON recurring_rules(next_due_date)
  WHERE deleted_at IS NULL AND paused = 0;

CREATE TABLE import_batches (
  id TEXT PRIMARY KEY,
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
  file_name TEXT NOT NULL,
  file_sha256 TEXT NOT NULL CHECK (length(file_sha256) = 64),
  file_size INTEGER NOT NULL CHECK (file_size >= 0 AND file_size <= 20971520),
  imported_at TEXT NOT NULL CHECK (
    length(imported_at) = 24
    AND imported_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
  ),
  status TEXT NOT NULL CHECK (status IN ('committed','undone','failed')),
  mapping_snapshot TEXT NOT NULL,
  rows_total INTEGER NOT NULL CHECK (rows_total >= 0),
  rows_imported INTEGER NOT NULL CHECK (rows_imported >= 0),
  rows_duplicate INTEGER NOT NULL CHECK (rows_duplicate >= 0),
  rows_skipped INTEGER NOT NULL CHECK (rows_skipped >= 0),
  rows_warning INTEGER NOT NULL CHECK (rows_warning >= 0),
  rows_error INTEGER NOT NULL CHECK (rows_error >= 0),
  date_min TEXT NULL CHECK (date_min IS NULL OR (
    length(date_min) = 10
    AND date_min GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
  )),
  date_max TEXT NULL CHECK (date_max IS NULL OR (
    length(date_max) = 10
    AND date_max GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
  )),
  sum_expense_cents INTEGER NOT NULL DEFAULT 0 CHECK (sum_expense_cents >= 0),
  sum_income_cents INTEGER NOT NULL DEFAULT 0 CHECK (sum_income_cents >= 0),
  undone_at TEXT NULL CHECK (undone_at IS NULL OR (
    length(undone_at) = 24
    AND undone_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
  )),
  CHECK ((status = 'undone') = (undone_at IS NOT NULL))
);

CREATE TABLE import_problems (
  id TEXT PRIMARY KEY,
  import_batch_id TEXT NOT NULL REFERENCES import_batches(id) ON DELETE CASCADE,
  row_number INTEGER NULL CHECK (row_number IS NULL OR row_number > 0),
  severity TEXT NOT NULL CHECK (severity IN ('error','warning','duplicate','skipped')),
  code TEXT NOT NULL,
  message TEXT NOT NULL,
  raw_excerpt TEXT NULL
);
CREATE INDEX idx_import_problems_batch ON import_problems(import_batch_id, row_number);

CREATE TABLE import_mapping_templates (
  id TEXT PRIMARY KEY,
  header_signature TEXT NOT NULL UNIQUE,
  mapping_snapshot TEXT NOT NULL,
  fallback_category_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT
);

CREATE TABLE transactions (
  row_id INTEGER PRIMARY KEY,
  id TEXT NOT NULL UNIQUE,
  type TEXT NOT NULL CHECK (type IN ('expense','income','transfer','adjustment')),
  amount_cents INTEGER NOT NULL CHECK (
    (type = 'adjustment' AND amount_cents <> 0)
    OR (type <> 'adjustment' AND amount_cents > 0)
  ),
  occurred_at TEXT NOT NULL CHECK (
    length(occurred_at) = 16
    AND occurred_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]'
  ),
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
  target_account_id TEXT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
  category_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
  title TEXT NOT NULL CHECK (length(trim(title)) > 0),
  payee TEXT NULL,
  note TEXT NULL,
  import_batch_id TEXT NULL REFERENCES import_batches(id) ON DELETE RESTRICT,
  import_hash TEXT NULL,
  import_occurrence INTEGER NULL,
  recurring_rule_id TEXT NULL REFERENCES recurring_rules(id) ON DELETE RESTRICT,
  occurrence_date TEXT NULL CHECK (occurrence_date IS NULL OR (
    length(occurrence_date) = 10
    AND occurrence_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
  )),
  deleted_at TEXT NULL CHECK (deleted_at IS NULL OR (
    length(deleted_at) = 24
    AND deleted_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
  )),
  CHECK (type <> 'transfer' OR (target_account_id IS NOT NULL AND target_account_id <> account_id)),
  CHECK (type = 'transfer' OR target_account_id IS NULL),
  CHECK (type IN ('expense','income') OR (category_id IS NULL AND payee IS NULL)),
  CHECK (type <> 'adjustment' OR deleted_at IS NULL),
  CHECK (
    (import_batch_id IS NULL AND import_hash IS NULL AND import_occurrence IS NULL)
    OR (import_batch_id IS NOT NULL AND import_hash IS NOT NULL
        AND length(import_hash) = 64 AND import_occurrence IS NOT NULL
        AND import_occurrence >= 0 AND type IN ('expense','income'))
  ),
  CHECK (
    (recurring_rule_id IS NULL AND occurrence_date IS NULL)
    OR (recurring_rule_id IS NOT NULL AND occurrence_date IS NOT NULL
        AND type IN ('expense','income','transfer'))
  )
);

CREATE TABLE budgets (
  id TEXT PRIMARY KEY,
  category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
  amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
  effective_month TEXT NOT NULL CHECK (
    length(effective_month) = 7
    AND effective_month GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]'
  ),
  deleted_at TEXT NULL CHECK (deleted_at IS NULL OR (
    length(deleted_at) = 24
    AND deleted_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'
  ))
);
CREATE UNIQUE INDEX idx_budget_category_month
  ON budgets(category_id, effective_month) WHERE deleted_at IS NULL;

CREATE TABLE user_preferences (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  theme_mode TEXT NOT NULL DEFAULT 'system' CHECK (theme_mode IN ('system','light','dark')),
  text_scale REAL NOT NULL DEFAULT 1.0 CHECK (text_scale IN (1.0, 1.12, 1.24)),
  onboarding_completed INTEGER NOT NULL DEFAULT 0 CHECK (onboarding_completed IN (0,1))
);
```

**Hinweise:**

- `recurring_rules.next_due_date` ist immer der nächste unbehandelte Kandidat aus Anker + Intervall, auch wenn er hinter `end_date` liegt; „Beendet“ wird abgeleitet. `last_handled_date` ist der letzte erzeugte oder übersprungene Termin (initial `NULL`); der Check hält die Reihenfolge. Pausengrund wird abgeleitet, nicht gespeichert.
- `transactions`-Adjustments haben `deleted_at IS NULL` per CHECK; Titel-Fixierung/Unveränderlichkeit von Konto/Typ prüft die Domäne. Import-Felder nur gemeinsam und nur `expense`/`income`; Recurring-Felder nur gemeinsam und nur `expense`/`income`/`transfer`.
- `budgets`: mehrere aktive Versionen einer Kategorie mit unterschiedlichen `effective_month` sind Historie; partielle Unique verhindert Duplikate pro Monat; Löschen soft-deleted alle Versionen; Neuanlage im selben Monat dadurch möglich; monotone `effective_month` (keine rückwirkende Änderung) ist Domänenregel.
- Mapping-Snapshots sind JSON-Text mit eigenem `formatVersion`; typisierte Spalten bleiben daneben. Templates werden nach erfolgreichem Import unter voller normalisierter Header-Signatur angelegt/aktualisiert; kürzere Präfix-Vorlage bleibt erhalten. Kein Soft Delete; Reset entfernt sie.
- `user_preferences` wird lazy per `INSERT OR IGNORE` angelegt; keine `app_meta`-Tabelle; gerätegebundene Einstellungen in `SharedPreferences` (§3.2.7).

### 4.4 Indizes

```sql
-- Ungefilterte Liste: ORDER BY occurred_at DESC, id DESC
CREATE INDEX idx_tx_occurred
  ON transactions(occurred_at DESC, id DESC)
  WHERE deleted_at IS NULL;

-- Konto-Filter, Keyset, Gesamtsaldo und laufende Kontostände (Quelle)
CREATE INDEX idx_tx_account_running
  ON transactions(account_id, occurred_at, id, type, amount_cents)
  WHERE deleted_at IS NULL;

-- Zielkonto einer Umbuchung, inkl. laufender Kontostände (Ziel)
CREATE INDEX idx_tx_target_running
  ON transactions(target_account_id, occurred_at, id, type, amount_cents)
  WHERE deleted_at IS NULL AND target_account_id IS NOT NULL;

-- Kategorie-Filter und Drill-downs
CREATE INDEX idx_tx_category_occurred
  ON transactions(category_id, occurred_at DESC, id DESC)
  WHERE deleted_at IS NULL AND category_id IS NOT NULL;

-- Typ-Filter und Monatsaggregate
CREATE INDEX idx_tx_type_occurred
  ON transactions(type, occurred_at DESC, id DESC)
  WHERE deleted_at IS NULL;

-- Recurring-Idempotenz über ALLE Zeilen inkl. soft-deleted Tombstones
CREATE UNIQUE INDEX idx_tx_recurring_occurrence
  ON transactions(recurring_rule_id, occurrence_date)
  WHERE recurring_rule_id IS NOT NULL;

-- CSV-Dedupe nur für aktive Zeilen
CREATE UNIQUE INDEX idx_tx_import_dedupe
  ON transactions(account_id, import_hash, import_occurrence)
  WHERE deleted_at IS NULL AND import_hash IS NOT NULL;

-- Batch-Undo
CREATE INDEX idx_tx_import_batch
  ON transactions(import_batch_id)
  WHERE deleted_at IS NULL AND import_batch_id IS NOT NULL;
```

- Die breiten Konto-/Ziel-Indizes ersetzen separate `(account_id, occurred_at, id)`/`(account_id, type, amount_cents)`-Indizes aus Research 03: sie decken Filter, Keyset, Gesamtsaldo und Kontostand-Bulk-Query ohne Table-Lookup ab. Keine gespeicherten Salden, keine Summary-Tabelle.
- Budget-Unique-Index `(category_id, effective_month)` dient zugleich der Versionsauflösung (`ORDER BY effective_month DESC LIMIT 1`).
- Jede Lese-Query auf `transactions` enthält `deleted_at IS NULL`, sonst greifen die partiellen Indizes nicht. Kein `INSERT OR REPLACE` auf `transactions` (FTS-External-Content-Falle).
- Optionaler Index `(occurred_at, type)` für Top-5-Ausgaben im Ticket 17 prüfen; kein neuer Pflicht-Index.

### 4.5 FTS5-Suche

**Suchfelder:** Bezeichnung, Empfänger, Notiz, Kategorie-, Quellkonto-, Zielkonto-Name; „Ohne Kategorie“ als UI-Text für `expense`/`income` mit `category_id IS NULL`. Gelöschte werden über die Query ausgeschlossen (`t.deleted_at IS NULL`), nicht aus dem Index entfernt.

```sql
CREATE VIEW transactions_search_view AS
SELECT t.row_id,
       t.title,
       t.payee,
       t.note,
       CASE WHEN t.type IN ('expense','income')
            THEN COALESCE(c.name, 'Ohne Kategorie') ELSE NULL END AS category_name,
       a.name AS account_name,
       ta.name AS target_account_name
FROM transactions t
JOIN accounts a ON a.id = t.account_id
LEFT JOIN categories c ON c.id = t.category_id
LEFT JOIN accounts ta ON ta.id = t.target_account_id;

CREATE VIRTUAL TABLE transactions_fts USING fts5(
  title, payee, note, category_name, account_name, target_account_name,
  content = 'transactions_search_view',
  content_rowid = 'row_id',
  tokenize = 'unicode61 remove_diacritics 2',
  prefix = '2 3'
);
```

- **Trigger:** `transactions_ai`/`transactions_ad`/`transactions_au` halten `title`, `payee`, `note`, `category_id`, `account_id`, `target_account_id`, `type` synchron. Bei Update: alten Eintrag mit `OLD`-Werten inkl. alter Namen per FTS5-Delete-Kommando löschen, neuen mit `NEW`/aktuellen Namen einfügen. `categories_au_name` und `accounts_au_name` aktualisieren bei Umbenennung alle betroffenen FTS-Einträge set-basiert (Delete + Insert), weil die View die aktuellen Namen liefert. Archivieren/Soft-Delete ändert den Suchindex nicht; Soft-Delete filtert die Query. Hard-Delete nur beim Reset.
- **Rebuild/Integrität:** `INSERT INTO transactions_fts(transactions_fts) VALUES('rebuild')` nach Migration/Restore; `'integrity-check'` in Tests/Diagnose. Keine FTS-Daten im Backup.
- **Query:** Eingabe trimmen, in Unicode-Buchstaben/-Ziffern tokenisieren, Sonderzeichen (`AND`, `OR`, `NOT`, `*`, `"`, `:`, Satzzeichen) verwerfen, mindestens 2 Zeichen / mindestens ein Buchstabe oder eine Ziffer; Tokens als Barewords mit Prefix `*` versehen und mit `AND` verbinden; **keine** Transliteration `ü→ue`/`ß→ss`, **keine** Komposita-Teilwortsuche, kein Trigram in v1. Die Filter-Query enthält keine rohe Nutzereingabe in `MATCH`.

### 4.6 Hot-Query-Muster

**Laufende Kontostände je Seite** (gebündelt, nur betroffene Konten, keine N+1-Abfrage; über gesamten nicht gelöschten Ledger, unabhängig von Filtern/Suche):

```sql
WITH deltas AS (
  SELECT t.row_id, t.account_id AS account_id, t.occurred_at, t.id,
         CASE WHEN t.type IN ('expense','transfer') THEN -t.amount_cents
              ELSE t.amount_cents END AS delta_cents
  FROM transactions t
  WHERE t.deleted_at IS NULL AND t.account_id IN (:account_ids)
  UNION ALL
  SELECT t.row_id, t.target_account_id, t.occurred_at, t.id, t.amount_cents
  FROM transactions t
  WHERE t.deleted_at IS NULL AND t.type = 'transfer'
    AND t.target_account_id IN (:account_ids)
),
running AS (
  SELECT row_id, account_id,
         SUM(delta_cents) OVER (
           PARTITION BY account_id ORDER BY occurred_at, id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
         ) AS balance_cents
  FROM deltas
)
SELECT row_id, account_id, balance_cents
FROM running
WHERE row_id IN (:page_row_ids);
```

- Chronologische Ordnung `(occurred_at, id)` aufsteigend; Transfers Quelle `−amount`, Ziel `+amount`; Adjustments signiert; Filter/Suche ändern den Saldo nicht. Ergebnis seitenweise cachen und bei jeder Ledger-Mutation invalidieren.

**Kontostand gesamt** nutzt dieselben Covering-Indizes (Quelle mit `CASE`, Ziel nur Transfers). **Monatsbericht/Trend** nutzen `idx_tx_type_occurred` bzw. `idx_tx_category_occurred` + Datumsbereich.

**Budgetversion für Monat M:**

```sql
SELECT amount_cents
FROM budgets
WHERE category_id = :category_id AND deleted_at IS NULL
  AND effective_month <= :month
ORDER BY effective_month DESC
LIMIT 1;
```

**Import-Dedupe:** Vor Commit je Occurrence-Slot prüfen, ob aktive Zeile mit `(account_id, import_hash, import_occurrence)` existiert; partieller Unique-Index ist letzter Schutz. Batch-Undo setzt `deleted_at` für aktive Zeilen des Batches und `import_batches.status='undone'`/`undone_at` in einer Transaktion.

**Recurring-Catch-up:** Aktive Regeln (`deleted_at IS NULL AND paused = 0`) mit `next_due_date <= today` und (`end_date IS NULL OR next_due_date <= end_date`) chronologisch je Regel in einer Transaktion: Vorkommen einfügen (`occurred_at = next_due_date || 'T00:00'`, `recurring_rule_id`, `occurrence_date = next_due_date`), bei vorhandenem Eintrag (auch soft-deleted) nur weiterrücken, `last_handled_date = next_due_date`, `next_due_date = next_candidate`. Unique-Index `idx_tx_recurring_occurrence` schützt idempotent über Tombstones.

### 4.7 Migrationen, Schema-Version & Backup/Restore

- drift `schemaVersion` startet bei `1`; `onCreate` legt Kern-Schema + Such-Schema an (keine Seed-Daten; Onboarding-Seed passiert im Repository, §7.1); `beforeOpen` setzt PRAGMAs. Kein destruktiver Fallback in Release (Dev darf neu erzeugen). Jede released Migration wird nie editiert; Schema-Snapshots einchecken (`make-migrations`); jede Migration von jeder Vorgängerversion mit 50k-Daten, `foreign_key_check`, FTS-Rebuild und Query-Plan-Assertions testen.
- Migrationsregeln: additive Änderungen zuerst (nullable Spalte/Index); Tabellen-Rebuilds für geänderte Checks/Constraints mit FKs außerhalb der Transaktion/deferred, danach `PRAGMA foreign_key_check`, erst dann committen; Migrationen im Background-Isolate mit sichtbarem Splash/Fortschritt; nach Migration `PRAGMA optimize`.
- Bei Änderungen an Suchfeldern/Triggern FTS-Trigger/-Tabelle in der Migration neu aufbauen und `rebuild` ausführen.
- Backup-Container-`formatVersion` bleibt `1`. Die `schemaVersion` im Payload ist die DB-Schema-Version (drift). Jede Schema-Version hat eine logische JSON-Migration auf die aktuelle Version (Identität erlaubt); `schemaVersion > unterstützt` wird abgelehnt. Unbekannte Felder gleicher Version ignorieren, Pflichtfelder/Referenzen/Counts validieren.
- **Backup-Inhalt:** nur logische Tabellen (`accounts`, `categories`, `transactions` ohne `row_id`, `budgets`, `recurring_rules`, `import_batches`, `import_problems`, `import_mapping_templates`, `user_preferences`) inklusive Soft-Deletes, Budgetversionen, Mapping-Snapshots; keine FTS-Daten, keine View, keine gerätegebundenen Einstellungen.
- **Restore (Staging):** Staging-DB im Kern-Schema ohne FTS-Tabelle/-Trigger anlegen; Entitäten in FK-Reihenfolge laden (Konten/Kategorien → Regeln → Batches/Templates → Buchungen → Probleme/Budgets → Preferences); `foreign_key_check`/Counts/`integrity_check`; danach Such-Schema (View, FTS, Trigger) anlegen, `rebuild` + `integrity-check`, `PRAGMA optimize`; dann atomarer Swap (§9.4). Jede Schema-Version erhält Export-/Restore-Round-Trip-Test aus dem Schema-Snapshot.

### 4.8 Query-Plan- & Constraint-Tests (Auszug)

- Query-Plan-Assertions: Liste nutzt `idx_tx_occurred`; Konto-Filter/Keyset `idx_tx_account_running`; laufende Salden Covering-Indizes; Budgetauflösung Unique-Index; FTS-Join Integer-PK; kein `SCAN transactions` ohne Filter bei Hot Queries.
- Constraint-Tests: alle `CHECK`s inkl. Adjustment-nicht-löschbar, Transfer-Ziel, Recurring-Tombstone-Unique, Import-Dedupe nur aktiv, Budget-Neuanlage nach Soft-Delete; FTS-Trigger-Tests inkl. Umbenennung von Kategorie/Konto und „Ohne Kategorie“; Restore mit 50k inkl. FTS-Rebuild.

---

## 5. Design-System, Branding, App-Shell & Navigation

**Grundlagen:** [Ticket 08](issues/08-design-system-navigation.md) (D · Gewählt), [Ticket 26](issues/26-empty-states-accessibility.md) (Kontrast-/Accessibility-Korrekturen), [Ticket 27](issues/27-branding-identifiers.md), [Ticket 28](issues/28-app-icon-logo.md). Prototypen: [08 App-Shell](prototype/08-app-shell.html), [09 Erfassung](prototype/09-add-transaction-flow.html), [12 Startseite](prototype/12-start-page.html), [13 Monatsbericht](prototype/13-monthly-report.html), [14 Buchungsliste](prototype/14-transaction-list.html).

### 5.1 App-Shell & Navigation

- **5-Slot-Bottom-Bar:** Start · Buchungen · **Erfassen (FAB, mittig in der Leiste)** · Auswertungen · Mehr.
- Der FAB sitzt **in** der Navigationsleiste, nicht frei über Inhalt; er verdeckt keine Listen/Karten. Kein eigener Numpad, keine zusätzliche Tab-Leiste.
- **Settings über „Mehr“**, nicht über Header-Zahnrad. Settings-Screen übernimmt die ruhige A-Karten-Anmutung.
- **Routing (Flutter):** `go_router` + `go_router_builder`, typisierte Routen; `StatefulShellRoute.indexedStack` mit drei Branches Start, Buchungen, Auswertungen (Tab-Zustand bleibt erhalten); Erfassung als Vollbild-Modal über Root-Navigator; „Mehr“/Settings und Detail-/Verwaltungsseiten als Kindrouten; keine Deep-Link-Implementierung in v1, Struktur schließt sie nicht aus.
- **Settings-IA:**

| Gruppe | Einträge |
|---|---|
| **Verwalten** | Konten, Kategorien, Budgets, Wiederkehrende Buchungen |
| **Sicherheit** | App-Sperre (Toggle; Timeout-Auswahl nur bei aktivierter Sperre), Backup erstellen, Backup wiederherstellen, Statuszeile „Zuletzt gesichert“ („Noch kein Backup“/Datum), Info-Zeile „Android-Auto-Backup: Deaktiviert“ |
| **Daten** | CSV-Import, Alle Daten löschen |
| **Darstellung** | Design (System/Hell/Dunkel), Textgröße (Standard/Groß/Sehr groß = 1,0/1,12/1,24), Infozeile „Farbschema Saldovo Grün · fest“ (nicht wählbar) |
| **Über** | Version/Build, Lizenz GPL-3.0, Open Source (gebündelte Lizenzen), Datenschutz (statische Kurzseite), Diagnose (Unterpunkt unter Über) |

- **Einstiegspunkte:** Startseiten-Kontokarten → Kontodetail; „Alle“ bei Kategorien/letzten Buchungen → Buchungsliste; „Budget hinzufügen“/„Alle“ Budgets → Budgetverwaltung; Auswertungen-Tab → Button **„Monatsbericht“**; Onboarding → Kontoformular oder Restore; blockierender Erfassungs-Empty-State → Kontoformular; Kontodetail-Empty-State → Erfassung mit Konto vorausgewählt.

### 5.2 Visuelle Sprache (D · Gewählt = B-Layout mit A-Farben/Typografie)

- **Ruhig, kontrastreich, dicht, Material 3, Light/Dark nach System, fester Seed** (kein Dynamic Color). Keine verspielten Effekte, keine Illustrationen/Emojis, kein eigenes Font-Asset; System-Sans, Beträge mit tabellarischen Ziffern.
- **Farben Light:** BG `#F5F2EB`, Surface `#FFFFFF`, Surface-2 `#ECE7DD`, Ink `#1C231F`, Primary `#1E5B45`, Accent `#B4763B`, Positive `#1F6B4A`, Negative `#A23C2C`.
- **Farben Dark:** BG `#121614`, Surface `#1B211E`, Ink `#F1F4F1`, Primary `#9ED2B7`, Accent `#D7A46E`, Positive `#8FD2AC`, Negative `#F0A091`.
- **Typografie:** System-Sans; Hero 45/600, Sektionen 11/650 uppercase, Zeilen 13–14, Labels 9–10; Textskala App-Preset 1,0/1,12/1,24. Kontosalden eine Typostufe größer als die übrige D-Listendichte (im Prototyp 12,5 statt 10,5); exakte Token-Namen/Werte beim Aufbau von `core/theme` festziehen.
- **Radien:** Karten 16, Felder 10–12, Dock 22, Chips/Buttons 999. **Abstände:** 4/8/12/16/20/24/32; Touch-Ziele min. **48×48 dp** (Hit-Bereich, auch bei visuell kompakten Chips/Icon-Buttons); FAB 50–60 dp.
- **Icons:** 24-px-Raster, Material Symbols, Kategorie-Farben aus fester Palette; keine freie Farbwahl/kein Hex-Feld. Dekorative Icons von der Semantik ausgeschlossen.
- **Über-Budget:** ausschließlich warmer Akzent (`Accent` für Balken/Flächen/Grafik; **`accent-text`** für kleinen Text, §8.4); normale Budgets Primary-Grün. Keine Ampel.
- **Kontrast-Korrekturen aus Ticket 26 (verbindlich):** Text ≥ 4,5:1, großer Text ≥ 3:1, UI-Komponenten/Fokus/Balken ≥ 3:1 in Light und Dark. Light-`Accent` `#B4763B` erreicht für normalen Text nur ~3,05–3,75:1 → neuer Token **`accent-text`** (Light z. B. `#8A5526`, ≥ 5,0 auf BG/Surface/Surface-2; Dark-`Accent` `#D7A46E` besteht ≥ 5,9). Light-`Muted` (Prototyp `#68716B`) auf Surface-2 nur 4,09 → auf z. B. **`#5F6862`** abdunkeln (≥ 4,68 auf allen drei Flächen). `Faint` (Light `#8B938D`, Dark `#7F8982`) **nur dekorativ** (Icons/Illustration/Trennlinien), nie für Text/Platzhalter; Platzhalter nutzen `Muted`. Kontrast per Token-/Widget-Test im Theme absichern.
- **Farbe nie einziger Träger:** Vorzeichen, Icons, Text, Badges, „übrig“/„über“/Prozent, Tabellenlabels tragen die Information; Grün/Rot/Warm-Akzent nur zusätzlich. `prefers-reduced-motion` respektieren (§8).

### 5.3 Branding & App-Icon

- **Produktname/App-Label:** **Saldovo** (Title Case, kein Untertitel). **`applicationId`/`namespace`: `de.saldovo.app`**; Dart-Paket **`saldovo`**. Technische Bezeichner bleiben: Backup-Magic `SALDOVO-BACKUP`, Payload-Format `saldovo-data`, Endung `.saldovo`, Dateiname `saldovo-backup-YYYYMMDD-HHmmss.saldovo`, DB-Dateien `saldovo.sqlite`/`saldovo.restore.sqlite`/`saldovo.pre-restore.sqlite`.
- **Keine Brand-Abweichung:** Design-Tokens aus §5.2 sind der vollständige Brand; kein eigenes Font-Asset, keine gezeichnete Wortmarke als Text-Ersatz. „Saldovo“ läuft in der UI als Live-Text in bestehenden Typografie-Stilen.
- **Kein eigener Splash Screen:** kein Splash-Plugin, keine künstliche Verzögerung/Extra-Animation; Android 12+ zeigt System-Splash mit Launcher-Icon auf Theme-Hintergrund, API 26–30 Theme-Hintergrund bis zum ersten Frame. Ausnahme: Bootstrap-Fehlerzustand (§8.5).
- **In-App-Einsatz:** Icon + „Saldovo“ als Text **nur** auf Onboarding-Willkommensbildschirm und im „Über“-Screen, mit Schutzzone; sonst keine Brand-Elemente in Headern, Sheets, Snackbars oder anderen Screens.
- **Gewähltes Icon/Logo: A · Zwei Hälften:** zwei identische Halbscheiben (R 68), 26 Einheiten horizontal versetzt, getrennt durch eine 24er-Waagerechte auf dem 256er-Raster, 180°-punktsymmetrisch; liest sich als S, Balance (Vermögen/Verbindlichkeiten, Einnahmen/Ausgaben). Small-Size-Cut R 71/Versatz 26/Spalt 32 für 16–32 px, Favicon, Social-Avatar und Android-Foreground. Kein Text im Icon, keine Tagline.
- **Farbrolle:** Standard-App-Icon Primary `#1E5B45` Fläche + Paper `#F5F2EB` Symbol (Kontrast 7,12:1); helle Alternative Paper-Fläche/Primary-Symbol (nicht Standard-Launcher); Dark-Kontexte Paper/Weiß oder Dark-Primary `#9ED2B7` auf `#121614` (10,74:1); **Primary auf Dark BG unzulässig** (2,29:1). Accent `#B4763B` ist kein Logo-Bestandteil. Keine Verläufe/Schatten/Glow/fremden Container.
- **Regeln:** nicht verzerren/spiegeln/drehen, Hälften nicht einzeln bewegen/unterschiedlich färben; Schutzzone ≥ 1× Spalthöhe (`x`), auf Präsentationsflächen 2×; Mindestgrößen Symbol 24 px, Small-Cut 16 px, horizontales Lockup 160 px, gestapeltes 112 px; keine fremden Stock-/Font-Assets.
- **Quelle/Lizenz:** projekt-eigenes Vektor-SVG unter **GPL-3.0**, Kit unter [`branding/kit/README.md`](branding/kit/README.md), Guidelines [`branding/kit/guidelines/brand-guidelines.md`](branding/kit/guidelines/brand-guidelines.md), Prüfprotokoll [`branding/kit/tests/test-results.md`](branding/kit/tests/test-results.md), Exploration [`branding/brief.md`](branding/brief.md); Master in `branding/kit/source/`, Varianten in `branding/kit/logos/`, App-/Web-Icons in `branding/kit/app/icons/`. Wortmarken-Konturen in Lockup-SVGs stammen aus Inter SemiBold (SIL OFL 1.1) und sind nur für Präsentation/Handoff/Doku, kein Produkt-Font-Asset.
- **Android-Adaptive-Icon:** Layer 108×108 dp, sichtbarer Bereich 72 dp, Safe Zone ⌀ 66 dp (Radius 33 dp), 18 dp Rand je Seite. Background `@color/ic_launcher_background = #1E5B45`; Foreground Small-Size-Cut `#F5F2EB`, Breite 60 dp, Höhe ca. 53,8 dp, zentriert (54,54) dp, maximale radiale Ausdehnung ca. 30,4 dp < 33 dp. Monochrome-Layer (Android 13+/Themed Icons) gleiche Geometrie `#FFFFFF` transparent; System tintet. Handoff: `branding/kit/app/android/res/` mit `drawable/ic_launcher_foreground.xml`, `drawable/ic_launcher_monochrome.xml`, `values/colors.xml`, `mipmap-anydpi-v26/` (ohne `<monochrome>`) und `mipmap-anydpi-v33/` (mit `<monochrome>`), jeweils inkl. `ic_launcher_round.xml`; IDs `ic_launcher`, `ic_launcher_round`, `ic_launcher_background`, `ic_launcher_foreground`, `ic_launcher_monochrome`. **Kein Legacy-PNG-Satz** (minSdk 26), kein eigener Splash. Übernahme in App-Assets/`res/` ist Implementierung.
- **Offene Launch-Punkte (keine Produktentscheidung):** professionelle Trademark-Clearance; Test auf physischen Launchern/OS-Varianten (Samsung/Pixel/One UI/Material You) inkl. Parallax; CMYK/Pantone nur bei Printbedarf.

---

## 6. Screen-Inventar

Alle Screens nutzen die globalen Zustands-/Accessibility-Regeln aus §8 und die Tokens aus §5.

| # | Screen / Fläche | Einstieg | Kerninhalt / Quelle |
|---|---|---|---|
| 1 | **Onboarding / Willkommensbildschirm** | erster Start bei `onboarding_completed = 0` | Icon + „Saldovo“, Lokalitäts-/Kernbegriff-Erklärung, „Konto anlegen“, „Aus Backup wiederherstellen“, „Überspringen“; §7.1, [25](issues/25-onboarding-default-data.md), [16](issues/16-security-backup-ux.md) |
| 2 | **App-Sperrbildschirm** | Kaltstart/Resume mit aktiver Sperre und abgelaufenem Timeout | neutraler Vollbild-Lock ohne Finanzinhalt, „Entsperren“, Systemdialog; §9.1, [16](issues/16-security-backup-ux.md) |
| 3 | **Bootstrap-/Splash-/Failure-Screen** | App-Start | State-Machine `starting → locked → ready | failure`; Fehler vollflächig ohne Finanzdaten; §8.5, §12 |
| 4 | **Start (Tab)** | Shell-Slot 1 | Phasen-Hero, Konten, Kategorien/Budgets, letzte Buchungen, Nettovermögen-Kachel zuletzt; §7.2, [12](issues/12-start-page.md) |
| 5 | **Kontodetail** | Kontokarte/Verwaltung | Kopf mit Icon/Name/Typ/Saldo/Badge, „Saldo abgleichen“, Overflow Bearbeiten/Archivieren/Wiederherstellen, Monatsbuchungsliste; §7.5, [10](issues/10-accounts-reconciliation.md) |
| 6 | **Kontoformular** (anlegen/bearbeiten) | Verwaltung „+“, Empty-State-CTA | Name, Typ (anlegen), Icon, optionaler Kontostand ±, „Gültig ab“, IBAN; §7.5 |
| 7 | **Saldenabgleich-Sheet** | Kontodetail aktives Konto | berechneter Saldo, tatsächlicher Saldo ±, Datum, Differenzvorschau, „Saldenkorrektur buchen“; §7.5 |
| 8 | **Buchungen (Tab)** | Shell-Slot 2 | Kontoauszug-Liste mit Suche/Filter/Chips, Monats-/Tagesgruppen, laufenden Kontoständen, Pagination; §7.4, [14](issues/14-transaction-list.md) |
| 9 | **Filter-Sheet** | Filter-Button in Buchungen | Zeitraum, Konto, Kategorie, Typ (je Einfachauswahl, AND); §7.4 |
| 10 | **Buchungs-Detail/Bearbeiten-Sheet** | Zeile in Liste/Kontodetail/Startseite/Bericht | Detailfelder, laufender Kontostand, Bearbeiten je Typ, Löschen nur normale Buchungen; §7.4 |
| 11 | **Erfassung (Vollbild-Modal)** | FAB / Plus / Empty-State-CTA | Typ-Tabs, Betrag first, Bezeichnung mit Vorschlägen, Zusammenfassung/Detail-Sheets, „Speichern“, „Speichern & Neu“, Undo; §7.3, [09](issues/09-add-transaction-flow.md) |
| 12 | **Auswertungen (Tab)** | Shell-Slot 4 | statischer Einstieg mit Aktion **„Monatsbericht“**; §7.8, [13](issues/13-monthly-report.md) |
| 13 | **Monatsbericht** | Auswertungen-Tab | Monatswahl, Cashflow, Kategorien + Einnahmen-Block, Budgets, Vermögen/Trend/Prognose, Top-5-Einzelausgaben; §7.8 |
| 14 | **Prognose-Methoden-Sheet** | Info-Icon im Monatsbericht | Methode, verwendete Monate/Cashflows, Median, Anker, Ausschlüsse, Status; §7.8 |
| 15 | **Mehr (Tab/Settings)** | Shell-Slot 5 | Gruppen Verwalten/Sicherheit/Daten/Darstellung/Über; §5.1 |
| 16 | **Kontenverwaltung** | Mehr → Verwalten → Konten | Abschnitte Vermögen/Verbindlichkeiten/Archiviert, DnD + Menü-Alternative, „+“, Empty States; §7.5, [26](issues/26-empty-states-accessibility.md) |
| 17 | **Kategorienverwaltung** | Mehr → Verwalten → Kategorien | Aktiv/Archiviert alphabetisch, Icon/Farbe, „+“, Archivieren/Wiederherstellen; §7.6, [26](issues/26-empty-states-accessibility.md) |
| 18 | **Kategorieformular** | Kategorienverwaltung | Name, Icon, Farbe aus fester Palette; §7.6 |
| 19 | **Budgetverwaltung** | Mehr → Verwalten → Budgets, „Alle“ der Startseite | Liste mit Budget/Ist/Verbleibend/Prozent, „Budget hinzufügen“, Bearbeiten/Löschen; §7.7, [11](issues/11-budget-model.md) |
| 20 | **Budget-Sheets** | Budgetverwaltung | Hinzufügen (Kategorie-Picker + Betrag), Bearbeiten (nur Betrag); §7.7 |
| 21 | **Wiederkehrende Buchungen** | Mehr → Verwalten → Wiederkehrende Buchungen | Aktiv/Pausiert/Beendet, „+“, Overflow-Aktionen, Empty State; §11, [19](issues/19-recurring-transactions.md) |
| 22 | **Regelformular** | Verwaltung „+“/Tap auf Regel | Transaktionsfelder + Zeitplan (Intervall, Tag, Anker, Start/Ende); §11 |
| 23 | **CSV-Import Einstieg/Verlauf** | Mehr → Daten → CSV-Import | Kopfaktion „CSV-Datei auswählen“, Batch-Liste; §10, [15](issues/15-csv-import-design.md) |
| 24 | **CSV-Wizard Schritte 1–5** | CSV-Import Einstieg | Datei & Erkennung → Konto → Zuordnung → Prüfen → Import & Ergebnis; §10 |
| 25 | **Batch-Detail** | Importverlauf | Mapping-Snapshot, Zähler, Problemliste, Undo nur bei `committed`; §10 |
| 26 | **Backup erstellen** | Mehr → Sicherheit | Passphrase + Bestätigung, Stärkeprüfung, Generator, Checkbox, Export/Share/In Datei speichern; §9.3 |
| 27 | **Backup wiederherstellen** | Mehr → Sicherheit; Onboarding | Datei wählen, Klartext-Vorschau, Passphrase, Fehler/Backoff, Counts-Bestätigung, „Alle Daten ersetzen“, Ergebnis; §9.4 |
| 28 | **Alle Daten löschen** | Mehr → Daten | Warnseite, Pflicht-Checkbox, destruktiver Button, optionales Vorab-Backup, Fortschritt/Fehler/`reset_pending`; §9.6 |
| 29 | **Darstellung** | Mehr → Darstellung | Design- und Textgrößen-Segmente, feste Farbschema-Info; §7.13 |
| 30 | **Über / Open Source / Datenschutz / Diagnose** | Mehr → Über | Version/Build, GPL-3.0, gebündelte Lizenzen, Datenschutz-Kurzseite, Diagnose mit Logs exportieren/löschen; §8.6 |
| 31 | **Global: NotFound / Fehlerzustände / EmptyState / Skeletons** | überall | §8 |

---

## 7. UX-Flows im Detail

### 7.1 Onboarding & Default-Daten

**Quelle:** [Ticket 25](issues/25-onboarding-default-data.md), [Ticket 16](issues/16-security-backup-ux.md), [Ticket 10](issues/10-accounts-reconciliation.md), [Ticket 26](issues/26-empty-states-accessibility.md).

- **Auslöser:** Nach Bootstrap (`ready`) zeigt die App Onboarding genau dann, wenn `user_preferences.onboarding_completed = 0`. Bei `1` direkt Shell. App-Kill mitten im Onboarding setzt nichts zurück; nächster Start zeigt Onboarding wieder, solange nicht abgeschlossen.
- **Willkommensbildschirm:** ruhiger Vollbild-Screen (Tokens §5); Inhalt:
  - App-Icon + **„Saldovo“** (Live-Text) und ein Satz zur Lokalität: alle Daten bleiben auf diesem Gerät, keine Cloud, kein Konto/Login.
  - Einmalige knappe Erklärung der Kernbegriffe: Vermögenskonto (normalerweise positiv) vs. Verbindlichkeit (normalerweise negativ), Umbuchung zwischen eigenen Konten neutral, Ausgaben/Einnahmen nutzen dieselben untypisierten Kategorien.
  - Primäraktion **„Konto anlegen“**, Sekundäraktion **„Aus Backup wiederherstellen“**, tertiärer Textbutton **„Überspringen“**.
  - Kein mehrseitiges Tutorial/Karussell, kein Login, keine Berechtigungsabfrage, keine Cloud-/Telemetrie-Hinweise darüber hinaus.
- **„Konto anlegen“:** öffnet das einstufige Kontoformular (§7.5). Zurück führt zum Willkommensbildschirm, ohne Onboarding abzuschließen. Speichern legt **atomar in einer DB-Transaktion** an: Konto, ggf. Anfangsbestand-Adjustment, die 16 Standardkategorien und `onboarding_completed = 1`; danach öffnet die Shell die Startseite. Keine Budgets, Regeln oder weiteren Konten. Fehler → auf dem Screen bleiben, Banner + Retry, kein Teil-Seed/Teil-Konto.
- **„Aus Backup wiederherstellen“:** öffnet Restore-Flow (§9.4). Nach erfolgreichem Replace-all werden Kategorien/Präferenzen aus Backup übernommen; **nichts wird gesät**, Onboarding nicht erneut gezeigt; Shell öffnet mit wiederhergestellten Daten. Abbruch/Fehler vor Swap → zurück zum Willkommensbildschirm, Live-Daten unverändert.
- **„Überspringen“:** nur auf Willkommensbildschirm, nicht im Kontoformular; kein Bestätigungsdialog. Setzt atomar `onboarding_completed = 1` und sät die 16 Standardkategorien, legt aber **kein Konto und keine Buchungen** an. Danach Shell → Startseite im Empty State „Noch keine Konten“ mit CTA „Konto anlegen“ (§7.2); Erfassung bleibt bis Kontoanlage blockiert (§7.3). Späteres Kontoanlegen über Empty State seedet keine Kategorien mehr.
- **Abschluss:** Jeder der drei Wege (Kontoanlage, erfolgreicher Restore, Überspringen) beendet das Onboarding dauerhaft für den aktuellen Datenbestand. Nach „Alle Daten löschen“ (§9.6) ist `onboarding_completed` wieder `0`, DB frisch, Onboarding erscheint erneut.
- **Seed-Mechanik & Idempotenz:** Seed läuft **nicht** in `onCreate`/Migrationen, sondern im Repository beim Onboarding-Abschluss in derselben Transaktion wie `onboarding_completed = 1` (und ggf. Konto/Anfangsbestand). Keine separate Seed-Flag-Spalte: `onboarding_completed` ist der Schalter; Abschluss-Transaktion prüft `onboarding_completed = 0` vor dem Seed (Doppel-Tap/Retry idempotent); `name_key`-Uniques schützen zusätzlich. Nach Restore wird nie gesät; nach Data Reset startet frische DB mit `onboarding_completed = 0` und seedet beim nächsten Abschluss erneut. Archivieren/Umbenennen aller Kategorien löst kein erneutes Seeding aus. `onboarding_completed` wird als Nutzerpräferenz exportiert/restauriert.
- **Standardkategorien (16, flach, untypisiert, gleichberechtigt, umbenennbar/archivierbar, kein Hard Delete):** UUIDv7 beim Seed neu; Material-Symbol + Farbe aus fester Palette (Design-System §5); keine neuen Tokens.

| # | Name | Icon (Material Symbols) |
|---|---|---|
| 1 | Lebensmittel | `shopping_cart` |
| 2 | Wohnen | `home` |
| 3 | Mobilität | `directions_car` |
| 4 | Haushalt | `cleaning_services` |
| 5 | Gesundheit | `medical_services` |
| 6 | Kleidung | `checkroom` |
| 7 | Freizeit & Hobby | `sports_esports` |
| 8 | Restaurants & Cafés | `restaurant` |
| 9 | Reisen | `flight` |
| 10 | Bildung | `school` |
| 11 | Versicherungen | `shield` |
| 12 | Abos & Verträge | `subscriptions` |
| 13 | Geschenke | `card_giftcard` |
| 14 | Gehalt | `payments` |
| 15 | Erstattungen | `currency_exchange` |
| 16 | Sonstiges | `category` |

- Keine Standardbudgets/-regeln/-konten/-buchungen; „Sonstiges“ wird nie automatisch zugewiesen; „Ohne Kategorie“ (`null`) bleibt gültige eigene Auswahl. Beim CSV-Import gelten gesäte Kategorien als normale aktive Kategorien.
- **Demo-Set:** In v1 **kein** nutzersichtbares Demo-Set, kein Demo-Button, keine Beispieldaten im Produkt-Flow; nur Dev-/E2E-/Benchmark-Fixtures außerhalb der App. Kein „Demo-Daten löschen“-Flow.

### 7.2 Startseite (laufender Monat)

**Quelle:** [Ticket 12](issues/12-start-page.md), [Ticket 10](issues/10-accounts-reconciliation.md), [Ticket 11](issues/11-budget-model.md), [Ticket 08](issues/08-design-system-navigation.md), [Ticket 26](issues/26-empty-states-accessibility.md).

**Leitentscheidung:** ehrliche Momentaufnahme des laufenden Monats, alles mit „bisher“/Stand-Datum gelabelt; keine Prognose, keine Ampel, keine Hochrechnung, kein Monatswechsler.

**Aufbau von oben nach unten:**

| # | Sektion | Inhalt / Verhalten |
|---|---|---|
| 1 | **Kopf** | „Laufender Monat“, Monatstitel (z. B. „Dezember 2026“), lokaler Badge; kein Monatswechsler |
| 2 | **Phasen-Hero** | Phase A (noch keine Einnahmen): Ausgaben; Phase B (Einnahmen > 0): Cashflow; inkl. Einnahmen-/Ausgabenzeilen und Vergleich |
| 3 | **Konten** | alle aktiven Konten, 2-spaltig, Icon/Name/signierter Saldo (größere Typostufe), Tap → Kontodetail |
| 4 | **Kategorien** | Ausgaben pro Kategorie (Netto), Budgets inline, Vergleich gleicher Vormonatszeitraum, Tap → gefilterte Buchungsliste, „Alle“ |
| 5 | **Letzte Buchungen** | 5 sichtbar, „Alle“ → Buchungsliste, Tap → Detail/Bearbeiten |
| 6 | **Nettovermögen** | eigene Kachel **ganz am Ende** (nach letzten Buchungen): Betrag + Vermögensdelta im Monat; inkl. archivierter Konten; in v1 nicht interaktiv |

**Phasen-Hero (datengetrieben, kein manueller Schalter):**

- **Phase A — noch keine Einnahmen im laufenden Monat** (keine nicht gelöschte `income`-Buchung mit `income > 0`):
  - Label „Im {Monat} bisher“; große Zahl **Ausgaben** (positiv dargestellt), Badge „Ausgaben“.
  - Unterzeile „Einnahmen noch nicht erfasst · Stand {Tag}. {Monat}“.
  - Einnahmenzeile `0,00 €` mit Hinweis „noch keine Einnahmen“; Ausgabenzeile mit Ist und Vergleich.
  - **Keine Sparquote**, kein Cashflow-Hero, kein negativer „übrig“-Wert. Ausgaben-/Budgetlogik läuft normal.
- **Phase B — mindestens eine Einnahme im laufenden Monat** (`income > 0`, auch Erstattung zählt):
  - Label „Im {Monat} bisher“; große Zahl **Cashflow bisher**, Badge „Cashflow“.
  - Unterzeile: Vergleich zum gleichen Zeitraum des Vormonats (z. B. „−60,5 % vs. 1.–12. November“) und **Sparquote** (z. B. „7,3 % Sparquote“).
  - Einnahmen- und Ausgabenzeile mit Ist und Vergleich.
- Umschaltregel: sobald im laufenden Monat mindestens eine nicht gelöschte Income-Buchung existiert (`income > 0`), gilt Phase B; sonst A. Keine Heuristik/Schwellenwert/Prognose. Erstattung als erste Einnahme schaltet auf B (bewusste v1-Vereinfachung).
- **Sparquote:** `Cashflow / Einnahmen × 100`, eine Nachkommastelle, deutsches Komma; nur bei Einnahmen > 0, sonst „Sparquote —“ mit Hinweis „Einnahmen noch nicht erfasst“; nie aus Vormonaten geschätzt; negativ erlaubt.
- **Vergleich:** gleicher Zeitraum: laufender Monat Tag 1 bis heute gegen Vormonat Tag 1 bis `min(heute, letzter Tag des Vormonats)`; Label z. B. „vs. 1.–12. November“. Kein Vergleich eines angebrochenen Monats gegen vollen Vormonat. Einnahmen = 0: kein „−100 %“, sondern „noch keine Einnahmen“; Ausgabenvergleich bleibt. Fehlender Vormonatswert „neu“ (oder „0 %“, wenn beide 0). Kategorien nutzen denselben Zeitraum.
- **Keine Konten:** Hero `0,00 €` + „Noch keine Konten“; darunter Konto-Empty-State mit CTA „Konto anlegen“; keine Kategorien-/Buchungssektionen; Nettovermögen `0,00 €` (oder ausgeblendet; keine Crash-/Leerwerte).
- **Keine Buchungen im Monat:** Hero `0,00 €` mit „Noch keine Buchungen im {Monat}“; Konten und Nettovermögen bleiben sichtbar; Kategorien/letzte Buchungen zeigen Empty States.
- **Konten & Nettovermögen:** aktive Konten 2-spaltig mit Icon, Name, signiertem Kontostand; Verbindlichkeiten typischerweise negativ, Guthaben positiv, Dispo möglich; archivierte Konten nicht in aktiver Liste, aber im Nettovermögen; Nettovermögen-Kachel zuletzt mit großem Betrag + Vermögensdelta im Monat, inkl. archivierter Konten; Kontokarten öffnen Kontodetail (Saldenabgleich dort).
- **Kategorien & Budgets (inline, keine separate Budgetsektion):**
  - Sektion heißt **„Kategorien“** (Unterzeile „Ausgaben pro Kategorie · Vergleich: …“).
  - Ist = Netto-Ausgaben der Kategorie im laufenden Monat (Ausgaben − Einnahmen; Transfers/Adjustments ausgeschlossen; negativ erlaubt).
  - Reihenfolge nach Ist absteigend; Umfang: **Top 6 nach Ist + alle Kategorien mit aktivem Budget außerhalb Top 6**, dedupliziert, **max. 10 Zeilen**; Rest über „Alle“. Archivierte Kategorien mit aktivem Budget erscheinen mit Badge „Archiviert“, auch bei 0,00 € Ist.
  - Zeile ohne Budget: Kategorie, Ist, Vergleich zum gleichen Zeitraum, relativer Ausgabenbalken.
  - Zeile mit Budget: zusätzlich `Budget <Betrag>`, Prozent, „übrig“/„über“, Budgetbalken (Ist/Budget); über Budget warm akzentuiert (`accent-text`/`Accent`), sonst Primary-Grün; kein Rollover/keine Hochrechnung.
  - Tap auf Zeile: gefilterte Buchungsliste (Kategorie + laufender Monat); „Alle“: alle Kategorien inkl. Budgetstatus; Budgetverwaltung bleibt Mehr → Verwalten → Budgets.
  - Keine Budgets: kein eigener Empty State; Kategorien zeigen nur Ist + Vergleich. Budgets werden nicht monatlich kopiert/vorgeschlagen.
- **Letzte Buchungen:** 5 Zeilen; Tag, Bezeichnung, Kategorie/Konto (bei Umbuchung Quelle → Ziel), Betrag; Einnahmen positiv, Ausgaben negativ, Umbuchungen neutral; Adjustments mit Badge. Tap → Detail/Bearbeiten; „Alle“ → Buchungsliste; weniger als 5 → Rest; keine → Empty State mit CTA „Erste Buchung erfassen“.
- **Performance:** nur Aggregat-Queries + Top-N (Kontostände/Nettovermögen, Monats-Ist, Kategorien-Ist laufender + gleicher Vormonatszeitraum, Budgets, letzte 5); kein Voll-Load; Vergleich ist zweite indizierte Range-Query (`occurred_at`, `category_id`); Ziele Cold Start < 2 s, Speichern < 100 ms, keine neue Telemetrie.

### 7.3 Betrag-first-Erfassungsflow

**Quelle:** [Ticket 09](issues/09-add-transaction-flow.md), [Ticket 06](issues/06-domain-model.md), [Ticket 10](issues/10-accounts-reconciliation.md), [Ticket 08](issues/08-design-system-navigation.md), [Ticket 26](issues/26-empty-states-accessibility.md). Verbindlich sind die **Default-Stellungen des Regel-Labors** im Prototyp; die übrigen Lab-Schalter sind nur Explorationsstand.

**Einstieg & Typ**

- Zentraler FAB bzw. Plus öffnet **Vollbild-Modal** über dem aktuellen Screen.
- **Default-Typ: Ausgabe.** Drei Typen Ausgabe · Einnahme · Umbuchung als Segmented Tabs oben; aktiver Typ unterstrichen.
- **Betragsfeld autofokussiert**, System-Numpad erscheint (`TextInputType.numberWithOptions(decimal: true)`); **kein eigenes Flutter-Numpad**.
- Typwechsel behält Betrag und Bezeichnung. Ist die Bezeichnung leer, werden Kategorie/Konto aus den Last-Used-Defaults des neuen Typs gesetzt. Bei Umbuchung wird ggf. automatischer Titel gesetzt (§ unten). Validierungsfehler werden beim Typwechsel geleert.

**Betrag**

- Akzeptiert Dezimalkomma und Dezimalpunkt; Anzeige deutsch (`1.234,56 €`), intern Integer-Cent.
- Positiv und > 0; kein führendes Minus; `0`, leer, unparsebar = Fehler.
- Eingabe über System-Numpad; `TextInputAction.next`; Enter/„Weiter“ im Betragsfeld springt zur Bezeichnung; kleiner „Weiter →“-Link als Maus-/Fallback-Affordance. Kein Keypad, keine Währungsauswahl, keine Vorzeichenwahl.

**Bezeichnung & Vorschläge**

- **Bezeichnung Pflicht** (`title`); rein Whitespace = leer. UI-Wort „Bezeichnung“.
- Unter dem Feld Vorschläge aus der Historie: häufige + zuletzt genutzte Bezeichnungen, jeweils mit Typ, Kategorie, Konto, Anzahl/Recency.
- **Normalisierung:** trimmen, case-insensitiv, Mehrfach-Whitespace zusammenfassen, Diakritika für Match entfernen; Anzeige Original. Beim Tippen: `startsWith` vor `includes`.
- **Ranking v1:** **2 häufig + 1 zuletzt genutzt**, dedupliziert, typ-biased, **max. 3 Vorschläge**. „Häufig“ = höchste Nutzungsanzahl; „zuletzt“ = jüngster exakter Nutzungszeitpunkt; gerade gespeicherte Bezeichnung rangiert zuerst unter „zuletzt“. Vorschläge des aktuellen Typs vor anderen Typen; bei < 3 Treffern Auffüllen mit Hybrid-Score; bei Suche Hybrid-Score, `startsWith` vor `includes`.
- **Auswahl eines Vorschlags** übernimmt dessen letzten Typ, Kategorie, Konto und ggf. Zielkonto. Betrag und Datum bleiben unverändert. Typ-Tab wechselt mit; bei Typwechsel zeigt der Vorschlag vorher Badge „wechselt zu Einnahme/Ausgabe/Umbuchung“.
- **Typwechsel per Vorschlag in v1 erlaubt**; Vorschlagsliste typ-biased, nicht typ-gefiltert.
- **Neue Bezeichnung:** Kategorie/Konto aus Last-Used-Defaults des aktuellen Typs, in Zusammenfassung sichtbar/änderbar; kein zusätzlicher Bestätigungsschritt.
- **Last-Used-Defaults:** pro Typ getrennt; gewählte Bezeichnung überschreibt sie mit ihren letzten Werten; Speichern aktualisiert; Undo stellt Stand vor Speichern wieder her.
- Vorschlagsliste bleibt unter dem Feld sichtbar; **kein separater Such-Screen**; keine separate Suggestions-Tabelle (Ableitung aus nicht gelöschten Buchungen: Titel, Typ, Kategorie, Konto, Zielkonto, letzter Gebrauch, Anzahl).

**Zusammenfassung & Detail-Sheets**

- Unter Bezeichnung Zusammenfassung mit antippbaren Zeilen: **Kategorie · Konto · Datum** (bei Umbuchung **Von · Nach · Datum**) sowie **Mehr**.
- Bottom-Sheets:
  - **Kategorie:** flache Liste inkl. „Ohne Kategorie“; archivierte Kategorien erscheinen nicht.
  - **Konto:** aktive Konten mit Typ + Saldo; archivierte erscheinen nicht.
  - **Datum:** Kalender + „Heute“/„Gestern“; zukünftige Tage gesperrt; Monatsnavigation nur bis aktueller Monat.
  - **Mehr:** klappt **Empfänger/Zahlungspartner** (nur Ausgabe/Einnahme) und **Notiz** (alle Typen) inline auf; Payee ist kein Konto.
- **Kategorie optional:** „Ohne Kategorie“ gültige Buchung; erscheint in Reports als „Ohne Kategorie“; zählt nicht in Budgets; UI füllt Last-Used vor, erzwingt keine Auswahl.
- **Datum:** Default heute; UI zeigt nur Datum, keine Uhrzeit; gespeichert `occurred_at` lokal (§3.2.3), zukünftige Werte blockiert. Detail-Sheets ändern Zustand sofort, kein „Übernehmen“.
- **Konto-Default:** zuletzt genutztes **aktives** Konto pro Buchungstyp aus jüngster nicht gelöschter Buchung dieses Typs; Fallback: zuletzt genutztes aktives Konto insgesamt → erstes aktives Konto nach `sort_order` → blockierender Empty State. Kein Standardkonto-Setting. Bei nur einem aktiven Konto zeigt das Zielkonto-Sheet „Weiteres Konto anlegen“; Speichern bleibt blockiert, bis zweites aktives Konto existiert.

**Umbuchung**

- **Von/Nach** ersetzt Kategorie; Zielkonto Pflicht und ≠ Quellkonto; keine Kategorie, kein Payee, keine Budgetwirkung, nettovermögensneutral; Ziel darf Verbindlichkeit sein (z. B. Kreditkartenzahlung).
- **Titel automatisch, editierbar:** „Umbuchung {Quellkonto} → {Zielkonto}“. Bezeichnung erfüllt Pflicht, ohne zu verlangsamen. Sobald Nutzer Titel editiert, wird er nicht mehr automatisch überschrieben. Wechselt man auf Umbuchung und Titel ist leer, wird automatischer Titel gesetzt; wechselt man zurück, wird ein automatisch gesetzter Titel wieder entfernt.

**Speichern, Speichern & Neu, Undo**

- **„Speichern“ immer aktiv**; Validierung beim Tap, nicht durch Deaktivieren. Bei Erfolg nutzt Buchung alle sichtbaren Defaults.
- Nach normalem Speichern schließt Modal; neue Buchung erscheint oben in der Liste. **Snackbar mit „Rückgängig“** läuft **5 Sekunden** mit Countdown.
- **Undo** soft-deleted die gerade gespeicherte Buchung, entfernt sie überall und stellt Vorschlagsverlauf/Last-Used auf Stand vor Speichern zurück. Kein Papierkorb, kein permanentes Löschen. Bei aktiver Bedienungshilfe (TalkBack/Switch Access) bleibt Undo-Snackbar bis Aktion/Schließen/Verdrängen stehen (Accessibility-Ausnahme, §8).
- **„Speichern & Neu“** als sekundärer Button: speichert aktuelle Buchung, bleibt im Modal; behält Typ, Kategorie, Konto, Zielkonto, Datum; leert Betrag, Bezeichnung, Empfänger, Notiz; Fokus zurück auf Betrag; Inline-Snackbar mit Undo (5 s); Doppelbuchungs-Prüfung gilt auch hier. Ein zweiter Save ersetzt die jeweils letzte Undo-Möglichkeit; keine Undo-Historie für mehrere Buchungen.

**Validierung & Fehlerfälle (Reihenfolge beim Speichern)**

1. **Betrag:** leer, `0`, unparsebar → Inline-Fehler unter Betrag, Fokus zurück ins Betragsfeld.
2. **Bezeichnung:** leer/Whitespace → Inline-Fehler unter Feld, Fokus ins Feld.
3. **Konto:** fehlt (z. B. noch kein Konto) → blockierender Empty State **„Lege zuerst ein Konto an“** mit CTA **„Konto anlegen“**; kein Speichern. Rückkehr aus Kontoanlage wählt neues Konto vor.
4. **Umbuchung:** Ziel fehlt oder = Quelle → Fehler an Nach-Zeile.
5. **Datum:** Zukunft → Fehler (Picker verhindert bereits).
6. **Doppelbuchung:** nach erfolgreicher Validierung, vor Speichern. Heuristik: **gleicher Typ + gleiche normalisierte Bezeichnung + gleicher Betrag + gleiches Datum**, kontounabhängig. Sheet **„Mögliche Doppelbuchung“** mit **„Trotzdem speichern“** und **„Zurück zur Buchung“**; warnen, **nicht blockieren**.
- Fehler inline an Zeile/Feld, nicht als Toast; erster ungültiger Punkt bekommt Fokus; Kategorie-/Konto-/Datumszeilen zusätzlich rot markiert. Keine stillen Auto-Korrekturen.

**Kurzreferenz Entscheidungen**

| Entscheidung | v1 |
|---|---|
| Kategorie | Optional; Last-Used füllt vor; „Ohne Kategorie“ gültig |
| Vorschläge | 2 häufig + 1 zuletzt, dedupliziert, typ-biased, max. 3 |
| Vorschlagsauswahl | übernimmt Typ, Kategorie, Konto, Zielkonto; Betrag/Datum bleiben |
| Typwechsel per Vorschlag | erlaubt, mit Badge |
| Speichern & Neu | an; behält Typ/Kategorie/Konto/Ziel/Datum; leert Betrag/Bezeichnung/Payee/Notiz |
| Doppelbuchung | warnen mit Override; Typ/Bezeichnung/Betrag/Datum |
| Umbuchungstitel | automatisch, editierbar |
| Enter in Bezeichnung | speichert (wenn valide); Doppelbuchungswarnung bleibt davor |
| Undo | 5 s, soft delete, stellt Verlauf/Last-Used wieder her; Accessibility-Ausnahme |
| Fehler | inline + Fokus; kein blockierender Validierungsdialog |
| Kein Konto | blockierender Empty State mit „Konto anlegen“ |
| Eigenes Numpad | nein; System-Numpad, Autofokus |

### 7.4 Buchungsliste, Suche, Filter & Aktionen

**Quelle:** [Ticket 14](issues/14-transaction-list.md), [Ticket 06](issues/06-domain-model.md), [Ticket 10](issues/10-accounts-reconciliation.md), [Ticket 26](issues/26-empty-states-accessibility.md).

**Leitentscheidung:** C · **Kontoauszug** über alle Konten: Tagesgruppen, Monatsabschnitte, kompakte Zeilen mit laufendem Kontostand je Buchung. **Monatssummen sind aus** (keine Einnahmen-/Ausgaben-/Cashflow-Zeile in der Liste); diese Geschichte erzählen Startseite und Monatsbericht. Kein Bulk-Edit, kein Papierkorb.

**Aufbau**

- Ort: Tab **„Buchungen“** (5-Slot-Shell); mittlerer FAB unverändert.
- Kopf: Titel „Buchungen“, lokaler Pill, **Filter-Button** mit Anzahl aktiver Filter, darunter Suchfeld; aktive Filter als entfernbare Chips + **„Alle löschen“**.
- Liste: eine scrollende Papierfläche mit Monatsabschnitten; Monatskopf mit Monat/Jahr + Badge **„laufend“** nur beim aktuellen Monat. Innerhalb Monat Tagesgruppen („Heute · 18. Dezember“, „Gestern · 17. Dezember“, sonst Wochentag + Datum), getrennte gestrichelte Linien.
- Sortierung fest `occurred_at DESC, id DESC`; kein Sortier-/Gruppierungsschalter; Monats-/Tageszuordnung aus lokalem Kalenderdatum.
- Pagination: 50er-Seiten per Infinite Scroll (Keyset), zusätzlich Button **„Weitere 50 laden“** und Footer („50 geladen · Seite 1 · noch mehr verfügbar“ bzw. „Alle X Buchungen geladen“); Tablet optional 100 nach Research 03. Kein Voll-Load. Kein `COUNT(*)` nötig.
- Zeile: links Kategorie-Icon/-Farbe (Umbuchung: Tausch-Icon; Saldenkorrektur: Waage-Icon im warmen Akzent); Bezeichnung (`title`) und darunter Kategorie · Konto bzw. bei Umbuchung **Quellkonto → Zielkonto**, bei Saldenkorrektur nur Konto; rechts Betrag und darunter **laufender Kontostand** (§ unten). Badges: **„Saldenkorrektur“** an Adjustments; **„Archiviert“** auf Zeilen mit archiviertem Konto/Kategorie (ein Badge je Zeile; Feldbezug im Detail); „Ohne Kategorie“ als Text bei `expense`/`income` mit `category_id = null`. Beträge: Ausgabe `−`, Einnahme `+` in Positiv-Grün, Umbuchung ohne Vorzeichen neutral, Saldenkorrektur signiert neutral; tabellarische Ziffern; Farbe nie einziges Unterscheidungsmerkmal.
- Suchfeld: Platzhalter „Bezeichnung, Notiz, Kategorie, Konto“; Lupe, Clear, Spinner; kein Such-Screen; Suchtext ist kein Chip, Feld bleibt sichtbar.

**Suche (FTS5, 250 ms Debounce)**

- Engine: **FTS5** (External Content, `unicode61 remove_diacritics 2`, Prefix-Indizes `2 3`), nicht `LIKE`; Query/Treffer-Join im DB-Isolate. §4.5.
- Felder: Bezeichnung, Empfänger, Notiz, Kategoriename, Quellkonto-Name, Zielkonto-Name; bei Ausgaben/Einnahmen ohne Kategorie greift UI-Text „Ohne Kategorie“. Gelöschte ausgeschlossen.
- Normalisierung: trimmen, in Unicode-Buchstaben/-Ziffern tokenisieren, Tokens `AND`-verknüpfen, jeden Term als FTS-Bareword mit Prefix `*`; Sonderzeichen (`AND`, `OR`, `NOT`, `*`, `"`, `:`) verwerfen, nie roh an `MATCH`. `remove_diacritics` macht Müller ~ Muller; **keine** Transliteration `ü→ue`/`ß→ss`, **keine** Komposita-Teilwortsuche (`mittel` findet nicht `Lebensmittel`) in v1.
- Mindestlänge: **2 Zeichen** (mindestens ein Buchstabe/eine Ziffer); bei 1 Zeichen/Sonderzeichen wird nicht gefiltert + Hinweis.
- Debounce: **250 ms**; Clear sofort; Enter sofort; Escape leert; laufende Suche über Sequence-Token verwerfen.
- Kombination: Suche `AND` aktive Filter; Sortierung bleibt `occurred_at DESC, id DESC`; Pagination derselbe Keyset-Cursor.

**Laufende Kontostände je Buchung (verbindlich)**

- **Definition:** Jede Zeile zeigt den **Kontostand des betroffenen Kontos nach dieser Buchung**; immer aus dem **gesamten nicht gelöschten Ledger** chronologisch `(occurred_at ASC, id ASC)` berechnet — unabhängig von Suche/Filtern. Filter zeigen echte Kontostände, keine Summe der Treffer.
- Deltas: Ausgabe `−amount`, Einnahme `+amount`, Saldenkorrektur `±amount` signiert, Umbuchung Quelle `−amount`/Ziel `+amount`. Anfangsbestand (erste Adjustment) zählt mit; archivierte Konten zählen mit; gelöschte nicht.
- Darstellung: Ausgabe/Einnahme/Saldenkorrektur unter Betrag **`Kontostand <Betrag>`** des eigenen Kontos. Umbuchung ohne Kontofilter: zwei Zeilen **`Quelle <Betrag>`** und **`Ziel <Betrag>`** (jeweils Kontostand nach der Umbuchung). Kontofilter aktiv: genau eine Zeile **`Kontostand <Betrag>`** des gefilterten Kontos nach der Buchung — auch bei Umbuchung die Seite des gefilterten Kontos. Format wie übrige Beträge, ohne `+` bei positiven Kontoständen, mit `−` bei negativen.
- Detail-Sheet: **„Kontostand danach“**; bei Umbuchung **„Kontostand Quellkonto“** und **„Kontostand Zielkonto“**.
- Aktualität: keine gespeicherten Salden/keine Snapshot-Tabelle; nach Bearbeiten/Löschen/Undo/neuer Buchung sofort neu berechnet (auch nach Datumsänderung).
- Performance: pro angezeigter Seite gebündelt (eine Bulk-Query mit Window-Funktion/Präfixsumme über betroffene Konten, kein N+1, Muster §4.6); seitenweise cachen, bei jeder Ledger-Mutation invalidieren; ggf. Background-Isolate. Teilweise Indexnutzung §4.4.

**Filter & Regeln**

Filter-Sheet „Buchungen filtern“ mit vier Gruppen; **eine Auswahl je Dimension**, Dimensionen `AND`-verknüpft, zusätzlich `AND` zur Suche. Jede aktive Dimension = entfernbarer Chip; „Alle löschen“ setzt Filter zurück (Suche bleibt); Filter-Button zeigt Anzahl aktiver Dimensionen.

| Dimension | Optionen | Matching-Regel |
|---|---|---|
| **Zeitraum** | Alle Monate (Default), Dieser Monat, Letzter Monat, Zeitraum wählen | Lokale Kalendergrenzen; `this` = aktueller Monat (laufend), `last` = voller Vormonat; `custom` = inklusiv Von–Bis, `from <= to`, keine Zukunft (`max` heute); ungültig → Inline-Fehler, keine stille Korrektur; voller Monat als Custom-Range zeigt Monatsnamen als Chip |
| **Konto** | Alle Konten, ein Konto (aktive + archivierte mit Badge) | `account_id = ? OR target_account_id = ?`; Umbuchung erscheint bei Quell- und Zielkonto |
| **Kategorie** | Alle Kategorien, eine Kategorie (aktive + archivierte mit Badge), Ohne Kategorie | `category_id = ?`; **Ohne Kategorie** = `type IN ('expense','income') AND category_id IS NULL` (Umbuchungen/Adjustments haben keine Kategorie) |
| **Typ** | Alle Typen, Ausgaben, Einnahmen, Umbuchungen, Saldenkorrekturen | Exakter `type`-Vergleich |

- Default: Alle Monate, kein Konto, keine Kategorie, kein Typ — alle Buchungen, neueste zuerst.
- Archivierte Konten/Kategorien im Filter wählbar und in Liste enthalten, mit Badge; gelöschte ausgeschlossen.
- Filterwechsel: Cursor/Seiten auf Seite 1, Scroll nach oben, laufende Antworten verwerfen; Filter-Sheet bleibt offen, Liste aktualisiert im Hintergrund.
- Drill-downs: Startseite Kategorie → Kategorie + laufender Monat; Monatsbericht Kategorie/Budget → Kategorie + gewählter Monat; „Ohne Kategorie“ → Kategorie `none` + Monat; „Größte Einzelausgaben“ → direkt Detail/Bearbeiten; Startseite „Alle“ → alle Monate ohne Filter. Übergebene Filter erscheinen als Chips und sind entfernbar.
- Kein Betrags-/Payee-/Notiztextfilter, kein „nur Einnahmen/Ausgaben zusammen“, keine Mehrfachauswahl, kein Undo für Filterwechsel, keine gespeicherten Filter.

**Pagination**

- Keyset `ORDER BY occurred_at DESC, id DESC`, Cursor `(occurred_at, id)` mit Row-Value `< (?, ?)`, `LIMIT 50` (Tablet 100) bzw. `LIMIT 51` zum Erkennen weiterer Zeilen. Filter/Suche vor Cursor.
- Seiten anhängen, nicht neu laden; Infinite Scroll bei ≤ ~220 px vor Listenende (`ListView.builder`/Sliver + Prefetch), zusätzlich Button „Weitere 50 laden“ für Accessibility/Desktop; Footer-Skeleton; keine Doppelladung; Sequence-Token verwirft veraltete Antworten.
- Fehler beim Nachladen: geladene Zeilen bleiben; Footer „Weitere Buchungen konnten nicht geladen werden“ + „Erneut versuchen“.

**Detail, Bearbeiten, Löschen**

- **Tap auf Zeile:** Detail-Sheet mit Icon/Typ, Titel, großem Betrag, Badges, Datum, Kategorie/Konten/Empfänger/Notiz (je Typ) und laufendem Kontostand; bei archivierten Konten/Kategorien Feld-Badge.
- **Bearbeiten** im selben Sheet:
  - **Ausgabe/Einnahme:** Bezeichnung (Pflicht, nicht nur Whitespace), Betrag (> 0, Dezimalkomma/-punkt), Datum (nicht Zukunft), Kategorie optional („Ohne Kategorie“; aktive + aktuelle archivierte), Konto (aktive + aktuelles archiviertes), Empfänger/Notiz optional.
  - **Umbuchung:** Bezeichnung, Betrag > 0, Datum, Quell-/Zielkonto (Ziel ≠ Quelle; aktive + aktuelles archiviertes), Notiz; keine Kategorie/kein Empfänger.
  - **Saldenkorrektur:** Titel, Typ, Konto fest; editierbar nur Betrag (signiert, ≠ 0), Datum, Notiz (§7.5); keine Kategorie/kein Empfänger; bei archiviertem Konto gesperrt, bis wiederhergestellt.
  - Inline-Validierung am Feld mit Fokus auf ersten Fehler; Speichern schließt Sheet + „Buchung gespeichert“ (kein Undo für Bearbeiten).
- **Löschen (nur `expense`/`income`/`transfer`):** Swipe nach links legt „Löschen“ frei, ebenso Delete-Button im Detail-Sheet. Soft Delete; Zeile verschwindet sofort; Snackbar **„Buchung gelöscht“** mit **5 s** Countdown + **„Rückgängig“**; Undo stellt Buchung und alle Kontostände wieder her. Zweites Löschen ersetzt letzte Undo-Möglichkeit; kein Papierkorb/Batch-Löschen. Accessibility-Ausnahme §8.
- **Adjustments** (inkl. Anfangsbestand) nicht löschbar: kein Swipe/Delete-Button; Detail erklärt es; auf archivierten Konten read-only.
- **Archivierte Konten/Kategorien:** bleiben sichtbar/markiert; normale Buchungen bearbeitbar/löschbar; aktuelle archivierte Werte bleiben in Auswahl/Darstellung erhalten, nicht neu wählbar.
- **Kein Bulk-Edit/Mehrfachauswahl in v1.**

**Empty States, Fehler, Laden (Liste)**

| Zustand | Verhalten |
|---|---|
| Erster Start / keine Buchungen | zentraler Empty State „Noch keine Buchungen“ + CTA „Erste Buchung erfassen“ (öffnet Erfassung); Such-/Filterkontrolle ausgeblendet |
| Keine Treffer | „Keine Treffer“ mit Suchbegriff-/Filterhinweis, primär „Suche & Filter zurücksetzen“, sekundär „Filter anpassen“; Suchfeld/Chips bleiben sichtbar |
| Ladefehler Liste | „Buchungen konnten nicht geladen werden“ + „Erneut versuchen“; Daten unverändert; Such-/Filterkontrolle ausgeblendet |
| Ladefehler Nachladen | geladene Zeilen bleiben; Footer mit Retry |
| Laden | initiales Skeleton (Monatskopf + Zeilen), Footer-Skeleton beim Nachladen; keine Layoutsprünge; Skeleton erst nach ~150 ms (§8.2) |
| Archivierte Objekte | kein Sonder-Empty-State; Badges in Zeile, Feldbezug im Detail |
| Adjustment im Erfassungs-Empty-State | kein Konto → Erfassung bleibt durch blockierenden Empty State aus §7.3 gesperrt; Liste verweist nur auf „Erste Buchung erfassen“ |

### 7.5 Konten & Saldenabgleich

**Quelle:** [Ticket 10](issues/10-accounts-reconciliation.md), [Ticket 15](issues/15-csv-import-design.md) (IBAN), [Ticket 26](issues/26-empty-states-accessibility.md), [ADR 0001](../../docs/adr/0001-ledger-only-balances.md).

**Kontenmodell & Regeln:** siehe §3.2.1. Kurz: reine Ledger-Container, kein gespeicherter Saldo, keine Sonderlogik für Verbindlichkeiten, Typ `asset`/`liability` nach Anlage unveränderlich, Icon-Set `bank`/`savings`/`cash`/`card`/`loan`/`wallet`/`piggy`/`safe`/`home`/`other`, `sort_order` innerhalb Typgruppe, optionales `iban`, keine Währung/keine Farbe/keine Bank.

**Kontenverwaltung (Mehr → Verwalten → Konten)**

- Abschnitte **Vermögen**, **Verbindlichkeiten** (jeweils nach `sort_order`) und **Archiviert** (alphabetisch); Plus-Button; Tap auf Konto öffnet Detail; Drag-and-drop innerhalb einer aktiven Typgruppe. Als Accessibility-Alternative im Zeilen-Overflow **„Nach oben verschieben“/„Nach unten verschieben“** (nur innerhalb derselben Typgruppe, an den Rändern deaktiviert, neue Position ansagen). Kein Drag zwischen Typgruppen.
- Zeile: Icon (dekorativ), Name, Typ, signierter Saldo, Badge „Archiviert“ wo zutreffend; Touch ≥ 48 dp.
- Empty States: keine Konten → vollflächig „Noch keine Konten“ / „Lege dein erstes Konto an, um Buchungen zu erfassen.“ / CTA „Konto anlegen“, Abschnitte ausgeblendet; nur archivierte Konten → kompakter Hinweis „Keine aktiven Konten“ über Abschnitt „Archiviert“; „+“ bleibt. Fehler: Screen-Fehler „Konten konnten nicht geladen werden“ + „Erneut versuchen“; Skeleton für Header/Zeilen; Archivieren-/Wiederherstellen-Fehler → Zeile bleibt + Inline-Banner + Retry.

**Kontoformular (anlegen/bearbeiten)**

Einstiege: „Mehr → Verwalten → Konten → +“ und blockierender Empty State der Erfassung (§7.3). Formular in einem Schritt:

1. **Name** (Pflicht, inline validiert; getrimmt nicht leer; case-insensitiv eindeutig über alle Konten inkl. archivierter).
2. **Typ** als Segmented Control „Vermögenskonto“ / „Verbindlichkeit“, Default Vermögenskonto; beim Bearbeiten read-only.
3. **Icon** aus kuratiertem Set; Default folgt Typ (`bank` für Vermögen, `card` für Verbindlichkeit), bis der Nutzer ein Icon wählt.
4. **Kontostand** optional, signierter Betrag mit **±-Toggle**; bei Verbindlichkeit Minus vorausgewählt, bei Vermögen Plus. Leer oder 0 = kein Anfangsbestand.
5. **„Gültig ab“** nur sichtbar, wenn Kontostand ≠ 0 eingegeben wurde; Default heute, Vergangenheit erlaubt, Zukunft gesperrt.
6. **IBAN** optional (leer = `null`); Normalisierung (Leerzeichen entfernen, Großbuchstaben), Format/Mod-97, eindeutig über alle Konten inkl. archivierter soweit gesetzt; sichtbar/editierbar im Kontoformular und im Kontodetail; Duplikat = Inline-Fehler.

Speichern legt Konto und ggf. Anfangsbestand **atomar** an: bei Betrag ≠ 0 entsteht Adjustment-Buchung Titel **„Anfangsbestand“**, `amount_cents` = eingegebener signierter Betrag, `occurred_at` = gewähltes Datum `T00:00`, `category_id`/`payee` = `null`. Bei 0/leer keine Buchung, Konto startet bei 0, Datumsfeld gegenstandslos. Anfangsbestand ist die erste Adjustment-Buchung und kann nur bei Anlage erzeugt werden; späterer Startbestand über Saldenabgleich. Wurde die Anlage aus dem Erfassungs-Empty-State geöffnet, kehrt die App nach Speichern dorthin zurück und wählt das neue Konto vor. Fehler: Feldvalidierung inline; Speicherfehler → persistenter Inline-Banner oben + Retry, Eingaben bleiben; Speichern mit Inline-Progress + Doppel-Tap-Sperre.

**Wirkung Anfangsbestand:** zählt ab „gültig ab“ zu Kontostand und Nettovermögen, **nie** zu Einnahmen/Ausgaben/Cashflow/Budget; im Monatsbericht unter „Saldenkorrekturen“.

**Salden & Verbindlichkeiten**

- Kontostand = Summe aller nicht gelöschten Buchungen mit `occurred_at <= t` (Einnahmen + eingehende Umbuchungen − Ausgaben − ausgehende Umbuchungen + signierte Adjustments inkl. Anfangsbestand). Kein gespeicherter Saldo.
- Anzeige überall signiert; Verbindlichkeiten typischerweise negativ, positive Verbindlichkeit = Guthaben; negative Vermögenskonten = Dispo; keine Sperre/keine automatische Vorzeichenumrechnung.
- Kreditkarten-Abbuchung = Ausgabe auf Verbindlichkeitskonto; Ausgleich = Umbuchung Vermögens- → Verbindlichkeitskonto; keine Sondertypen „Kreditkarte“/„Darlehen“. Umbuchungen zwischen allen Konten erlaubt, auch Verbindlichkeit → Verbindlichkeit (z. B. Umschuldung); validiert Quelle/Ziel aktiv, verschieden, Betrag > 0.
- Nettovermögen = Summe aller Kontostände inkl. archivierter Konten.

**Saldenabgleich (Bottom-Sheet, nur aktive Konten)**

1. Anzeige des **berechneten Kontostands am Ende des gewählten Tages** (bei heute: bis jetzt).
2. Eingabe des **tatsächlichen Kontostands** (signiert, ±-Toggle; Verbindlichkeit default negativ).
3. **Datum** Default heute, Vergangenheit erlaubt, Zukunft gesperrt; Datumsänderung berechnet berechneten Saldo für dieses Datum neu.
4. Vorschau **„Differenz: tatsächlich − berechnet“**.
5. Button **„Saldenkorrektur buchen“**.

Verhalten: Differenz 0 → keine Buchung, Hinweis „Keine Differenz“, Sheet schließt. Differenz ≠ 0 → Adjustment-Buchung Titel **„Saldenabgleich“**, `amount_cents` = signierte Differenz, `occurred_at` = gewähltes Datum (heute aktuelle lokale Uhrzeit, Vergangenheit `23:59`), keine Kategorie/kein Payee; danach Snackbar **„Saldenkorrektur gebucht“** mit Aktion **„Bearbeiten“**, **kein Undo**. Mehrere Abgleiche pro Konto/Tag erlaubt; jeder erzeugt eigene Korrektur. Badge „Saldenkorrektur“ in Konto- und globaler Liste; zählt nicht zu Cashflow/Ausgaben/Einnahmen/Budget/Prognose, aber zu Nettovermögen/Vermögensdelta; Monatsbericht weist sie separat aus. Abgleich ändert nie Anfangsbestand und legt keine Kategorie an.

**Anfangsbestand & Saldenkorrekturen bearbeiten**

- Editierbar: **Betrag** (signiert, ±-Toggle, ≠ 0), **Datum** (nicht Zukunft), **Notiz**.
- Fest: Titel („Anfangsbestand“ bzw. „Saldenabgleich“), Typ `adjustment`, Konto; `category_id`/`payee` = `null`. Nicht auf anderes Konto verschiebbar, nicht in anderen Typ wandelbar, **nicht löschbar**, nicht auf 0 editierbar. Kein Papierkorb/Undo für Adjustments.
- Bearbeitung über Kontodetail und globale Buchungsliste; Standard-Bearbeiten-Formular blendet Kategorie/Payee aus und zeigt feste Felder read-only.
- Änderungen wirken sofort auf Kontostand, Nettovermögen, Reports, Prognose-Anker; keine Audit-Timestamps/Historie (bewusst, [ADR 0001](../../docs/adr/0001-ledger-only-balances.md)).
- Auf archivierten Konten sind Adjustments read-only, bis Konto wiederhergestellt ist.

**Archivierung & Lebenszyklus**

- Archivieren bei jedem Saldo erlaubt; bei Saldo ≠ 0 Bestätigungsdialog mit Warnung: Konto bleibt im Nettovermögen/in Historie, verschwindet aber aus aktiver Verwaltung/Pickern.
- Wirkung: aus Startseite, aktiver Kontenliste, Erfassungs-Pickern, Umbuchungszielen, CSV-Zielen und neuen Recurring-Buchungen ausgeschlossen; Detail finanziell read-only (keine neuen Buchungen, kein Saldenabgleich, Adjustments gesperrt); Name, Icon und IBAN bleiben editierbar; Buchungen bleiben in globaler Liste/Reports sichtbar und als archiviert markiert; Nettovermögen/Reports zählen weiter; Archivieren ändert keinen Saldo.
- Wiederherstellen möglich; Konto kehrt an seine `sort_order`-Position; Name bleibt global eindeutig. Kein Hard Delete außer Data Reset.
- Archivieren eines Kontos (Quelle/Ziel) pausiert betroffene aktive Recurring-Regeln automatisch (§11.4).

**Kontodetail**

- Kopf: Icon, Name, Typ-Label, großer signierter Kontostand, Badge „Archiviert“ falls zutreffend.
- Primäraktion **„Saldo abgleichen“** (nicht bei archivierten Konten).
- Overflow: **„Bearbeiten“** (Name, Icon, IBAN; Typ read-only), bei aktiven Konten **„Archivieren“**, bei archivierten **„Wiederherstellen“**.
- Buchungsliste des Kontos: nach Monat gruppiert, neueste zuerst, Keyset-Pagination; Anfangsbestand/Saldenkorrekturen mit Badge. Tap auf normale Buchung → Standard-Bearbeiten-Flow (§7.4); Tap auf Adjustment → eingeschränktes Adjustment-Formular.
- Keine eigene Suche, keine Filter, kein Chart im Kontodetail.
- Empty State: aktives Konto ohne Buchungen → Sektion „Noch keine Buchungen“ / „Buchungen auf diesem Konto erscheinen hier.“ / CTA **„Buchung erfassen“** (öffnet Erfassung mit diesem Konto vorausgewählt); archiviertes Konto → kompakter Hinweis ohne CTA. Kopf/Aktionen bleiben bei Sektionsfehler erhalten; Konto nicht ladbar → Screen-Fehler + Retry oder „Nicht gefunden“.

**Default-Konto & Onboarding-Schnittstelle**

- Keine vorangelegten Konten/Demo-Konten/Demo-Buchungen. Ohne Konto führt App zur Kontoanlage; Erfassung zeigt blockierenden Empty State (§7.3).
- Default-Konto pro Buchungstyp = zuletzt genutztes aktives Konto aus jüngster nicht gelöschter Buchung dieses Typs; Fallback zuletzt genutztes aktives Konto insgesamt → erstes aktives Konto nach `sort_order` → Empty State. Kein separates Standardkonto-Setting, kein `last_used`-Feld.
- Umbuchung mit nur einem aktiven Konto: Zielkonto-Sheet zeigt „Weiteres Konto anlegen“; Speichern blockiert.

### 7.6 Kategorienverwaltung

**Quelle:** [Ticket 06](issues/06-domain-model.md), [Ticket 26](issues/26-empty-states-accessibility.md), [Ticket 25](issues/25-onboarding-default-data.md).

- Ort: **Mehr → Verwalten → Kategorien**. Abschnitte **Aktiv** und **Archiviert**, alphabetisch (deutsch); Zeile mit Icon/Farbe (dekorativ), Name, Badge „Archiviert“; „+“ legt an, Tap bearbeitet; Overflow **„Archivieren“** (Bestätigungsdialog nennt Anzahl automatisch pausierter Recurring-Regeln laut §11.4) bzw. **„Wiederherstellen“**; **kein Löschen**, kein Drag-and-drop.
- Kategorieformular: **Name** (Pflicht, getrimmt nicht leer, case-insensitiv eindeutig über alle inkl. archivierter; Inline-Fehler), **Icon** (kuratiertes Material-Symbol-Set, Default `category`), **Farbe** (feste Palette aus §5, Default erste Palettenfarbe; Auswahl mit Namen/Checkmark/ausgewähltem Zustand), **kein Typfeld**, keine freie Farbwahl/kein Hex-Feld. Speicherfehler → Banner + Retry, Eingaben bleiben.
- Empty States: keine Kategorien → vollflächig „Noch keine Kategorien“ / „Kategorien ordnen Ausgaben und Einnahmen.“ / CTA „Kategorie anlegen“; nur archivierte → kompakter Hinweis „Keine aktiven Kategorien“ + Archiviert-Abschnitt; Fehler „Kategorien konnten nicht geladen werden“ + Retry; Archivieren/Wiederherstellen-Fehler → Zeile bleibt + Inline-Banner + Retry.
- Archiv-Effekte: bleibt auf historischen Buchungen/Reports, verschwindet aus Pickern/Budget-Neuanlagen, bestehende Budgets bleiben sichtbar/editierbar/löschbar mit Badge „Archiviert“; pausiert betroffene Recurring-Regeln automatisch; Wiederherstellen stellt Wählbarkeit wieder her, setzt Regeln nicht automatisch fort.
- 16 Standardkategorien aus §7.1 werden nur beim Onboarding-Abschluss gesät.

### 7.7 Budgetverwaltung

**Quelle:** [Ticket 11](issues/11-budget-model.md), [Ticket 26](issues/26-empty-states-accessibility.md), [ADR 0006](../../docs/adr/0006-standing-category-budgets.md).

- Ort: **Mehr → Verwalten → Budgets**; „Alle“ auf der Startseite öffnet denselben Screen. **Kein Monatsselektor.**
- Liste: Kategorien mit aktivem Budget; pro Zeile Kategorie, Betrag, laufender Monatsverbrauch (Ist), Verbleibend (Budget − Ist), Prozent (kaufmännisch gerundet, ganzzahlig, ≥ 0/negativ erlaubt). Tippen = bearbeiten; Overflow = löschen. Sortierung alphabetisch nach Kategoriename (deutsch). Archivierte Kategorien mit aktivem Budget sichtbar mit Badge „Archiviert“, Betrag editierbar/löschbar, keine Neuanlage.
- **„Budget hinzufügen“:** Bottom-Sheet mit Kategorie-Picker (alle aktiven Kategorien ohne aktives Budget) und Betrag (> 0). Kein Mehrfach-/Bulk-Setup, keine prozentuale Sammelanpassung, keine „aus Vormonaten übernehmen“-Aktion.
- **Bearbeiten:** nur `amount_cents` (> 0), Kategorie fixed; falsche Kategorie = löschen + neu anlegen. Änderung gilt ab laufendem Monat: existiert aktive Version für aktuellen Monat, Betrag aktualisieren, sonst neue Version `effective_month = aktueller Monat`. Keine rückwirkende Änderung.
- **Löschen:** sofort, ohne Bestätigungsdialog und ohne Undo; soft-deleted alle Versionen der Kategorie; Zeile verschwindet; Erfolg einmal per LiveRegion „Budget gelöscht“; Neuanlage derselben Kategorie im selben Monat möglich.
- **Prozent/Darstellung:** `Ist / Budget × 100` gerundet; Über-Budget nur im warmen Akzent (`accent-text` für Text, `Accent` für Balken), normale Budgets Primary-Grün; keine Ampel, kein Rollover, keine Hochrechnung; negativ erlaubt, kein Clamping.
- **Empty/Blocked States:** keine Budgets → vollflächig „Noch keine Budgets“ / „Lege einen Betrag pro Kategorie fest – der Verbrauch wird monatlich neu berechnet.“ / CTA „Budget hinzufügen“; Hinzufügen ohne freie Kategorie → Inline-Hinweis „Alle aktiven Kategorien haben bereits ein Budget“, Betragsfeld deaktiviert, nur Schließen; keine aktive Kategorie → „Keine aktiven Kategorien“ + Textlink „Kategorien verwalten“ (schließt Sheet, navigiert); Speicher-/Löschfehler → Banner + Retry, Eingaben/Zeile bleiben.
- **Startseite:** Budgets inline in Kategorien (§7.2), keine separate Budgetsektion; Top 6 + budgetierte, max. 10 Zeilen; archivierte Kategorien mit Budget sichtbar mit Badge; Tap auf Budgetzeile öffnet gefilterte Buchungsliste (Kategorie + laufender Monat), nicht den Editor; bearbeitet wird in der Verwaltung.
- **Monatsbericht:** Budgetsektion nur wenn mindestens eine aktive Version für gewählten Monat effektiv; alle Kategorien mit effektiver Version (auch Ist 0, auch archiviert mit Badge „Archiviert“; neu in genau diesem Monat mit Badge „neu“), Werte Budget/Ist/Rest/Prozent/Vormonat (= Ist des Vormonats, nicht dessen Budget), Sortierung nach Ist absteigend, Tie Kategoriename; Tap → gefilterte Buchungsliste (Kategorie + Monat). Kein Rollover/keine Hochrechnung/keine Prognose in der Budgetsektion.
- **Lifecycle-Sonderfälle:** Kategorie archivieren → bestehendes Budget bleibt sichtbar/editierbar/löschbar, keine Neuanlage; Kategorie umbenennen → Budget folgt ID, aktueller Name überall; Budget löschen → alle Versionen soft-deleted, überall weg, Neuanlage startet frisch im aktuellen Monat; nur Einnahmen in Kategorie → Budget erlaubt, Ist negativ, Prozent negativ, Balken leer; „Ohne Kategorie“ → kein Budget; keine Standardbudgets; keine Zukunftsmonate/geplante Änderungen; alle Budgetversionen im Backup; CSV/Recurring ändern nur Verbrauch.

### 7.8 Auswertungen & Monatsbericht

**Quelle:** [Ticket 13](issues/13-monthly-report.md), [Ticket 06](issues/06-domain-model.md), [Ticket 10](issues/10-accounts-reconciliation.md), [Ticket 11](issues/11-budget-model.md), [Ticket 26](issues/26-empty-states-accessibility.md).

**Leitentscheidung:** **A · Erzählung** für **abgeschlossene Kalendermonate**; ruhiger, vollständiger Rückblick: Cashflow → Kategorien → Budgets → Vermögen mit Prognose → größte Einzelausgaben. Kein Phasen-Hero, keine Ampel, kein manueller Prognose-Input, keine Unter-Tabs.

**Einstieg & Navigation**

- Tab **Auswertungen**: statischer Einstieg mit Aktion **„Monatsbericht“**; kein eigener Lade-/Fehlerzustand. Der Bericht ist eigenständiger scrollbarer Screen ohne Unter-Tabs.
- Standardmonat: **letzter abgeschlossener Kalendermonat** (nie der laufende).
- Monatswechsel: Chevron links/rechts (ein Monat), Tap auf Monatstitel öffnet Monatspicker-Sheet mit Monatsraster. **Laufender Monat ist als „laufend“ deaktiviert/nicht auswählbar**; zukünftige Monate werden nicht angeboten. Verfügbarer Bereich: erster Monat mit einem Ledger-Eintrag (inkl. Anfangsbestand/Adjustment) bis letzter abgeschlossener Monat; Lücken innerhalb des Bereichs bleiben als leere Monate auswählbar. Ohne Ledger-Eintrag öffnet Bericht letzten abgeschlossenen Monat mit leeren Zuständen; Picker bietet nur diesen Monat. Monatswechsel setzt Scroll an den Anfang, Bericht wird neu berechnet.
- **Titel:** Screen-Titel = Monat (z. B. „November 2026“), Kopf „Monatsbericht · abgeschlossen“; UI verwendet durchgängig **Monatsbericht**, nicht „Monatsrückblick“.

**Aufbau**

| # | Sektion | Inhalt |
|---|---|---|
| 1 | Kopf / Monatswahl | „Monatsbericht · abgeschlossen“, Monatstitel, Chevrons, Monatspicker, lokaler Badge |
| 2 | **Cashflow** | Cashflow-Hero, Sparquote, Vergleich voller Vormonat; Zeilen Einnahmen, Ausgaben, Cashflow |
| 3 | **Kategorien** | Netto je Kategorie (Ausgaben − Einnahmen), alle Kategorien mit Aktivität, Vergleich voller Vormonat, eigener Einnahmen-Block, inkl. „Ohne Kategorie“ |
| 4 | **Budgets** | Nur effektive Budgets des Monats; Budget, Ist, Rest, Prozent, Vormonat; neutral |
| 5 | **Vermögen** | Nettovermögen Anfang/Ende, Delta, Saldenkorrekturen (falls ≠ 0), 12-Monats-Trend, Prognose als gestrichelte Linie |
| 6 | **Größte Ausgaben** | Top 5 Einzelausgaben des Monats (Anhang, gewählt) |

**Cashflow**

- Periode lokaler Kalendermonat `[Monatsanfang 00:00, Folgemonat 00:00)` auf `occurred_at`; gelöschte ausgeschlossen.
- `Cashflow = Einnahmen − Ausgaben` (brutto nach Buchungstyp; Erstattungen zählen als Einnahmen; Transfers/Adjustments ausgeschlossen).
- `Sparquote = Cashflow / Einnahmen × 100`, eine Nachkommastelle, deutsches Komma; nur bei Einnahmen > 0, sonst „—“ mit Hinweis „Sparquote —“; negative Sparquote erlaubt.
- Vergleich immer **voller Vormonat** (nicht gleicher Zeitraum): Prozent = `(Ist − Vormonat) / |Vormonat| × 100`, eine Nachkommastelle; bei Vormonat 0: „neu“ (wenn Ist ≠ 0) bzw. „0 %“; ohne Vormonat „—“ und „Kein Vormonat“; leerer Monat: keine „−100 %“-Werte, sondern „—“.
- Darstellung: großer Cashflow (positiv Primary, negativ Negative, 0 neutral), Sparquote-Pill inkl. Veränderung in Prozentpunkten zum Vormonat (wenn beide Quoten definiert), Vergleich vs. Vormonat; darunter Zeilen Einnahmen, Ausgaben, Cashflow mit Vorzeichen/Vergleich. Kein Phasen-Hero; auch ohne Einnahmen wird negativer Cashflow direkt gezeigt.

**Kategorien**

- Netto je Kategorie = Ausgaben − Einnahmen der Kategorie im Monat; Transfers/Adjustments/gelöschte ausgeschlossen; Kategorien untypisiert.
- Umfang: **alle** Kategorien mit Aktivität im Monat (Ausgaben > 0 oder Einnahmen > 0), inkl. **„Ohne Kategorie“** (`category_id = null`). Kein Top-N-Cutoff, kein 3-Monats-Durchschnitt, keine Ausblendung kleiner Kategorien.
- Reihenfolge: Netto-Ausgaben absteigend, Tie Kategoriename aufsteigend (deutsch).
- **Einnahmen-Block:** Kategorien mit Netto **< 0** (Einnahmenüberschuss, z. B. Gehalt/Erstattungen) stehen nach den Ausgabenkategorien in einem eigenen abgesetzten Block „Einnahmen“. Netto = 0 bleibt in der Ausgabenliste. Negative Beträge mit Minus in Grün.
- Zeile: Kategorie-Icon/-Farbe, Name, Netto-Betrag, horizontaler Balken relativ zur größten positiven Netto-Kategorie des Monats, darunter Vormonats-Netto und Veränderung; bei Kategorien mit Einnahmen zusätzlich Aufteilung (z. B. „84,00 € Ausgaben · 112,50 € Einnahmen“).
- Vormonatsvergleich: voller Vormonat; bei beiden Seiten positiv relative Veränderung, sonst nur Vormonatsbetrag; ohne Vormonat „—“; war Kategorie im Vormonat nicht aktiv, „Okt. —“ ohne Delta.
- Archivierte Kategorien mit Aktivität erscheinen mit aktuellem Namen; **kein** „Archiviert“-Badge in der Kategoriezeile (Badge nur in Budgetzeile).
- Tap auf Zeile → gefilterte Buchungsliste (Kategorie + gewählter Monat; „Ohne Kategorie“ = `category_id = null`). Leer: Hinweis „Keine Kategorien mit Aktivität“; Sektion bleibt sichtbar.

**Budgets**

- Render-Bedingung: Sektion nur, wenn für gewählten Monat mindestens eine aktive Budgetversion effektiv ist (`effective_month <= Monat`, nicht gelöscht); sonst Sektion vollständig weglassen.
- Zeilen: alle Kategorien mit in diesem Monat effektiver Version — auch Ist = 0 und auch archivierte Kategorien (Badge **„Archiviert“**); ein in genau diesem Monat neu wirksames Budget trägt Badge **„neu“**.
- Werte: Budget = jüngste aktive Version mit `effective_month <= Monat`; Ist = Netto-Verbrauch der Kategorie im Monat (negativ erlaubt); `Rest = Budget − Ist` (negativ = über Budget); `Prozent = round_half_away_from_zero(Ist / Budget × 100)` ganzzahlig (negativ erlaubt, kein Clamping); `Vormonat` = Ist des Vormonats, nicht dessen Budget; ohne Vormonat „—“.
- Sortierung: nach Ist absteigend, Tie Kategoriename aufsteigend.
- Darstellung: Budget, Ist/Budget, Balken (0–100 %, bei Über-Budget voll und im warmen Akzent), Prozent, „übrig“/„über“, Vormonat; Über-Budget nur warmer Akzent (`accent-text`/`Accent`), sonst Primary-Grün; keine Ampel, kein Rollover, keine Hochrechnung. Bei negativem Ist (Erstattungsüberschuss) Balken leer, Prozent negativ, „übrig“ > Budget.
- Tap auf Zeile → gefilterte Buchungsliste (Kategorie + Monat). Leerer Monat: Budgets bleiben mit Ist 0 sichtbar.

**Vermögen, Trend & Prognose**

- Nettovermögen = Summe aller Kontostände inkl. archivierter Konten; Verbindlichkeiten negativ; Vorzeichen wie Ledger; kein Konto-Detail im Bericht.
- `Anfang` = Nettovermögen mit `occurred_at < Monatsanfang`; `Ende` = mit `occurred_at < Folgemonat` (da keine Zukunftsbuchungen = Stand inkl. aller bis Monatsende); `Vermögensdelta = Ende − Anfang`.
- `Saldenkorrekturen` = Summe aller `adjustment`-Buchungen im Monat (signiert; Anfangsbestand ist Adjustment und zählt hier hinein). Es gilt `Vermögensdelta = Cashflow + Saldenkorrekturen`. Anzeige nur wenn Summe ≠ 0 (auch negative), inkl. Rechnung `Cashflow + Saldenkorrekturen = Vermögensdelta`; bei 0 weglassen.
- **12-Monats-Trend:** Nettovermögen am Monatsende der letzten 12 abgeschlossenen Monate bis einschließlich gewähltem Monat als Linie; bei kürzerer Historie weniger Punkte; Y-Achse schließt 0 ein, wenn Vermögen negativ ist; negatives Nettovermögen/Verbindlichkeiten sind normale signierte Werte.
- **Prognose (unverändert Ticket 06/13):** Grundlage sind die letzten **bis zu 6** abgeschlossenen Monate bis einschließlich gewähltem Monat. Monate ohne Buchungen im Verlauf zählen mit Cashflow 0; Monate vor dem ersten Ledger-Eintrag nicht. `Prognose-Cashflow = Median` der monatlichen Cashflows dieser Monate (bei gerader Anzahl arithmetisches Mittel der beiden mittleren, auf Cent gerundet); Transfers/Saldenkorrekturen zählen nicht hinein, Erstattungen als Einnahmen. `Anker = Nettovermögen am Ende des gewählten Monats` (inkl. Saldenkorrekturen). `Prognosepunkt n = Anker + Median × n` für `n = 1..12` (Punktwert, keine Zinseszins-/Wachstumsannahme, kein manueller Input). Unter 3 abgeschlossenen Monaten keine Prognose; bei 3–5 Monaten rechnen, aber als **„vorläufig“** kennzeichnen.
- Darstellung: gestrichelte Linie im warmen Akzent als Fortsetzung ab Anker (Legende „Verlauf“ / „Prognose“), Markierung gewählter Monat, Endwert mit Monat + Wert (z. B. „Nov 27: 29.660,42 €“). Unter Chart Prognose-Hinweis mit Median, Anzahl Monate und „vorläufig“ bzw. konkretem Grund bei zu wenig Daten. Info-Button öffnet Methoden-Sheet mit Methode, verwendeten Monaten/Cashflows, Median, Anker, Ausschlüssen, Status (verfügbar/vorläufig/keine Prognose).
- Nicht gespeichert; bei jedem Berichtsaufruf/Monatswechsel neu berechnet; Änderungen an Buchungen/Adjustments wirken sofort.

**Größte Einzelausgaben (Anhang)**

- Bis zu 5 einzelne `expense`-Buchungen des Monats, nicht gelöscht; auch auf archivierten Konten/Kategorien. Keine Einnahmen, Transfers, Adjustments.
- Sortierung `amount_cents` absteigend, Tie `occurred_at` absteigend, Tie `id` absteigend.
- Zeile: Datum (Tag.Monat.), Titel, Kategorie (oder „Ohne Kategorie“), negativer Betrag. Kein eigenes Payee-/Top-Bezeichnungen-Modul.
- Tap → Detail/Bearbeiten (§7.4). Leer: Hinweis „Keine Einzelbuchungen“ (bzw. Sektionshinweis), kein Absturz.

**Edge Cases**

| Fall | Verhalten |
|---|---|
| Erster Monat / kein Vormonat | Vergleiche „—“/„Kein Vormonat“; Kategorien-Vormonat „—“; Budget-Vormonat „—“; Prognose noch nicht verfügbar (Grund im Sheet); Chart mit einem Punkt/Hinweis „Erster Monat · noch kein Verlauf“ |
| 3–5 Monate Historie | Prognose vorhanden, überall „vorläufig“; Chart zeigt vorhandene Monate |
| Unter 3 Monaten | Keine Prognose/gestrichelte Linie; Hinweis „Noch keine Prognose · X von mindestens 3 abgeschlossenen Monaten“ |
| Keine Budgets | Budgetsektion wird nicht gerendert |
| Budgets, aber kein Verbrauch | Zeilen mit Ist 0, 0 %, Rest = Budget; Sektion bleibt sichtbar |
| Leerer Monat | Cashflow 0, Sparquote „—“ (sofern keine Einnahmen), Kategorien-Hinweis, Budgets bleiben (Ist 0), Vermögen Ende = Anfang/Delta 0, größte Ausgaben leer, Vergleiche „—“ statt „−100 %“; Monat zählt für Prognose mit Cashflow 0 |
| Negatives Nettovermögen | Normal signierter Wert; Chart unter 0 mit Nulllinie; Prognose ab negativem Anker |
| Verbindlichkeiten | Im Nettovermögen negativ enthalten; keine Sonderlogik/Kontenliste im Bericht |
| Archivierte Konten | Zählen in Nettovermögen/Historie mit; keine eigene Anzeige im Bericht |
| Archivierte Kategorien | Mit Aktivität im Kategorieblock unter aktuellem Namen; in Budgetzeile Badge „Archiviert“; keine Neuanlage |
| Saldenkorrekturen ≠ 0 | Separat ausgewiesen, Delta ≠ Cashflow, Rechnung geht auf; nicht im Prognose-Median, aber im Anker |
| Negatives Budget-Ist | Prozent negativ, Rest > Budget, Balken leer; kein Clamping |
| Einnahmen = 0 im abgeschlossenen Monat | Cashflow negativ (falls Ausgaben), Sparquote „—“ (nie geschätzt); kein Phasen-Hero |
| Erstattung | Zählt als Einnahme; kann Kategorie-Netto negativ machen → Einnahmen-Block; mindert Cashflow |
| Zahlreiche/überlange Kategorien/Titel | Zeilen mit Ellipsis; alle Kategorien erreichbar per Scroll, kein Top-N-Cutoff |

**Performance & Accessibility**

- Ziel **< 300 ms** für Monatsbericht bei 50k/10 Jahren; kein Voll-Load/keine Summary-Tabelle; Queries: Cashflow/Einnahmen/Ausgaben + Vormonat (Range `occurred_at`), Kategorie-Aggregate (Gruppe `category_id`, Typ) + Vormonat, effektive Budgetversionen + Ist, Nettovermögens-Snapshots Anfang + 12 Monatsenden (kumulative/wenige indizierte Range-Summen), Prognose-Cashflows letzte bis zu 6 Monate + Median/12 Punkte in Dart, Top 5 (`type='expense'`, Sortierung `amount_cents DESC LIMIT 5`; optional Index `(occurred_at, type)` prüfen). Ergebnis pro Monat im Speicher cachen, bei Datenänderungen invalidieren; bei Bedarf Background-Isolate.
- Tokens §5; Light/Dark; tabellarische Ziffern; Touch ≥ 48 dp; Monatspicker/Info-Buttons/Zeilen mit klaren Labels. Informationen nicht nur über Farbe (Vorzeichen, „übrig“/„über“, Prozent, Badges, Legenden). Chart mit zugänglicher Zusammenfassung (Anfang, Ende, Delta, Prognose) und alle Zahlen zusätzlich als Text; Methoden-Sheet mit Fokusführung, schließbar per Button/Backdrop/Escape; keine essenziellen Animationen, Reduced Motion respektieren.

### 7.9 Darstellung & Einstellungsverhalten

- **Darstellung:** Design **System · Hell · Dunkel** (Default System), Textgröße **Standard · Groß · Sehr groß** (1,0 / 1,12 / 1,24), Infozeile **„Farbschema Saldovo Grün · fest“** (nicht wählbar). Änderungen wirken sofort und werden persistiert; Schreibfehler → vorherige Auswahl wiederherstellen + Inline-Banner + Retry. Segmented Controls als Auswahlgruppe mit ausgewähltem Zustand zugänglich. Kein eigenes Farbschema/Dynamic Color.
- **Mehr:** statische Navigation sofort (kein Ladezustand); alle Einträge mit Icon + Text + Rolle; keine Hover-only-Aktionen; fehlende Statuswerte „—“; Karten bleiben bedienbar.
- **„Über“, Lizenzen, Datenschutz, Diagnose:** §8.6.

---

## 8. Zustände, Fehlerbehandlung & Accessibility

**Quelle:** [Ticket 26](issues/26-empty-states-accessibility.md), [Ticket 07](issues/07-architecture-testing.md), [Ticket 08](issues/08-design-system-navigation.md), [ADR 0004](../../docs/adr/0004-no-telemetry-ever.md).

**Leitentscheidung:** Die App bleibt auch in leeren, ladenden und fehlerhaften Zuständen ruhig, lokal und ehrlich. Kein Zustand endet in einem endlosen Spinner, einem rohen technischen Fehler oder einer Sackgasse; jeder Fehler nennt auf Deutsch, was nicht ging und was der nächste Schritt ist, und lässt vorhandene Daten unverändert. Accessibility ist eine Eigenschaft aller Screens, keine Nachrüstung.

### 8.1 Empty-State-System

- **Gemeinsamer `EmptyState`-Baustein:** dezentes Symbol (dekorativ, aus Semantik ausgeschlossen), kurzer Titel, ein Erklärungssatz, optional genau **eine** primäre CTA (Verb + Objekt) und höchstens **ein** sekundärer Textlink. Keine Illustrationen, Emojis oder Marketingtöne.
- **Drei Ausprägungen:**
  1. **Vollflächig/zentral** in leeren Hauptscreens (Konten, Kategorien, Budgets, Wiederkehrende, ggf. Importverlauf): großzügiger Abstand, klare CTA, sofern sinnvolle Aktion existiert.
  2. **Kompakt inline** in Sektionen eines bestehenden Screens (z. B. Buchungsliste im Kontodetail, Batch-Probleme, Verlauf ohne Batches): kein großes Icon-Layout, kein Layoutsprung.
  3. **Reiner Hinweis ohne CTA**, wenn keine sinnvolle Aktion existiert oder Hauptaktion bereits sichtbar ist (z. B. alle Kategorien archiviert, keine Logeinträge, Verlauf leer bei sichtbarer Kopfaktion).
- Kein Empty State als Fehlerersatz: Fehlerzustände sind eigene Zustände mit Ursache + Retry (§8.3); Empty States beschreiben nur „es gibt noch nichts“.
- Suche/Filter ohne Treffer bleiben beim Muster aus §7.4 („Keine Treffer“ + „Suche & Filter zurücksetzen“).
- Blockierte Formulare (z. B. Budget ohne aktive Kategorie) zeigen keinen großen Empty State, sondern Inline-Hinweis mit Textlink zum Blocker-Ort (z. B. „Kategorien verwalten“).
- Farbe trägt nie allein Bedeutung; Empty-State-Symbol ist rein dekorativ, Status/CTAs sind Text.

### 8.2 Ladezustände & Skeletons

- **Quelle:** lokale DB-Streams/Queries sind Wahrheit; **kein Pull-to-Refresh** nötig; Aktualisierungen nach Datenänderungen erscheinen reaktiv.
- **Kein Flackern:** beim ersten Laden eines Screens/Abschnitts erscheint ein strukturgleiches Skeleton (Zeilen/Header wie Zielinhalt) erst, wenn Laden länger als **~150 ms** dauert. Schnelle lokale Queries zeigen keinen Spinner.
- **Aktualisieren ohne Sprung:** bei Filter-, Monats- oder Datenwechsel bleiben vorhandene Inhalte stehen, bis neue Daten da sind; kein Layoutsprung, optional dezenter Fortschrittsindikator; alte Daten werden nicht kurz geleert.
- **Kurze Schreiboperationen** (Speichern, Löschen, Archivieren, Umschalten): Inline-Progress im auslösenden Button/Control; Doppel-Tap/Sperre verhindern; Eingaben bleiben erhalten.
- **Lange Operationen:** bestimmter Fortschritt mit Phase/Zähler wo möglich:
  - CSV: Parsen/Erkennen „Datei wird gelesen…“; Vollvalidierung „Zeilen werden geprüft… X von Y“; Commit „X von Y Zeilen importiert“ (Abbruch nur vor Commit, §10).
  - Backup: „Verschlüsseln…“, „Datei vorbereiten…“ (Abbruch vor Share/SAF möglich).
  - Restore: „Backup wird geprüft…“, Entschlüsseln/Validieren (Abbruch vor Staging/Swap möglich), Swap blockierend nicht abbrechbar.
  - Data Reset: blockierender Fortschritt, nicht abbrechbar.
- **Kein endloser Spinner:** jeder Ladezustand endet in Inhalt, Empty State oder Fehler mit Retry; Fehler werden nie als dauerhaftes Laden getarnt.
- **Reduced Motion:** Skeletons statisch (kein Shimmer); Fortschritt bleibt als Text/Wert verständlich.

### 8.3 Fehlerhierarchie, Meldungen & Retry

Vier verbindliche Ebenen:

1. **Feld-/Eingabefehler:** inline am Feld/der Zeile, Text + Icon (nicht nur rot), Fokus auf ersten Fehler, per TalkBack angekündigt/mit Feld verknüpft. Validierung beim Tap; Primärbutton bleibt aktiv (kein Deaktivieren als Validierungsersatz).
2. **Schreibfehler mit unverändertem Formular** (Speichern, Löschen, Archivieren, Budget löschen usw.): Sheet/Formular bleibt offen, Eingaben bleiben; **persistenter Inline-Banner** oben mit konkreter Meldung und **„Erneut versuchen“** – kein verschwindender Toast; Daten unverändert.
3. **Lade-/Lesefehler eines Screens/Abschnitts:** Shell bleibt bedienbar; betroffener Screen/Abschnitt zeigt Inline-Fehlzustand („… konnten nicht geladen werden“) mit **„Erneut versuchen“**. Bei Fehlern nur beim Nachladen bleiben vorhandene Zeilen stehen (Footer-Retry). Kein Vollbild-Crash/Datenverlust.
4. **App-weite/blockierende Fehler** (Bootstrap/DB, Speicher voll bei kritischem Schreibvorgang, fehlgeschlagener Restore-Swap/Reset): Vollbild-Fehlerseite **ohne Finanzdaten**, verständliche Erklärung, **„Erneut versuchen“** und ggf. erlaubte Folgeaktionen (Speicher freigeben, Diagnose, App neu starten). Destruktive Optionen nur, wo §8.5/§9 sie ausdrücklich erlauben.

Zusätzliche Regeln:

- **Snackbars** nur für Erfolg, Undo und neutrale Statusmeldungen – nie als einzige Fehleranzeige.
- **Typisierte Fehler:** `AppFailure`-Hierarchie (`ValidationFailure`, `NotFoundFailure`, `CryptoFailure`, `ImportFailure`, `StorageFailure`; sealed, an Repository-/Service-Grenzen geworfen, von `AsyncValue` getragen) wird zentral auf Deutsch gemappt. Keine SQL-Fragmente, Stacktraces, Dateipfade, technischen IDs oder Finanzwerte in Nutzertexten; unerwartete Fehler zeigen generischen Text („Etwas ist schiefgelaufen. Bitte versuche es erneut.“) und schreiben technische Details ohne Finanzdaten ins Log ([ADR 0004](../../docs/adr/0004-no-telemetry-ever.md)).
- **Retry ist idempotent:** wiederholt genau die fehlgeschlagene Operation, ohne Doppelbuchung/-import/-seed/-konto; Fehler vor Commit/Swap lassen Live-Daten unverändert; `failed`-Batches werden protokolliert (§10).
- **Meldungsform:** kurzer Titel + ein Satz, was nicht geändert wurde + Handlungsangebot. Keine Schuldzuweisung, kein „Unbekannter Fehler“ ohne Retry-Möglichkeit.

### 8.4 Speicher voll

- Bei `SQLITE_FULL`/ENOSPC wird die aktive Transaktion sauber zurückgerollt; nichts wird halb geschrieben.
- UI zeigt deutschen Fehler **„Speicher voll“** mit Hinweis, dass **nichts gespeichert** wurde, konkreten Schritten (Gerätespeicher freigeben) und **„Erneut versuchen“** nach dem Freigeben.
- **Vorabprüfung:** vor großen Operationen (CSV-Import, Backup-Export, Restore) frühe Speicherplatz-Vorprüfung mit konservativer Schätzung (Dateigröße, dekomprimierte Größe, Temp-Kopie) und Blockade **vor** Beginn; Limits aus §9/§10.
- **Aufräumen:** App-interne Cache-/Backup-Temp-Dateien werden automatisch aufgeräumt; Nutzerdaten und Logs werden **nie** automatisch gelöscht. Logs nur über Diagnose manuell löschen (§8.6).
- Kein dauerhaftes globales Speicher-Banner; Fehler erscheint kontextbezogen und verschwindet nach erfolgreichem Retry.

### 8.5 Kritische Fehler

- **Bootstrap/DB-Fehler** (DB öffnen, Migration, Integrität): neutraler Vollbild-`failure`-Screen ohne Finanzdaten: **„Daten konnten nicht geöffnet werden“**, **„Erneut versuchen“**, **„Diagnose/Logs exportieren“** (falls Dateisystem lesbar). Keine automatische Reparatur, **kein Reset-/Restore-Einstieg auf diesem Screen in v1**; Live-Daten bleiben unangetastet.
- **Unerwarteter UI-Fehler** (Widget-Build/Render): lokaler Fallback statt rotem Flutter-Fehlerscreen; pro Route/Screen freundlicher Fehlerzustand mit **„Erneut versuchen“** und **„Zur Startseite“**; technischer Log ohne Finanzdaten. Kein weißer/roter Screen, kein Shell-Absturz.
- **Restore:** Fehler **vor** Swap → Live-Daten unverändert, Meldung im Flow mit Retry/Zurück/anderer Datei. Fehler **während** Swap → automatischer Rollback (§9.4); gelingt er, dieselbe Fehlermeldung. Scheitert auch Rollback → blockierender Notfallbildschirm mit **„Erneut versuchen“** (setzt Journal-Recovery fort) und **„App neu starten“/Diagnose**; beim nächsten Start wird zuerst Journal-Recovery versucht, bevor Bootstrap/Shell starten.
- **Data Reset:** scheitert der Reset, erscheint blockierender Fehlerzustand mit Retry; **nie** fälschlich Onboarding als Erfolg. Erst nach erfolgreichem Abschluss startet Onboarding (§9.6).
- **NotFound:** ungültige Route/entfernte Entität → freundlicher Zustand **„Nicht gefunden“** mit **„Zurück“/„Zur Startseite“**, kein Crash.

### 8.6 Über, Lizenzen, Datenschutz & Diagnose

- **Diagnose** liegt unter **Mehr → Über → Diagnose**. Inhalt: Version, Schema-Version, Counts, letzter Fehler; **Logs exportieren/teilen** (nur ausdrückliche Nutzeraktion, System-Share) und **Logs löschen** (mit Bestätigung). Keine Finanzdaten. Leer: **„Keine Logeinträge“**, Export/Löschen deaktiviert. Eingeschränkt verfügbare Werte „—“; Fehler → Banner/Retry; Löschfehler → Banner/Retry, Logs bleiben.
- **Über:** App-Name **Saldovo**/Version/Build, Lizenz **GPL-3.0**, **„Open Source“** (gebündelte Flutter-/Paketlizenzen, offline, mit Ladezustand/Retry; leer „Keine Lizenzeinträge“), **„Datenschutz“** (statische deutsche Kurzseite: lokal, keine Telemetrie, `FLAG_SECURE`, Backup-Verschlüsselung, keine Cloud). Keine externen Browser-/Netzwerkabhängigkeiten in v1; Lizenztexte/Inhalte als Asset/in-App gebündelt. Lange Texte scrollen/umbrechen, Lizenzliste semantisch zeilenweise.
- **App-Sperre-Einstellungen** (§9.1) und **Backup-Status** sind Teil von „Mehr → Sicherheit“ (§5.1, §9.7).

### 8.7 Textskalierung, Reflow & Orientierung

- **Effektive Schriftgröße** = Android-System-Textskalierung × App-Preset (1,0/1,12/1,24), gedeckelt auf **maximal 200 %**.
- Layouts müssen bei 100 % und 200 % ohne Abschneiden funktionieren; essenzielle Texte (Beträge, Labels, Buttons, Fehlermeldungen) werden **nie** mit Ellipsis gekürzt. Nur sekundäre lange Texte (z. B. Empfänger/Notiz in Listenzeilen) dürfen ellipsieren und sind im Detail/in der Semantik vollständig.
- Keine festen Höhen für Textcontainer; Formulare/Sheets scrollen; Labels/Buttons brechen um statt zu clippen; Beträge behalten tabellarische Ziffern und verlieren keine Stellen.
- **Orientierung:** Hochformat primär; Querformat wird in v1 **nicht gesperrt** und bleibt scrollbar/benutzbar.

### 8.8 Kontrast & farbunabhängige Information

- Text ≥ 4,5:1; großer Text ≥ 3:1; UI-Komponenten/Fokusindikatoren/Balken ≥ 3:1 – in Light und Dark. Tokens/Korrekturen aus §5.2 gelten verbindlich (`accent-text`, Light-`Muted` abdunkeln, `Faint` nur dekorativ).
- Farbe nie einziger Träger: Vorzeichen, Icons, Text, Badges sowie „übrig“/„über“/Prozent tragen Information; Grün/Rot/Warm-Akzent nur zusätzlich. Kontrast per Token-/Widget-Test im Theme absichern.

### 8.9 Semantik, TalkBack, Fokus, Tastatur & Motion

#### 8.9.1 Rollen, Labels, Tabellen

- Jede ikonische Aktion hat Label + Button-Rolle; dekorative Icons von Semantik ausgeschlossen.
- Zeilen/Listeneinträge sind Buttons mit vollständigem Label (Titel, Kontext, Betrag, Status/Badges); Überschriften Header-Semantik; Switches/Checkboxen/Radios melden Rolle + Zustand; Fortschritt hat Progress-Semantik mit Wert.
- Beträge/Status: Semantik-Labels sprechen Vorzeichen/Typ/Währung auf Deutsch (z. B. „minus 12,50 Euro, Ausgabe“, „12,50 Euro, Einnahme“); Status/Badges als Text.
- Tabellen/Listen (CSV-Vorschau, Problemlisten, Lizenzen): semantische Zeilen mit Spaltenlabels; Zusammenfassungen als Kopfzeile; nicht die gesamte Tabelle auf einmal ansagen; keine 2D-Fokusfalle; große Listen scrollbar/fokussierbar. Sprache/Zahlen deutsch; Datum/Beträge `de_DE` mit „Euro“.

#### 8.9.2 Live-Ansagen, Fortschritt & Undo

- Snackbars, Fehler, Erfolge einmalig als LiveRegion; Ladezustände nicht pro Frame; Debounce-Suche nicht pro Tastendruck; Backoff-Countdown sichtbar, aber nicht sekündlich.
- Bestimmter Fortschritt mit Wert-Semantik; Phasenwechsel und ca. alle 10 % ansagen, nicht pro Zeile/Prozent; Skeletons stumm.
- **Undo-Zeitfenster:** Standard **5 s**; bei aktiver Bedienungshilfe (TalkBack/Switch Access) bleibt Undo-Snackbar stehen, bis Aktion ausgeführt, Snackbar geschlossen oder durch neue Snackbar verdrängt; „Rückgängig“ fokussierbar und angesagt. Ausdrückliche Accessibility-Ausnahme zu 5 s (gilt für Erfassung, Liste, Löschen).

#### 8.9.3 Formulare & Eingaben

- Sichtbare Labels (Platzhalter nie einziges Label); Labels programmatisch mit Feld verknüpft; Hinweise/Fehler dem Feld zugeordnet; Pflicht/Optional angesagt; erster Fehler erhält Fokus.
- Passphrase-/IBAN-Felder mit passender Rolle; Passphrase maskiert, Sichtbarkeits-Toggle mit Label + Zustand; ±-Toggle mit Zustand; Fehler nie nur rot.
- Touch-Ziele mindestens **48×48 dp** (Hit-Bereich), auch bei visuell kompakten Chips/Icon-Buttons.

#### 8.9.4 Fokus, Tastatur & Gesten

- Nach Navigation Fokus auf Screen-Titel; Sheets/Dialoge fokussieren Titel bzw. sinnvollen Startinhalt, halten Fokus im Modal, Escape/Back schließt und kehrt zum Auslöser zurück; nach Löschen Fokus auf logischen Nachfolger.
- Keine Geste ist der einzige Weg: Swipe-Löschen hat Detail-Sheet-Alternative; Konto-DnD hat Menü-Alternative; alle Funktionen per TalkBack, externer Tastatur, D-Pad/Switch Access erreichbar; sichtbarer Fokusring ≥ 2 dp / ≥ 3:1; logische Tab-/D-Pad-Reihenfolge; keine Hover-only-Aktionen.

#### 8.9.5 Motion

- System-Reduced-Motion deaktiviert nicht-essenzielle Animationen: statisches Skeleton, reduzierte Sheet-/Seitenübergänge, keine Auto-Scroll-Animationen. Keine Flackerinhalte; Information nie nur per Animation/Farbe; gilt auch für Swipe-Transitionen und Skeleton-Shimmer.

### 8.10 Zustandsmatrix der Rest-Screens

Bereits in eigenen Abschnitten abgedeckt: Startseite (§7.2), Erfassung (§7.3), Buchungsliste (§7.4), Kontodetail/-verwaltung (§7.5), Monatsbericht (§7.8), Sicherheit/Backup-Kern (§9), Recurring (§11), Onboarding-Basis (§7.1). Die globalen Regeln §§8.1–8.9 gelten zusätzlich; hier die verbindlichen screen-spezifischen Ergänzungen:

| Screen | Leer | Laden | Fehler + Retry | Details / Accessibility |
|---|---|---|---|---|
| **Kontenverwaltung** | Vollflächig „Noch keine Konten“ + CTA „Konto anlegen“; nur archiviert → kompakter Hinweis + Archiviert-Abschnitt; „+“ bleibt | Skeleton Header/Zeilen; Updates ohne Sprung | „Konten konnten nicht geladen werden“ + Retry | DnD + Menü-Alternative (Position ansagen); Zeilen als Buttons mit Name/Typ/Saldo/Badge; Touch ≥ 48 dp |
| **Kontodetail** | Aktives Konto ohne Buchungen: „Noch keine Buchungen“ / „Buchungen auf diesem Konto erscheinen hier.“ / CTA „Buchung erfassen“ (Konto vorausgewählt); archiviert → kompakter Hinweis ohne CTA | Skeleton Kopf + Liste | Screen-Fehler + Retry oder „Nicht gefunden“; nur Liste betroffen → Sektionsfehler + Retry, Kopf/Aktionen bleiben | Kopf mit dekorativem Icon, Name, Typ, großem Saldo, ggf. „Archiviert“; Aktionen gelabelt; Adjustments read-only/Archiv-Regeln laut §7.5 |
| **Kontoformular** | — | Ggf. Skeleton Initialdaten beim Bearbeiten | Feldvalidierung inline (Name, IBAN, Betrag, Datum); Speicherfehler → persistenter Inline-Banner oben + Retry, Eingaben bleiben | Sichtbare Labels, Fehler verknüpft/Fokus erster Fehler; Speichern Inline-Progress + Doppel-Tap-Sperre; ±-Toggle mit Zustand; Typ nach Anlage read-only |
| **Kategorienverwaltung** | „Noch keine Kategorien“ / „Kategorien ordnen Ausgaben und Einnahmen.“ / CTA „Kategorie anlegen“; nur archiviert → kompakter Hinweis + Archiv-Abschnitt | Skeleton-Liste | „Kategorien konnten nicht geladen werden“ + Retry; Archivieren/Wiederherstellen-Fehler → Zeile bleibt + Inline-Banner + Retry | Aktiv/Archiviert alphabetisch; Icon/Farbe dekorativ, Name, Badge; „+“, Tap bearbeitet; Overflow Archivieren (Bestätigung nennt Anzahl pausierter Regeln) / Wiederherstellen; kein Löschen, kein DnD |
| **Kategorieformular** | — | Ggf. Skeleton beim Bearbeiten | Name inline (Pflicht, getrimmt, eindeutig); Speicherfehler → Banner + Retry, Eingaben bleiben | Name, Icon (Default `category`), Farbe aus fester Palette (Default erste Palette); kein Typfeld; Auswahl mit Namen/Checkmark/Zustand; keine freie Farbe |
| **Budgetverwaltung** | „Noch keine Budgets“ / „Lege einen Betrag pro Kategorie fest – der Verbrauch wird monatlich neu berechnet.“ / CTA „Budget hinzufügen“ | Skeleton-Liste | Screen-Fehler + Retry; Löschfehler → Zeile bleibt + Inline-Banner „Budget konnte nicht gelöscht werden“ + Retry | Zeile als Button „Kategorie, Budget, Ist, übrig/über, Prozent, ggf. Archiviert“; Löschen sofort ohne Dialog/Undo; Erfolg per LiveRegion „Budget gelöscht“; Über-Budget Text + Prozent, nicht nur Farbe; archivierte Kategorien sichtbar/editierbar/löschbar, keine Neuanlage |
| **Budget-Sheets** | Keine freie Kategorie: Inline-Hinweis „Alle aktiven Kategorien haben bereits ein Budget“, Betrag deaktiviert, nur Schließen; keine aktive Kategorie: „Keine aktiven Kategorien“ + Textlink „Kategorien verwalten“ (schließt Sheet, navigiert) | Kategorienliste ggf. Skeleton | Betrag > 0 inline; Speicherfehler → Banner + Retry, Eingaben bleiben | Bearbeiten nur Betrag (Kategorie fixed); Picker-Optionen mit Label; Fokusführung im Sheet |
| **Wiederkehrende Buchungen** | „Noch keine wiederkehrenden Buchungen“ + CTA „Regel anlegen“ | Skeleton-Liste | Screen-Fehler + Retry; Formular-/Skip-/Löschfehler → Banner + Retry, Zustand bleibt; Catch-up: bei Start/Resume still + Log + nächster Trigger; bei Nutzeraktion/fortbestehendem Sitzungsfehler Inline-Banner „Vorkommen konnten nicht erstellt werden“ + „Erneut versuchen“ (idempotent, Banner verschwindet nach Erfolg) | Status-Badges als Text; Overflow-Aktionen gelabelt; Bestätigungsdialoge für Skip/Löschen mit Fokusführung; kein kommender-Vorkommen-Screen (§11) |
| **CSV-Import Einstieg/Verlauf** | Kopfaktion **„CSV-Datei auswählen“** bleibt immer sichtbar; keine Batches → kompakter Empty State „Noch keine Importe“ / „Importierte CSV-Dateien und ihre Ergebnisse erscheinen hier.“ ohne eigene CTA | Skeleton Verlaufsliste | „Importverlauf konnte nicht geladen werden“ + Retry; Kopfaktion bleibt nutzbar | Ort Mehr → Daten → CSV-Import; Dateinamen dürfen in Listen ellipsieren (voller Label/Detail); Status/Zähler Text + Icon; Batch-Zeilen Buttons mit Datei/Zeit/Konto/Status |
| **Batch-Detail** | Keine Probleme → „Keine Probleme“; Mapping-Snapshot read-only | Skeleton | „Importdetails konnten nicht geladen werden“ + Retry/Zurück; NotFound; Undo-Fehler → Banner + Retry, Batch bleibt `committed` | Undo nur bei `committed`; Erfolg setzt `undone`, Aktion verschwindet, Status angesagt; `failed`/`undone` rein lesbar; Problem-/Mapping-Tabellen semantisch zeilenweise mit Spaltenlabels (§10) |
| **CSV-Wizard Schritte 1–5** | Schritt 4 mit 0 importierbaren Zeilen: Importbutton deaktiviert/ausgeblendet + Hinweis „Keine importierbaren Zeilen“; Problem-Tabs bleiben, Zurück/Abbrechen möglich | „Datei wird gelesen…“ (abbrechbar); „Zeilen werden geprüft… X von Y“ (abbrechbar); Commit „X von Y Zeilen importiert“ (nicht abbrechbar); Phasen-/Zählerfortschritt | Blockierende Fehler §10 mit Grund + Ausweg (andere Datei / Zuordnung/Format anpassen / Konto wiederherstellen), nie Sackgasse; unerwarteter Validierungsfehler → Fehlerzustand + „Erneut prüfen“/Zurück; Commit-Fehler → Rollback + `failed`-Batch; Seite „Import fehlgeschlagen – keine Buchungen gespeichert“ + „Erneut versuchen“ (wiederholt Commit mit demselben Speicher-Entwurf; nach App-Neustart Datei neu wählen, Hashes schützen) + „Zum Importverlauf“ | Picker-Abbruch neutral; Abbruch im Wizard verwirft Entwurf nach Bestätigung; Schrittwechsel setzt Fokus auf „Schritt X von 5: …“; Fortschritt Progress-Semantik/Wert; Zähler nicht pro Zeile/Prozent ansagen; Problem-Tabs mit Tab-Rolle/Label/Anzahl; Vorschautabelle zeilenweise mit Spaltenlabels; Fehler/Warnung/Duplikat/Übersprungen mit Text + Icon, nicht nur Farbe; Rohausschnitt sekundär; Controls ≥ 48 dp |
| **Mehr/Sicherheit** | — | Statische Karten sofort; Status „Zuletzt gesichert“ ggf. „—“; optionale Zähler nach Laden | Kein Screen-Fehler; fehlende Statusdaten → „—“; App-Sperre-Zeile: Verfügbarkeitsprüfung Inline-Progress + deaktivierter Schalter; Auth-Abbruch neutral; Lockout/keine Hardware → Inline-Fehler + Geräte-Fallback (§9.1) | Statuszeilen Label + Wert; Schalter mit Zustand; Touch ≥ 48 dp; keine Zustandsänderung ohne Authentifizierung |
| **Backup erstellen** | — | „Stärke wird geprüft…“ nicht blockierend; Exportphasen „Verschlüsseln…“, „Datei vorbereiten…“ mit Abbruch vor Share/SAF (Temp aufräumen, `last_backup_at` unverändert) | Passphrase-/Stärkevalidierung inline; Verschlüsselungs-/Schreib-/Speicherfehler → Fehlerzustand/Banner + Retry; Abbruch im Share-Sheet/SAF kein Fehler, setzt keinen Status | Passphrase maskiert, Label „Passphrase“, Sichtbarkeits-Toggle mit Zustand; Eingaben bleiben bis Verlassen, nie geloggt; Generator zeigt Passphrase einmal; Fortschritt/Phasen semantisch |
| **Backup wiederherstellen** | — | Vorschau-Laden; Entschlüsseln/Validieren mit Fortschritt, abbrechbar vor Staging/Swap (Staging/Temp verwerfen, kein Datenwechsel); Swap blockierend | Picker-Abbruch neutral; Kopfdaten-Lesefehler → andere Datei/Retry; falsche Passphrase → generische Meldung inline + Backoff-Countdown (Button deaktiviert); übrige Fehler §9.4; Swap-Fehler §8.5 | Fokusführung; Countdown sichtbar/nicht sekündlich angesagt; Fehlermeldung generisch; Counts-Übersicht semantisch; Erfolg aus Onboarding → Onboarding übersprungen, Shell mit Daten; Fehler vor Swap im Onboarding → zurück zum Willkommensbildschirm, Live-Daten unverändert |
| **Daten löschen/Reset** | — | Blockierender Fortschritt, nicht abbrechbar | Blockierende Seite „Löschen konnte nicht abgeschlossen werden“ + Retry (idempotent) + Diagnose; nie Shell mit halb gelöschtem Zustand | Markierung `reset_pending` in SharedPreferences (nicht exportiert/Backup): setzen → Daten/Settings inkl. App-Sperre löschen → frische DB/Onboarding → Markierung entfernen. Bei unterbrochenem Reset setzt nächster Start Reset vor Shell/Onboarding fort. Warnseite mit Pflicht-Checkbox + destruktivem Button; Checkbox semantisch; Erfolg → Onboarding |
| **Sperrbildschirm** | — | — | Lockout/keine Hardware → verständliche Textmeldung + Geräte-Fallback (§9.1), kein Bypass | Neutraler Vollbild-Screen ohne Finanzdaten in Semantik/Recents; „Entsperren“ gelabelt; Systemdialog übernimmt; Fehler/Lockout als Text angesagt; `FLAG_SECURE` app-weit |
| **Onboarding** | Willkommensbildschirm statisch (§7.1) | „Konto anlegen“/„Überspringen“ mit Inline-Progress | Scheitert Kontoanlage/Skip atomar → auf Screen bleiben, Banner + Retry, kein Teil-Seed/Teil-Konto; Restore-Fehler wie oben | Fokus auf Titel/erste Aktion; Erklärungstexte zugänglich; Touch ≥ 48 dp |
| **Mehr** | — | Statische Navigation sofort | Kein Screen-Fehler; Statuswerte ggf. „—“; Karten bedienbar | Alle Einträge Icon + Text + Rolle; keine Hover-only-Aktionen |
| **Darstellung** | — | Kein Laden; Änderungen sofort/persistiert | Schreibfehler → vorherige Auswahl wiederherstellen + Inline-Banner + Retry | Design System/Hell/Dunkel (Default System), Textgröße Standard/Groß/Sehr groß (1,0/1,12/1,24), Infozeile „Farbschema Saldovo Grün · fest“; Segmented Controls als Auswahlgruppe mit ausgewähltem Zustand |
| **Über / Lizenz / Open Source / Datenschutz** | Open Source ohne Einträge: „Keine Lizenzeinträge“; sonst statisch | Open-Source-Lizenzen mit Skeleton | Lizenzliste Fehler + Retry; statische Seiten ohne Fehlerzustand | App-Name/Version/Build, GPL-3.0, gebündelte Lizenzen offline, Datenschutz-Kurzseite (lokal, keine Telemetrie, `FLAG_SECURE`, Backup-Verschlüsselung, keine Cloud); keine Netzwerk-/Browserabhängigkeit; lange Texte scrollen/umbrechen; Lizenzliste semantisch zeilenweise |
| **Diagnose** | Keine Logs → „Keine Logeinträge“, Export/Löschen deaktiviert | Skeleton/Platzhalter für Counts/Version/letzter Fehler („—“) | Fehler + Banner/Retry; Löschfehler → Banner + Retry, Logs bleiben | Ort Mehr → Über → Diagnose; Version, Schema-Version, Counts, letzter Fehler; Logs exportieren/teilen (System-Share) und löschen (Bestätigung); keine Finanzdaten |
| **Auswertungen-Tab** | — | Kein eigener Ladezustand | Kein eigener Fehlerzustand | Statischer Einstieg mit Aktion „Monatsbericht“; Bericht selbst nutzt globale Skeleton-/Retry-Regeln und §7.8 |
| **Bootstrap/Splash** | — | Splash/State-Machine `starting → locked → ready` | `failure`: Vollbild „Daten konnten nicht geöffnet werden“ + „Erneut versuchen“ + „Diagnose/Logs exportieren“; keine automatische Reparatur, kein Reset-/Restore-Einstieg v1; Live-Daten unangetastet | Kein schwarzer Screen; Fehler sichtbar; Logs ohne Finanzdaten |
| **NotFound** | — | — | Ungültige Route/entfernte Entität → „Nicht gefunden“ + „Zurück“/„Zur Startseite“ | Fokus auf Titel; kein Crash |

### 8.11 Accessibility-Tests & Abnahme

- Widget-/Komponententests: EmptyState (drei Ausprägungen, CTA-Regel), Skeleton (verzögertes Erscheinen > 150 ms, kein Layoutsprung), Fehlerzustände (Inline-Banner, Screen-Fehler, Footer-Retry), Fortschrittsphasen.
- Semantik-/A11y-Tests: Rollen/Labels für Icon-Buttons/Zeilen/Toggles/Checkboxen; LiveRegion-Ansagen; Fokusführung in Sheets/Dialogen und Rückkehr zum Auslöser; Fokus auf ersten Fehler; Fokussierung auf Screen-Titel/Schrittüberschrift; Undo-Snackbar-Verhalten bei aktiver Bedienungshilfe.
- Kontrasttest: Token-Paare Light/Dark gegen 4,5:1/3:1; `accent-text`, `muted`, `faint`-Nutzung; kein Text in `faint`.
- Skalierung/Reflow: Screens bei 100 %, 1,12, 1,24, System-200 % und Querformat ohne Clipping; Beträge/Labels/Buttons/Fehler nie abgeschnitten; Sheets/Formulare scrollen.
- Fehlerinjektion/Integration: `SQLITE_FULL`/ENOSPC (Rollback, nichts halb gespeichert, Retry), Bootstrap-/DB-Fehler, unerwarteter UI-Fehler, Restore-Fehler vor/während Swap inkl. Rollback-Fehler + Journal-Recovery, unterbrochener Reset mit `reset_pending`, Catch-up-Fehlerbanner; Idempotenz von Retries.
- Manuelle A11y-Checkliste: TalkBack-Durchlauf der Rest-Screens, externe Tastatur/Switch Access, Reduced Motion, Farbunabhängigkeit, 48-dp-Touchziele, Passphrase-/IBAN-Felder, Tabellen-/Listenansagen.
- E2E-Erweiterung: Empty States (Skip-Onboarding, leere Konten/Kategorien/Budgets/Importverlauf), 0-importierbare-Zeilen-Fall, Fehlerfall-Retry bei Speichern, unterbrochener Reset (soweit deterministisch testbar).

---

## 9. Sicherheit, Backup, Restore, App-Sperre & Data Reset

**Quelle:** [Research 04](research/04-encrypted-backup.md), [Ticket 04](issues/04-encrypted-backup.md), [Ticket 16](issues/16-security-backup-ux.md), [Ticket 17](issues/17-sqlite-schema.md), [Ticket 26](issues/26-empty-states-accessibility.md), [ADR 0004](../../docs/adr/0004-no-telemetry-ever.md). Format/Krypto aus Research 04 gelten unverändert; UX/Policy aus Ticket 16.

### 9.1 App-Sperre (App Lock)

- **Optional, Default aus.** Einstieg **Mehr → Sicherheit → App-Sperre**. Die App-Sperre ist **keine Verschlüsselung** der lokalen DB; Hinweis in den Einstellungen.
- **Mechanismus:** `local_auth` nutzt die **Android-Gerätesperre** — Biometrie bevorzugt, Geräte-PIN/-Muster/-Passwort als Fallback (`biometricOnly: false`). Kein separater App-PIN, kein „nur Biometrie“-Modus in v1.
- **Aktivieren:** einmal authentifizieren; `app_lock_enabled` (und Timeout) werden erst nach erfolgreicher Authentifizierung gesetzt.
- **Deaktivieren:** erneute Geräte-Authentifizierung nötig; kein Ausschalten durch fremde Hand.
- **Keine Gerätesperre eingerichtet:** Schalter deaktiviert, verständliche Erklärung + Link zu Android-Sicherheitseinstellungen; Aktivierung erst möglich, wenn eine Gerätesperre existiert.
- **Timeout:** **Sofort · 30 s · 1 min (Default) · 5 min**. Bei Kaltstart immer sperren. Beim Wechsel in Hintergrund (`paused`) Zeitstempel merken; bei `resumed` sperren, wenn `now - pausedAt >= timeout`. Während Biometrie-Dialog, File-Picker oder Share-Sheet wird nicht gesperrt. Nach erfolgreichem Entsperren Zeitstempel zurücksetzen.
- **Sperrbildschirm:** neutraler Vollbild-Lock ohne Finanzinhalt; „Entsperren“ startet Systemdialog (bei Kaltstart/Resume initialer Prompt). Abbruch lässt App gesperrt; Lockout verständlich melden + Geräte-Fallback anbieten; kein Bypass. `LocalAuthException`-Fälle (`noBiometricHardware`, `temporaryLockout`, `biometricLockout`) behandeln; bei `noBiometricHardware` z. B. Geräte-PIN-Fallback/Erklärung.
- **Nach Entsperren:** Bootstrap läuft weiter (`starting → locked → ready | failure`); Shell öffnet; Recurring-Catch-up läuft wie §11.
- **Privacy:** `FLAG_SECURE` **app-weit** (keine Screenshots, neutrale Recents-Vorschau, auch gesperrt). Passphrase-Felder: verdeckte Eingabe, Autokorrektur/Vorschläge aus, kein automatisches Kopieren in Zwischenablage; Einfügen aus Passwortmanagern erlaubt; Passphrase niemals in Logs/Toasts/Fehlermeldungen.
- **Implementierungsdetails:** `MainActivity` erbt von `FlutterFragmentActivity` (nicht `FlutterActivity`) + `USE_BIOMETRIC`; `LaunchTheme`-Parent AppCompat-Theme; `authenticate(localizedReason: ..., biometricOnly: false, persistAcrossBackgrounding: true)`. `app_lock_enabled`, Timeout, Biometrie-Flags in `SharedPreferences` (gerätegebunden, nicht exportiert/gesichert). Nach Restore auf neuem Gerät bleibt App-Sperre aus, bis dort aktiviert.

### 9.2 Backup-Format & Inhalt

**Container (Format v1, UTF-8-JSON):**

```json
{
  "magic": "SALDOVO-BACKUP",
  "formatVersion": 1,
  "createdAt": "2026-12-22T20:15:00.000Z",
  "app": { "version": "1.0.0", "buildNumber": 1, "platform": "android" },
  "schemaVersion": 1,
  "kdf": {
    "algorithm": "argon2id",
    "version": 19,
    "memoryKiB": 65536,
    "iterations": 3,
    "parallelism": 1,
    "salt": "<base64, 16 Byte>"
  },
  "cipher": {
    "algorithm": "AES-256-GCM",
    "nonce": "<base64, 12 Byte>",
    "tagLength": 16
  },
  "payload": {
    "encoding": "json",
    "compression": "deflate",
    "ciphertext": "<base64>"
  },
  "mac": "<base64, 16 Byte>"
}
```

- **Dateiname:** `saldovo-backup-YYYYMMDD-HHmmss.saldovo` (UTC), Endung `.saldovo`. **Share/FileProvider-MIME:** `application/octet-stream`; die Format-/Medien-ID `application/vnd.saldovo.backup+json` ist reserviert/optional für einen späteren Intent-Filter, nicht Pflicht in v1. Keine Nutzernamen/Kontonamen/Beträge im Dateinamen.
- **AAD (Associated Data):** kanonische ASCII-Zeichenkette aus geparsten Header-Feldern, exakt:

```text
saldovo-backup-v1
formatVersion=<n>
createdAt=<RFC3339-UTC>
appVersion=<version>
buildNumber=<build>
platform=android
schemaVersion=<schemaVersion>
kdf=argon2id;version=<v>;memoryKiB=<m>;iterations=<t>;parallelism=<p>;salt=<base64>
cipher=AES-256-GCM;nonce=<base64>;tagLength=<tagLength>
payload=json;compression=deflate;encoding=utf-8
```

  Regeln: Felder in fester Reihenfolge, `\n` als Trenner, **kein trailing newline**; Werte ohne `\n`; App-Version auf `[0-9A-Za-z.+-]` beschränken; Base64 ohne Zeilenumbrüche. AAD bindet Formatversion, Zeitstempel, App-Version, Schema-Version, KDF-Parameter, Salt, Cipher, Nonce und Payload-Format. **Keine sensiblen Daten in AAD/Header** (keine Salden, keine Anzahl Buchungen, kein Nutzername, keine Geräte-ID). Header ist für jeden Dateibesitzer lesbar; nur technische Metadaten.

- **Payload (nach Entschlüsselung/Dekompression):** logischer JSON-Snapshot `format: "saldovo-data"`, `formatVersion: 1`, `schemaVersion` (= drift-Schema-Version), `exportedAt`, `app.version`/`buildNumber`, `counts`, `data`. `counts`/`data` umfassen die logischen Tabellen aus §4.7: `accounts`, `categories`, `transactions` (ohne `row_id`), `budgets`, `recurringRules`, `importBatches`, `importProblems`, `importMappingTemplates`, `userPreferences`; **inklusive Soft-Deletes, archivierter Objekte, Budgetversionen, Mapping-Snapshots, pausierter/beendeter Regeln**. Keine FTS-Daten/Views/RowIDs, keine abgeleiteten Werte (Salden, Reports, Prognosen), keine Passphrase.

```json
{
  "format": "saldovo-data",
  "formatVersion": 1,
  "schemaVersion": 1,
  "exportedAt": "2026-12-22T20:15:00.000Z",
  "app": { "version": "1.0.0", "buildNumber": 1 },
  "counts": {
    "accounts": 5,
    "categories": 24,
    "transactions": 12345,
    "budgets": 4,
    "recurringRules": 2,
    "importBatches": 3,
    "importProblems": 17,
    "importMappingTemplates": 2,
    "userPreferences": 1
  },
  "data": {
    "accounts": [],
    "categories": [],
    "transactions": [],
    "budgets": [],
    "recurringRules": [],
    "importBatches": [],
    "importProblems": [],
    "importMappingTemplates": [],
    "userPreferences": []
  }
}
```

  Die Restore-Bestätigung zeigt die sechs nutzerrelevanten Counts (Konten, Kategorien, Buchungen, Budgets, Regeln, Importe); `importProblems`, `importMappingTemplates` und `userPreferences` (0 oder 1 Zeile, lazy) werden im Payload mitvalidiert. Zeilen tragen die logischen Spaltennamen aus §4.3; `mapping_snapshot` bleibt JSON-Text.
- **Exportierte Einstellungen:** `userPreferences` (`theme_mode`, `text_scale`, `onboarding_completed`). **Nicht exportiert:** `app_lock_enabled`, App-Lock-Timeout, Biometrie-Flags, `last_backup_at`, `reset_pending`, Diagnose-/Logdaten, Geräte-IDs, Keystore-Referenzen, Passphrase.
- **Entitäten-/Feldregeln:** fachliche IDs UUID (klein kanonisch; UUIDv7 neu, UUIDv4 bleibt gültig); Geld Integer-Cents; UTC-Zeitstempel RFC3339 mit `Z`; Referenzen als UUIDs und beim Restore validiert; Soft-Deletes bleiben erhalten und werden in der UI wie gelöscht behandelt; Backup-Hinweis sagt transparent, dass auch gelöschte Einträge enthalten sind.
- **Versionierung:** `formatVersion` und `schemaVersion` stehen im Container **und** Payload und müssen übereinstimmen/gebunden sein. `formatVersion > supported` oder `schemaVersion > current` → ablehnen („Diese Sicherung wurde mit einer neueren Saldovo-Version erstellt. Bitte aktualisiere die App.“). `schemaVersion < current` → JSON-Migration auf Staging-DB; Fehler bricht ab, Live-Daten unverändert. Unbekannte Felder bei gleicher `schemaVersion` ignorieren, Pflichtfelder/Referenzen/Counts validieren.

**Krypto-Parameter & Limits (verbindlich):**

| Parameter | Wert |
|---|---|
| KDF | **Argon2id v1.3 (Version 19/0x13)**, `memoryKiB = 65536` (64 MiB), `iterations = 3`, `parallelism = 1`, Salt 16 Byte CSPRNG pro Backup, Output 32 Byte; **NFC-normalisierte** Passphrase → UTF-8 |
| Fallback-Profile | Nur falls Benchmark auf Zielgerät zu langsam: Low-end `32768 KiB/t=3/p=1`; Minimum `19456 KiB/t=2/p=1`; Header speichert Profil; Restore muss alle unterstützten Profile lesen; KDF-Grenzen beim Restore: Memory **19–128 MiB**, Iterationen **1–10**, Parallelität **1–4**, Salt **16–64 Byte** |
| AEAD | **AES-256-GCM**, Nonce 12 Byte CSPRNG pro Verschlüsselung, Tag 16 Byte, Header als AAD |
| Kompression | **DEFLATE (RFC 1951) im ZLIB-Container (RFC 1950)**, Level 6, **vor** Verschlüsselung |
| Limits | max. **64 MiB** Backup-Datei (inkl. Base64-Overhead), max. **128 MiB** dekomprimierter Payload; Überschreitung vor dem Parsen ablehnen |
| Salt/Nonce | pro Backup/Verschlüsselung neu aus CSPRNG; nie wiederverwenden; bei Retry neuer Salt + neue Nonce; kein Klartext-JSON auf Disk |
| Umsetzung | `cryptography` 2.9.0 + `cryptography_flutter` 2.3.4 (`FlutterCryptography.enable()` in `main()`); Argon2id läuft pure Dart im Isolate (nicht UI-Isolate); Key/Argon2-Speicher nach Ableitung freigeben; `argon2` 1.0.1 nur Fallback |
| Passphrase | min. **12 Zeichen**, max. **1024 UTF-8-Bytes**, NFC-normalisiert, nicht trimmen, Unicode/Leerzeichen erlaubt, keine Kompositionsregeln; Stärkeprüfung offline (§9.3) |

### 9.3 Backup erstellen

- **Einstieg:** **Mehr → Sicherheit → Backup erstellen**.
- **Passphrase-Screen:** Felder **Passphrase + Bestätigung**, Sichtbarkeits-Toggle, kein Trimmen, Leerzeichen/Unicode erlaubt, keine Kompositionsregeln, NFC-normalisiert, **mindestens 12 Zeichen**, **maximal 1024 UTF-8-Bytes**. Offline-Stärkeprüfung (zxcvbn bzw. mitgelieferte Common-Password-Liste): harte Sperre unter 12 Zeichen, bei Common-Password-Treffer oder Score < 2; Warnung bei Score 2; grün ab Score 3. Kein Online-Check.
- **Generieren:** Button **„Passphrase generieren“** erzeugt 5–6 Wörter, zeigt sie einmal an, kopiert sie **nicht** automatisch in die Zwischenablage; Nutzer muss sie selbst sichern. Autofill/Passwortmanager erlaubt; App speichert/loggt die Passphrase nie; keine Wiederherstellung, kein Hinweis, keine Sicherheitsfrage; Hinweis, die Geräte-PIN nicht wiederzuverwenden.
- **Bestätigung:** Pflicht-Checkbox **„Ich habe die Passphrase gesichert – ohne sie ist keine Wiederherstellung möglich“** vor Export.
- **Erzeugen:** Argon2id/Verschlüsselung im Background-Isolate mit Fortschritt; Klartext-JSON nie auf Disk; verschlüsselte Datei nur im Cache (`getTemporaryDirectory()/backups/`).
- **Aktionen:** **„Teilen“ (Share-Sheet)** primär, **„In Datei speichern“ (SAF)** sekundär. Share über `share_plus`/FileProvider (`content://`, kein `file://`, MIME `application/octet-stream`, nur Cache-Pfad, `exported=false`, `grantUriPermissions=true`, Leserecht); Temp-Datei nach Teilen/Speichern oder nächstem App-Start aufräumen.
- **Status:** `last_backup_at` wird nur bei erfolgreichem Teilen/Speichern lokal gesetzt (nicht exportiert), Anzeige „Zuletzt gesichert am …“ bzw. „Noch kein Backup“ in Sicherheit; Erfolgsmeldung zeigt lokalen Zeitpunkt + Dateiname. **Keine Cloud-Automatik.**
- **Fehler/Abbruch:** Passphrase-/Stärkevalidierung inline; „Stärke wird geprüft…“ nicht blockierend; Exportphasen „Verschlüsseln…“, „Datei vorbereiten…“ mit Abbruch vor Share/SAF (Temp aufräumen, `last_backup_at` unverändert). Verschlüsselungs-/Schreib-/Speicherfehler → Fehlerzustand/Banner + Retry. Abbruch im Share-Sheet/SAF ist kein Fehler und setzt keinen Status. Vorab-Speicherprüfung (§8.4).

### 9.4 Restore (Replace-all)

- **Einstiege:** **Mehr → Sicherheit → Backup wiederherstellen** sowie sekundär **„Aus Backup wiederherstellen“** auf dem Onboarding-/Willkommensbildschirm (nach Erfolg Onboarding überspringen, Shell mit wiederhergestellten Daten öffnen).
- **Datei:** SAF-Picker (`file_picker`, `.saldovo`), Größe vor/mit Lesen auf max. 64 MiB prüfen, `retrieveLostData()` beim Start des Restore-Screens aufrufen; nur `content://`-Streams verwenden.
- **Klartext-Vorschau vor Passphrase:** Backup-Datum lokal, App-Version/Build, Schema-/Formatversion, KDF-Profil. **Keine** Finanzdaten, Kontostände oder Counts vor Entschlüsselung.
- **Passphrase:** Eingabefeld (NFC-normalisiert, Autofill erlaubt, Sichtbarkeits-Toggle, kein Bestätigungsfeld); Entschlüsselung, Dekompression, JSON-Parsing, Schema-Migration und inhaltliche Validierung im Background-Isolate.
- **Fehler (vor Swap):** falsche Passphrase, manipulierte Datei/Header/Ciphertext ergeben dieselbe generische Meldung **„Passphrase falsch oder Datei beschädigt“**; nach **3 Fehlversuchen** Backoff 1 s, 2 s, 4 s … max. 30 s (Countdown sichtbar, Button deaktiviert). Weitere Fälle: neuere App/Format/Schema („Bitte aktualisiere Saldovo“), nicht unterstütztes KDF/Cipher, ungültige KDF-Parameter (vor Argon2-Ausführung prüfen), Datei zu groß/Decompression-Bomb, JSON-/Schema-/Referenzfehler, doppelte UUIDs, Counts-Abweichung, zu wenig Speicherplatz. **Jeder Fehler vor dem Swap lässt Live-Daten unverändert.** Picker-Abbruch neutral.
- **Bestätigung nach erfolgreicher Prüfung:** Zusammenfassung mit Backup-Datum und Counts (**Konten, Kategorien, Buchungen, Budgets, Regeln, Importe**) + einziger destruktiver Button **„Alle Daten ersetzen“**; Zurück/Abbruch bleibt möglich. Bei vorhandenen Daten optionaler Einstieg **„Vorher Backup erstellen“**, der in normalen Backup-Flow führt und danach zum Restore zurückkehrt. Backup von anderem Gerät/Nutzer ist erlaubt, wird mit Warnung bestätigt („Enthält alle Saldovo-Daten aus diesem Backup“). Leeres Backup (Counts 0) ist gültiger Replace-all-Fall.
- **Staging/Swap/Journal:** Staging-DB `saldovo.restore.sqlite` im selben Verzeichnis wie Live-DB (`saldovo.sqlite`), Kern-Schema ohne FTS; Import in einer Transaktion mit `PRAGMA foreign_keys=ON`, Reihenfolge nach §4.7 (Accounts/Categories → Regeln → Batches/Templates → Transactions → Problems/Budgets → Preferences); `PRAGMA foreign_key_check`/`integrity_check`/Counts validieren; danach Such-Schema (View/FTS/Trigger), `rebuild`, `integrity-check`, `PRAGMA optimize`. Journal `restore.journal` (JSON: `state` = `prepared`/`swapping`/`verifying`/`done`, `livePath`, `stagedPath`, `backupPath`, `startedAt`; **keine Passphrase/kein Key**). Live-DB schließen (WAL-Checkpoint), veraltete `-wal`/`-shm` entfernen, Live → `saldovo.pre-restore.sqlite`, Staging → `saldovo.sqlite` atomar umbenennen, Live-DB öffnen/verifizieren, Provider/Caches invalidieren, Erfolg mit Counts anzeigen; `saldovo.pre-restore.sqlite` erst nach erfolgreicher Verifikation löschen. Bei Fehler zurückrollen (alte DB zurückbenennen). **Keine automatisch aufbewahrte Nutzer-Kopie** (nur optionaler Vorab-Backup-Einstieg).
- **Crash-Recovery (Journal):** beim Start vor Bootstrap/Shell prüfen: `prepared` → Staging/Journal löschen (Live unverändert); `swapping` → prüfen, welche Datei existiert: Live fehlt + Staging existiert → Swap abschließen, beide existieren → Verify, bei Fehler zurückrollen; `verifying` → Live verifizieren, Erfolg → Journal löschen, Fehler → alte DB zurück; `done` → Journal löschen. Scheitert auch Rollback → Notfallbildschirm (§8.5). Journal enthält nur Pfade/Status.
- **Semantik:** ersetzt **alle** lokalen Daten (inkl. Soft-Deletes, Budgets, Import-Batches/-Vorlagen/-Probleme, Regeln, Nutzerpräferenzen) durch Backup-Inhalt; **nicht** ersetzt werden gerätegebundene Einstellungen (App-Sperre, Timeout, Biometrie-Flags, `last_backup_at`, `reset_pending`). Nach Restore auf neuem Gerät bleibt App-Sperre aus, bis sie dort aktiviert wird. Nach Restore/`ready` läuft normaler Recurring-Catch-up (§11).

**Fehlerfälle (Auszug, vollständige Liste Research 04 §6.4):** falsche Passphrase/Header-/Ciphertext-Manipulation → generisch, keine Änderung; abgeschnittene/korrupte Datei → „Datei beschädigt“, keine KDF-Ausführung; unbekanntes Format/KDF/Cipher/neuere Schema-Version → „Neuere App-Version/ nicht unterstützt“, keine Änderung; KDF-Parameter außerhalb Grenzen → vor Argon2 ablehnen; Decompression-Bomb → „Datei zu groß“; JSON-/Schema-/Referenz-/UUID-/Counts-Fehler → „Datei beschädigt/inkompatibel“, keine Änderung; Speicherplatz zu wenig → „Nicht genügend Speicherplatz“; App-Kill während Restore → Journal-Recovery; Fehler nach Swap → Rollback; Backup von anderem Gerät → erlaubt mit Warnung; leere DB → erlaubt.

### 9.5 Android Auto-Backup & Data-Extraction-Rules

- **Immer deaktiviert, kein Nutzer-Toggle:** `android:allowBackup="false"` **plus** `fullBackupContent="@xml/backup_rules"` (API ≤ 30) **plus** `dataExtractionRules="@xml/data_extraction_rules"` (API ≥ 31) mit vollständigen `<exclude>`-Regeln für `database`, `sharedpref`, `file`, `root`, `external` in **cloud-backup und device-transfer**; keine `<include>`-Regeln; `disableIfNoEncryptionCapabilities="true"` als Defense-in-Depth.

```xml
<!-- AndroidManifest.xml (Auszug) -->
<application
    android:allowBackup="false"
    android:fullBackupContent="@xml/backup_rules"
    android:dataExtractionRules="@xml/data_extraction_rules" ... />
```

```xml
<!-- res/xml/backup_rules.xml (API <= 30) -->
<?xml version="1.0" encoding="utf-8"?>
<full-backup-content>
    <exclude domain="database" path="." />
    <exclude domain="sharedpref" path="." />
    <exclude domain="file" path="." />
    <exclude domain="root" path="." />
    <exclude domain="external" path="." />
</full-backup-content>
```

```xml
<!-- res/xml/data_extraction_rules.xml (API >= 31) -->
<?xml version="1.0" encoding="utf-8"?>
<data-extraction-rules>
    <cloud-backup disableIfNoEncryptionCapabilities="true">
        <exclude domain="database" path="." />
        <exclude domain="sharedpref" path="." />
        <exclude domain="file" path="." />
        <exclude domain="root" path="." />
        <exclude domain="external" path="." />
    </cloud-backup>
    <device-transfer>
        <exclude domain="database" path="." />
        <exclude domain="sharedpref" path="." />
        <exclude domain="file" path="." />
        <exclude domain="root" path="." />
        <exclude domain="external" path="." />
    </device-transfer>
</data-extraction-rules>
```

- **Was gesichert wird:** automatisch **gar nichts** (weder DB noch SharedPreferences/Dateien/Logs via Cloud-Backup oder Device-Transfer). Gesichert wird ausschließlich die vom Nutzer explizit exportierte verschlüsselte `.saldovo`-Datei; temporäre Cache-Dateien werden aufgeräumt (Backups im Cache, nicht in `files/`; `files/`/`shared_prefs`/DB würden von Auto-Backup erfasst).
- **Settings-Info:** Zeile **„Android-Auto-Backup: Deaktiviert“** in Sektion Sicherheit mit Erklärung, dass weder Cloud-Backup noch Device-Transfer die Finanzdaten sichern und Backups nur über „Backup erstellen“ entstehen.
- Tests: `adb shell bmgr backupnow <package>` + Logcat; D2D-Script/Android-Doku; prüfen, dass keine DB-/SharedPreferences-Daten gesichert werden. `adb backup` ist für `targetSdk >= 31` standardmäßig ausgeschlossen (außer debuggable), nicht als Testmechanismus einplanen.

### 9.6 Data Reset (Alle Daten löschen)

- **Einstieg:** **Mehr → Daten → Alle Daten löschen**. Ist App-Sperre aktiv, zuerst Geräte-Authentifizierung.
- **Bestätigung:** Warnseite mit Konsequenzen, **Pflicht-Checkbox**, destruktivem Button (erst nach Checkbox aktiv) und optionalem **„Vorher Backup erstellen“**. Keine Passphrase-Abfrage.
- **Umfang:** Alle Konten, Kategorien, Buchungen (inkl. Soft-Deletes), Budgets, wiederkehrenden Regeln, Import-Batches/-Probleme/-Vorlagen, alle Einstellungen inkl. App-Sperre/Biometrie-Flags/Timeout/`last_backup_at`, Diagnose-/Logdaten, Cache-Backups, Restore-Journal/Staging-Dateien. Danach frische DB mit aktuellem Schema und erneutes Onboarding; **App-Sperre ist aus**.
- **Mechanik/Unterbrechung:** Geräte-lokale Markierung **`reset_pending`** in `SharedPreferences` (nicht exportiert/gesichert, nicht im Backup): setzen → alle Daten/Settings inkl. App-Sperre löschen → frische DB/Onboarding herstellen → Markierung entfernen. Bei unterbrochenem Reset setzt der nächste Start den Reset vor Shell/Onboarding fort. Blockierender Fortschritt, nicht abbrechbar; Fehler → blockierende Seite **„Löschen konnte nicht abgeschlossen werden“** + Retry (idempotent) + Diagnose; **nie** Shell mit halb gelöschtem Zustand/Onboarding als Erfolg. Erst nach erfolgreichem Abschluss startet Onboarding (§7.1). Kein Wipe-Button/Reset-Einstieg auf Bootstrap-Fehlerbildschirm (§8.5).
- **Logs:** Data Reset löscht Diagnose-Logs mit; ansonsten werden Nutzerdaten/Logs nie automatisch gelöscht (§8.4).

### 9.7 Settings-IA & Backup-Erinnerungen

- Einstieg über **Mehr**; Struktur §5.1: Verwalten (Konten, Kategorien, Budgets, Wiederkehrende Buchungen), Sicherheit (App-Sperre + Timeout nur bei aktivierter Sperre, Backup erstellen, Backup wiederherstellen, Statuszeile „Zuletzt gesichert“, Info „Android-Auto-Backup: Deaktiviert“), Daten (CSV-Import, Alle Daten löschen), Darstellung (Design, Textgröße, festes Farbschema), Über (Version, Lizenz, Open Source, Datenschutz, Diagnose).
- **Backup-Erinnerungen:** In v1 **keine** aktiven Erinnerungen/Banner/Benachrichtigungen und **keine Notification-Permission**; nur passive Statuszeile „Zuletzt gesichert“ in den Einstellungen. Kein separater Backup-Hub.

---

## 10. CSV-Import

**Quelle:** [Ticket 15](issues/15-csv-import-design.md), [Ticket 05](issues/05-csv-import-formats.md), [Research 05](research/05-csv-import-formats.md), [Ticket 26](issues/26-empty-states-accessibility.md). Die Testfälle T01–T30 und die Header-Synonym-Referenz in Research 05 sind Grundlage; die unten genannten Abweichungen/Ticket-15-Entscheidungen sind verbindlich.

### 10.1 Grundsätze & Einstieg

- **Einstieg:** **Mehr → Daten → CSV-Import**; dort Datei-Auswahl/Import-Start und **Importverlauf**.
- **Nur Buchungen:** v1 importiert ausschließlich **Ausgaben** und **Einnahmen**. Umbuchungen werden nie aus CSV erzeugt, Saldenkorrekturen nie importiert.
- **Lokal:** Datei über Android SAF (`file_picker`); keine Kopie in Cloud, kein Upload, keine Telemetrie. Temporäre Arbeitskopien werden nach Abschluss/Abbruch gelöscht; es bleiben nur Batch-Metadaten und Buchungen in der lokalen DB.
- **Eine Datei pro Import:** kein Mehrfach-Import, kein Zusammenführen mehrerer Dateien. Dateien mit mehreren unterschiedlichen eigenen IBANs werden blockiert („Bitte je Konto exportieren“).
- **Keine Bank-Presets/Parser:** keine eingebauten Banknamen, keine bank-spezifischen Parser/Sonderregeln. Header-Synonyme, Encoding-/Trenner-/Header-Erkennung und Datenheuristik sind generisch; Zuordnungen werden als generische Vorlagen (§10.8) gespeichert.
- **Ein Import pro Wizard-Lauf:** linear mit Zurück-Navigation; Abbruch verwirft Entwurf nach Bestätigung. Nach Ergebnis kein Modal-Zwang; Nutzer kann in Liste/Startseite/Importverlauf bleiben.

### 10.2 Konto-IBAN & Umbuchungsskip

- **`Account.iban`** (Feldregeln §3.2.1): nullable TEXT, optional im Kontoformular; leer = `null`; Normalisierung Leerzeichen entfernen + Großbuchstaben; Validierung Format `^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$` (Länge 15–34) + Mod-97-Prüfsumme = 1; eindeutig über alle Konten inkl. archivierter, soweit gesetzt; Duplikat = Inline-Fehler; sichtbar im Kontodetail, editierbar; im Backup/Restore gesichert.
- **Erkennung im Import:** optionales Mapping-Feld **„Eigene IBAN“**; zusätzlich heuristische Erkennung aus Header-Synonymen (`Auftragskonto`, `IBAN Auftragskonto`, `IBAN Kontoinhaber`) und aus Vorspannzeilen (gültige Mod-97-IBAN). Konto-Schritt zeigt erkannte IBAN; Änderungen der IBAN-Zuordnung in der Zuordnung werden live neu validiert.
- **Mehrere unterschiedliche gültige eigene IBANs in einer Datei** → Import blockiert.
- Eigene IBAN matcht **genau ein aktives Konto** → Konto vorausgewählt.
- Eigene IBAN matcht **nur ein archiviertes Konto** → blockiert mit Hinweis „Konto wiederherstellen“ (archivierte Konten bleiben als Ziel ausgeschlossen).
- Kein Treffer oder keine eigene IBAN in Datei → Auswahl eines **aktiven Kontos** ist Pflicht; **„Neues Konto anlegen“** öffnet Kontoformular (§7.5; IBAN, falls erkannt, vorbefüllt) und kehrt mit neuem Konto in den Wizard zurück. Konten werden nie automatisch angelegt.
- Gewähltes Konto hat **andere gespeicherte IBAN** als Datei → blockiert. Gewähltes Konto hat noch **keine IBAN** und Datei genau **eine gültige eigene IBAN** → Hinweis mit Toggle **„IBAN am Konto speichern“** (Default an); Speichern atomar mit Import-Commit.
- **Umbuchungsskip:** optionales Mapping-Feld **„Gegen-IBAN“**. Matcht normalisierte Gegen-IBAN die gespeicherte IBAN **irgendeines eigenen Kontos** (aktiv oder archiviert), wird die Zeile als `skipped` mit Grund **„Umbuchung zwischen eigenen Konten – in v1 manuell erfassen“** übersprungen und gemeldet. Ohne IBAN-Treffer keine Vermutung über Buchungstext o. Ä.; Zeile wird normal als Ausgabe/Einnahme verarbeitet. Umbuchungen werden in v1 nicht aus CSV erzeugt.

### 10.3 Wizard-Flow & Screens (5 Schritte)

1. **Datei & Erkennung** — Datei-Picker; Anzeige erkannter Metadaten (z. B. „17 Spalten · 142 Zeilen · Windows-1252 · Semikolon · Header Zeile 1“), Rohvorschau der ersten 10–20 Zeilen, aufklappbarer Bereich **„Erweitert“** mit Encoding, Trenner, Header-Zeile/„keine Kopfzeile“, Datumsformat, Zahlenformat. Jede Änderung rendert Vorschau/Erkennung neu.
2. **Konto** — erkannte eigene IBAN, Zielkonto (nur aktive Konten), ggf. „Neues Konto anlegen“ und IBAN-speichern-Toggle (§10.2); blockierende Konflikte.
3. **Zuordnung** — Zielfelder als Dropdowns mit Spaltennamen und Beispielwerten; Live-Vorschau der ersten 10 interpretierten Zeilen (Datum, Betrag, Typ, Bezeichnung, Empfänger, Kategorie-Vorschlag); Fallback-Kategorie; erweiterte Optionen (Vorzeichen umkehren, Bestätigung von Datums-/Zahlenformat, Status-/IBAN-/Gegen-IBAN-/Richtungszuordnung); Hinweis auf angewendete/aktualisierte Vorlage (§10.8).
4. **Prüfen** — Vollvalidierung **aller** Zeilen; Zusammenfassung (gültig/Duplikate/Warnungen/Fehler/übersprungen, Datumsbereich, Summen), Filter-Tabs **Alle · Gültig · Duplikate · Warnungen · Fehler · Übersprungen**; Zeilen mit Zeilennummer, gekürztem Rohausschnitt, Grund; Kategorie-Korrekturen (§10.6); Button **„X Buchungen importieren“**; sekundär Abbrechen/Zurück.
5. **Import & Ergebnis** — Fortschritt **„X von Y Zeilen“**; atomarer Commit; Ergebniszusammenfassung mit Zählern, Summen, Datumsbereich, **„Rückgängig“** und **„Importdetails“**. Finales Ergebnis zeigt zusätzlich „Duplikate übersprungen“, „Fehler“, „Warnungen“, „übersprungen (vorgemerkt/Nicht-EUR/Umbuchung/0 €)“ und verlinkt die Batch-Details. Kein separates Wireframe; Screens durch Wizard-Flow/§10.10 abgedeckt.

**Zustände/Accessibility/Fehler:** §8.10 (0 importierbare Zeilen → Button deaktiviert/ausgeblendet + Hinweis „Keine importierbaren Zeilen“; Parsen/Validierung abbrechbar, Commit nicht; Commit-Fehler → Rollback + `failed`-Batch + Seite „Import fehlgeschlagen – keine Buchungen gespeichert“ + „Erneut versuchen“ mit demselben Speicher-Entwurf bzw. Datei neu wählen nach App-Neustart + „Zum Importverlauf“; Picker-Abbruch neutral; Schrittwechsel-Fokus; semantische Tabellen/Tabs; Fehler/Warnung/Duplikat/Übersprungen mit Text + Icon, nicht nur Farbe; Rohausschnitt sekundär).

### 10.4 Parsing, Encoding, Trenner & Header

- **Encoding:** BOM prüfen (`EF BB BF` UTF-8, `FE FF` UTF-16 BE, `FF FE` UTF-16 LE) und entfernen; sonst strikt UTF-8 versuchen; sonst **echtes Windows-1252** (nicht Latin-1; `0x80` = `€`). Erkannte Kodierung immer anzeigen und override-bar lassen (UTF-8, Windows-1252, UTF-16). UTF-16 ohne BOM oder Ersatzzeichen `�` nach dem Dekodieren → nicht raten, Encoding-Auswahl verlangen. Mojibake (`Ã¤`, `â‚¬`) nur per Encoding-Override beheben, nie automatisch reparieren.
- **Trenner:** Kandidaten `;`, `,`, Tab, `|`; quote-aware nach RFC 4180 (eingebettete Trennzeichen, `""`, `CR`/`LF`/`CRLF`, letzte Zeile ohne Umbruch). Bewertung über modale Spaltenzahl, Konsistenz, Header-Synonyme, parsebare Datums-/Betragswerte; Gleichstand bevorzugt `;`.
- **Vorspann/Header:** erste 30 Zeilen scannen; Header-Zeile über Synonym-Score + folgende 3–5 Zeilen mit konsistenter Spaltenzahl und parsebaren Datums-/Betragswerten; bei Gleichstand frühere Zeile. Kein Schwellenwert → erste volle Zeile vorschlagen und im Wizard bestätigen lassen. Headerlose Dateien über Schalter „keine Kopfzeile“ mit Spaltenlabels `Spalte 1…n`.
- **Spaltenzahl:** Abweichung von Header-Spaltenzahl = Zeilenfehler (nicht raten); ein nachgestelltes Trennzeichen darf eine leere Zusatzspalte erzeugen und wird toleriert. Doppelte Header-Namen eindeutig machen (`Währung`, `Währung (2)`), intern per Index mappen.
- **Kaputte Quoten/Felder:** betroffene Zeile als Fehler mit Zeilennummer und Rohausschnitt melden; übrige Zeilen bleiben prüfbar.
- **Header-Synonyme:** Synonymtabelle in [Research 05, Anhang A](research/05-csv-import-formats.md) ist Startpunkt für automatische Vorbelegung; jede Zuordnung bleibt änderbar.
- **Grenzen:** max. **20 MB** Dateigröße und **50.000** Datenzeilen; Überschreitung = blockierende Meldung, kein stilles Abschneiden.
- **Verarbeitung:** Parsen/Validieren im Background-Isolate; Vorschau nur als Fenster (10 Zeilen), vollständige Validierung über alle Zeilen.

### 10.5 Zuordnung, Normalisierung & Typ

**Zielfelder:**

| Zielfeld | Pflicht | Regeln |
|---|---|---|
| Datum | ja | §10.5.1 |
| Betrag | ja | Einzelspalte mit Vorzeichen **oder** getrennte `Soll`/`Haben`-Spalten; optional Zusatzbetrag (§10.5.2) |
| Bezeichnung (`title`) | ja | Quellspalte; optional richtungsabhängig (§10.5.4); Fallback-Kette |
| Empfänger (`payee`) | nein | Quellspalte; optional richtungsabhängig; darf dieselbe Quelle wie `title` sein |
| Notiz (`note`) | nein | z. B. Verwendungszweck |
| Kategorie | nein | CSV-Kategorie nur bei existierender aktiver Kategorie (§10.6) |
| Währung | nein | Leer/fehlend = EUR; Nicht-EUR wird übersprungen |
| Status | nein | generische Statuslogik (§10.5.5) |
| Richtung | nein | Typbestimmung/Zusatzlogik (§10.5.2, §10.5.4) |
| Eigene IBAN | nein | §10.2 |
| Gegen-IBAN | nein | §10.2 |
| Zusatzbetrag | nein | signierte zweite Betragsspalte, wird addiert (§10.5.2) |

- **Optionen:** Vorzeichen umkehren (Default aus); Fallback-Kategorie (Default „Ohne Kategorie“); Datums-/Zahlenformat-Override; Header-Zeile/keine Kopfzeile; Encoding/Trenner.
- **Bezeichnung-Fallback:** gemappte `title`-Zelle leer → gemappte `payee` → gemappte `note` → Zeilenfehler **„Bezeichnung fehlt“**. Keine erfundene Bezeichnung. Formate ohne Gegenpartei-Spalte (z. B. Commerzbank Basis) können `Buchungstext` als Bezeichnung mappen; Header-Synonyme schlagen es vor.
- **`title` und `payee`:** Standardmäßig darf Gegenpartei-Spalte beide füllen (derselbe Text); `payee` bleibt separat durchsuchbar und für Last-Used nutzbar.

#### 10.5.1 Datum und Uhrzeit

- Formate: `dd.MM.yyyy`, `dd.MM.yy`, `d.M.yyyy`, `yyyy-MM-dd`, `yyyy-MM-dd HH:mm:ss`.
- Zweistellige Jahre `00–99` → `2000–2099`.
- `.` als Trenner standardmäßig `dd.MM.`; `/`-Formate (`dd/MM` vs. `MM/dd`) verlangen explizite Formatwahl, außer Datei ist eindeutig (z. B. Tag > 12).
- `Buchungstag` hat Vorrang vor `Wertstellung`; nur Wertstellung → verwenden mit Warnung.
- Alle importierten Buchungen erhalten lokale Wanduhrzeit **`T00:00`** (`YYYY-MM-DDT00:00`); Zeitanteile von Zeitstempeln werden auf lokales Datum gekürzt und ignoriert.
- Ungültige Daten (`31.02.2026`, fehlende Tage) = Zeilenfehler. **Datum > heute lokal = Zeilenfehler** (keine zukünftigen `occurred_at`; bewusste Abweichung von der Research-Empfehlung „Warnung + importieren“).

#### 10.5.2 Betrag, Vorzeichen und Währung

- **Drei Muster:** (1) eine vorzeichenbehaftete Betragsspalte; (2) getrennte `Soll`/`Haben`-Spalten (`Soll` = Ausgabe, `Haben` = Einnahme, unabhängig vom gedruckten Vorzeichen); (3) Betragsspalte + optionale Richtungsspalte.
- **Richtungsspalte:** normalisiert (trimmen, lowercase). Marker Ausgabe: `ausgang`, `ausgabe`, `debit`, `soll`, `outgoing`, `expense`, `withdrawal`, `money out`; Marker Einnahme: `eingang`, `einnahme`, `credit`, `haben`, `incoming`, `income`, `deposit`, `money in`. Widerspruch zum Vorzeichen → Warnung, Richtung gilt. Unbekannter Wert → Warnung, Vorzeichen entscheidet.
- **Zusatzbetrag:** optionale signierte zweite Betragsspalte (leer = 0), wird vor Vorzeichen-/Typ-Logik zum Hauptbetrag addiert (auch bei `Soll`/`Haben` auf den befüllten Wert). Summe muss ≠ 0 sein und Nachkommastellen-Regel einhalten.
- **Grammatik:** optionales `+`/`-`, Klammern für negativ, nachgestelltes Minus, Dezimalkomma/-punkt, Tausenderpunkte/-kommas/Leerzeichen/NBSP/NNBSP/Apostroph, `€`/`EUR` entfernbar; keine anderen Buchstaben. Rechtsstehendes Zeichen bei gemischtem Vorkommen ist Dezimaltrenner; sonst Spaltenkontext; mehrdeutige Werte/Spalten (z. B. isoliertes `1.234`) verlangen explizite Zahlenformat-Wahl, kein Raten.
- Maximal **2 Nachkommastellen**; mehr = Zeilenfehler (nicht runden). Inkonsistente Gruppierung = Fehler.
- `0,00` = überspringen und melden („kein Umsatz“). Leerer Betrag oder beide `Soll`/`Haben` gefüllt (außer einer ist 0) = Fehler.
- **Nur EUR:** Währung aus gemappter Spalte oder `EUR`-Betragsspalte; fehlende Währung = EUR; `€`/`EUR` toleriert; jede andere Währung wird übersprungen und gemeldet (keine Umrechnung).
- **Vorzeichen umkehren:** Toggle pro Import (Kreditkartenexporte); invertiert Vorzeichenlogik der Einzelbetragsspalte vor Typbestimmung.
- Typ: Ausgabe/Einnahme gemäß Vorzeichen/Richtung/`Soll`/`Haben`; `amount_cents > 0`, gespeichert wird positiver Betrag plus Typ.

#### 10.5.3 Bezeichnung, Empfänger, Notiz

- Getrennte Zielfelder; `title` Pflicht (Wert nach Fallback-Kette nicht leer), `payee`/`note` optional.
- Standardquelle Gegenpartei = Gegenpartei-Spalte; `Verwendungszweck`/`Payment Reference`/`Description` → `note`; `Buchungstext`/`Umsatzart` ist kein Betrag und keine Notiz, sondern nur Fallback für `title`.

#### 10.5.4 Richtungsabhängige Quellspalten

- Für `Bezeichnung` und `Empfänger` kann statt einer Spalte Modus **„je Richtung“** gewählt werden: Richtungsspalte + Quellspalte Eingang + Quellspalte Ausgang (optional zusätzlich Fallback-Einzelspalte).
- Bei bekannter Richtung gewinnt Richtungsspalte; bei unbekannter/leerer Richtung greift Fallback-Einzelspalte, sonst bleibt Zelle leer (bestehende `title`-Fallbackkette bzw. Zeilenfehler) + Warnung. Bildet z. B. DKB (`Umsatztyp` + zwei Gegenpartei-Spalten) ohne Bank-Sonderlogik ab.

#### 10.5.5 Status-Spalte

- Optionales Mapping `Status`; normalisiert (trimmen, lowercase), Teilstring-Match.
- Nicht gebucht → Zeile `skipped` mit Grund „vorgemerkt, nicht importiert“: `vorgemerkt`, `pending`, `reverted`, `declined`, `cancelled`, `canceled`, `failed`, `storniert`.
- Gebucht oder leer → importieren: `gebucht`, `booked`, `completed`, `settled`, `ausgeführt`. Keine Statusspalte → alle Zeilen gelten als gebucht.
- Unbekannter, nicht leerer Status → Zeile mit **Warnung** „Status unbekannt – wird importiert“ und wird importiert.

### 10.6 Kategorie-Zuordnung

- **Quellenreihenfolge:** (1) gemappte CSV-Kategorie, nur wenn sie exakt (getrimmt, case-insensitiv) einer **aktiven** Kategorie entspricht; sonst ignorieren und im Problembericht vermerken; (2) Last-Used; (3) im Mapping gewählte **Fallback-Kategorie**, Default **„Ohne Kategorie“ (`null`)**. Kein eingebautes „Sonstiges“ (Standardkategorien kommen aus Onboarding). Archivierte Kategorien werden nicht vorgeschlagen.
- **Last-Used:** Schlüssel ist normalisierter Empfänger (`payee`), falls vorhanden, sonst normalisierte Bezeichnung (`title`). Normalisierung: NFC, trimmen, lowercase, Whitespace kollabieren, Satzzeichen entfernen, keine Transliteration. Suche in aktiven, nicht gelöschten Buchungen nach `occurred_at DESC, id DESC`; Kategorie der jüngsten Buchung mit gleichem Schlüssel wird vorgeschlagen, sofern aktiv. Keine separate Lernregel-Tabelle; Historie ist Quelle.
- **Korrektur im Prüf-Schritt:** Zeile antippen öffnet Kategorie-Picker (aktive Kategorien + „Ohne Kategorie“); nach Änderung Aktion **„Für alle Zeilen mit diesem Empfänger übernehmen“** für denselben normalisierten Schlüssel. Änderungen gelten nur für diesen Importentwurf; nach Import normale Bearbeitung über Buchungsliste.

### 10.7 Duplikaterkennung

**`import_hash`:**

```
SHA-256(
  "v1" ‖ account_id ‖ date(ISO) ‖ amount_cents(signed) ‖ "EUR"
  ‖ norm(title) ‖ norm(payee) ‖ norm(note)
)
```

- Felder mit eindeutigen Trennern (z. B. NUL/Längenpräfix) verbinden; `norm(null)` = leerer String. `norm` = Unicode NFC, trimmen, Whitespace-Folgen inkl. NBSP/NNBSP zu einem Leerzeichen, lowercase, Steuerzeichen entfernen, Umlaute erhalten, **keine Transliteration**. `title` zusätzlich zu `payee`/`note` im Hash, damit Formate ohne Gegenpartei-Spalte (nur `Buchungstext`) unterscheidbar bleiben. Kategorie, Batch-ID, Zeilennummer, Wertstellung, Salden **nicht** im Hash.
- **Occurrence-Slots:** Zeilen mit gleichem `import_hash` werden in Dateireihenfolge mit `0…n−1` nummeriert. Für jede Zeile prüfen, ob im Konto bereits eine **aktive** Buchung mit `(account_id, import_hash, occurrence)` existiert:
  - Ja → Zeile ist Duplikat und wird übersprungen.
  - Nein → Zeile wird mit dieser Occurrence importiert.
- Soft-deleted Zeilen blockieren nicht; späterer Re-Import nach Löschen/Undo legt neue aktive Buchung an. Unique gilt nur für aktive Buchungen: partieller Unique-Index `(account_id, import_hash, import_occurrence) WHERE deleted_at IS NULL` (§4.4).
- **Datei-Hash:** SHA-256 der Rohbytes im Batch. Gleiche Datei wie ein `committed`-Batch → Warnhinweis beim Erkennen („Diese Datei wurde am … bereits importiert“), aber kein hartes Blockieren; nach Undo Re-Import erlaubt. Zeilen-Hashes sind eigentlicher Schutz.
- **Grenzen/Nicht in v1:** keine externen Bankreferenzfelder im Schema, keine Fuzzy-Duplikatwarnung, kein manuelles „trotzdem importieren“ pro Duplikatzeile. Bekannte Grenze: spätere Datei mit nur einer weiteren echten identischen Buchung ohne Bankreferenz trifft auf aktiven Slot und gilt als Duplikat; wird in Batch-Problemen als Duplikat geführt. Bei geänderter Zuordnung warnt UI, dass sich Text-Hash ändert und frühere Importe ggf. nicht mehr als Duplikate erkannt werden.

### 10.8 Mapping-Vorlagen (generisches Gedächtnis)

- Nach jedem **erfolgreich committeten** Import wird Zuordnung automatisch als Vorlage gespeichert (kein separater Speichern-Schritt; fehlgeschlagene/abgebrochene Importe speichern nichts).
- Inhalt: Spaltenzuordnung (inkl. Richtung, Status, Währung, eigene/Gegen-IBAN, Kategorie), Header-Zeile, Datums-/Zahlenformat, Vorzeichen-Toggle, Fallback-Kategorie. Encoding/Trenner werden pro Datei frisch erkannt und bleiben override-bar.
- Schlüssel: **normalisierte Header-Signatur** (Header-Namen normalisiert wie Synonyme, in Originalreihenfolge). Exakter Treffer wird angewendet. Alternativ greift längste Vorlage, deren normalisierte Header-Liste ein **Präfix** der neuen Header-Liste ist (nur hinten angehängte Spalten; diese bleiben ungemappt). Gespeichert/aktualisiert wird unter voller aktueller Header-Signatur; kürzere Präfix-Vorlage bleibt erhalten.
- Vorlage füllt nur vor, erzwingt nie; alle Felder bleiben änderbar. Bei späterem erfolgreichem Import mit geänderter Zuordnung wird Vorlage aktualisiert – sichtbar im Mapping-Schritt, nicht still. Archivierte Fallback-/Kategorie-IDs werden beim Anwenden ignoriert („Ohne Kategorie“).
- Headerlose Dateien speichern keine Vorlage. Kein eigener Vorlagen-Verwaltungs-Screen in v1 (keine Umbenennen-/Löschen-UI; Reset nur über vollständigen Data Reset). Vorlagen werden in Backup/Restore mitgesichert.

### 10.9 ImportBatch, Importverlauf & Undo

- **ImportBatch (persistent):** Felder/Datenbank §3.2.6/§4.3. `mapping_snapshot` JSON inkl. Encoding, Trenner, Header-Zeile, Formate, Zuordnung, Optionen mit internem `formatVersion`; `imported_at` UTC (UI lokal); Status `committed`/`undone`/`failed`; Zähler `rows_total`, `rows_imported`, `rows_duplicate`, `rows_skipped`, `rows_warning`, `rows_error`; `date_min`/`date_max`, `sum_expense_cents`, `sum_income_cents`, `undone_at` nullable. **ImportProblems** pro Batch: `row_number` nullable, Schweregrad/Code (`error`/`warning`/`duplicate`/`skipped`), Meldung, gekürzter Rohausschnitt. Mapping-Snapshot bleibt auch nach Undo für Audit/Fehleranalyse erhalten.
- **Transaktionen:** Importierte Buchungen sind normale Buchungen mit `import_batch_id`, `import_hash`, `import_occurrence`; sie erscheinen in Liste/Suche/Filter/Reports/Budgets/laufenden Kontoständen. Sie bleiben einzeln bearbeitbar/löschbar; Batch-Zugehörigkeit bleibt. `failed`-Batches entstehen, wenn Commit unerwartet scheitert: Transaktion rollt komplett zurück, danach wird Batch in separater Transaktion als `failed` protokolliert.
- **Importverlauf (UI):** unter Mehr → Daten → CSV-Import; Liste der Batches (Datei, Zeit, Konto, Zähler, Status), Details mit Mapping-Snapshot und Problemliste. Nur `committed`-Batches bieten **Undo**; `failed`/`undone` sind rein lesbar.
- **Undo:** Soft-deleted alle noch aktiven Buchungen des Batches (`deleted_at` setzen), auch nachträglich bearbeitete – Warnung „bearbeitet seit Import“ ist mangels `updated_at` nicht möglich. Manuell bereits gelöschte werden übersprungen. Setzt Batch auf `undone` + `undone_at`; Batch/Mapping-Snapshot/Problemliste bleiben Audit-Datensatz. Kontostände, laufende Salden, Budgets, Reports, Prognose werden aus aktiven Buchungen neu berechnet; keine gespeicherten Aggregate/Salden zurückzusetzen. **Kein Restore/Redo** eines `undone`-Batches in v1. Re-Import derselben Datei nach Undo erlaubt und erzeugt neuen Batch (alte Buchungen soft-deleted, Slots frei). Bestätigungshinweis mit Anzahl betroffener Buchungen + Auswirkung auf Auswertungen. Rücksetzbar ist nur die Undo-Aktion (Soft-Delete); Last-Used/Kategorievorschläge ergeben sich automatisch aus aktiven Buchungen.

### 10.10 Validierung, Fehlerbehandlung & atomarer Commit

**Zeilenzustände:**

- `valid` → wird importiert.
- `warning` → wird importiert und gemeldet (z. B. Status unbekannt, Richtung widerspricht Vorzeichen, Wertstellung statt Buchungstag, Bezeichnung aus Fallback).
- `duplicate` → standardmäßig übersprungen und als Duplikat gemeldet.
- `skipped` → kein Umsatz/nicht importierbar: Betrag 0, vorgemerkt, Nicht-EUR, erkannte eigene Umbuchung; mit Grund gemeldet.
- `error` → wird nicht geschrieben; mit Zeilennummer, gekürztem Rohausschnitt, Grund gemeldet.

**Blockierende Fehler (vor Commit):** kein aktives Zielkonto / IBAN-Konflikt / mehrere eigene IBANs; Pflichtspalten Datum+Betrag oder Titelquelle fehlen; unauflösbare Formatmehrdeutigkeit (Zahlen-/Datumsformat muss gewählt werden); Encoding nicht bestimmbar (`�`/UTF-16 ohne BOM); Datei > 20 MB oder > 50.000 Zeilen.

**Zeilenfehler:** ungültiges/fehlendes Datum, Zukunftsdatum, ungültiger/fehlender/mehrdeutiger Betrag ohne Formatwahl, > 2 Nachkommastellen, inkonsistente Gruppierung, `Soll` und `Haben` beide gefüllt (außer einer 0), Spaltenzahl weicht ab, kaputte Quote, Bezeichnung nach Fallback leer, Nicht-EUR (als Skip gemeldet), Status vorgemerkt (Skip), eigene Umbuchung (Skip).

**Kein stiller Teilimport:** Nutzer sieht vollständige Zusammenfassung und bestätigt explizit „X Buchungen importieren“ (gültige + bestätigte Warnungen). Kein zusätzlicher „bei Fehlern komplett abbrechen“-Schalter in v1; Abbrechen über Zurück/Abbruch. Fehler/Überspringungen werden immer im Batch gespeichert und in Ergebnis-/Detailansicht angezeigt. Kein Export/Share des Fehlerberichts in v1.

**Atomarer Commit & Performance:** Alle zu importierenden Zeilen in **einer** SQLite-Transaktion schreiben (gebatcht/chunked für Fortschritt, z. B. 500 Zeilen pro Chunk innerhalb derselben Transaktion); bei unerwartetem Fehler Rollback des gesamten Batches. Fortschritt „X von Y Zeilen“; Abbruch während Parsen/Validieren und vor Beginn des Commits möglich, während des Commits nicht mehr. UI bleibt bei 10.000 Zeilen responsiv (Background-Isolate; Vorschau nur Fenster). Vorab-Speicherprüfung (§8.4).

### 10.11 Nicht in v1

Bank-spezifische Presets/Parser oder Erkennung über Banknamen; CSV-Umbuchungen erzeugen (nur erkennen/skip); Import von Saldenkorrekturen; Splits; Fremdwährungen; Kreditkarten-Sonderlogik; externe Bankreferenzfelder; Fuzzy-Duplikate; manuelles Duplikat-Override; Restore/Redo eines Batches; Vorlagen-Verwaltungs-UI; Fehlerbericht-Export/Share; Mehrfachdatei-Import; Cloud-Upload/Telemetrie.

### 10.12 Tests & Fixtures

- Grundlage: **T01–T30** aus [Research 05 §10](research/05-csv-import-formats.md) (Sparkasse/ING/DKB/Commerzbank/Volksbank/N26/Revolut/Postbank, Encoding Windows-1252/UTF-8-BOM, kaputte Quotes, mehrzeilige Felder, Header-Erkennung, Soll/Haben, Ambiguität, Duplikate/Occurrence, Undo+Re-Import, Umbuchungsskip, Nicht-EUR, 10k-Fortschritt/Abort, Präfix-Vorlage, IBAN-Konflikt, mehrere eigene IBANs) mit den verbindlichen Abweichungen: keine Bank-Presets (Formatfälle über generisches Mapping/Vorlagen), DKB über richtungsabhängige Quellspalten, Revolut über Zusatzbetrag, Zukunftszeilen Fehler statt Warnung, IBAN am Konto.
- Unit-Tests Normalisierung (Beispiele Research 05): `Müller GmbH`/`müller  gmbh` gleicher normalisierter Empfänger (Umlaute bleiben), `Müller` ≠ `Mueller` (keine Transliteration), Beträge `-4,50`/`-4.50`/`(4,50)`/`4,50-` → `-450`, `1.190,00`/`1190,00`/`1,190.00` → `119000`, `31.02.2026` Fehler, `29.02.2024` gültig, `29.02.2025` Fehler.
- Integration/Repository: Encoding/Header/Amount/Datum, Hash/Occurrence inkl. Soft-Delete/Undo, Batch-Undo, Vorlagen-Prefix, atomarer Rollback bei Fehler/`SQLITE_FULL`, 50k-Commit im Isolate, FTS-Trigger, laufende Kontostände/Reports nach Import/Undo.

---

## 11. Wiederkehrende Buchungen & Catch-up

**Quelle:** [Ticket 19](issues/19-recurring-transactions.md), [Ticket 17](issues/17-sqlite-schema.md), [Ticket 26](issues/26-empty-states-accessibility.md), [ADR 0007](../../docs/adr/0007-recurring-catchup-and-occurrence-tombstones.md).

### 11.1 Modell

- **RecurringRule** (Felder/Constraints §3.2.5/§4.3): `id` UUIDv7; kein `created_at`/`updated_at`; `type` (`expense`/`income`/`transfer`, **kein** `adjustment`); `amount_cents` > 0; `account_id` Pflicht (bei Transfer Quellkonto); `target_account_id` nur bei Transfer, Pflicht, ≠ `account_id`; `category_id` nur bei `expense`/`income` (nullable); `title` Pflicht (bezeichnet Regel, kein eigener Regelname); `payee` nur bei `expense`/`income` (nullable); `note` nullable.
- **Zeitplan:** `interval_months` 1–12; `start_date` (`YYYY-MM-DD`, Pflicht; beim Anlegen ≥ heute; danach unveränderlicher Anker und Untergrenze); Anker `anchor_month` (1–12) und `anchor_day` (1–31), aus `start_date` abgeleitet, bei Planänderung editierbar; `end_date` nullable, inklusiv, ≥ `start_date`.
- **Catch-up-Zustand:** `next_due_date` (nächster noch nicht bearbeiteter Termin), `last_handled_date` (letzter erzeugter oder übersprungener Termin, initial `NULL`); Invariante `next_due_date > last_handled_date`; keine Skip-/Exception-Tabelle.
- **Lifecycle:** `paused` Boolean (manuell oder automatisch bei archivierten Referenzen, Pausengrund abgeleitet), `deleted_at` UTC nullable (Soft Delete); „Beendet“ abgeleitet; kein Hard Delete außer Data Reset.
- **Transaction-Erweiterung:** `recurring_rule_id` nullable FK, `occurrence_date` nullable `YYYY-MM-DD`; bei manuellen/importierten Buchungen beide `null`; **Unique `(recurring_rule_id, occurrence_date)` über alle Zeilen inklusive soft-deleted** (nicht partiell auf `deleted_at IS NULL`); Referenz bleibt auch nach Soft-Delete der Regel oder Bearbeiten der erzeugten Buchung; Unique-Index §4.4.

### 11.2 Wiederholungsmathematik & Zeit

- v1 nur **monatsbasierte Intervalle**: `interval_months` 1–12 (UI: monatlich, alle N Monate, jährlich = 12). Kein wöchentlich/täglich.
- Kandidaten aus Anker (`Jahr von start_date`, `anchor_month`, `anchor_day`) + `k × interval_months` für `k = 0, 1, 2, …`; Kandidaten vor `start_date` werden ignoriert.
- Tag wird auf Monatslänge geklemmt: Tag 31 → Monatsletzter in jedem Monat; 29. Februar → in Nicht-Schaltjahren 28. Februar. **Kein Wegdriften nach dem Klemmen** (Anker bleibt erhalten).
- `end_date` inklusiv: Vorkommen bis einschließlich `end_date` erlaubt, danach beendet.
- Datum lokale Wanduhrzeit ohne Zeitzonenumrechnung; `occurred_at` erzeugter Buchungen exakt `occurrence_date + "T00:00"`; kein Zeit-Selektor/keine Uhrzeit-Fälligkeit; Zeitzonenwechsel verschieben keine Vorkommen.
- Kein Start in Vergangenheit: `start_date` beim Anlegen heute oder später; keine rückwirkende Nachziehung. Vergangene Buchungen normal manuell erfassen.

### 11.3 Catch-up, Idempotenz & Fehlerverhalten

- **Trigger:** beim App-Start nach entsperrtem Bootstrap (`ready`), bei jedem Resume in Vordergrund und unmittelbar nach Anlegen/Bearbeiten einer Regel. **Kein Background-Worker, keine lokale Notification, keine Bestätigungsstufe** — Auto-Post ist einzige Betriebsart.
- **Umfang:** alle fälligen Vorkommen von `next_due_date` bis einschließlich heute (lokal), begrenzt durch `end_date`, chronologisch aufsteigend. **Keine künstliche Obergrenze** (10 Jahre monatlich = 120 Zeilen).
- **Atomarität:** Catch-up serialisiert (keine parallelen Läufe). Pro Regel alle fälligen Inserts + Pointer-/`last_handled_date`-Fortschreibung in **einer** DB-Transaktion; Regeln nacheinander.
- **Idempotenz:** vorhandener Termin (aktiv oder soft-deleted) gilt als bearbeitet und wird übersprungen; Regel rückt weiter statt zu scheitern. Unique-Invariante ist letzter Schutz gegen Doppelbuchungen.
- **Fehler:** unerwarteter Fehler rollt nur betroffene Regel zurück, lässt Pointer unverändert (Retry beim nächsten Catch-up), loggt technische Details ohne Finanzdaten, blockiert andere Regeln nicht.
- **Interaktion mit erzeugten Buchungen:** Catch-up löst nie manuelle Doppelbuchungswarnung aus. Erzeugte Buchungen sind normale `Transaction`s mit üblicher Bearbeitung/Löschung (5-s-Undo); Löschen setzt nur `deleted_at`, Tombstone verhindert Wiedererzeugung, Regel läuft für künftige Vorkommen weiter. Bearbeiten ändert Regel nicht; künftige Vorkommen nutzen weiter Regel-Vorlagenwerte. Badge **„Wiederkehrend“** mit Repeat-Icon in Buchungslisten-Zeile und Detail-Sheet; kein Link zur Regel in v1; Badge bleibt nach Bearbeiten/Löschen der Regel oder der Buchung; kein eigener Filter/Suchbegriff; erscheinen normal in Suche/Filter/Pagination.
- **Catch-up-Fehler-UI:** Bleiben bei Start/Resume still (Log + nächster Trigger); bei Nutzeraktion bzw. fortbestehendem Sitzungsfehler nicht-blockierender Inline-Banner **„Vorkommen konnten nicht erstellt werden“** + **„Erneut versuchen“** in der Regelverwaltung; Catch-up idempotent, blockiert keine anderen Regeln; Banner verschwindet nach Erfolg.

### 11.4 Bearbeiten, Löschen, Pausieren, Überspringen, Beenden

- **Regel bearbeiten:** alle Inhaltsfelder inkl. `type` editierbar (gleiche Validierung wie Anlegen; inkompatible Felder werden bei Typwechsel geleert). Planfelder `interval_months`, `anchor_month`, `anchor_day`, `end_date` editierbar; **`start_date` unveränderlich**. Reine Inhaltsänderungen lassen `next_due_date` unverändert.
- **Planänderung:** gilt nur zukünftig. Neues `next_due_date` = frühester Kandidat ≥ heute, ≥ `start_date` und > `last_handled_date`. Bereits erzeugte, übersprungene oder soft-deleted Termine werden nie erneut erzeugt. Nach Speichern sofort Catch-up; heute neu fälliges Vorkommen erscheint unmittelbar (Snackbar nennt ggf. „1 Buchung erstellt“).
- **Regel löschen:** Bestätigungsdialog („Bereits erstellte Buchungen bleiben erhalten“); Soft Delete, Regel verschwindet aus Liste, keine künftigen Vorkommen, erzeugte Buchungen und Badge/Referenz bleiben.
- **Pausieren:** stoppt Erzeugung sofort; pausierte Zeiträume werden **nicht** nachgezogen. **Fortsetzen:** berechnet nächsten Termin ≥ heute und > `last_handled_date` gemäß Plan und führt Catch-up aus; vergangene Vorkommen während Pause bleiben ausgelassen.
- **Nächstes Vorkommen überspringen:** nur bei aktiver Regel mit `next_due_date`; Bestätigung mit Datum; setzt `last_handled_date = next_due_date` und rückt `next_due_date` auf nächsten Kandidaten vor; **kein Undo**, keine Exception-Tabelle. Ist Datum bereits behandelt/erzeugt, Aktion nicht verfügbar.
- **Enddatum erreicht:** Regel wird nicht gelöscht/pausiert, sondern als **„Beendet“** angezeigt; erzeugt nichts mehr. Plan-/Enddatum-Bearbeitung kann sie wiederbeleben. Regel mit 0 zukünftigen Vorkommen ist gültig und sofort beendet.
- **Archivierte Referenzen:** Archivieren eines Kontos (Quelle/Ziel) oder einer Kategorie **pausiert betroffene aktive Regeln sofort automatisch**; Archiv-Dialog nennt Anzahl pausierter Regeln. Pausengrund abgeleitet („Pausiert – Konto/Kategorie archiviert“). Wiederherstellen des Kontos/der Kategorie setzt **nicht** automatisch fort. Regelbearbeitung verlangt aktive Konten/Kategorien (aktueller archivierter Wert bleibt markiert sichtbar, Speichern blockiert bis Ersatz gewählt); danach manuelles Fortsetzen.
- **Ende/Beendet-Ableitung:** `next_due_date` bleibt immer nächster unbehandelter Kandidat aus Anker+Intervall, auch hinter `end_date`; „Beendet“ = `next_due_date > end_date` bzw. kein Kandidat mehr. `last_handled_date` = letzter erzeugter/übersprungener Termin; keine separate Exception-Tabelle.

### 11.5 UI & Verwaltung

- **Einstieg:** **Mehr → Verwalten → Wiederkehrende Buchungen**; Eintrag kann Anzahl aktiver Regeln zeigen. Kein Seed, keine Standardregeln.
- **Liste:** Abschnitte **Aktiv** (sortiert `next_due_date` aufsteigend, Tie Titel), dann **Pausiert**, dann **Beendet** (nur wenn nicht leer). Zeile: Typ-Icon, Titel, Betrag, Konto (bei Transfer Quelle → Ziel), Kategorie falls vorhanden, Plan-Zusammenfassung, nächste Fälligkeit („Nächste: 1. Jan 2027“), Status-Badge bzw. Pausengrund. Tap öffnet Bearbeitung; Overflow: **Bearbeiten**, **Pausieren/Fortsetzen**, **Nächstes Vorkommen überspringen** (nur aktiv), **Löschen**. Skip mit Datums-Bestätigung, kein Undo; Löschen mit Bestätigung. Keine separate Liste kommender/fälliger Vorkommen.
- **Formular:** Vollbild mit denselben Transaktionsfeldern (Typ-Tabs, Betrag, Bezeichnung, Konto/Zielkonto, Kategorie, Empfänger, Notiz; Validierung wie Erfassung) plus Zeitplan (Turnus/Intervall, Fälligkeitstag 1–31 mit Hinweis „31 = Monatsletzter“, bei Intervall > 1 Ankermonat, Startdatum nur beim Anlegen ≥ heute, optionales Enddatum ≥ Startdatum). Inline-Fehler; Speichern zeigt Snackbar und führt Catch-up aus.
- **Empty State:** ruhiger Empty State **„Noch keine wiederkehrenden Buchungen“** mit CTA **„Regel anlegen“**.
- **Status/Badges:** „Aktiv“, „Pausiert“, „Beendet“, Pausengrund als Text; Overflow-Aktionen gelabelt; Bestätigungsdialoge Skip/Löschen mit Fokusführung.

### 11.6 Interaktionen, Validierung, Tests & Out of Scope

- Erzeugte Buchungen zählen normal in Salden, Budgets (Verbrauch), Startseite, Reports und Prognose. **Prognose simuliert Regeln nicht separat** (nutzt weiterhin historischen Cashflow); Regeln ändern nie Budgetbeträge.
- CSV-Import erzeugt keine Regeln und verknüpft keine Buchungen mit Regeln. Manuelle Doppelbuchungswarnung (§7.3) gilt weiter nur für manuelles Erfassen, nie für Catch-up.
- Backup (§9.2) enthält alle Regeln inkl. pausierter/soft-deleted, `next_due_date`/`last_handled_date`, erzeugte Buchungen und Referenzen; Restore ersetzt alles, soft-deleted Regeln bleiben gelöscht; nach Restore/`ready` normaler Catch-up.
- **Validierung:** `title` nicht leer; `amount_cents` > 0; `type` in `expense`/`income`/`transfer`; Transfer braucht `target_account_id` ≠ `account_id`; `category_id`/`payee` nur bei `expense`/`income`; `start_date` beim Anlegen ≥ heute; `end_date` ≥ `start_date`; `interval_months` 1–12; Ankertag 1–31, Ankermonat 1–12; aktive Konten/Kategorien beim Anlegen/Bearbeiten.
- **Tests:** Unit für Wiederholungsmathematik (Monatsletzter/Klemme ohne Drift, Schaltjahr 29.2., Intervalle 1/2/3/6/12, Start-/Endgrenzen); Repository/Integration für Catch-up (alle fälligen chronologisch, keine Obergrenze, atomarer Rollback, serialisiert, Unique inkl. Tombstones, gelöschtes Vorkommen nie regeneriert), Edit/Skip/Pause/Resume/Beendet, Archiv-Auto-Pause ohne Auto-Resume, Backup/Restore inkl. Catch-up; E2E-Reise 11 (Regel anlegen, Uhr vorstellen, Catch-up beim Resume, keine Duplikate).
- **Out of Scope v1:** wöchentliche/tägliche Intervalle, Bestätigungsmodus („fällig, bitte bestätigen“), lokale Notifications, Background-Worker, separate Skip-/Exception-Tabelle, Regel-Simulation in der Prognose, Regel-Filter/Suche, Regel-Templates.

---

## 12. Architektur, State Management & lokale Pipeline

**Quelle:** [Ticket 07](issues/07-architecture-testing.md), [Ticket 03](issues/03-sqlite-performance-50k.md), [Ticket 17](issues/17-sqlite-schema.md), [Ticket 21](issues/21-stack-decision-react-native.md).

### 12.1 Schichtung & Ordnerstruktur

- **Feature-first:** `lib/features/<feature>/{data,domain,presentation}`; `lib/core/` nur für Querschnitt (DB, Router, Theme, l10n, Fehler, Logging, Utils).
- Features: `transactions`, `accounts`, `categories`, `budgets`, `reports`, `import`, `backup`, `settings`, `onboarding`.
- **Abhängigkeitsrichtung:** Präsentation → Domäne ← Daten. Präsentation importiert **nie** drift; Daten implementieren Repository-Interfaces aus der Domäne; fachübergreifender Zugriff nur über Repositories.
- **Keine Use-Case-Klasse pro CRUD-Operation.** Reine Funktionen/Services für Berechnungen (Budgetverbrauch, Cashflow, Prognose, Recurring-Termine, Vergleiche); Repositories für Persistenz.
- **Domänenmodelle & Persistenz:** drift-Tabellen und generierte Rows bleiben in `data/`; Domänenentitäten sind `freezed`-Klassen in `domain/`; Mapper in `data/mappers/`. `Transaction` bleibt eine Entität mit `TransactionType`-Enum (`expense`/`income`/`transfer`/`adjustment`) und validierter Factory, keine sealed Varianten (flaches Bearbeiten/Mapping). Report-/Aggregat-Viewmodels immutable (`freezed` oder Records), von Domänen-Services berechnet. Validierungsregeln aus §3 in Domänen-Factories/Validatoren, ohne DB testbar.
- **Datenbank:** eine `AppDatabase` pro Prozess im Writer-Background-Isolate; kein `readPool` für 50k in v1; WAL, `synchronous=FULL`, `foreign_keys=ON`, `busy_timeout=5000`, `cache_size=-8000`, `temp_store=MEMORY`, kein `mmap_size`; `PRAGMA optimize` nach Migrationen/Imports/Restores. FTS5/Aggregat-/Window-Queries über `customSelect`/`customStatement` (Muster §4.5/§4.6).

### 12.2 State Management

- **Riverpod + `riverpod_generator`** (`@riverpod` Codegen); `build_runner` läuft wegen freezed/drift ohnehin.
- Repositories/Services als einfache Provider; Screen-Controller als `AsyncNotifier`/`StreamNotifier`; `family` für ID-abhängige Abfragen.
- UI konsumiert `AsyncValue` nur an der Oberfläche; kein Provider greift direkt auf drift zu. Tests überschreiben Provider (DB, Clock, Platform-Channels) über `ProviderScope(overrides: …)`. Kein Service Locator; Bootstrap hält keine globalen Singletons außer der DB-Instanz.

### 12.3 Fehlerbehandlung

- **Typisierte sealed `AppFailure`-Exceptions:** `ValidationFailure`, `NotFoundFailure`, `CryptoFailure`, `ImportFailure`, `StorageFailure`; geworfen an Repository-/Service-Grenzen, getragen von `AsyncValue`, zentral in deutsche UI-Texte gemappt (§8.3).
- Formularvalidierung liefert Feld-Fehler direkt aus puren Validatoren – **kein** generisches `Result<T>`.
- Unerwartete Fehler werden geloggt und als generische Meldung angezeigt; keine Finanzdaten in Fehlertexten/Logs.

### 12.4 Navigation, Lokalisierung & Theme

- `go_router` + `go_router_builder` mit typisierten Routen; Parameterfehler werden Compile-Fehler.
- `StatefulShellRoute.indexedStack` mit drei Branches Start, Buchungen, Auswertungen (Tab-Zustand bleibt erhalten); Erfassung als Vollbild-Modal über Root-Navigator; Settings/Verwaltung/Details als Kindrouten; keine Deep-Link-Implementierung in v1, Routenstruktur schließt sie später nicht aus.
- `gen_l10n` mit ARB ab Tag 1, Deutsch als Vorlage, Englisch später; `intl` für Währung/Datum über `de_DE`.
- Material 3, Light/Dark nach Systemeinstellung, **fester Seed statt Dynamic Color**; Abstands-/Typografie-Tokens in `core/theme`; tabellarische Ziffern; Accessibility-Tokens/Kontrastregeln §5.2/§8.

### 12.5 App-Start, Bootstrap & Lifecycle

- `main()` macht nur Binding, Logging, globale Error-Handler, dann sofort `runApp`; Initialisierungsfehler werden sichtbar statt als schwarzer Screen.
- **Bootstrap-State-Machine:** `starting → locked → ready | failure`; öffnet DB im Background-Isolate, führt Migrationen aus (kein Seed in `onCreate`/Migrationen; Onboarding/Seed nach `ready`, §7.1), prüft Journal-Recovery vor Shell (§9.4/§8.5), prüft App-Sperre vor Shell (§9.1), zeigt Splash/Fehlerzustand.
- Nach `ready`/Entsperren: falls `onboarding_completed = 0` → Onboarding (§7.1), sonst Shell; Recurring-Catch-up läuft nach `ready`/Entsperren und bei jedem Resume (§11.3). Kein `ServiceWorker`/Hintergrund-Scheduler in v1.
- App-Lifecycle für App-Sperre: `paused` merkt Zeitstempel; `resumed` prüft Timeout und sperrt ggf.; während Biometrie/File-Picker/Share nicht sperren. App-Start bei aktivem `reset_pending` setzt Reset vor Shell/Onboarding fort (§9.6).

### 12.6 Logging, Diagnose & lokale Pipeline

- **Keine Telemetrie – dauerhaft:** kein Analytics, Crash-Reporting, Remote-Logging; Release ohne `INTERNET`-Permission ([ADR 0004](../../docs/adr/0004-no-telemetry-ever.md)).
- `logging`-Package mit benannten Loggern; Debug-Build loggt `info+` auf Konsole; Release schreibt `warning`/`error` in rotierende lokale Dateien im App-Support-Verzeichnis, **Gesamtbudget 20 MB**, älteste Datei überschreiben (genaue Aufteilung bei Umsetzung). **Keine Finanzdaten im Log:** keine Beträge, Titel, Empfänger, Kontonamen, Passphrase; nur Fehlertyp, Stacktrace, App-/Schema-Version, technische IDs. Diagnose-Screen: §8.6; Export nur durch ausdrückliche Nutzeraktion.
- **Lokale Pipeline:** kein GitHub Actions/Hosted-CI. `.githooks/pre-push` im Repo, aktiviert über `git config core.hooksPath .githooks`; dokumentiert in `AGENTS.md`/README.
  - `tool/ci.sh fast`: Format-Check (`dart format --set-exit-if-changed`), `flutter analyze` inkl. `custom_lint`/`riverpod_lint`, Unit- + Widget-Tests; Lints `flutter_lints`, strict-casts/inference/raw-types.
  - `tool/ci.sh full`: fast + komplette E2E-Suite + Release-APK-Build + Check, dass Release-Manifest keine `INTERNET`-Permission enthält.
  - **pre-push (Variante B):** immer `fast` + Smoke-E2E (Reisen 2, 10, 11); `full` nur manuell vor Merge/Release; nie direkt auf `main` pushen.
  - Flutter-Version pinnen (FVM/Version-File), damit lokale Pipeline und Goldens reproduzierbar sind.

### 12.7 Migrationsstrategie

- DB-Schema startet bei Version 1; jede Schemaänderung erhält neue Version, schrittweise Migration und Test **von jeder vorherigen Version**.
- Schema-Snapshots werden eingecheckt (drift `schema dump`/`make-migrations`); released Migrationen nie editieren; additive Änderungen zuerst.
- Dev-Datenbanken dürfen neu erzeugt werden, Release-Daten nie; kein destruktiver `onUpgrade`-Fallback in Release.
- Backup-Formatversion bleibt unabhängig von DB-Schema-Version; jede Schema-Version hat logische JSON-Migration auf aktuelles Schema + Export-/Restore-Round-Trip-Test (§4.7). Details §4.7/§9.4.

---

## 13. Teststrategie & Abnahmekatalog

**Quelle:** [Ticket 07](issues/07-architecture-testing.md), [Ticket 17](issues/17-sqlite-schema.md), [Ticket 26](issues/26-empty-states-accessibility.md), [Ticket 16](issues/16-security-backup-ux.md), [Ticket 15](issues/15-csv-import-design.md), [Research 04](research/04-encrypted-backup.md), [Research 05](research/05-csv-import-formats.md).

### 13.1 Testpyramide

- **Unit:** jede Domänenregel aus §3, Validatoren, Mapper, Berechnungen (Budgetverbrauch, Cashflow, Prognose, Recurring-Termine, Vergleichslogik, CSV-Normalisierung/Hash). Kein prozentuales Coverage-Gate.
- **Repository/Integration (drift-In-Memory/echtes SQLite):** Queries, Constraints, Soft-Delete/Archivierung, FTS-Trigger inkl. Umbenennung von Kategorie/Konto und „Ohne Kategorie“, FTS-Rebuild, Query-Plan-Assertions, Budgetversionsauflösung, Occurrence-/Import-Unique-Indizes, Migrationen von jeder Version, 50k-Lastfälle.
- **Widget:** Kernflows mit überschriebenen Providern/Fake-Repositories (Erfassung, Liste/Filter, Konten, Budgets, Monatsbericht); gemeinsame Zustandskomponenten (EmptyState, Skeleton, Fehlerbanner, Fortschritt); Semantik-/Fokus-/Kontrast-/Textskalen-Tests (§8.11).
- **E2E (`integration_test`, physisches Android-Gerät):** echte DB, echter Router, echte Krypto; Plattformränder (Dateiauswahl, Biometrie, Share) über Channel-Mocks; injizierte Uhr für deterministische Recurring-/App-Lock-/Report-Fälle. Jede Kernreise hat eine eigene Datei:

| # | E2E-Reise | Smoke? |
|---|---|---|
| 1 | Onboarding: erster Start, erstes Konto mit Anfangsbestand, 16 Seed-Kategorien; zusätzlich Skip-Pfad und Restore-Einstieg | — |
| 2 | Ausgabe betrag-first erfassen, Undo, Erscheinen auf Startseite und Liste | **Smoke** |
| 3 | Einnahme und Umbuchung (Vermögen ↔ Verbindlichkeit) | — |
| 4 | Buchung bearbeiten und löschen (inkl. Adjustments nicht löschbar) | — |
| 5 | Konto anlegen, archivieren/wiederherstellen, Saldenabgleich | — |
| 6 | Budget anlegen, Verbrauch nach Buchung, Änderung im laufenden/folgenden Monat (Historie stabil, kein Vormonats-Kopieren), Löschen | — |
| 7 | Liste: FTS5-Suche, Filter, Gruppierung, laufende Kontostände, Pagination | — |
| 8 | Monatsbericht: Kennzahlen, Budgetabschnitt, Prognose mit/ohne genug Daten, Top-5-Ausgaben, Drill-downs | — |
| 9 | CSV-Import: Mapping/Vorlage, Vorschau, Import, Duplikat-Skip, Undo | — |
| 10 | Backup/Restore: Export/Share oder Datei, Restore ersetzt Daten, falsche Passphrase, korrupte Datei | **Smoke** |
| 11 | Wiederkehrende Buchung: Regel anlegen, Uhr vorstellen, Catch-up beim Resume, keine Duplikate, Skip/Pause | **Smoke** |
| 12 | App-Sperre: aktivieren, Hintergrund/Vordergrund/Timeout, entsperren | — |

- **Smoke-Split:** Reisen 2, 10, 11 laufen bei jedem Branch-Push (pre-push); der Rest in der manuellen Full-Suite.
- **Golden-Tests:** fokussierter Satz für Design-System-Komponenten plus Startseite, Erfassung und Monatsbericht in der gewählten D-Richtung, lokal mit gepinnter Flutter-Version und gebündelten Fonts (Ticket 08/07).
- **Testdaten:** Fixtures nur Dev/E2E/Benchmark, nie im Produkt-Flow; 50k-Seed reproduzierbar; Backup-/CSV-Fixtures versioniert.

### 13.2 Verbindliche Spezialtests

- **Backup/Krypto:** RFC-9106-Argon2id-Testvektor, AES-GCM-Testvektoren, AAD-/Nonce-/Header-/Ciphertext-Manipulation, falsche Passphrase, abgeschnittene Dateien, KDF-Grenzen, Decompression-Bomb, unbekanntes Format/Cipher, neueres/älteres Schema inkl. JSON-Migration, doppelte UUIDs, fehlende Referenzen, Counts-Abweichung, Disk-full, Crash an jedem Swap-Schritt + Journal-Recovery, 50k-Round-Trip inkl. Soft-Deletes/Archivierungen/Budgets/Transfers/Regeln, Unicode/NFD/NFC-Passphrase mit Emoji/Leerzeichen, leeres Backup, Backup von anderem Gerät.
- **Android Backup/Security (manuell/Gerät):** `adb shell bmgr backupnow` + Logcat, D2D-Script (cloud-backup + device-transfer excluden), Share-Sheet/SAF/FileProvider-`content://`, File-Picker aus Drive/Downloads inkl. `retrieveLostData`, Biometrie/PIN-Fallback/Lockout/Timeout, Screenshot/Recents blockiert (`FLAG_SECURE`), Release-Manifest ohne `INTERNET`-Permission.
- **CSV:** Fixtures/Testfälle T01–T30 aus Research 05 + Ticket-15-Abweichungen (§10.12), Unit-Normalisierung, 50k/20MB-Commit, Abbruch/Rollback, `failed`-Batch, Undo/Re-Import, Vorlagen-Prefix, IBAN-Konflikt/eigene Umbuchung.
- **Datenbank/Migration:** Constraint-Tests (§4.8), FTS-Trigger/Rebuild, Query-Plan-Assertions, Migration jeder Vorgängerversion mit 50k-Daten + `foreign_key_check`, Restore-Staging mit FTS-Rebuild.
- **Recurring:** Wiederholungsmathematik (Monatsletzter/Klemme/Schaltjahr/Intervalle/Start/Ende), Catch-up chronologisch/atomar/idempotent inkl. Tombstones, Edit/Skip/Pause/Resume/Beendet, Archiv-Auto-Pause ohne Auto-Resume.
- **Zustände/Accessibility:** §8.11 (Empty States, Skeletons >150 ms, Fehlerhierarchie, Speicher voll, Bootstrap-/Restore-/Reset-Fehler, Fokus/Semantik/TalkBack, Token-Kontrast, Textskalen bis 200 %, Reduced Motion, Test auf Retry-Idempotenz).

### 13.3 Abnahmekriterien für v1 (Release-Gates)

1. Alle in §7, §9, §10, §11 beschriebenen Flows funktionieren; alle 12 E2E-Reisen bestehen auf physischem Gerät; Smoke-Reisen bestehen bei jedem pre-push.
2. Performance-Ziele aus §14 auf echter Midrange-Android-Hardware mit 50k-Buchungen/10 Jahren erfüllt (Cold Start, 60 fps, Monatsbericht, Speichern, Suche, Import, Backup/Restore) und Query-Plan-Assertions bestehen.
3. Backup/Restore-Security-Checkliste + Fehlerfälle/Crash-Recovery bestehen; Android Auto-Backup/Device-Transfer nachweislich deaktiviert.
4. CSV-Testfälle T01–T30 (mit Ticket-15-Abweichungen) und 50k-Commit/Rollback bestehen.
5. Migrationen von jeder vorherigen Schema-Version bestehen; FTS-Rebuild/Integrität; Restore-Round-Trip für jede Schema-Version.
6. Accessibility-Checkliste (TalkBack, Switch Access, externe Tastatur, 200 % Text, Querformat, Kontraste, Reduced Motion) besteht; globale Zustände §8 sind umgesetzt.
7. Release-APK baut; Manifest enthält keine `INTERNET`-Permission; keine Telemetrie/Netzwerkaufrufe; keine Finanzdaten in Logs; GPL-3.0-Lizenz/Quellenangaben und gebündelte Lizenzen vorhanden.
8. App-Label `Saldovo`, `applicationId`/`namespace` `de.saldovo.app`, Icon-Kit „Zwei Hälften“ integriert, kein eigener Splash; `core/theme` Tokens kontrastgeprüft.
9. Keine offenen Produktentscheidungen; alle Abweichungen von dieser Spec nur mit neuem Ticket/ADR und begründetem Test.

---

## 14. Performance-Budgets & Abnahmekriterien

**Quelle:** [Map](map.md), [Ticket 03](issues/03-sqlite-performance-50k.md), [Research 03](research/03-sqlite-performance-50k.md), [Research 04](research/04-encrypted-backup.md), [Ticket 12](issues/12-start-page.md), [Ticket 13](issues/13-monthly-report.md), [Ticket 14](issues/14-transaction-list.md), [Ticket 17](issues/17-sqlite-schema.md).

### 14.1 Verbindliche Zielwerte

| Bereich | Ziel / Budget | Messung / Bedingung |
|---|---|---|
| Datenvolumen | **50.000 Buchungen / 10 Jahre**; ~5 Konten, 19 Kategorien; DB ca. 30 MB | Seed-Daten; Midrange-Android (API 26, 3–4 GB RAM, eMMC), nicht nur Emulator |
| Cold Start | **< 2 s** vom Prozessstart bis zum ersten vollständigen Home-Frame | Inkl. DB-Open, Migration, erste Query; DB-/Isolate-Anteil separat ausweisen; kein eigener Splash |
| Buchungsliste | **60 fps** beim Scrollen (50k Daten, tiefe Keyset-Seiten, schnelle Flings, Filterwechsel) | Keine Frames > 16 ms durch DB/Mapping; Speicher stabil; Keyset `(occurred_at, id)` + `LIMIT 51`, Seiten 50 (Tablet 100) |
| Monatsbericht | **< 300 ms** | Normaler Monat und Worst Case (alle 50k in einem Monat, z. B. nach CSV-Import); on-the-fly, keine Summary-Tabelle |
| Speichern | **< 100 ms** (p95 über 100 Buchungen) | Tap „Speichern“ bis Bestätigung/Undo-Snackbar, mit FTS-Triggern/allen Indizes, auch bei aktivem Home-Stream; `synchronous=FULL`; Fallback `NORMAL` nur mit dokumentierter Messung |
| Suche | **250 ms Debounce**; FTS5 statt LIKE; kein Full Scan im Worst Case | Query im DB-Isolate; FTS-Prefix/`remove_diacritics`; Sequenz-Token |
| Laufende Kontostände | Seitenweise gebündelt, kein N+1; Covering-Indizes | §4.6; Cache seitenweise, bei Ledger-Mutation invalidieren |
| CSV-Import | max. 20 MB / 50.000 Zeilen; Fortschritt „X von Y“; UI responsiv | Parsen/Validieren im Background-Isolate; ein atomarer Commit; 10k-Zeilen-UI-Test; Abbruch vor Commit |
| Backup/Restore | max. 64 MiB Datei / 128 MiB dekomprimiert; 50k-Round-Trip; Argon2id 0.5–2 s Ziel | Argon2id 64 MiB/t=3/p=1 pure Dart im Isolate; Low-End-Fallback 32 MiB/t=3 oder 19 MiB/t=2 nur mit Messung; Export/Restore im Isolate, Fortschritt |
| Ladezustände | Skeleton erst nach ~150 ms; kein Voll-Load | §8.2; reaktive lokale Streams, kein Pull-to-Refresh |
| DB-Konfiguration | WAL, `synchronous=FULL`, `foreign_keys=ON`, `busy_timeout=5000`, `cache_size=-8000`, `temp_store=MEMORY`, kein `mmap_size` | Ein Writer-Isolate; `PRAGMA optimize` nach Migration/Import/Restore; WAL-Auto-Checkpoint nicht deaktivieren |

### 14.2 Host-Benchmark als Orientierung (Research 03)

Setup: 50.000 Buchungen, 2017-01-01 bis 2026-12-05, 5 Konten, 19 Kategorien, ~8 % Umbuchungen; SQLite 3.46.1, Python, x86-Host, warmer OS-Cache; 25 Wiederholungen, Median/p95. **Kein Android-Wert** — drift-Mapping, Isolate-Transfer und UI-Rendering kommen zusätzlich dazu. Skript [`research/benchmark_50k.py`](research/benchmark_50k.py), Rohdaten [`research/benchmark_50k_results.json`](research/benchmark_50k_results.json).

| Operation | Median | p95 |
|---|---:|---:|
| Liste erste Seite (`LIMIT 51`) | 0,16 ms | 0,19 ms |
| Keyset tief (`(date,id) < (?,?)`) | 0,16 ms | 0,20 ms |
| OFFSET 49.950 (verworfen, nicht v1) | 2,80 ms | 3,27 ms |
| Monatsreport | 0,50 ms | 0,54 ms |
| 12-Monats-Trend | 7,93 ms | 8,97 ms |
| Vermögenshistorie 12 Monate | 12,52 ms | 18,00 ms |
| Kontostände naiv (CTE) | 106,88 ms | 136,12 ms |
| Kontostände korreliert + Covering | 10,99 ms | 18,68 ms |
| Suche `LIKE` kein Treffer (verworfen) | 67,92 ms | 83,82 ms |
| FTS Prefix `Wochen*` | 0,20 ms | 0,24 ms |
| FTS kein Treffer | 0,017 ms | 0,018 ms |
| Einzelinsert mit FTS-Triggern/7 Indizes | 0,128 ms | 0,332 ms |
| Batch 500 Inserts (eine Transaktion) | 72,0 ms (500 Zeilen) | — |
| FTS-Rebuild 50k | 116,0 ms (einmalig) | — |
| Open + erste Seite (Host-Untergrenze) | 0,49 ms | 0,59 ms |

**Interpretation:** Liste/Reports/Trend sind bei 50k kein Problem; der kritische Query-Entwurf ist die Kontostand-Query (deshalb Covering-Indizes/korrelierte Form in §4.4/§4.6, nicht naive CTE). `LIKE` ist ohne Treffer ein Full Scan; FTS5 ist um Größenordnungen besser. Schreibkosten sind Host-seitig gering; auf Android dominieren Commit/fsync, deshalb `synchronous=FULL` messen und nur bei dokumentierter Zielverletzung auf `NORMAL` fallen.

### 14.3 Must-test-in-Prototype & Abnahme (Priorität)

Die ersten fünf sind Go/No-Go-Tests auf echtem Midrange-Android mit 50k-Seed-Daten:

1. **Cold Start:** Prozessstart bis erster vollständiger Home-Frame inkl. DB-Open, erster Query, Migration; Ziel < 2 s, DB-Anteil separat.
2. **Liste 60 fps:** tief scrollen (10k+), schnelle Flings, Filterwechsel; Perfetto/DevTools: keine Frame > 16 ms durch DB/Mapping; Speicher stabil.
3. **Suche:** FTS5-Worst-Case (häufiger Treffer, kein Treffer, Umlaute/ß, Prefix, Sonderzeichen), Indexgröße/Rebuild; Bestätigung, dass FTS5 gegenüber LIKE gewählt bleibt.
4. **Reports:** Monatsreport, 12-Monats-Trend, Vermögenshistorie normal und Worst Case (alle 50k in einem Monat) < 300 ms.
5. **Kontostände:** 5 und 20 Konten, kalt/warm, korrekt nach Edit/Soft-Delete/Undo/Transfer/Import; berechnet vs. naiv; kein N+1.
6. **Speichern < 100 ms:** p95 über 100 Buchungen mit FTS-Triggern/allen Indizes/aktivem Home-Stream.
7. **CSV-Import 50k:** Parsen im Isolate, eine Transaktion, Fortschritt, Abbruch, Fehler-Rollback, FTS-Trigger vs. Rebuild, Dauer/Speicher/UI-Freezes/Streams.
8. **Migrationen:** jede Schema-Version → aktuell mit 50k-Daten, Index-/FTS-Neuaufbau, `foreign_key_check`, Abbruch/Recovery, Dauer.
9. **Backup/Restore 50k:** Export, Entschlüsselung, Staging, FTS-Rebuild, Kaltstart nach Restore, Argon2id-Zeit/Speicherpeak.
10. **Query-Plan-Assertions:** alle Hot Queries (`EXPLAIN QUERY PLAN`) in Tests festhalten; kein `SCAN transactions` ohne Filter; FTS-Join nutzt Integer-PK.
11. **Soft-Delete/Undo:** alle Queries mit/ohne `deleted_at IS NULL`, partielle Indizes, Unique Budget nach Soft-Delete/Neuanlage, Hard Purge + FTS.
12. **Umbuchungen:** Konto-Filter Quelle/Ziel/beide, laufende Salden, Nettovermögen neutral, Report-Ausschluss.
13. **Grenzfälle:** leerer Monat, Schaltjahr, Jahreswechsel, 10-Jahres-Range, lokales Datum vs. keine Audit-Timestamps, negative Salden/Verbindlichkeiten, archivierte Konten/Kategorien.
14. **Low Storage/Low Memory:** 30 MB DB + WAL, wenig freier Platz, App-Kill während Write/Import, WAL-Recovery, `SQLITE_FULL`/`SQLITE_BUSY`.
15. **`PRAGMA optimize`/ANALYZE:** Plan nach Import/Migration, Kosten beim Start, Cache-Größen 2 MB vs. 8 MB vergleichen.
16. **Mehrere Streams:** Home + Liste + Report gleichzeitig, Write löst alle aus, Debounce, keine veralteten Daten/Locks während Import/Backup.

**Release-Gate:** Punkte 1–5 bestehen auf dem Zielgerät; Punkte 6–16 sind Teil der Full-Suite/vor Release; Messwerte werden dokumentiert. Wenn ein Ziel verfehlt wird, zuerst Query/Index/Isolate/UI-Profiling optimieren; Speicherziel-Ausnahmen nur mit dokumentierter Messung (z. B. `synchronous=NORMAL`) und erneutem Test.

---

## 15. Risiken & offene Implementierungsfragen

**Alle Produktentscheidungen sind getroffen; diese Spec ist build-ready.** Die folgenden Punkte sind Verifikations-/Umsetzungsrisiken mit dokumentiertem Default und Test-Gate — keine offenen Produktfragen:

1. **Design-Tokens:** Exakte Token-Namen/Werte (Abstände, Typografie-Stufen, Radien, Kontosalden-Typostufe) werden beim Aufbau von `core/theme` aus dem D-Prototyp/Ticket 08/26 festgezogen und per Kontrast-/Golden-Test abgesichert (`accent-text`, `muted`, `faint`-Nutzung).
2. **Argon2id-Performance:** pure Dart, 64 MiB/t=3/p=1 im Isolate; Ziel 0,5–2 s. Auf langsamem Gerät ggf. Fallback-Profil (32 MiB/t=3 oder 19 MiB/t=2) mit Messung; Restore muss alle Header-Profile innerhalb der KDF-Grenzen lesen; Speicherreihenfolge beachten (Argon2-Speicher freigeben vor JSON/Deflate).
3. **`synchronous=FULL` vs. Speichern < 100 ms:** auf Zielgerät p95 messen; `NORMAL` nur als dokumentierter Fallback bei Zielverletzung.
4. **Backup-Größe/Peak bei 50k:** JSON ~20 MB, deflate ~3–6 MB, Base64 ~4–8 MB; 64/128-MiB-Limits und Isolate-Speicherpeak testen; bei Bedarf später `formatVersion 2` (binärer Container/Streaming-Parser/SQLite-Snapshot) als eigener Effort, nicht v1.
5. **CSV-Formatdrift:** Banken ändern Exporte; generische Engine + Header-Synonyme + Vorlagen + Fixtures T01–T30; neue Formate werden als Fixture/Testfall ergänzt, keine Bank-Presets/Sonderparser. Zukunftsdatum bewusst Fehler, nicht Warnung.
6. **Android-Gerätematrix:** API 26/31/35/36 und Hersteller (Samsung/Pixel/One UI/Material You) für Biometrie/Lockout, SAF/FileProvider/Share, Auto-Backup/D2D, `FLAG_SECURE`/Recents, physisches Gerät testen; Emulator reicht nicht für Performance/Launcher.
7. **App-Icon/Logo:** vor Launch professionelle Trademark-Clearance (nicht durch Kit-Prüfung ersetzt); Test auf physischen Launchern inkl. Parallax/Themed Icons; CMYK/Pantone nur bei Printbedarf.
8. **Paket-/Toolchain-Risiken:** `share_plus` 13.x verlangt Flutter ≥ 3.38.1, Dart ≥ 3.10, Java 17, Kotlin 2.2.0, AGP ≥ 8.12.1, Gradle ≥ 8.13; `file_picker` v13-API; `local_auth` braucht `FlutterFragmentActivity`/`USE_BIOMETRIC`; `cryptography`/`cryptography_flutter` Release-Kadenz beobachten; Versionen pinnen; GPL-3.0-Kompatibilität (Apache-2.0/MIT/BSD-3) prüfen; keine Telemetrie-/Netzwerk-Dependencies.
9. **Local-first-/Datenverlust-Risiko:** Kein Sync in v1; Datenverlust nur durch Geräteverlust ohne Backup. Backup ist explizit und verschlüsselt; keine aktiven Erinnerungen in v1. Späterer Sync braucht eigenes Design (`updated_at`/Change-Log/Zeitzonen/Merge), UUIDs + Soft-Deletes sind Vorbereitung, kein Sync-Format.
10. **Zeit-/Zeitzonenverhalten:** lokale Wanduhrzeit ohne Umrechnung; Future-Dates verboten inkl. kleiner Clock-Skew-Toleranz (Implementierungsparameter, klein halten); Datumswechsel kann Monatszuordnung ändern (gewollt); Uhrzeit-Defaults §3.2.3 sind Implementierungspräzisierung, UI zeigt nur Datum.
11. **`reset_pending`/Crash-Recovery:** Unterbrechungen an jedem Schritt testen; Idempotenz von Reset/Retry/Journal-Recovery; keine falsche Onboarding-Erfolgsanzeige vor Abschluss.
12. **Accessibility/Textskalierung:** TalkBack/Switch Access/externe Tastatur/200 %/Querformat manuell prüfen; Charts mit Textalternative; keine Gesten als einziger Weg; Kontraste per Theme-Test.
13. **E2E-Strategie:** bleibt lokal am starken Rechner mit physischem Android-Gerät; kein VPS-/Emulator-CI (KVM-freie Hetzner-Hosts ungeeignet, Research 22/23/24). Optionales VPS-Upgrade x86_64/4 vCPU/8 GB/80 GB nur für Komfort/Builds, nicht Produkt-Scope.

---

## 16. Referenzen & Traceability

**Alle Tickets der Map sind resolved; die Spec ist das verbindliche Ergebnis. Keine Implementierung in diesem Effort.**

### 16.1 Tickets (Wayfinder)

| Ticket | Titel | Typ | Status | Beitrag zur Spec |
|---|---|---|---|---|
| [01](issues/01-scope-und-grundsatzentscheidungen.md) | Scope & Grundsatzentscheidungen v1.0 | grilling | resolved | Scope, Ziele, Grundsatzentscheidungen (§1, §2); durch spätere Tickets präzisiert |
| [02](issues/02-bluecoins-teardown.md) | Bluecoins-Teardown | research | resolved | Produktpositionierung/Differenzierung (§1.1, §1.6) |
| [03](issues/03-sqlite-performance-50k.md) | SQLite/drift-Performance bei 50k Buchungen | research | resolved | SQLite-Strategie, Indizes, Query-Muster, Benchmark (§4, §14) |
| [04](issues/04-encrypted-backup.md) | Verschlüsseltes Backup: Format, Crypto & Android | research | resolved | Backup-Format/Krypto/Android-Grundlagen (§9) |
| [05](issues/05-csv-import-formats.md) | CSV-Import: Formate, Mapping & Validierung | research | resolved | CSV-Formate/Validierung/Testfälle (§10) |
| [06](issues/06-domain-model.md) | Domänenmodell, Begriffe & Berechnungsregeln | grilling | resolved | Entitäten, Regeln, Metriken, Glossar, ADRs 0001–0003 (§3; Budgetteil durch 11 überholt) |
| [07](issues/07-architecture-testing.md) | App-Architektur & Teststrategie | grilling | resolved | Architektur, State, Fehler, Tests, Pipeline, Logging, Bootstrap (§12, §13) |
| [08](issues/08-design-system-navigation.md) | Design-System, Navigation & App-Shell | prototype | resolved | D · Gewählt, Tokens, Shell/Settings-IA, Prototypen (§5; Kontrast durch 26 korrigiert) |
| [09](issues/09-add-transaction-flow.md) | Betrag-first-Erfassungsflow | prototype | resolved | Erfassung, Vorschläge, Defaults, Validierung, Undo (§7.3) |
| [10](issues/10-accounts-reconciliation.md) | Konten & Saldenabgleich | grilling | resolved | Kontenmodell, Anfangsbestand, Abgleich, Adjustments, Archivierung (§3.2.1, §7.5) |
| [11](issues/11-budget-model.md) | Budgetmodell & Budgetverwaltung | grilling | resolved | Stehende Budgets, effektive Monate, Verbrauch, UI (§3.2.4, §7.7; Startseiten-Top-3 durch 12 revidiert) |
| [12](issues/12-start-page.md) | Startseite: laufender Monat | prototype | resolved | D/Gewählt, Phasen-Hero, Kategorien/Budgets inline, Nettovermögen zuletzt (§7.2) |
| [13](issues/13-monthly-report.md) | Monatsrückblick & automatische Vermögensprognose | prototype | resolved | A · Erzählung, Monatsbericht, Prognose, Top-5-Einzelausgaben (§7.8; Titel „Monatsbericht“) |
| [14](issues/14-transaction-list.md) | Transaktionsliste, Suche & Filter | prototype | resolved | C · Kontoauszug, laufende Salden, FTS5, Filter, Pagination, Aktionen (§7.4) |
| [15](issues/15-csv-import-design.md) | CSV-Import: Design & Verhalten | grilling | resolved | Kompletter CSV-Flow, IBAN, Hash/Occurrence, Batches, Undo (§10; `Account.iban`) |
| [16](issues/16-security-backup-ux.md) | Sicherheit, Backup & Restore UX | grilling | resolved | App-Sperre, Backup/Passphrase, Restore-Staging, Auto-Backup aus, Reset, Settings-IA (§9) |
| [17](issues/17-sqlite-schema.md) | SQLite-Schema, Migrationen & Sync-Readiness | grilling | resolved | DDL, Indizes, FTS5, Queries, Migrationen, Restore-Staging (§4) |
| [18](issues/18-spec-consolidation.md) | Build-ready Spec konsolidieren | task | resolved | Diese Spec (Konsolidierung; Stack/Budget/E2E-Leitplanken übernommen) |
| [19](issues/19-recurring-transactions.md) | Wiederkehrende Buchungen & Catch-up-Auto-Eintrag | grilling | resolved | Recurring-Modell, Mathematik, Catch-up, Lifecycle, UI (§11) |
| [20](issues/20-react-native-feasibility.md) | React-Native-Machbarkeit | research | resolved | Research-Grundlage Stack-Entscheidung; verworfen (nur Referenz) |
| [21](issues/21-stack-decision-react-native.md) | Stack-Entscheidung: Flutter vs. React Native | grilling | resolved | **Flutter bleibt**, keine RN-Revision, E2E lokal am physischen Gerät (§2) |
| [22](issues/22-build-resources-vps.md) | Code- und Test-Ressourcen auf dem VPS | research | resolved | Stack-/E2E-Entscheidung; kein RN-Grund (nur Referenz) |
| [23](issues/23-vps-upgrade-scenario.md) | VPS-Upgrade-Szenario x86_64/4C/8GB | research | resolved | Optionales Upgrade für Komfort/Builds, nicht E2E/Produkt (§1.4, §15) |
| [24](issues/24-e2e-tests-on-vps.md) | E2E-Tests auf dem VPS | research | resolved | Kein E2E-Hosting auf VPS; lokal am physischen Gerät (§2, §13, §15) |
| [25](issues/25-onboarding-default-data.md) | Onboarding & Default-Daten | grilling | resolved | Onboarding-Flow, 16 Standardkategorien, Seed-Mechanik, kein Demo-Set (§7.1) |
| [26](issues/26-empty-states-accessibility.md) | Empty States, Fehlerzustände & Accessibility der übrigen Screens | grilling | resolved | Zustandssystem, Fehlerhierarchie, Kontrast-/A11y-Korrekturen, Matrix (§8, §5.2, §9.1, §9.6) |
| [27](issues/27-branding-identifiers.md) | Produktname, Branding & technische Bezeichner | grilling | resolved | Saldovo, `de.saldovo.app`, Paket `saldovo`, kein Splash, Brand-Regeln (§5.3, §9.2) |
| [28](issues/28-app-icon-logo.md) | App-Icon & Logo | prototype | resolved | A · Zwei Hälften, Adaptive Icon, Kit/Assets, Lizenz (§5.3) |

### 16.2 Research-Dokumente & Daten

- [Research 02 – Bluecoins-Teardown](research/02-bluecoins-teardown.md)
- [Research 03 – SQLite/drift-Performance bei 50k](research/03-sqlite-performance-50k.md), [Benchmark-Skript](research/benchmark_50k.py), [Rohdaten](research/benchmark_50k_results.json)
- [Research 04 – Verschlüsseltes Backup: Format, Krypto & Android](research/04-encrypted-backup.md)
- [Research 05 – CSV-Importformate im DACH-Raum](research/05-csv-import-formats.md)
- [Research 20 – React-Native-Machbarkeit](research/20-react-native-feasibility.md)
- [Research 22 – Code-/Test-Ressourcen VPS](research/22-build-resources-vps.md)
- [Research 23 – VPS-Upgrade-Szenario](research/23-vps-upgrade-scenario.md)
- [Research 24 – E2E-Tests auf dem VPS](research/24-e2e-tests-on-vps.md)

### 16.3 ADRs & Glossar

- [GLOSSARY.md](../../GLOSSARY.md) – kanonische Domänenbegriffe (§3.5)
- [ADR 0001 – Ledger-only balances with adjustment transactions](../../docs/adr/0001-ledger-only-balances.md)
- [ADR 0002 – Untyped categories with net budget consumption](../../docs/adr/0002-untyped-categories-net-budgets.md)
- [ADR 0003 – Local wall-clock timestamps](../../docs/adr/0003-local-wall-clock-timestamps.md)
- [ADR 0004 – No telemetry, ever](../../docs/adr/0004-no-telemetry-ever.md)
- [ADR 0005 – Flutter for the local Android MVP](../../docs/adr/0005-flutter-for-the-android-mvp.md)
- [ADR 0006 – Standing category budgets with effective-month history](../../docs/adr/0006-standing-category-budgets.md)
- [ADR 0007 – Recurring rules catch up on open and never regenerate an occurrence](../../docs/adr/0007-recurring-catchup-and-occurrence-tombstones.md)

### 16.4 Prototypen, Branding & Map

- [Wayfinder-Map Saldovo lokales Kern-MVP](map.md)
- Prototypen: [App-Shell 08](prototype/08-app-shell.html), [Erfassung 09](prototype/09-add-transaction-flow.html), [Startseite 12](prototype/12-start-page.html), [Monatsbericht 13](prototype/13-monthly-report.html), [Buchungsliste 14](prototype/14-transaction-list.html) (jeweils lokal mit `python3 -m http.server 8765` in `.scratch/saldovo-mvp/prototype/`; D/A/C-Stände sind Referenz, die Spec ist verbindlich).
- Branding: [Brief](branding/brief.md), [Logo-Kit](branding/kit/README.md), [Brand Guidelines](branding/kit/guidelines/brand-guidelines.md), [Prüfprotokoll](branding/kit/tests/test-results.md), [Android-Handoff](branding/kit/app/android/README.md) (Kit-Assets unter `branding/kit/`; Übernahme in App/`res/` ist Implementierung).
- Lokale Pipeline/Hooks: `.githooks/pre-push`, `tool/ci.sh fast|full` (Implementierungsartefakte; Vorgaben §12.6).

*Ende der Spec.*
