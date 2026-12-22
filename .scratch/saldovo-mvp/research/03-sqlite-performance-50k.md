# SQLite/drift-Performance bei 50k Buchungen

Stand: 6. Dezember 2026  
Ticket: [`03-sqlite-performance-50k.md`](../issues/03-sqlite-performance-50k.md)  
Kontext: lokales Android-Kern-MVP, 50.000 Buchungen über 10 Jahre, minSdk 26, Flutter + drift, keine Cloud.

## 1. Empfehlung in Kürze

1. **drift mit nativem SQLite** verwenden, nicht sqflite. drift liefert Typsicherheit, Migrationen mit Schema-Snapshots/Tests, reaktive Queries und einen verwalteten Background-Isolate. Für FTS5 und Aggregat-Queries wird gezielt Raw SQL eingesetzt.
2. **WAL aktivieren**, `synchronous=NORMAL` (nur mit WAL), `foreign_keys=ON` pro Verbindung, `busy_timeout`. Kein `mmap_size` auf Android. `PRAGMA optimize` nach Migration/Import, nicht bei jedem Start.
3. **Keyset-Pagination** über `(date, id)` statt `OFFSET`; Seitengröße 50 (Tablet 100), immer `LIMIT pageSize + 1` für „gibt es mehr“. `ListView.builder`, kein Laden aller 50k.
4. **Partielle Indizes** auf `deleted_at IS NULL` für alle Listen-/Report-Zugriffe. Jede Query muss `deleted_at IS NULL` enthalten, sonst ist der partielle Index unbrauchbar und SQLite scannt die Tabelle.
5. **FTS5 für Titel/Notiz** ist bei 50k deutlich besser als `LIKE '%…%'`: Host-Benchmark ~64–68 ms im Worst Case (kein Treffer) vs. 0,02–0,2 ms für den FTS-Lookup (Join + Sortierung: ~4 ms). `unicode61 remove_diacritics 2` + Prefix-Indizes; externe Content-Tabelle mit Triggern.
6. **Monatsaggregate on-the-fly** berechnen. Bei 50k sind Monatsreport (~0,5 ms Host), 12-Monats-Trend (~8–9 ms) und Vermögenshistorie (~9–13 ms) unkritisch. Keine Summary-Tabelle in v1; sie erkauft wenige Millisekunden mit aufwändiger Invalidierung.
7. **Kontostände berechnet** aus dem Ledger, aber mit passenden Covering-Indizes: naive CTE ~102–107 ms Host, korrelierte Query ~11 ms. Kein gespeicherter Saldo in v1; optional später, dann mit Reconciliation-Test.
8. **Ein Background-Isolate** für die DB (`NativeDatabase.createInBackground` bzw. `driftDatabase`). Kein `readPool` für 50k nötig; das kostet nur Speicher und Komplexität.
9. **Migrationen additiv** und getestet halten; Index-/FTS-Aufbau auf 50k kann Sekunden dauern und gehört in einen sichtbaren Migrations-/Splash-Zustand. Backup als konsistenten Snapshot (`VACUUM INTO` oder SQLite-Backup-API), nie als Kopie der DB-Datei bei aktiver WAL.
10. **Auf echtem Midrange-Android messen.** Die Zahlen hier sind ein Host-Benchmark mit warmem Page-Cache, keine Gerätegarantie. Die Liste „Must test in prototype“ in §13 ist der eigentliche Abnahmekatalog.

## 2. Annahmen und Datenmenge

- 50.000 Buchungen / 3.626 Tage ≈ **13,8 Buchungen pro Tag**, ≈ **417 pro Monat**. Das ist für SQLite eine kleine bis mittlere Tabelle, kein „Big Data“-Fall.
- Modelliert wird das in Ticket 17 skizzierte Schema: `transactions` mit `type` (`expense`/`income`/`transfer`), `amount_cents`, lokalem `date` (`YYYY-MM-DD`), `account_id`, optional `target_account_id`/`category_id`, `title`, `note`, `deleted_at`, `created_at`/`updated_at`.
- Weitere Tabellen: `accounts` (wenige), `categories` (10–30), `budgets` (Kategorien × Monate).
- Arbeitslast: Transaktionsliste mit Filtern, Suche, Monatsrückblick, 12-Monats-Trend, Kontostände, Vermögenshistorie, einzelne Speichervorgänge, CSV-Import.
- Zielwerte aus Ticket 01: Cold Start < 2 s (Midrange), Liste 60 fps, Monatsreport < 300 ms, Speichern < 100 ms.

Die absoluten Zahlen in §12 sind mit Python 3.46.1/SQLite 3.46.1 auf einem x86-Host mit warmem OS-Cache entstanden. Sie taugen für Größenordnungen, Query-Pläne und relative Vergleiche. Für Android sind sie **kein** Nachweis; ARM-Midrange kann bei CPU-gebundenen Queries grob 2–5× langsamer sein, bei I/O und Kaltstart stärker abweichen.

## 3. drift vs. sqflite vs. Raw SQL

| Kriterium | drift (native SQLite) | sqflite | Raw SQL via `sqlite3` |
|---|---|---|---|
| Typsicherheit | Schema + Queries zur Compile-Zeit | Maps/Strings, Laufzeitfehler | selbst geschrieben |
| Migrationen | `schemaVersion`, `MigrationStrategy`, `make-migrations`, Schema-Snapshots, Migrationstests | `onCreate`/`onUpgrade` per Hand | selbst geschrieben |
| Reaktive Queries | `watch()` auf jeder Query | nicht eingebaut | selbst gebaut |
| Background-Isolate | `NativeDatabase.createInBackground`, `driftDatabase` | Plugin führt SQL im Hintergrund-Thread aus, aber serialisiert | `Isolate.run`/eigene Worker |
| SQLite-Version | gebündelt über `package:sqlite3` (FTS5 u. a.) | System-SQLite, versionsabhängig | selbst gebündelt |
| FTS5 | verfügbar (gebündelte SQLite-Builds) | nicht garantiert, hängt vom Gerät ab | verfügbar, wenn Build es aktiviert |
| Overhead | Codegen, etwas Isolate-Message-Copy | einfach, aber Map-Mapping und Platform-Channel | maximaler Aufwand |

**Empfehlung: drift.** Bei 50k ist nicht die ORM-Schicht der Engpass, sondern der Query-Plan und die I/O. drift gibt dem Projekt aber genau die Teile, die bei einer 10-Jahres-Datenbank teuer werden: typsichere Schemaentwicklung, getestete Migrationen und reaktive UI. Raw SQL bleibt über `customSelect`/`customStatement` möglich und wird für FTS5, Aggregat-Queries und `EXPLAIN QUERY PLAN`-Tests genutzt.

sqflite ist kein schlechter Stack, aber für dieses Projekt die schwächere Wahl: Die Calls werden serialisiert, die SQLite-Version kommt vom Gerät, und FTS5 ist nicht garantiert. Gerade die Suche und spätere Migrationen würden dadurch riskanter. `drift_sqflite` (drift auf sqflite-Backend) sollte vermieden werden, weil es ebenfalls die System-SQLite-Version erbt; das native drift-Backend ist für FTS5 und reproduzierbare Query-Pläne besser.

Hinweis zum Stack: Ab drift 2.32 bringt `package:sqlite3` die native SQLite-Bibliothek selbst mit; `sqlite3_flutter_libs` ist dann nicht mehr zwingend erforderlich (die Bibliothek wird weiterhin gepflegt, ist aber als „obsolete after upgrading“ markiert). Die in `map.md` genannte Kombination `drift + sqlite3_flutter_libs` ist für ältere drift-Versionen korrekt; für die Spec sollte die jeweils aktuelle drift-Empfehlung festgehalten werden. Wichtig ist, dass die gebündelte SQLite FTS5 enthält — das ist bei `sqlite3_flutter_libs` und bei den aktuellen `package:sqlite3`-Builds der Fall.

