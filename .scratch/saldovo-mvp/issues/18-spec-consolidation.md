# Build-ready Spec konsolidieren

Type: task
Status: resolved
Blocked by: 06, 07, 08, 09, 10, 11, 12, 13, 14, 15, 16, 17, 19, 25, 26, 27, 28

## Question

Wie wird aus den aufgelösten Tickets und Research-Findings ein build-ready Spec, das Implementierungs-Agenten ohne weitere Produktentscheidungen nutzen können?

## Task

- Stack-Entscheidung übernehmen: **Flutter bleibt** ([Ticket 21](21-stack-decision-react-native.md)); die technischen Entscheidungen aus 01/03/04/07/08/17 gelten unverändert. Keine RN-Revision.
- **Budgetmodell:** [Ticket 11](11-budget-model.md) ist maßgeblich (stehende Beträge pro Kategorie, effektive Monate, monatlicher Verbrauch); nicht das ursprüngliche Monatsbudget aus Ticket 06.
- E2E-Teststrategie festhalten: lokal am starken Rechner mit physischem Android-Gerät; kein Emulator/VPS-Hosting.
- `.scratch/saldovo-mvp/spec.md` erstellen/aktualisieren mit:
  - Vision, Zielgruppe, Nicht-Ziele, Scope.
  - Screen-Inventar und detaillierte UX-Flows (Start, Buchungen, Erfassung, Auswertungen, Settings).
  - Domänenmodell, Glossar, Berechnungsregeln, Schema.
  - Sync-ready-Felder, Backup/Restore, CSV-Import.
  - Architektur, State Management, Teststrategie.
  - Performance-Budgets und Abnahmekriterien.
  - Offene Fragen/Risiken.
- Alle Tickets und Research-Dokumente verlinken.
- Keine Implementierung; nur Spec.

## Answer

**Ergebnis:** Der build-ready Spec liegt unter [`../spec.md`](../spec.md). Er konsolidiert alle 28 Tickets, die Research-Dokumente 02/03/04/05/20/22/23/24, die gewählten Prototypen, das Glossar, die ADRs 0001–0007 und das Branding-Kit; es wurde keine Implementierung angelegt.

**Übernommene Leitplanken:**

- **Stack:** Flutter bleibt ([Ticket 21](21-stack-decision-react-native.md)); keine RN-Revision. Flutter stable, minSdk 26, drift + sqlite3_flutter_libs, Riverpod, go_router, freezed, intl, local_auth, cryptography + cryptography_flutter, share_plus, file_picker, unbefristet keine Telemetrie und Release ohne `INTERNET`-Permission.
- **Budgetmodell:** [Ticket 11](11-budget-model.md) ist maßgeblich — stehende Beträge pro Kategorie mit `effective_month`-Versionen, monatlicher Netto-Verbrauch, keine Monatsdatensätze, kein Rollover, Löschen entfernt das Budget überall; Startseiten-Darstellung inline in Kategorien (Ticket 12).
- **E2E-Strategie:** lokal am starken Rechner mit physischem Android-Gerät; kein Emulator/VPS-Hosting (Tickets 07/21/24); optionales VPS-Upgrade nur für Komfort/Builds.
- **Revisionen bereinigt:** Recurring in v1 (Ticket 19), keine Audit-Timestamps (Ticket 06/ADR 0003), untypisierte Kategorien + nullable (Ticket 06/09), `synchronous=FULL` (Ticket 17), Backup-Format/Krypto aus Research 04, CSV generisch ohne Bank-Presets (Ticket 15), Design D · Gewählt inkl. Ticket-26-Kontrastkorrekturen, Onboarding/16 Standardkategorien ohne Demo-Set (Ticket 25), Icon „Zwei Hälften“ (Ticket 28).

**Struktur des Specs:** Vision/Scope, Grundsatzentscheidungen/Stack, Domänenmodell/Glossar/Berechnungsregeln, SQLite-Schema/FTS5/Migrationen, Design-System/Branding/App-Shell, Screen-Inventar, UX-Flows, Zustände/Accessibility, Sicherheit/Backup/Restore/Reset, CSV-Import, wiederkehrende Buchungen, Architektur/Pipeline, Teststrategie/Abnahmekatalog, Performance-Budgets, Risiken sowie vollständige Traceability.

**Konsequenz für die Map:** Ticket 18 ist die letzte Frontier-Ticket; die Map ist mit diesem Spec vollständig. Keine offenen Produktentscheidungen.
