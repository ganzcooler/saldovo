# SQLite/drift-Performance bei 50k Buchungen

Type: research
Status: resolved
Blocked by:

## Question

Welche SQLite-/drift-Architektur, Indizes, Query-Muster und Aggregationsstrategie halten 50k Buchungen über 10 Jahre performant (Cold Start, Liste, Filter, Suche, Monatsreport, Kontostände, Vermögenshistorie)?

## Research brief

- Quellen: drift-Dokumentation, SQLite-Doku (WAL, Query Planner, FTS5, Keyset-Pagination), Flutter-Isolate/Background-Isolate, Erfahrungsberichte/Benchmarks.
- Prüfen:
  - drift vs. sqflite/raw SQL für dieses Datenvolumen.
  - Keyset-Pagination vs. OFFSET; Lazy Loading; `LIMIT`.
  - Indizes für `(date)`, `(account_id, date)`, `(category_id, date)`, `(type, date)`, Soft-Delete-Partial-Indizes.
  - FTS5 für Bezeichnung/Notiz vs. LIKE.
  - Monatsaggregate on-the-fly vs. Summary-Tabelle/Materialized View; Cache-Invalidierung.
  - Migrationen, Schema-Versionierung, WAL, Foreign Keys.
  - Cold-Start-Kosten (DB-Open, Migration, erste Query).
- Output: `.scratch/saldovo-mvp/research/03-sqlite-performance-50k.md` mit empfohlener Strategie, konkreten Query-/Index-Beispielen, Fallstricken und einer Liste „must test in prototype“.
- Keine App-Implementierung; ein kleines Wegwerf-Benchmark-Skript ist okay, wenn es die Empfehlung stützt.

## Answer

**Empfohlene Strategie:** drift mit nativem SQLite (nicht sqflite), WAL + `synchronous=NORMAL` + `foreign_keys=ON`, Keyset-Pagination, partielle Soft-Delete-Indizes, FTS5 für Titel/Notiz, Aggregationen und Kontostände on-the-fly. Details, DDL, Query-Beispiele, Fallstricke und Quellen: [research/03-sqlite-performance-50k.md](../research/03-sqlite-performance-50k.md).

1. **drift statt sqflite:** Typsicherheit, getestete Migrationen, reaktive Queries und Background-Isolate; Raw SQL nur gezielt für FTS5/Aggregate. `drift_sqflite` vermeiden (System-SQLite, FTS5 nicht garantiert).
2. **SQLite-Setup:** `journal_mode=WAL` (persistent), `synchronous=NORMAL` (nur mit WAL; `FULL` als konservative Option testen), `foreign_keys=ON` pro Verbindung, `busy_timeout=5000`, optional `cache_size=-8000`; **kein** `mmap_size` auf Android. `PRAGMA optimize` nach Migration/Import.
3. **Pagination:** Keyset über `(date, id)` mit `(date, id) < (?, ?)`, `LIMIT pageSize + 1`, Seitengröße 50 (Tablet 100), `ListView.builder` + Prefetch. OFFSET nur für Seiten-Sprünge; Host-Benchmark ~2,8 ms vs. ~0,16 ms bei 50k, Tendenz linear wachsend.
4. **Indizes:** `(date, id)`, `(account_id, date, id)`, `(target_account_id, date, id)`, `(category_id, date, id)`, `(type, date, id)` sowie Covering-Indizes `(account_id, type, amount_cents)` und `(target_account_id, type, amount_cents)`, alle partiell `WHERE deleted_at IS NULL`; Budgets unique `(category_id, effective_month) WHERE deleted_at IS NULL` (Revision 2026-12-12, [Ticket 11](11-budget-model.md)). Jede Query muss `deleted_at IS NULL` enthalten, sonst Full Scan.
5. **Suche:** FTS5 External Content mit `unicode61 remove_diacritics 2` + `prefix='2 3'`, Triggern und Rebuild-Prozedur. Host-Benchmark: `LIKE '%…%'` ohne Treffer ~64–68 ms vs. FTS-Lookup 0,02–0,2 ms; Join+Sort ~4 ms. Deutsche Sonderfälle (Mueller/Müller, Komposita, ß) sind Produktentscheidungen; ggf. normalisierte `search_text`-Spalte oder Trigram testen.
6. **Monatsaggregate:** on-the-fly reicht (Monatsreport ~0,5 ms, 12-Monats-Trend ~8 ms, Vermögenshistorie ~9–13 ms Host). Keine Summary-Tabelle in v1; falls später nötig, betroffene Monate in derselben Transaktion neu berechnen und `dirty_months` für Crash-Recovery führen. Drift-Streams oder In-Memory-Cache zur UI-Invalidierung, während Imports pausieren.
7. **Kontostände:** berechnet aus dem Ledger, mit Covering-Indizes (naive CTE ~102–107 ms vs. korrelierte Query ~11 ms Host); kein gespeicherter Saldo in v1. Vermögenshistorie über Monatsdeltas + Window-Function; Transfers sind für das Gesamtvermögen neutral.
8. **Cold Start/UI:** ein Writer-Background-Isolate (`NativeDatabase.createInBackground`/`driftDatabase`), kein `readPool` für 50k; Migrationen mit Index-/FTS-Aufbau als sichtbarer Splash/Progress; Flutter-Frame-Gap 16,7 ms beachten, Reports/Suche im DB-Isolate, Suche debouncen.
9. **Migrationen/Backup:** drift `make-migrations` + Schema-Snapshots/Migrationstests; additive Migrationen; bei Tabellen-Rebuild `foreign_key_check`. Backup als konsistenten Snapshot (`VACUUM INTO`/Backup-API), nicht als Kopie der DB-Datei bei aktiver WAL; nach Restore FTS rebuild + `PRAGMA optimize`.
10. **Prototyp-Abnahme:** echte Midrange-Android-Hardware mit 50k Seed-Daten; Kaltstart, 60-fps-Liste, Such-Worst-Case, Reports, Kontostände, Speichern <100 ms, CSV-Import 50k, Migrationen, Backup/Restore und `EXPLAIN QUERY PLAN`-Assertions. Die vollständige Liste steht in §13 des Research-Files; Host-Benchmark: [benchmark_50k.py](../research/benchmark_50k.py).

## Comments

- 2026-12-09: Die SQLite-/Performance-Findings bleiben auf SQLite-Ebene gültig. Die drift-/Flutter-spezifischen Empfehlungen werden bei einem React-Native-Wechsel im Rahmen von [Ticket 21](21-stack-decision-react-native.md) neu bewertet.
- 2026-12-09: Revision abgeschlossen. **Flutter bleibt** ([Ticket 21](21-stack-decision-react-native.md)); die drift-/Flutter-Empfehlungen in diesem Ticket gelten unverändert.
- 2026-12-12: Budgetmodell durch [Ticket 11](11-budget-model.md) revidiert. Budgets sind stehende Beträge pro Kategorie mit `effective_month`-Versionen; der frühere `(category_id, month)`-Index und die Monatsliste im Research-File sind entsprechend ersetzt. Die übrigen Performance-Findings bleiben unverändert.