Quellen: [drift Setup](https://drift.simonbinder.eu/setup/), [drift Native Platforms](https://drift.simonbinder.eu/platforms/vm), [drift Isolates](https://drift.simonbinder.eu/isolates), [sqflite](https://pub.dev/packages/sqflite), [sqlite3_flutter_libs](https://pub.dev/packages/sqlite3_flutter_libs).

## 4. SQLite-Grundkonfiguration

Empfohlenes Setup beim Öffnen der Datenbank:

```sql
PRAGMA journal_mode = WAL;        -- persistent, einmal pro DB-Datei
PRAGMA synchronous = NORMAL;      -- nur mit WAL sicher; FULL ist die konservativere Variante
PRAGMA foreign_keys = ON;         -- pro Verbindung, nicht persistent
PRAGMA busy_timeout = 5000;       -- pro Verbindung
PRAGMA cache_size = -8000;        -- optional: 8 MiB; Default ist 2 MiB
PRAGMA temp_store = MEMORY;       -- optional; 50k-Sorts sind klein
```

Begründungen und Fallstricke:

- **WAL**: SQLite startet standardmäßig mit `journal_mode=DELETE`; WAL muss explizit gesetzt werden und bleibt dann persistent. WAL macht Commits schneller und erlaubt Lesen parallel zu einem Writer. Bei einer einzigen Background-Isolate-Connection sind die Parallelitätsvorteile klein, aber Write-Latenz und Konsistenz nach einem Crash sind trotzdem besser. Die WAL-Datei ist Teil des persistenten Zustands; sie darf nicht einfach gelöscht oder ohne Checkpoint kopiert werden. Der automatische Checkpoint nach ~1000 Pages (~4 MB) ist ein guter Default; nicht deaktivieren. Lange offene Read-Transaktionen können den Checkpoint blockieren und die WAL-Datei wachsen lassen — bei einer Writer-Isolate und kurzen Queries praktisch kein Thema. ([SQLite WAL](https://sqlite.org/wal.html))
- **`synchronous=NORMAL`**: Ist nur mit WAL sinnvoll und laut Android-Doku korrektheitssicher; bei Stromausfall können die letzten noch nicht gecheckpointeten Commits verloren gehen, die DB bleibt aber intakt. Für ein Finanzbuchhaltungs-Tool ist das eine bewusste Entscheidung. Wenn absolute Durability wichtiger ist als die letzten Millisekunden, `FULL` testen: bei WAL wird dann pro Commit die WAL-Datei synchronisiert; auf eMMC kostet das typischerweise einige Millisekunden, immer noch weit unter 100 ms. `NORMAL` ist der performancefreundliche Default, `FULL` die konservative Wahl. ([SQLite WAL, Performance](https://sqlite.org/wal.html#performance_considerations), [Android SQLite best practices](https://developer.android.com/topic/performance/sqlite-performance-best-practices))
- **Foreign Keys**: SQLite hat FK-Enforcement per Default **aus**; `PRAGMA foreign_keys=ON` gilt pro Verbindung. In drift gehört das in `beforeOpen` (oder in den `setup`-Callback der `NativeDatabase`), damit es auch nach Migrationen und bei jedem neuen Connection-Aufbau gesetzt ist. ([SQLite Foreign Keys](https://sqlite.org/foreignkeys.html), [drift Migrationen](https://drift.simonbinder.eu/migrations/))
- **`busy_timeout`**: Ein Writer-Isolate serialisiert Schreibzugriffe ohnehin; der Timeout hilft bei Backup/Import mit zweiter Verbindung und verhindert sofortige `SQLITE_BUSY`-Fehler.
- **`cache_size`**: Der Default ist 2 MiB (`-2000`). Bei ~30 MB DB kann 8 MiB helfen, muss aber gegen den Android-Speicherhaushalt getestet werden. Android rät ausdrücklich davon ab, `mmap_size` manuell zu aktivieren; die Plattform hält mmap aus Crash-Schutzgründen standardmäßig aus. Also **kein `PRAGMA mmap_size`**. ([Android SQLite best practices](https://developer.android.com/topic/performance/sqlite-performance-best-practices))
- **`PRAGMA optimize`**: Nach Schemaänderungen (`CREATE INDEX`) und nach größeren Imports ausführen; SQLite empfiehlt das ausdrücklich. Beim Öffnen ist `PRAGMA optimize=0x10002` möglich, kann aber im ersten Lauf ANALYZE-Arbeit auslösen. Für die Startzeit besser: nach Migration/Import einmal, danach gelegentlich bzw. beim Schließen. ([SQLite ANALYZE](https://sqlite.org/lang_analyze.html))
- **Kein `auto_vacuum=FULL`**: Soft Deletes erzeugen keine Massenlöschungen; `VACUUM`/`VACUUM INTO` gelegentlich reicht. `auto_vacuum` kostet bei jedem Write und fragmentiert anders. ([SQLite VACUUM](https://sqlite.org/lang_vacuum.html))
- **Page Size**: Der Default 4096 Byte ist für 50k/30 MB völlig ausreichend. Nicht tunen; in WAL ist die Page Size nicht einfach änderbar. ([SQLite WAL](https://sqlite.org/wal.html))
- **Eine DB-Instanz**: Eine `AppDatabase` pro Prozess, ein Writer-Isolate. Mehrere unabhängige `NativeDatabase`-Instanzen auf derselben Datei umgehen drift-Stream-Synchronisation und erhöhen Lock-Risiko. ([drift Isolates](https://drift.simonbinder.eu/isolates), [Android SQLite best practices](https://developer.android.com/topic/performance/sqlite-performance-best-practices))

In drift sieht das ungefähr so aus:

```dart
NativeDatabase.createInBackground(
  File(path),
  setup: (db) {
    db.execute('PRAGMA journal_mode = WAL;');
    db.execute('PRAGMA synchronous = NORMAL;');
    db.execute('PRAGMA busy_timeout = 5000;');
  },
);
```

`PRAGMA foreign_keys = ON` zusätzlich in `beforeOpen`, weil es pro Verbindung gilt:

```dart
beforeOpen: (details) async {
  await customStatement('PRAGMA foreign_keys = ON');
}
```

## 5. Schema- und Indexstrategie

### 5.1 IDs, Datum, Rowid

- **Fachliche ID**: UUID als `TEXT`, sync-ready. Für neue Buchungen **UUIDv7** bevorzugen, falls die Dart-UUID-Bibliothek das kann. UUIDv4 hat laut RFC 9562 „poor database-index locality“: zufällige Werte führen zu Insertionen an zufälligen B-Tree-Positionen. UUIDv7 ist zeitgeordnet und damit indexfreundlicher; bei 50k ist der Unterschied nicht dramatisch, aber er ist kostenlos. ([RFC 9562, Motivation](https://www.rfc-editor.org/rfc/rfc9562.html#section-2.1))
- **Interner Rowid**: Für FTS5 und stabile Verknüpfungen empfiehlt sich eine explizite interne Ganzzahl-PK, z. B. `row_id INTEGER PRIMARY KEY`, zusätzlich zu `id TEXT NOT NULL UNIQUE`. Der Rowid ist keine fachliche Identität, sondern nur ein lokaler Surrogat-Schlüssel. Das ist besonders wichtig, wenn FTS5 als External-Content-Tabelle genutzt wird: `VACUUM` kann Rowids von Tabellen **ohne** explizite `INTEGER PRIMARY KEY` ändern; dann würde die FTS-Zuordnung brechen. Mit explizitem `row_id` bleibt sie stabil. ([SQLite VACUUM](https://sqlite.org/lang_vacuum.html), [SQLite FTS5 External Content](https://sqlite.org/fts5.html#external_content_tables))
- **Datum**: lokales Buchungsdatum als `TEXT` im Format `YYYY-MM-DD`. Bereichsqueries (`date >= ? AND date < ?`) sind indexfreundlich und lexikografisch korrekt. **Nicht** `strftime('%Y-%m', date) = ?` im `WHERE` verwenden; das verhindert den Index. Für Monatsgruppierung erst den Datumsbereich filtern, dann `substr(date, 1, 7)` gruppieren.
- **Monat in `budgets`**: `TEXT` `YYYY-MM`; lexikografische Vergleiche und Range-Queries funktionieren. Die Unique-Regel wird als partieller Unique-Index umgesetzt (siehe unten).

### 5.2 Konkrete Index-DDL

Die folgenden Indizes decken Liste, Filter, Suche und Aggregate ab. Sie sind als **partielle Indizes** formuliert, weil fast jede Lese-Query nur aktive Zeilen sieht.

```sql
-- Ungefilterte Liste: ORDER BY date DESC, id DESC
CREATE INDEX idx_tx_date
  ON transactions(date DESC, id DESC)
  WHERE deleted_at IS NULL;

-- Konto-Filter (Quellkonto)
CREATE INDEX idx_tx_account_date
  ON transactions(account_id, date DESC, id DESC)
  WHERE deleted_at IS NULL;

-- Konto-Filter (Zielkonto einer Umbuchung), falls Transfers in beiden
-- Kontenlisten erscheinen sollen
CREATE INDEX idx_tx_target_date
  ON transactions(target_account_id, date DESC, id DESC)
  WHERE deleted_at IS NULL AND target_account_id IS NOT NULL;

-- Kategorie-Filter; Transfers haben keine Kategorie
CREATE INDEX idx_tx_category_date
  ON transactions(category_id, date DESC, id DESC)
  WHERE deleted_at IS NULL AND category_id IS NOT NULL;

-- Typ-Filter und Monatsreports mit type IN (...)
CREATE INDEX idx_tx_type_date
  ON transactions(type, date DESC, id DESC)
  WHERE deleted_at IS NULL;

-- Covering-Indizes für Kontostände: SUM über type/amount ohne Table-Lookup
CREATE INDEX idx_tx_account_cover
  ON transactions(account_id, type, amount_cents)
  WHERE deleted_at IS NULL;

CREATE INDEX idx_tx_target_cover
  ON transactions(target_account_id, type, amount_cents)
  WHERE deleted_at IS NULL AND target_account_id IS NOT NULL;

-- Budget: ein aufgelöstes Budget pro Kategorie; eine aktive Version pro effective_month
-- (Revidiert 2026-12-12 durch Ticket 11: stehender Betrag statt Monatsbudget.)
CREATE UNIQUE INDEX idx_budget_cat_effective_month
  ON budgets(category_id, effective_month)
  WHERE deleted_at IS NULL;

-- Auflösung des für einen Monat gültigen Betrags
CREATE INDEX idx_budget_cat_effective_month_lookup
  ON budgets(category_id, effective_month DESC)
  WHERE deleted_at IS NULL;
```

**Warum diese Reihenfolge?** SQLite kann einen Index nur mit einer zusammenhängenden Präfixfolge von Gleichheits-/Range-Bedingungen nutzen; Gleichheitsspalten zuerst, dann die Sortier-/Range-Spalte, dann der Tie-Breaker. Für `WHERE account_id = ? ORDER BY date DESC, id DESC` ist `(account_id, date, id)` ideal. Für die ungefilterte Liste `(date, id)`. Für `type IN (...)` liefert `(type, date, id)` pro Typ einen Range-Scan. ([SQLite Query Optimizer](https://sqlite.org/optoverview.html), [SQLite Query Planning](https://sqlite.org/queryplanner.html))

**Partielle Indizes und Soft Delete:** Ein partieller Index ist nur nutzbar, wenn die Query die Index-Bedingung logisch impliziert. Bei `WHERE deleted_at IS NULL` ist das der Fall; ohne diese Bedingung fällt SQLite auf einen Full Table Scan zurück. Das ist im Benchmark sichtbar:

```
-- ohne Soft-Delete-Filter:
SCAN transactions
USE TEMP B-TREE FOR ORDER BY

-- mit Soft-Delete-Filter:
SCAN transactions USING INDEX idx_tx_date
```

Deshalb: **Jede** Lese-Query im Repository muss `deleted_at IS NULL` enthalten; am besten über eine zentrale `activeTransactions`-View oder eine Query-Builder-Funktion, die den Filter erzwingt. Für Papierkorb-/Undo-Ansichten, die gelöschte Zeilen brauchen, ist die partielle Bedingung bewusst zu umgehen (eigener Index oder PK-Zugriff). ([SQLite Partial Indexes](https://sqlite.org/partialindex.html))

**Soft Delete und Unique-Regeln:** `idx_budget_cat_effective_month` ist bewusst partiell: Werden alle Versionen eines Budgets soft-deleted, kann für dieselbe Kategorie und denselben Monat später ein neues Budget angelegt werden, ohne den Unique-Constraint zu verletzen. Bei einer globalen Unique-Regel wäre das nicht möglich.

**FK-Check bei hartem Löschen:** Partielle Indizes decken nur aktive Zeilen. Wenn ein Konto oder eine Kategorie jemals **hart** gelöscht wird, prüft SQLite die FK-Referenzen aber auch in soft-deleted Buchungen; dann kann der partielle Index nicht helfen und es droht ein Full Scan. Für v1 gilt: Konten/Kategorien nur archivieren bzw. soft-deleten, keine harten Parent-Deletes. Falls doch, zusätzlich einen nicht-partiellen Index auf `account_id`/`category_id` anlegen oder vor dem Delete explizit prüfen. ([SQLite Foreign Keys, benötigte Indizes](https://sqlite.org/foreignkeys.html))

**Kombinierte Filter:** SQLite nutzt pro Tabelle in der Regel nur einen Index; der Rest wird als Residualfilter geprüft. Bei 50k ist das meist unkritisch. Wenn sich z. B. „Konto + Kategorie“ als häufiger Hot-Path erweist, kann ein zusätzlicher Index `(account_id, category_id, date, id)` helfen; vorher mit `EXPLAIN QUERY PLAN` und echten Daten prüfen, nicht auf Verdacht jeden Filter kombinieren. Jeder zusätzliche Index kostet Write-Zeit und Platz.

**Umbuchungen in Konto-Listen:** Eine Umbuchung ist eine Zeile mit `account_id` (Quelle) und `target_account_id` (Ziel). Ein Konto-Filter, der Transfers in beiden Konten zeigen soll, braucht entweder zwei Queries (Quelle/Ziel) mit `UNION ALL` und anschließendem Merge/Sort oder eine bewusste Produktentscheidung, dass Transfers nur unter dem Quellkonto erscheinen. Das ist eine offene Schema-/Produktfrage für Ticket 17; die Indexstrategie unterstützt beide Varianten.

### 5.3 Indexkosten

Im Benchmark (50k Zeilen, realistische Titel/Notizen) ergab `dbstat`:

| Objekt | Größe |
|---|---:|
| `transactions` (Tabelle) | 8,6 MB |
| `idx_tx_account_date` | 3,6 MB |
| `idx_tx_type_date` | 3,5 MB |
| `idx_tx_category_date` | 3,5 MB |
| `idx_tx_date` | 3,1 MB |
| Unique-Index auf `id` | 2,4 MB |
| `idx_tx_account_cover` | 1,5 MB |
| FTS5-Daten | 2,2 MB |
| FTS5-Docsize | 0,5 MB |
| `idx_tx_target_date` | 0,3 MB |
| `idx_tx_target_cover` | 0,1 MB |
| **DB gesamt mit FTS** | **30,3 MB** |

Das ist für ein Android-Haushaltsbuch unproblematisch. Die Indexlast ist aber sichtbar: ~18 MB Indizes vs. 8,6 MB Tabelle. Bei 50k und wenigen Writes pro Tag ist das ein guter Trade. Bei häufigen Batch-Imports sollte man prüfen, ob `idx_tx_type_date` (nur drei Typen, geringe Selektivität) wirklich gebraucht wird; der Index ist der teuerste „nice to have“. Erst nach Prototyp-Messung entfernen, nicht vorher. Die Benchmark-Notizen sind kurz; bei realistisch langen Notizen (100–300 Zeichen) wächst der FTS-Index, bleibt aber bei 50k voraussichtlich im einstelligen MB-Bereich — mit echten Daten messen.

## 6. Pagination und Lazy Loading

### 6.1 Keyset statt OFFSET

Die Liste wird über einen stabilen Cursor `(date, id)` paginiert:

```sql
-- erste Seite
SELECT id, date, type, amount_cents, title, account_id, target_account_id,
       category_id, note
FROM transactions
WHERE deleted_at IS NULL
ORDER BY date DESC, id DESC
LIMIT 51;  -- pageSize + 1

-- Folgeseite; Cursor = letzte Zeile der vorherigen Seite
SELECT id, date, type, amount_cents, title, account_id, target_account_id,
       category_id, note
FROM transactions
WHERE deleted_at IS NULL
  AND (date, id) < (?, ?)
ORDER BY date DESC, id DESC
LIMIT 51;
```

- SQLite unterstützt Row-Value-Vergleiche seit 3.15; der Query-Planer kann `(date, id) < (?, ?)` direkt als Index-Suche auf `idx_tx_date` ausführen. Im Benchmark: `SEARCH transactions USING INDEX idx_tx_date ((date,id)<(?,?))`. ([SQLite Row Values](https://sqlite.org/rowvalue.html))
- `LIMIT pageSize + 1`: Wenn 51 Zeilen kommen, gibt es eine weitere Seite; die 51. Zeile wird nicht angezeigt. So vermeidet man `COUNT(*)` pro Seite.
- **Seitengröße 50** ist ein guter Default: 50 Zeilen füllen mehrere Bildschirme, die Query bleibt winzig, und die UI kann früh nachladen. Auf Tablets/Querformat sind 100 sinnvoll; die Query ist unabhängig von der Seitengröße effizient.
- **Prefetch**: Wenn der Nutzer sich dem Ende nähert (z. B. 10–15 Zeilen vor Schluss), nächste Seite laden. Kein „alle 50k in eine ListView“.
- **Filter/Suche**: Bei Filterwechsel Cursor zurücksetzen und laufende Queries abbrechen/ignorieren (Sequence-Token), damit eine langsame alte Antwort nicht die neue Liste überschreibt.
- **Edits/Deletes**: Keyset ist stabil gegen neue Zeilen am Listenanfang, aber nicht gegen Änderungen von `date`/`id` oder Löschungen mitten in der Liste. Nach Edit/Delete/Undo die Liste neu laden bzw. den Cursor invalidieren; nicht auf „die Seite bleibt konsistent“ verlassen.

**OFFSET** ist nur für „springe zu Seite N“ oder Admin-Ansichten sinnvoll. Es kostet O(Offset), weil SQLite alle übersprungenen Zeilen produzieren und verwerfen muss; außerdem können sich bei parallelen Inserts/Duplikaten Zeilen verschieben. Im Benchmark: tiefe Seite 49.950 per OFFSET 3,06 ms vs. Keyset 0,18 ms auf dem Host. Bei 50k ist OFFSET noch nicht katastrophal, aber es wächst linear und ist der falsche Default. ([SQLite SELECT LIMIT](https://sqlite.org/lang_select.html), [SQLite Row Values](https://sqlite.org/rowvalue.html))

### 6.2 Lazy Loading in Flutter

- `ListView.builder` verwenden; es baut nur sichtbare Zeilen. `ListView(children: [...])` mit 50k wäre ein Speicher-/Frame-Problem. ([Flutter: Work with long lists](https://docs.flutter.dev/cookbook/lists/long-lists))
- Kein `shrinkWrap: true` in einer scrollbaren Liste; keine verschachtelten Scroll-Views.
- Bei festen Zeilenhöhen `prototypeItem`/`itemExtent` setzen; das hilft der Scroll-Mechanik.
- Gruppierung nach Datum: Die Seite kommt sortiert; die UI gruppiert beim Anhängen. Wenn eine Seite mitten in einem Tag endet, die letzte Gruppe beim Nachladen zusammenführen, statt eine doppelte Tagesüberschrift zu erzeugen.
- Die Liste liest nur die benötigten Spalten (`id, date, type, amount_cents, title, account_id, category_id`), nicht `SELECT *`; das reduziert I/O und Message-Copy aus dem DB-Isolate. ([Android SQLite best practices](https://developer.android.com/topic/performance/sqlite-performance-best-practices))

## 7. Suche: FTS5 vs. LIKE

### 7.1 Warum FTS5

`LIKE '%begriff%'` mit führendem Wildcard kann keinen normalen Index für den Suchbegriff nutzen; SQLite muss alle Zeilen prüfen (Full Scan, ggf. über den Date-Index mit Table-Lookups). Im Benchmark (50k, kein Treffer) ~64–68 ms auf dem Host; auf Midrange-Android ist das grob 2–5× langsamer, also potenziell 150–300 ms pro Tastendruck. Zusätzlich ist SQLites eingebautes `LIKE` nur für ASCII case-insensitiv; deutsche Umlaute sind ein weiteres Risiko. ([SQLite LIKE-Optimierung](https://sqlite.org/optoverview.html#the_like_optimization))

FTS5 löst beides: Es indiziert Tokens, ist Unicode-case-insensitiv und liefert im Benchmark 0,02–0,2 ms für den Treffer-Lookup, 4 ms für Join + Sortierung einer vollen Trefferliste. Der FTS-Index kostet hier ~2,8 MB (≈9 % der DB). ([SQLite FTS5](https://sqlite.org/fts5.html))

**Empfehlung:** FTS5 in v1, wenn Suche ein echtes Produktfeature ist (Ticket 01: „Transaktionsliste: Suche“). Falls die Prototyp-Messung zeigt, dass eine verzögerte `LIKE`-Suche mit Debounce und Background-Isolate ausreicht, kann man FTS5 später nachrüsten; die Migration ist aber teurer als der initiale Aufbau.

### 7.2 Schema und Trigger

```sql
CREATE VIRTUAL TABLE transactions_fts USING fts5(
  title,
  note,
  content = 'transactions',
  content_rowid = 'row_id',          -- explizite INTEGER PRIMARY KEY, s. §5.1
  tokenize = 'unicode61 remove_diacritics 2',
  prefix = '2 3'
);
```

Trigger halten den Index aktuell:

```sql
CREATE TRIGGER transactions_ai AFTER INSERT ON transactions BEGIN
  INSERT INTO transactions_fts(rowid, title, note)
  VALUES (new.row_id, new.title, new.note);
END;

CREATE TRIGGER transactions_ad AFTER DELETE ON transactions BEGIN
  INSERT INTO transactions_fts(transactions_fts, rowid, title, note)
  VALUES ('delete', old.row_id, old.title, old.note);
END;

CREATE TRIGGER transactions_au AFTER UPDATE OF title, note ON transactions BEGIN
  INSERT INTO transactions_fts(transactions_fts, rowid, title, note)
  VALUES ('delete', old.row_id, old.title, old.note);
  INSERT INTO transactions_fts(rowid, title, note)
  VALUES (new.row_id, new.title, new.note);
END;
```

Wichtige Punkte:

- **External Content**: FTS5 speichert keine zweite Kopie von Titel/Notiz; die Trigger sind Pflicht. Die Konsistenz liegt in der Verantwortung der App. Bei Verdacht auf Inkonsistenz `INSERT INTO transactions_fts(transactions_fts) VALUES('rebuild')`. ([SQLite FTS5 External Content](https://sqlite.org/fts5.html#external_content_tables))
- **Soft Delete**: Beim Soft Delete bleibt die Zeile in `transactions` und damit im FTS-Index. Die Suchquery joint gegen `transactions` und filtert `deleted_at IS NULL`; das ist billig (rowid-Lookup). Beim Hard-Purge greift der Delete-Trigger.
- **Kein `INSERT OR REPLACE`** auf `transactions` mit External-Content-FTS: FTS5-External-Content-Tabellen unterstützen REPLACE-Konflikthandling nicht (sie werden mit ABORT behandelt); REPLACE kann außerdem Delete-Trigger umgehen. Für CSV-Import/Upserts `ON CONFLICT DO UPDATE` (drift `insertOnConflictUpdate`) oder explizit delete+insert verwenden. ([SQLite FTS5 External Content Pitfalls](https://sqlite.org/fts5.html#external_content_table_pitfalls))
- **Rowid-Stabilität**: `VACUUM` kann Rowids von Tabellen ohne explizite `INTEGER PRIMARY KEY` ändern; deshalb `row_id INTEGER PRIMARY KEY` (oder eine andere explizite Ganzzahl-PK) und `content_rowid='row_id'`. ([SQLite VACUUM](https://sqlite.org/lang_vacuum.html))

### 7.3 Suchquery

```sql
SELECT t.id, t.date, t.type, t.amount_cents, t.title,
       t.account_id, t.target_account_id, t.category_id, t.note
FROM transactions_fts f
JOIN transactions t ON t.row_id = f.rowid
WHERE transactions_fts MATCH ?
  AND t.deleted_at IS NULL
ORDER BY t.date DESC, t.id DESC
LIMIT 51;
```

Der Join läuft über den Integer-PK (`SEARCH t USING INTEGER PRIMARY KEY (rowid=?)`). Die Treffer werden nach Datum sortiert; bei sehr vielen Treffern entsteht ein Temp-B-Tree, im Benchmark 4 ms für 51 Zeilen aus einer großen Treffermenge. Für Suche-while-typing `LIMIT 20–50` und 200–300 ms Debounce; das reicht für flüssige UI. Für „mehr Treffer laden“ denselben `(date, id)`-Cursor zusätzlich zum `MATCH` verwenden; bei 50k bleibt das unkritisch.

**Query-Syntax und Escaping:** FTS5 interpretiert `AND`, `OR`, `NOT`, `*`, `"`, `:` usw. Nutzereingaben dürfen nicht roh in `MATCH` landen. Sauber ist: Eingabe in Unicode-Buchstaben/Ziffern tokenisieren, jeden Term als FTS-Bareword (oder quoted phrase) behandeln und für Prefix-Suche `*` anhängen. Bei Sonderzeichen lieber verwerfen als falsch parsen. ([SQLite FTS5 Query Syntax](https://sqlite.org/fts5.html#full_text_query_syntax))

### 7.4 Deutscher Tokenizer

- `unicode61` ist der Default und für Deutsch brauchbar: Unicode-case-insensitiv, Umlaute werden als Tokenzeichen behandelt, `remove_diacritics 2` entfernt Diakritika (ü → u, ö → o, ä → a). „Müller“ findet damit „Muller“. ([SQLite FTS5 Unicode61](https://sqlite.org/fts5.html#unicode61_tokenizer))
- **Nicht** `porter` für Deutsch: Porter ist ein englischer Stemmer; die SQLite-Doku sagt ausdrücklich, dass er für andere Sprachen „may or may not improve search utility“. ([SQLite FTS5 Porter](https://sqlite.org/fts5.html#porter_tokenizer))
- **Transliteration**: `remove_diacritics` macht aus „ü“ nicht „ue“. Wer „Mueller“ tippt, findet „Müller“ nicht. Wenn das Produkt das verlangen soll, eine zusätzliche normalisierte Spalte `search_text` (z. B. ä→ae, ö→oe, ü→ue, ß→ss) pflegen und diese in FTS indexieren; alternativ als Query-Expansion beide Varianten suchen. Das ist eine Produktentscheidung, keine SQLite-Einstellung.
- **Komposita**: `unicode61` tokenisiert „Lebensmittel“ als ein Token; „mittel“ findet es nicht. Wenn Teilwort-Suche gefordert ist, ist der **Trigram-Tokenizer** die passende FTS5-Option: Er unterstützt Substring-Matching und kann (ohne `remove_diacritics`) auch `LIKE`/`GLOB` mit führendem Wildcard beschleunigen, ist aber größer und braucht mindestens 3 Zeichen. ([SQLite FTS5 Trigram](https://sqlite.org/fts5.html#the_trigram_tokenizer))
- **Prefix-Indizes** `prefix='2 3'` beschleunigen Prefix-Queries wie `Wochen*`; sie kosten Indexgröße. Im Benchmark war der FTS-Index mit Prefix-Indizes 2,8 MB; ohne Prefix-Indizes wird er kleiner, Prefix-Queries werden langsamer (Range-Scan). Bei 50k ist beides vertretbar; mit Prototyp messen.
- **ß/ss, Groß-/Kleinschreibung, Akzente**: explizit in die Testliste (§13) aufnehmen. Die Unicode-Casefold-Regeln sind nicht mit deutscher Rechtschreibung identisch; im Zweifel normalisieren.

### 7.5 FTS5-Alternative: Contentless

Eine `content=''`-Tabelle (contentless) spart die doppelte Content-Kopie, unterstützt aber kein `UPDATE`/`DELETE` ohne spezielle Delete-Kommandos; `contentless_delete=1` gibt es seit SQLite 3.43. Für 50k ist der Speichervorteil klein (2,8 MB inkl. Content), und External Content ist einfacher zu warten. **Empfehlung: External Content**, nicht contentless. ([SQLite FTS5 Contentless](https://sqlite.org/fts5.html#contentless_tables))

## 8. Monatsaggregate: on-the-fly vs. Summary-Tabelle

### 8.1 On-the-fly reicht bei 50k

Monatsreport (aktueller Monat, ~400–5.000 Zeilen):

```sql
SELECT category_id, type, SUM(amount_cents) AS total, COUNT(*) AS n
FROM transactions
WHERE deleted_at IS NULL
  AND date >= ? AND date < ?
  AND type IN ('expense', 'income')
GROUP BY category_id, type;
```

12-Monats-Trend:

```sql
SELECT substr(date, 1, 7) AS month,
       SUM(CASE WHEN type = 'income' THEN amount_cents
                ELSE -amount_cents END) AS net
FROM transactions
WHERE deleted_at IS NULL
  AND date >= ? AND date < ?
  AND type IN ('income', 'expense')
GROUP BY month
ORDER BY month;
```

Benchmark: Monatsreport 0,50 ms, Monatsreport mit Konto 0,34 ms, 12-Monats-Trend 7,93 ms, Vermögenshistorie 12,52 ms (Host, warm; Ausreißer nach oben je nach Systemlast). Selbst mit 5× Android-Faktor bleibt das deutlich unter 300 ms. Die Queries nutzen `idx_tx_type_date` bzw. `idx_tx_account_date`; der Planner wählt bei `type IN (...)` zwei Range-Scans. Das ist okay.

**Empfehlung: keine Summary-Tabelle in v1.** Sie wäre schneller (Millisekunden), aber die Invalidierung ist der eigentliche Kostenfaktor:

- Insert: Delta auf `(month, category, type)` addieren.
- Update: altes Delta subtrahieren, neues addieren; bei Änderung von Datum/Kategorie/Typ/Betrag sind zwei Keys betroffen.
- Soft Delete: Delta subtrahieren; Undo/Restore: wieder addieren.
- Umbuchung: darf nicht als Einnahme/Ausgabe zählen; für Kontostände separat behandeln.
- CSV-Import: pro Zeile oder Batch; bei Fehlern/Transaktion Rollback.
- Backup/Restore: Summary muss mitgesichert oder komplett neu berechnet werden.
- Migration: Summary neu aufbauen.
- Bug in der Invalidierung => still falsche Reports; man braucht eine Reconciliation-Query.

Das ist bei 50k kein sinnvoller Trade. Wenn die App später auf 500k+ wächst oder der Report auf einem Low-End-Gerät >300 ms braucht, kann man eine `monthly_category_totals`-Tabelle ergänzen. Dann **nicht** über fragile Trigger, sondern über eine Repository-Funktion, die betroffene Monate in derselben Transaktion neu berechnet:

```sql
DELETE FROM monthly_category_totals WHERE month IN (?, ?);
INSERT INTO monthly_category_totals(month, category_id, type, total_cents, tx_count)
SELECT substr(date, 1, 7), category_id, type, SUM(amount_cents), COUNT(*)
FROM transactions
WHERE deleted_at IS NULL
  AND date >= ? AND date < ?
  AND type IN ('expense', 'income')
GROUP BY substr(date, 1, 7), category_id, type;
```

Zusätzlich eine `dirty_months`-Tabelle für Crash-Recovery: Monat markieren, recompute, Markierung löschen — alles in einer Transaktion. Beim Start/After-Restore alle dirty Monate reparieren. Eine „Materialized View“ gibt es in SQLite nicht; das wäre eine Tabelle mit diesem Pflegevertrag. ([SQLite CREATE VIEW](https://sqlite.org/lang_createview.html))

### 8.2 Cache-Invalidierung in der App

- **drift-Streams**: `watch()`-Queries werden neu ausgeführt, wenn eine beobachtete Tabelle geschrieben wird. Das ist der einfachste Cache: Home/Monatsreport als `StreamProvider` auf eine Query, keine manuelle Invalidierung. Bei `customSelect` für FTS/Aggregate muss `readsFrom: {transactions}` gesetzt werden, sonst weiß drift nicht, wann der Stream neu laufen soll. Aber: Streams sind ein Heuristik-Mechanismus und feuern bei **jeder** Änderung der Tabelle, nicht nur bei relevanten Zeilen; teure Queries können dadurch unnötig oft laufen. ([drift Stream Queries](https://drift.simonbinder.eu/dart_api/streams/))
- **Debounce/Consolidate**: Nicht zehn teure Streams gleichzeitig; Home-Report und Liste teilen sich Daten bzw. werden bei Bedarf neu geladen. Während eines CSV-Imports Streams pausieren oder auf das Commit-Ende warten.
- **In-Memory-Cache**: Wenn man keinen Stream will, einen `Map<MonthKey, Report>`-Cache pro Session halten und bei jeder Transaktions-Änderung komplett leeren. Bei wenigen Writes pro Tag ist das billiger und simpler als Delta-Invalidierung.
- **Summary-Tabelle**: Wenn eingeführt, ausschließlich synchron in derselben DB-Transaktion wie der Write aktualisieren; niemals „später per Timer“. Bei Import/Restore komplett neu berechnen. Ein `data_version`-Zähler in `app_meta` kann Caches invalidieren, ist aber nur nötig, wenn man mehrere Cache-Schichten hat.

## 9. Kontostände und Vermögenshistorie

### 9.1 Berechnet vs. gespeichert

**Empfehlung v1: berechnet.** Der Ledger ist die einzige Wahrheit; ein gespeicherter Saldo kann durch Edits, Soft Deletes, Umbuchungen, CSV-Import und Restore divergieren. Bei 50k ist die Berechnung schnell genug, wenn man die richtige Query und Covering-Indizes verwendet.

Naive Variante (CTE mit UNION ALL + Join) war im Benchmark ~107 ms Host; auf Android potenziell 300–500 ms. Das ist für den Home-Screen zu langsam, wenn es bei jedem Start/Refresh läuft. Die korrelierte Variante mit Covering-Indizes war ~11 ms Host:

```sql
SELECT a.id,
       a.opening_balance_cents
       + COALESCE((
           SELECT SUM(CASE type
                        WHEN 'expense' THEN -amount_cents
                        WHEN 'transfer' THEN -amount_cents
                        ELSE amount_cents
                      END)
           FROM transactions t
           WHERE t.account_id = a.id
             AND t.deleted_at IS NULL
         ), 0)
       + COALESCE((
           SELECT SUM(amount_cents)
           FROM transactions t
           WHERE t.target_account_id = a.id
             AND t.type = 'transfer'
             AND t.deleted_at IS NULL
         ), 0) AS balance_cents
FROM accounts a
WHERE a.deleted_at IS NULL;
```

Der Plan nutzt `idx_tx_account_cover (account_id=?)` und `idx_tx_target_cover (target_account_id=? AND type=?)`; beide Scans sind covering, also ohne Table-Lookup. Bei 5 Konten sind das 10 kleine Index-Scans. Bei 20 Konten skaliert es linear (~40 ms Host); bei sehr vielen Konten wäre ein gespeicherter Saldo oder eine Cache-Tabelle sinnvoll. ([SQLite Covering Indexes](https://sqlite.org/optoverview.html#covering_indexes))

**Wenn gespeicherter Saldo:** `accounts.balance_cents` in derselben Transaktion wie die Buchung pflegen; bei Transfers beide Konten, bei Edits alte und neue Seite, bei Soft Delete/Undo entsprechend. Dazu einen Reconciliation-Test/Startup-Check (`stored == computed`) und eine Rebuild-Funktion. Das ist mehr Code und mehr Fehlerfläche; bei 50k nicht nötig.

**Cache:** Kontostände nach dem Laden in der App cachen und bei jeder Buchungsänderung invalidieren. Da Writes selten sind, ist „Cache komplett leeren“ völlig ausreichend. Kein persistenter Balance-Cache in v1.

### 9.2 Vermögenshistorie

Gesamtvermögen: Summe der Opening-Balances plus kumulierte Einnahmen minus Ausgaben. Umbuchungen heben sich über alle Konten auf und dürfen die Gesamtsumme nicht verändern. Monatsdeltas + Window-Funktion:

```sql
WITH monthly AS (
  SELECT substr(date, 1, 7) AS month,
         SUM(CASE WHEN type = 'income' THEN amount_cents
                  ELSE -amount_cents END) AS delta
  FROM transactions
  WHERE deleted_at IS NULL
    AND date >= ? AND date < ?
    AND type IN ('income', 'expense')
  GROUP BY month
)
SELECT month,
       (SELECT SUM(opening_balance_cents)
        FROM accounts WHERE deleted_at IS NULL)
       + SUM(delta) OVER (ORDER BY month) AS net_worth_cents
FROM monthly
ORDER BY month;
```

Für die Vermögenshistorie pro Konto: Quelle und Ziel als getrennte Deltas per `UNION ALL`, dann `SUM(delta) OVER (PARTITION BY account_id ORDER BY month)`. Das bleibt bei 50k/120 Monaten trivial. Keine History-Tabelle in v1. ([SQLite Window Functions](https://sqlite.org/windowfunctions.html))

Wichtig für die Prognose: Die „automatische Vermögensprognose“ im Monatsrückblick kann aus den letzten 3–12 Monatsdeltas in Dart berechnet werden; dafür braucht es keine zusätzliche Tabelle. Nur wenn die Prognose komplexer wird (z. B. Kategorien-Trends), eventuell vorberechnete Monatsaggregate; erst dann.

## 10. Cold Start, Background-Isolates und UI-Jank

### 10.1 Kostenaufteilung

Der 2-s-Zielwert ist fast vollständig von Flutter/App-Start dominiert, nicht von SQLite. Für die DB realistisch:

| Phase | Erwartung (Midrange) | Anmerkung |
|---|---|---|
| Isolate-Spawn | ~5–20 ms | `NativeDatabase.createInBackground` |
| SQLite open + Schema lesen | ~1–20 ms | 30 MB DB, warm; WAL-Recovery kann mehr kosten |
| Erste Query (Home/Monat) | ~5–30 ms | indiziert; Kalt-Page-Cache langsamer |
| Migration (nur bei Update) | 0,1–2 s | Index-/FTS-Aufbau auf 50k; sichtbar machen |
| `onCreate` (leere DB) | < 50 ms | Tabellen/Indizes/Seed |
| `PRAGMA optimize` | meist ~0 ms | kann ANALYZE auslösen; nicht im Hot Start erzwingen |

Die Host-Messung „open + first page“ war 0,49 ms median, aber mit warmem OS-Cache und Python-Overhead — das ist eine **Untergrenze**, keine Android-Zahl. Auf einem Gerät mit kaltem Cache und langsamer eMMC kann der erste Zugriff deutlich länger dauern. Deshalb: auf echtem Gerät messen, nicht aus dem Host-Benchmark ableiten.

### 10.2 Background-Isolate

SQLite ist eine synchrone C-Bibliothek; ein Query blockiert den aufrufenden Thread. drift dokumentiert ausdrücklich, dass die DB nicht auf dem UI-Isolate laufen sollte, weil das Frames fallen lässt. `NativeDatabase.createInBackground` (bzw. `driftDatabase` aus `drift_flutter`) richtet einen langlebigen DB-Isolate ein; Queries, Transaktionen und Streams funktionieren weiter. Der Preis ist Message-Copy zwischen Isolates; drift sagt, die DB werde dadurch insgesamt etwas langsamer, aber UI-Jank verschwinde. ([drift Native Platforms](https://drift.simonbinder.eu/platforms/vm), [drift Isolates](https://drift.simonbinder.eu/isolates))

Für 50k reicht **ein** Writer-Isolate. `readPool: 4` würde fünf Isolates und fünf SQLite-Connections öffnen, WAL voraussetzen und Speicher kosten; der Nutzen (parallele Reads beim Start) ist bei dieser Datenmenge klein. Erst einführen, wenn Messungen zeigen, dass mehrere teure Start-Queries sich gegenseitig blockieren. ([drift Native Platforms, readPool](https://drift.simonbinder.eu/platforms/vm))

Wichtig: Der drift-Default-Build nutzt `SQLITE_THREADSAFE=0`; eine SQLite-Connection darf nicht von mehreren Threads gleichzeitig benutzt werden. drift serialisiert Zugriffe über den Isolate-Ansatz; eigene `NativeDatabase`-Instanzen nicht wild über Isolates teilen. ([drift Native Platforms, compile options](https://drift.simonbinder.eu/platforms/vm))

### 10.3 UI-Jank vermeiden

- Flutter rendert bei 60 Hz alle ~16,7 ms ein Frame; jede main-isolate-Arbeit, die länger dauert, kann Jank erzeugen. ([Flutter: Concurrency and isolates](https://docs.flutter.dev/perf/isolates))
- Liste: `ListView.builder`, Seite 50, Prefetch; nie 50k Items auf einmal.
- Suche: Debounce 200–300 ms; FTS-Query im DB-Isolate; alte Results verwerfen.
- Reports: Aggregat-Queries im DB-Isolate; Ergebnisse als unveränderliche DTOs zurückgeben. Keine `SUM`-Schleifen über 50k in Dart auf dem UI-Isolate.
- CSV-Import: Parsen in `Isolate.run`/`compute`, Schreiben in einer DB-Transaktion im DB-Isolate; Fortschritt über Stream; UI bleibt bedienbar.
- Streams: `watch()`-Queries, die bei jedem Write neu laufen, nicht während eines Imports aktiv lassen; nach dem Import einmal neu laden. ([drift Stream Queries](https://drift.simonbinder.eu/dart_api/streams/))
- Kein `PRAGMA integrity_check` oder `COUNT(*)` beim Start; `COUNT` über 50k war 3 ms Host, aber es ist unnötig und kann bei größeren Daten wachsen.
- Kein `mmap_size` (Android-Doku), kein `locking_mode=EXCLUSIVE`, keine zweite DB-Instanz.

### 10.4 Migrationen und Cold Start

- Migrationen laufen, bevor die erste Query die neue Schema-Version sieht. Wenn eine Migration auf 50k Indizes anlegt oder FTS rebuildet, kann sie Sekunden dauern. Das muss die UI wissen: Splash/Progress, kein „weißer Screen“, keine Timeouts.
- Migrationen in kleinen, transaktionalen Schritten; bei Abbruch rollt SQLite/drift zurück. Keine halbfertigen Schemata.
- `beforeOpen` läuft bei jedem Öffnen; dort nur PRAGMAs und ggf. leichte Seeds, keine `CREATE INDEX`-Arbeit. `onCreate`/`onUpgrade` für Schema. ([drift Migrationen](https://drift.simonbinder.eu/migrations/))
- Nach der Migration `PRAGMA optimize`; danach ist der Query-Planer auf dem neuen Stand. ([SQLite ANALYZE](https://sqlite.org/lang_analyze.html))

## 11. Migrationen und Backup

### 11.1 Migrationen

- `schemaVersion` in der drift-Datenbank; `MigrationStrategy` mit `onCreate`/`onUpgrade`/`beforeOpen`.
- `dart run drift_dev make-migrations` erzeugt Schema-Snapshots, step-by-step-Migrationen und Migrationstests. Diese Tests sind bei einer 10-Jahres-DB Pflicht, nicht optional. ([drift Migrationen](https://drift.simonbinder.eu/migrations/))
- Additive Migrationen bevorzugen: neue nullable Spalte, Backfill in Batches, dann Index/Constraint. Tabellen-Rebuilds (SQLite kann viele Constraints nicht per `ALTER TABLE` ändern) kopieren 50k Zeilen und alle Indizes; das kann Sekunden dauern und muss getestet werden.
- Bei Tabellen-Rebuild: FKs während des Rebuilds aus, danach `PRAGMA foreign_key_check`, erst dann committen. ([SQLite Foreign Keys](https://sqlite.org/foreignkeys.html))
- Nach `CREATE INDEX` `PRAGMA optimize`; Statistiken aktualisieren. ([SQLite ANALYZE](https://sqlite.org/lang_analyze.html))
- Migrationsregeln für die Spec: keine alten Migrationsschritte editieren; jede Version von jeder älteren Version testen; Backup-Schema-Version mitführen; Restore aus neuerer App-Version ablehnen oder migrieren.

### 11.2 Backup und WAL

- Die DB läuft in WAL; die `.db`-Datei allein ist kein konsistenter Snapshot, solange `.wal`/`.shm` existieren. Entweder SQLite-Backup-API oder `VACUUM INTO` verwenden; `VACUUM INTO` erzeugt eine konsistente, kompakte Kopie und ist eine dokumentierte Alternative zur Backup-API. ([SQLite VACUUM INTO](https://sqlite.org/lang_vacuum.html), [SQLite WAL](https://sqlite.org/wal.html))
- `VACUUM INTO` läuft nicht in einer Transaktion und braucht freien Platz (~DB-Größe); im Background-Isolate ausführen, Fortschritt anzeigen.
- Danach die Kopie verschlüsseln (AES-256-GCM + Argon2id, siehe Ticket 01); die verschlüsselte Datei ist das Backup. Beim Restore: Datei entschlüsseln, DB ersetzen, öffnen, `PRAGMA optimize`, FTS bei Bedarf rebuilden, Schema-Version prüfen.
- Android Auto Backup für die DB deaktivieren (Ticket 01); WAL/SHM-Dateien dürfen nicht in ein inkonsistentes Cloud-Backup geraten.
- Nach Restore/Import: FTS rebuild (`INSERT INTO transactions_fts(transactions_fts) VALUES('rebuild')`) und ggf. `ANALYZE`/`PRAGMA optimize`; das kann bei 50k ~0,1–1,5 s dauern. ([SQLite FTS5 Rebuild](https://sqlite.org/fts5.html#the_rebuild_command))

## 12. Benchmark: Zahlen und Interpretation

**Setup:** 50.000 Buchungen, 10 Jahre (2017-01-01 bis 2026-12-05), 5 Konten, 19 Kategorien, ~8 % Umbuchungen; realistische deutsche Titel/Notizen; 7 Indizes + FTS5; SQLite 3.46.1, Python, x86-Host, warmem OS-Cache; 25 Wiederholungen, Median/p95. Das Skript misst **SQLite**, nicht drift-Mapping, Isolate-Message-Copy oder Flutter-Rendering; diese Kosten kommen auf Android obendrauf. Skript: [`benchmark_50k.py`](benchmark_50k.py); Rohdaten: [`benchmark_50k_results.json`](benchmark_50k_results.json).

| Query / Operation | Median | p95 | Zeilen | Plan / Anmerkung |
|---|---:|---:|---:|---|
| Liste, erste Seite (`LIMIT 51`) | 0,16 ms | 0,19 ms | 51 | `idx_tx_date` |
| Liste, Keyset tief (`(date,id) < (?,?)`) | 0,16 ms | 0,20 ms | 50 | `SEARCH ... idx_tx_date ((date,id)<(?,?))` |
| Liste, `OFFSET 49950` | 2,80 ms | 3,27 ms | 50 | `SCAN ... idx_tx_date` + 49.950 verwerfen |
| Monatsreport (aktueller Monat) | 0,50 ms | 0,54 ms | 19 | `idx_tx_type_date`, 2 Typ-Ranges |
| Monatsreport + Konto | 0,34 ms | 0,37 ms | 19 | `idx_tx_account_date` |
| 12-Monats-Trend | 7,93 ms | 8,97 ms | 12 | `idx_tx_type_date`, Temp-B-Tree GROUP BY |
| Vermögenshistorie 12 Monate | 12,52 ms | 18,00 ms | 12 | Window-Function, Temp-B-Tree |
| Kontostände, naive CTE | 106,88 ms | 136,12 ms | 5 | Materialize + Automatic Index |
| Kontostände, korreliert + Covering | 10,99 ms | 18,68 ms | 5 | `idx_tx_account_cover`, `idx_tx_target_cover` |
| `COUNT(*)` aller aktiven | 4,33 ms | 7,17 ms | 1 | `idx_tx_type_date`; nicht pro Seite |
| Suche `LIKE 'Wochen%'` (Treffer) | 3,04 ms | 6,52 ms | 51 | früher Abbruch durch `LIMIT` |
| Suche `LIKE '%einkauf%'` (Treffer) | 0,75 ms | 5,09 ms | 51 | früher Abbruch |
| Suche `LIKE '%zzzznomatch%'` (kein Treffer) | 67,92 ms | 83,82 ms | 0 | **Full Scan** |
| Suche `LIKE 'Zzzz%'` (kein Treffer) | 64,26 ms | 90,24 ms | 0 | **Full Scan** |
| FTS Prefix `Wochen*` | 0,20 ms | 0,24 ms | 51 | FTS5 |
| FTS Wort `Miete` | 0,04 ms | 0,05 ms | 51 | FTS5 |
| FTS Phrase `"Wocheneinkauf"` | 0,04 ms | 0,05 ms | 51 | FTS5 |
| FTS + Join + Sort + Limit | 3,71 ms | 4,31 ms | 51 | Temp-B-Tree für ORDER BY |
| FTS kein Treffer | 0,017 ms | 0,018 ms | 0 | FTS5 |
| Einzelinsert (mit FTS-Triggern, 7 Indizes) | 0,128 ms | 0,332 ms | 1 | Autocommit, Host |
| Batch 500 Inserts (eine Transaktion) | 72,0 ms | — | 500 | ~0,14 ms/Zeile |
| Update Titel (FTS-Trigger) | 0,048 ms | 0,150 ms | 1 | Host |
| Soft Delete | 0,031 ms | 0,077 ms | 1 | Host |
| Open + erste Seite (warm) | 0,49 ms | 0,59 ms | 51 | **Untergrenze**, kein Android-Wert |
| FTS-Rebuild 50k | 116,0 ms | — | 50k | Einmal nach Restore/Import |

**Interpretation:**

- Die Liste, Monatsreports und Trend-Queries sind bei 50k **kein Problem**. Die absoluten Host-Zahlen sind so klein, dass auch ein 5×-Android-Faktor unter den Zielen bleibt.
- Der einzige echte Ausreißer ist die naive Kontostands-Query (~107 ms Host); mit Covering-Indizes und korrelierter Form sind es ~11 ms. Das ist der wichtigste Query-Entwurf, den man nicht dem ORM überlassen sollte.
- `LIKE` ist nur dann schnell, wenn der Treffer früh kommt und `LIMIT` greift. Der Worst Case (kein Treffer) ist ein Full Scan: ~64–68 ms Host, auf Android potenziell 150–300 ms. FTS5 ist hier um Größenordnungen besser.
- Schreibvorgänge sind mit 0,1–0,3 ms Host sehr schnell; die FTS-Trigger und sieben Indizes ändern daran nichts Grundsätzliches. Auf Android dominieren Commit/fsync; mit WAL `NORMAL` bleibt ein Einzel-Save deutlich unter 100 ms, mit `FULL` ebenfalls, aber messen.
- Die DB-Größe von ~30 MB ist für ein 10-Jahres-Haushaltsbuch unkritisch. Die Indexlast ist der größte Posten; unnötige Indizes nach dem Prototyp entfernen.

## 13. Must test in prototype

Priorisiert; die ersten fünf sind die eigentlichen Go/No-Go-Tests.

1. **Echtes Midrange-Android, 50k Seed-Daten**: Kaltstart vom Prozessstart bis zum ersten vollständigen Home-Frame; DB-Open, erste Query, Migrationslauf. Gerät mit minSdk 26, 3–4 GB RAM, eMMC, nicht nur Emulator. Ziel: <2 s gesamt, DB-Anteil klar ausweisen.
2. **Liste 60 fps**: 50k Daten, Keyset-Seiten 50/100, tief scrollen (10k+), schnelle Flings, Filterwechsel. DevTools/Perfetto: keine Frames >16 ms durch DB/Mapping; Speicher stabil.
3. **Suche**: `LIKE` vs. FTS5 mit (a) häufigem Treffer, (b) keinem Treffer, (c) Umlauten/ß („Müller“, „Mueller“, „Straße“), (d) Prefix, (e) Sonderzeichen. FTS-Indexgröße und Rebuild-Zeit messen. Entscheidung: reicht `LIKE` mit Debounce, oder FTS5?
4. **Reports**: Monatsreport, 12-Monats-Trend, Vermögenshistorie auf normalem Monat und auf einem „worst case“ (alle 50k in einem Monat, z. B. nach CSV-Import). Ziel <300 ms auf dem Gerät.
5. **Kontostände**: 5 und 20 Konten; berechnet (korrelierte Query) vs. gespeichert; Kalt/Warm; nach Edit, Soft Delete, Undo, Umbuchung, CSV-Import. Reconciliation: berechnet == gespeichert (falls gespeichert).
6. **Speichern <100 ms**: Tap „Speichern“ bis Bestätigung/Undo-Snackbar, p95 über 100 Buchungen, mit FTS-Triggern und allen Indizes; auch bei aktivem Home-Stream.
7. **CSV-Import 50k**: Parsen im Isolate, eine Transaktion, Fortschritt, Abbruch, Fehler-Rollback, FTS-Trigger vs. Trigger aus + Rebuild. Dauer, Speicher, UI-Freeze, Stream-Verhalten.
8. **Migrationen**: jede Schema-Version → aktuell mit 50k Daten; Index-Neuanlage, FTS-Neuanlage, Tabellen-Rebuild; `foreign_key_check`; Abbruch/Recovery; Dauer auf Gerät.
9. **Backup/Restore**: `VACUUM INTO` bei aktiver WAL, Verschlüsselung, Restore, `PRAGMA optimize`, FTS-Rebuild, Schema-Version; Kaltstart nach Restore.
10. **Query-Plan-Assertions**: `EXPLAIN QUERY PLAN` für alle Hot Queries in Tests festhalten: Liste nutzt `idx_tx_date`; Keyset nutzt `(date,id)`-Search; Monatsreport nutzt einen Index; Kontostände nutzen Covering-Indizes; FTS-Join nutzt `INTEGER PRIMARY KEY (rowid=?)`. Kein `SCAN transactions` ohne Filter bei Hot Queries. ([SQLite EXPLAIN QUERY PLAN](https://sqlite.org/lang_explain.html))
11. **Soft Delete/Undo**: alle Queries mit/ohne `deleted_at IS NULL`; partielle Indizes; Unique Budget nach Soft Delete/Neuanlage; Hard Purge + FTS-Delete-Trigger.
12. **Umbuchungen**: Konto-Filter (Quelle/Ziel/beide), Kontostände, Gesamtvermögen (Transfer neutral), Report (Transfer nicht Einnahme/Ausgabe).
13. **Grenzfälle**: leerer Monat, Schaltjahr, Jahreswechsel, 10-Jahres-Range, Datum lokal vs. `created_at` UTC, negative Beträge/Verbindlichkeiten, archivierte Konten/Kategorien.
14. **Low Storage/Low Memory**: 30 MB DB + WAL, wenig freier Platz, App-Kill während Write/Import, WAL-Recovery beim nächsten Start, `SQLITE_FULL`/`SQLITE_BUSY`-Verhalten.
15. **`PRAGMA optimize`/ANALYZE**: Plant sich der Plan nach Import/Migration besser? Kostet `optimize=0x10002` beim Start spürbar? Default-Konfiguration (cache_size 2 MB vs. 8 MB) vergleichen.
16. **Mehrere Streams**: Home + Liste + Report gleichzeitig; Write löst alle aus; Debounce; keine veralteten Daten; keine Locks bei Import/Backup.

## 14. Konsequenzen für Ticket 17 und offene Entscheidungen

**Empfehlungen an das Schema-Ticket:**

- `transactions` als Rowid-Tabelle (nicht `WITHOUT ROWID`), mit expliziter interner Ganzzahl-PK (`row_id INTEGER PRIMARY KEY`) und fachlicher `id TEXT NOT NULL UNIQUE`; UUIDv7 bevorzugen, UUIDv4 ist bei 50k akzeptabel.
- `date` als `TEXT YYYY-MM-DD`, `budgets.month` als `TEXT YYYY-MM`; Bereichsqueries statt `strftime` im `WHERE`.
- Partielle Indizes für `deleted_at IS NULL`; Unique-Index für Budgets ebenfalls partiell.
- FTS5 als External-Content-Tabelle mit `content_rowid='row_id'`, Triggern und Rebuild-Prozedur; keine `INSERT OR REPLACE`-Pfade auf `transactions`.
- Keine Summary-/Balance-Tabellen in v1; berechnete Aggregate und Salden, optional In-Memory-Cache.
- Migrationsregeln: additive Schritte, Schema-Snapshots, Tests von jeder alten Version, Backup-Schema-Version, `foreign_key_check` bei Rebuilds.

**Offene Produkt-/Spec-Fragen:**

- Sollen Umbuchungen in **beiden** Konto-Listen erscheinen? Das entscheidet, ob `idx_tx_target_date` und eine UNION-/Merge-Pagination nötig sind.
- Soll die Suche Teilwort-/Komposita-Matching können („mittel“ in „Lebensmittel“)? Wenn ja, Trigram-Tokenizer testen; wenn nein, `unicode61` + Prefix.
- Sollen „Mueller“ und „Müller“ gleich behandelt werden? Wenn ja, normalisierte `search_text`-Spalte.
- `synchronous=NORMAL` vs. `FULL`: Performance vs. Durability gegen Stromausfall. Auf dem Zielgerät beide messen; bei Save-p95 <100 ms ist `FULL` die konservativere Wahl.
- Budgets: Soft Delete + Neuanlage im selben Monat ist mit partiellem Unique-Index möglich; muss die UI das anbieten?
- Kategorien/Konten löschen: `RESTRICT` + Archivierung vs. `SET NULL`; hat Auswirkungen auf historische Reports und FK-Indizes.
- Archivierung getrennt von Soft Delete modellieren (`archived_at` vs. `deleted_at`): Archivierte Konten/Kategorien sollen in historischen Reports und Vermögenshistorien weiter auftauchen, aber nicht in der Erfassung. Würde man sie als `deleted_at` behandeln, verschwänden sie aus Salden und Reports.

## 15. Quellen

**SQLite (Primärquellen):**

- [Write-Ahead Logging](https://sqlite.org/wal.html) — WAL, Checkpoints, Persistenz, Backup-Hinweise.
- [Foreign Key Support](https://sqlite.org/foreignkeys.html) — FK-Enforcement pro Verbindung, benötigte Child-Indizes.
- [Partial Indexes](https://sqlite.org/partialindex.html) — partielle Indizes und Query-Nutzbarkeit.
- [Query Optimizer Overview](https://sqlite.org/optoverview.html) — Index-Präfixe, OR-Optimierung, LIKE-Optimierung, Covering Indexes, ORDER BY.
- [Query Planning](https://sqlite.org/queryplanner.html) — Kostenmodell und Indexauswahl.
- [Row Values](https://sqlite.org/rowvalue.html) — Keyset-Pagination mit `(a,b) < (?,?)`.
- [SELECT / LIMIT](https://sqlite.org/lang_select.html) — OFFSET-Semantik.
- [FTS5](https://sqlite.org/fts5.html) — Tokenizer, Prefix-Indizes, External Content, Trigger, Contentless, Trigram, Rebuild.
- [ANALYZE](https://sqlite.org/lang_analyze.html) — `PRAGMA optimize`, Statistiken nach Schemaänderung.
- [VACUUM](https://sqlite.org/lang_vacuum.html) — `VACUUM INTO` als konsistenter Backup-Snapshot, Rowid-Änderung ohne explizite INTEGER-PK.
- [EXPLAIN QUERY PLAN](https://sqlite.org/lang_explain.html) — Query-Plan-Diagnose.
- [Window Functions](https://sqlite.org/windowfunctions.html) — Vermögenshistorie.
- [CREATE VIEW](https://sqlite.org/lang_createview.html) — keine Materialized Views in SQLite.

**drift / Flutter / Android:**

- [drift Setup](https://drift.simonbinder.eu/setup/) — `driftDatabase`, `NativeDatabase.createInBackground`.
- [drift Native Platforms](https://drift.simonbinder.eu/platforms/vm) — Background-Isolates, `readPool`, WAL, Compile-Optionen.
- [drift Isolates](https://drift.simonbinder.eu/isolates) — Isolate-Modelle, Overhead, `computeWithDatabase`.
- [drift Migrations](https://drift.simonbinder.eu/migrations/) — `make-migrations`, `beforeOpen`, Migrationstests.
- [drift Writes / Batches](https://drift.simonbinder.eu/dart_api/writes/) — Batch-Inserts.
- [drift Stream Queries](https://drift.simonbinder.eu/dart_api/streams/) — Watch-Heuristik und Caveats.
- [Flutter: Concurrency and isolates](https://docs.flutter.dev/perf/isolates) — Frame-Gap, DB-Reads als Isolate-Use-Case.
- [Flutter: Work with long lists](https://docs.flutter.dev/cookbook/lists/long-lists) — `ListView.builder`.
- [Android: SQLite performance best practices](https://developer.android.com/topic/performance/sqlite-performance-best-practices) — WAL, `synchronous`, Batches, `EXPLAIN QUERY PLAN`, kein mmap, eine DB-Instanz.
- [Android SQLiteDatabase](https://developer.android.com/reference/android/database/sqlite/SQLiteDatabase) — `enableWriteAheadLogging`, WAL-Verhalten der Framework-API (Hinweis: gilt für Androids SQLiteDatabase, nicht für die gebündelte SQLite-FFI; PRAGMAs dort selbst setzen).
- [sqlite3_flutter_libs](https://pub.dev/packages/sqlite3_flutter_libs) — gebündelte SQLite-Bibliothek, FTS5.
- [sqflite](https://pub.dev/packages/sqflite) — Hintergrund-Thread, serialisierte Calls, System-SQLite.
- [UUIDv7 / RFC 9562](https://www.rfc-editor.org/rfc/rfc9562.html) — Index-Lokalität, zeitgeordnete UUIDs.

**Benchmark:**

- [`benchmark_50k.py`](benchmark_50k.py) — Wegwerf-Skript; erzeugt 50k Zeilen und misst die genannten Queries.
- [`benchmark_50k_results.json`](benchmark_50k_results.json) — Rohdaten der letzten Ausführung.
