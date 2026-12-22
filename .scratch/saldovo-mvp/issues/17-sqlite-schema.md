# SQLite-Schema, Migrationen & Sync-Readiness

Type: grilling
Status: resolved
Blocked by: 06, 03, 11, 19

## Question

Wie sieht das SQLite-Schema aus – Tabellen, Spalten, Constraints, Indizes, Migrationen, Soft Deletes und sync-fähige Felder –, das 50k Buchungen performant trägt und späteren Sync vorbereitet?

## Notes

Das Domänenmodell aus [Ticket 06](06-domain-model.md) ist verbindlich; die Decision Areas unten enthalten teilweise ältere Formulierungen (u. a. `occurred_at` inkl. Uhrzeit, keine Audit-Timestamps, `adjustment` als vierter Typ, Kategorie nullable). [Ticket 09](09-add-transaction-flow.md) bestätigt: Kategorie bei Ausgabe/Einnahme ist nullable, Bezeichnung ist Pflicht.

**Budget-Revision (2026-12-12):** [Ticket 11](11-budget-model.md) ersetzt das Monatsbudget aus Ticket 06. Die `budgets`-Tabelle braucht `category_id`, `amount_cents`, `effective_month` (`YYYY-MM`), `deleted_at`; ein aufgelöstes Budget pro Kategorie, eine aktive Version pro `(category_id, effective_month)`. Der gültige Betrag für einen Monat ist die jüngste aktive Version mit `effective_month <= Monat`. Kein `month`-Feld, keine Monatsliste.

**Ergänzung aus Ticket 14 (2026-12-18):** Die Buchungsliste (C) zeigt laufende Kontostände je Buchung (Kontostand des betroffenen Kontos nach der Buchung, aus dem gesamten nicht gelöschten Ledger; Umbuchung Quelle/Ziel). Query/Index dafür in 17 berücksichtigen: pro Seite gebündelte Window-/Präfixsummen-Query über die Konten der Seite, kein gespeicherter Saldo; optionalen partiellen Covering-Index `(account_id, occurred_at, id, type, amount_cents)` und Zielkonto-Pendant prüfen. Suche umfasst Bezeichnung, Empfänger, Notiz, Kategorie- und Kontonamen (FTS5, Prefix/Diacritics; Trigger-/Join-Sync bei Umbenennung). Monatssummen sind in der Liste aus (keine neue Summary-Tabelle).

**Stack-Hinweis (2026-12-09):** Stack-Entscheidung abgeschlossen: **Flutter bleibt** ([Ticket 21](21-stack-decision-react-native.md)). Die drift-spezifischen Formulierungen (drift-Enum, `schemaVersion`, `make-migrations`) gelten unverändert.

## Decision areas

- Tabellen: `accounts`, `transactions`, `categories`, `budgets`, `app_meta`; ggf. `import_batches`.
- IDs: UUID (v4/v7) als TEXT; keine Auto-Increment-IDs als fachliche Identität.
- Geld: INTEGER cents; keine Floats.
- Datum: lokales Buchungsdatum als TEXT (`YYYY-MM-DD`); `created_at`/`updated_at` UTC.
- Enums: TEXT mit CHECK/drift-Enum; Typ `expense`/`income`/`transfer`; Account `kind` `asset`/`liability`.
- FKs: `account_id`, `target_account_id`, `category_id`; ON-DELETE-Verhalten; Soft Delete.
- Indizes: `date`, `(account_id,date)`, `(category_id,date)`, `(type,date)`, `budgets(category_id,effective_month)` für die Versionsauflösung, Partial-Indizes für `deleted_at IS NULL`; FTS5 für Suche (wenn Research 03 zustimmt).
- Constraints: Betrag > 0; Transfer braucht `target_account_id`; Expense/Income braucht `category_id`?; source != target.
- Budget-Historie: Auflösung des für einen Monat gültigen Betrags (jüngste aktive Version `effective_month <= Monat`); Löschen soft-deleted alle Versionen einer Kategorie; Neuanlage im selben Monat erlaubt.
- Salden: berechnet vs. gespeichert; Summary-Tabellen? (Research 03)
- Migrationen: drift `schemaVersion`, Migrationstests, Backup-Kompatibilität.
- Sync-ready: `updated_at`, `deleted_at`, UUIDs; keine Change-Log-Tabelle in v1 (oder doch?).
- Output: DDL/Schema-Skizze + Migrationsregeln für die Spec.

## Answer

**Ergebnis:** Verbindliche Schema-, Index-, FTS-, Migrations- und Restore-Spezifikation für das lokale v1 auf SQLite/drift. Grundlage sind das Domänenmodell ([Ticket 06](06-domain-model.md)), die Performance-Recherche ([Research 03](../research/03-sqlite-performance-50k.md)), Budgets ([Ticket 11](11-budget-model.md)), Buchungsliste ([Ticket 14](14-transaction-list.md)), CSV-Import ([Ticket 15](15-csv-import-design.md)), Backup ([Ticket 16](16-security-backup-ux.md)) und wiederkehrende Buchungen ([Ticket 19](19-recurring-transactions.md)).

### 1. Grundkonventionen

- **Stack:** drift auf gebündeltem SQLite, eine `AppDatabase` pro Prozess im Background-Isolate, kein `readPool`. FTS5 und Aggregat-/Window-Queries über `customSelect`/`customStatement`; Hot Queries werden mit `EXPLAIN QUERY PLAN` getestet.
- **IDs:** fachliche IDs sind UUIDv7 als `TEXT`; UUIDv4 aus Bestands-Backups bleibt gültig und wird nicht umgeschrieben. Keine Auto-Increment-ID als fachliche Identität. Nur `transactions` hat zusätzlich `row_id INTEGER PRIMARY KEY` als stabilen internen Schlüssel für FTS5/VACUUM; alle anderen Tabellen nutzen `id TEXT PRIMARY KEY`.
- **Geld:** `amount_cents INTEGER`, keine Floats.
- **Zeit:** `occurred_at` ist lokale Wanduhrzeit `YYYY-MM-DDTHH:mm` (Minutenpräzision, keine Zeitzone); reine Datumsfelder `YYYY-MM-DD`; Monate `YYYY-MM`. UTC-Zeitstempel (`deleted_at`, `archived_at`, `imported_at`, `undone_at`) sind RFC-3339-UTC-Text (`YYYY-MM-DDTHH:mm:ss.sssZ`). Monatsgrenzen und Tagesgruppen werden als lexikografische Bereichsvergleiche auf `occurred_at` gebildet, nie mit `strftime()` im `WHERE`.
- **Enums:** `TEXT` mit `CHECK` (drift-Enum): Transaktion `expense`/`income`/`transfer`/`adjustment`; Konto `asset`/`liability`; Import-Status `committed`/`undone`/`failed`; Problem-Schwere `error`/`warning`/`duplicate`/`skipped`.
- **Kein Audit:** kein `created_at`, kein `updated_at`, keine Change-Log-Tabelle. Sync-Vorbereitung = UUIDs + Lifecycle-Felder (Soft Delete/Archivierung/Batch-Status). Ein späterer Sync-Effort ergänzt `updated_at`/Change-Log additiv.
- **Soft Delete/Archivierung:** `deleted_at` nur auf `transactions`, `budgets`, `recurring_rules`; `archived_at` auf `accounts`, `categories`. Kein Hard Delete außer vollständigem Daten-Reset. Alle FKs sind `ON DELETE RESTRICT` (Ausnahme `import_problems → import_batches`: `ON DELETE CASCADE` für den Reset-Fall).
- **Unicode-Namen:** `accounts` und `categories` speichern neben `name` (Originalschreibweise) den vom Repository berechneten `name_key` (NFC, trimmen, Whitespace kollabieren, lowercase) mit `UNIQUE`; SQLite-`lower()`/`NOCASE` ist nur ASCII und reicht für Umlaute nicht.
- **DB vs. Domäne:** DB erzwingt statische Zeilen-Invarianten, Formate, Fremdschlüssel und Eindeutigkeiten per `CHECK`/`UNIQUE`/partiellen Unique-Indizes. Zeitabhängige und relationale Regeln bleiben in Dart/Domäne (keine Zukunftsbuchungen; aktive Konten/Kategorien; Unveränderlichkeit von Konto-Typ, Adjustment-Konto/-Typ/-Titel; monotone Budget-Historie; IBAN-Mod-97; Auto-Pause bei archivierten Referenzen). Zusätzliche Trigger gibt es nur für die FTS-Synchronisation.

### 2. SQLite-Konfiguration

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

- `synchronous=FULL` ist die verbindliche Wahl; nur falls die Messung auf dem Zielgerät das Speicherziel `<100 ms` verletzt, darf auf `NORMAL` zurückgefallen werden – mit dokumentierter Messung.
- `PRAGMA optimize` nach Migrationen, großen Imports und Restores; nicht bei jedem Start. WAL-Auto-Checkpoint nicht deaktivieren. Ein Writer-Isolate.
- Backup ist der logische JSON-Snapshot aus [Ticket 16](16-security-backup-ux.md); kein SQLite-Datei-Snapshot, kein `VACUUM INTO`.

### 3. Tabellen & DDL-Skizze

Die Skizze ist SQLite-DDL; drift-Tabellen/Spalten bilden dieselben Namen, Typen, Checks und Indizes ab. Wiederverwendete Format-Checks sind hier ausgeschrieben; Datums-Checks prüfen `length` + `GLOB '[0-9]...'`, Monat `YYYY-MM`, Datum `YYYY-MM-DD`.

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
  archived_at TEXT NULL
);
CREATE UNIQUE INDEX idx_accounts_iban ON accounts(iban) WHERE iban IS NOT NULL;

CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL CHECK (length(trim(name)) > 0),
  name_key TEXT NOT NULL UNIQUE CHECK (length(name_key) > 0),
  icon TEXT NULL,
  color TEXT NULL CHECK (color IS NULL OR color GLOB '#[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]'),
  archived_at TEXT NULL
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
  start_date TEXT NOT NULL CHECK (length(start_date) = 10),
  anchor_month INTEGER NOT NULL CHECK (anchor_month BETWEEN 1 AND 12),
  anchor_day INTEGER NOT NULL CHECK (anchor_day BETWEEN 1 AND 31),
  end_date TEXT NULL CHECK (end_date IS NULL OR (length(end_date) = 10 AND end_date >= start_date)),
  next_due_date TEXT NOT NULL CHECK (length(next_due_date) = 10 AND next_due_date >= start_date),
  last_handled_date TEXT NULL CHECK (
    last_handled_date IS NULL OR (length(last_handled_date) = 10 AND next_due_date > last_handled_date)
  ),
  paused INTEGER NOT NULL DEFAULT 0 CHECK (paused IN (0,1)),
  deleted_at TEXT NULL,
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
  imported_at TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('committed','undone','failed')),
  mapping_snapshot TEXT NOT NULL,          -- JSON inkl. internem formatVersion
  rows_total INTEGER NOT NULL CHECK (rows_total >= 0),
  rows_imported INTEGER NOT NULL CHECK (rows_imported >= 0),
  rows_duplicate INTEGER NOT NULL CHECK (rows_duplicate >= 0),
  rows_skipped INTEGER NOT NULL CHECK (rows_skipped >= 0),
  rows_warning INTEGER NOT NULL CHECK (rows_warning >= 0),
  rows_error INTEGER NOT NULL CHECK (rows_error >= 0),
  date_min TEXT NULL CHECK (date_min IS NULL OR length(date_min) = 10),
  date_max TEXT NULL CHECK (date_max IS NULL OR length(date_max) = 10),
  sum_expense_cents INTEGER NOT NULL DEFAULT 0 CHECK (sum_expense_cents >= 0),
  sum_income_cents INTEGER NOT NULL DEFAULT 0 CHECK (sum_income_cents >= 0),
  undone_at TEXT NULL,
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
  header_signature TEXT NOT NULL UNIQUE,   -- kanonisches JSON-Array normalisierter Header
  mapping_snapshot TEXT NOT NULL,          -- JSON inkl. internem formatVersion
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
  occurred_at TEXT NOT NULL CHECK (length(occurred_at) = 16),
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
  occurrence_date TEXT NULL,
  deleted_at TEXT NULL,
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
        AND length(occurrence_date) = 10 AND type IN ('expense','income','transfer'))
  )
);

CREATE TABLE budgets (
  id TEXT PRIMARY KEY,
  category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
  amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
  effective_month TEXT NOT NULL CHECK (length(effective_month) = 7),
  deleted_at TEXT NULL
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

Hinweise zu den Tabellen:

- **`transactions`:** `occurred_at` wird als `YYYY-MM-DDTHH:mm` gespeichert und geprüft; `occurrence_date` ist die Idempotenz-ID des Vorkommens und darf sich von `occurred_at` unterscheiden, weil erzeugte Buchungen später bearbeitet werden dürfen. `import_hash`/`import_occurrence` sind nur gemeinsam mit `import_batch_id` gesetzt. Adjustments dürfen nie soft-deleted werden (`deleted_at` bleibt `NULL`); Titel-Fixierung und Unveränderlichkeit von Konto/Typ prüft die Domäne.
- **`recurring_rules`:** `next_due_date` ist immer der nächste unbehandelte Kandidat aus Anker + Intervall, auch wenn er hinter `end_date` liegt; „Beendet“ wird abgeleitet (`next_due_date > end_date`). `last_handled_date` ist der letzte erzeugte oder übersprungene Termin (initial `NULL`); der Check hält die Reihenfolge. `paused` ist ein Boolean; der Pausengrund (manuell vs. archivierte Referenz) wird abgeleitet, nicht gespeichert. `start_date` ist unveränderlich; `anchor_month`/`anchor_day` sind editierbar.
- **`budgets`:** Mehrere aktive Versionen einer Kategorie mit unterschiedlichem `effective_month` sind erlaubt und bilden die Historie. Der partielle Unique-Index erzwingt genau eine aktive Version pro `(category_id, effective_month)`; Löschen soft-deleted alle Versionen, Neuanlage im selben Monat ist dadurch wieder möglich. „Keine rückwirkende Änderung“ (effective_month nur steigend) ist Domänenregel. Die Auflösung für einen Monat ist die jüngste aktive Version mit `effective_month <= Monat`.
- **`import_problems` / `import_mapping_templates`:** Mapping-Snapshots sind JSON-Text mit eigenem `formatVersion`; Zähler, Status, Datumsbereich, Summen, Header-Signatur und Fallback-Kategorie bleiben typisierte Spalten. Templates werden nach erfolgreichem Import unter der vollen normalisierten Header-Signatur angelegt/aktualisiert; eine kürzere Präfix-Vorlage bleibt erhalten. Kein Soft Delete; Reset entfernt sie.
- **`user_preferences`:** Einzelzeile (`id = 1`), wird lazy per `INSERT OR IGNORE` angelegt; exportiert/restauriert. Weitere Onboarding-/Präferenzfelder kommen mit dem Onboarding-Ticket additiv per Migration. Gerätegebundene Einstellungen (`app_lock_enabled`, Timeout, Biometrie-Flags, `last_backup_at`) liegen nicht in der DB, sondern in `SharedPreferences`; Restore-Swap lässt sie unberührt, Daten-Reset löscht sie. Eine `app_meta`-Tabelle gibt es nicht.

### 4. Indizes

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

- Die breiten Konto-/Ziel-Indizes ersetzen die separaten `(account_id, occurred_at, id)`- und `(account_id, type, amount_cents)`-Indizes aus Research 03: sie decken Filter, Keyset, Gesamtsaldo und die Kontostand-Bulk-Query ohne Table-Lookup ab. Keine gespeicherten Salden, keine Summary-Tabelle.
- Der Budget-Unique-Index `(category_id, effective_month)` dient zugleich der Versionsauflösung (`ORDER BY effective_month DESC LIMIT 1`).
- Jede Lese-Query auf `transactions` enthält `deleted_at IS NULL`, sonst greifen die partiellen Indizes nicht. Kein `INSERT OR REPLACE` auf `transactions` (FTS-External-Content-Falle).

### 5. FTS5-Suche

**Trigger-Sync über alle Suchfelder** (Bezeichnung, Empfänger, Notiz, Kategorie-, Quellkonto-, Zielkonto-Name; „Ohne Kategorie“ als UI-Text für Ausgaben/Einnahmen ohne Kategorie):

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

- **Trigger:** `transactions_ai`/`transactions_ad`/`transactions_au` halten `title`, `payee`, `note`, `category_id`, `account_id`, `target_account_id`, `type` synchron (bei Update: alten Eintrag mit `OLD`-Werten inkl. alter Namen löschen, neuen mit `NEW`/aktuellen Namen einfügen); `categories_au_name` und `accounts_au_name` aktualisieren bei Umbenennung alle betroffenen FTS-Einträge set-basiert (Delete + Insert), weil `transactions_search_view` die aktuellen Namen liefert. Archivieren und Soft-Delete ändern den Suchindex nicht; Soft-Delete filtert die Query (`t.deleted_at IS NULL`), Hard-Delete nur beim Reset.
- **Rebuild/Integrität:** `INSERT INTO transactions_fts(transactions_fts) VALUES('rebuild')` nach Migration/Restore; `'integrity-check'` in Tests/Diagnose. Keine FTS-Daten im Backup.
- **Query:** Tokens in Dart trimmen, in Unicode-Buchstaben/-Ziffern zerlegen, Sonderzeichen verwerfen, Tokens als Bareword mit `*` prefixen und mit `AND` verbinden (Mindestlänge 2 Zeichen, keine Transliteration `ü→ue`, kein Trigram); dann `transactions_fts MATCH ?` + Join `t.row_id = transactions_fts.rowid`, `t.deleted_at IS NULL`, optionale Filter und Keyset-Cursor `(t.occurred_at, t.id) < (?, ?)`, `ORDER BY t.occurred_at DESC, t.id DESC LIMIT 51`. Die Filter-Query enthält keine rohe Nutzereingabe in `MATCH`.

### 6. Hot-Query-Skizzen

**Laufende Kontostände je Seite** (gebündelt, nur betroffene Konten, keine N+1-Abfrage):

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

- Chronologische Ordnung `(occurred_at, id)` aufsteigend; Transfers Quelle `−amount`, Ziel `+amount`; Adjustments signiert; Features/Filter ändern den Saldo nicht, weil die Query über den gesamten nicht gelöschten Ledger der betroffenen Konten läuft. Ergebnis wird seitenweise gecacht und bei jeder Ledger-Mutation invalidiert.

**Kontostand gesamt** nutzt dieselben Covering-Indizes (Quelle mit `CASE`, Ziel nur Transfers). **Monatsreport/Trend** nutzen `idx_tx_type_occurred` bzw. `idx_tx_category_occurred` + Datumsbereich.

**Budgetversion für Monat M:**

```sql
SELECT amount_cents
FROM budgets
WHERE category_id = :category_id AND deleted_at IS NULL
  AND effective_month <= :month
ORDER BY effective_month DESC
LIMIT 1;
```

**Import-Dedupe:** Vor dem Commit je Occurrence-Slot prüfen, ob eine aktive Zeile mit `(account_id, import_hash, import_occurrence)` existiert; der partielle Unique-Index ist der letzte Schutz. Batch-Undo setzt `deleted_at` für aktive Zeilen des Batches und `import_batches.status='undone'`/`undone_at` in einer Transaktion.

**Recurring-Catch-up:** Aktive Regeln (`deleted_at IS NULL AND paused = 0`) mit `next_due_date <= today` und `end_date IS NULL OR next_due_date <= end_date` chronologisch je Regel in einer Transaktion verarbeiten: Vorkommen einfügen (`occurred_at = next_due_date || 'T00:00'`, `recurring_rule_id`, `occurrence_date = next_due_date`), bei vorhandenem Eintrag (auch soft-deleted) nur weiterrücken, `last_handled_date = next_due_date`, `next_due_date = next_candidate`. Der Unique-Index `idx_tx_recurring_occurrence` schützt idempotent über Tombstones hinweg.

### 7. Migrationen, Schema-Version & Backup/Restore

- **drift:** `schemaVersion` startet bei `1`; `onCreate` legt Kern-Schema und Such-Schema an (keine Seed-Daten; Standardkategorien/Onboarding bleiben Fog), `beforeOpen` setzt nur PRAGMAs. Kein destruktiver Fallback in Release-Builds (Dev darf neu erzeugen). Jede released Migration wird nie editiert; Schema-Snapshots werden eingecheckt (`make-migrations`), jede Migration wird von jeder vorherigen Version getestet – mit 50k-Daten, `foreign_key_check`, FTS-Rebuild und Query-Plan-Assertions.
- **Migrationsregeln:** additive Änderungen zuerst (nullable Spalte/Index); Tabellen-Rebuilds für geänderte Checks/Constraints mit FKs außerhalb der Transaktion/deferred, danach `PRAGMA foreign_key_check`, erst dann committen; Migrationen laufen im Background-Isolate mit sichtbarem Splash/Fortschritt; nach Migration `PRAGMA optimize`.
- **FTS bei Migrationen:** Bei Änderungen an Suchfeldern/Triggern werden FTS-Trigger und -Tabelle in der Migration neu aufgebaut und anschließend `rebuild` ausgeführt.
- **Backup-Version:** Container-`formatVersion` bleibt `1` (Ticket 16/Research 04). Die `schemaVersion` im Payload ist die DB-Schema-Version (drift). Jede Schema-Version hat eine logische JSON-Migration auf die aktuelle Version (Identität erlaubt); `schemaVersion > unterstützt` wird abgelehnt. Unbekannte Felder gleicher Version werden ignoriert, Pflichtfelder/Referenzen/Counts validiert.
- **Backup-Inhalt:** nur logische Tabellen (`accounts`, `categories`, `transactions` ohne `row_id`, `budgets`, `recurring_rules`, `import_batches`, `import_problems`, `import_mapping_templates`, `user_preferences`) inklusive Soft-Deletes, Budgetversionen, Mapping-Snapshots; keine FTS-Daten, keine View, keine gerätegebundenen Einstellungen.
- **Restore (Staging):** Staging-DB im Kern-Schema ohne FTS-Tabelle/-Trigger anlegen; Entitäten in FK-Reihenfolge laden (Konten/Kategorien → Regeln → Batches/Templates → Buchungen → Probleme/Budgets → Preferences); `foreign_key_check`/Counts/`integrity_check`; danach Such-Schema (View, FTS, Trigger) anlegen, `rebuild` + `integrity-check`, `PRAGMA optimize`; dann atomarer Swap wie in [Ticket 16](16-security-backup-ux.md). Jede Schema-Version erhält einen Export-/Restore-Round-Trip-Test aus dem jeweiligen Schema-Snapshot.

### 8. Konsequenzen & Tests

- **Spec ([Ticket 18](18-spec-consolidation.md)):** dieses Kapitel als „Datenmodell & Persistenz“ übernehmen.
- **Testkatalog:** Drift-Migrationstests je Version; Query-Plan-Assertions (Liste nutzt `idx_tx_occurred`; Konto-Filter/Keyset nutzt `idx_tx_account_running`; laufende Salden nutzen Covering-Indizes; Budgetauflösung nutzt Unique-Index; FTS-Join nutzt Integer-PK); Constraint-Tests (alle `CHECK`s inkl. Adjustment-nicht-löschbar, Transfer-Ziel, Recurring-Tombstone-Unique, Import-Dedupe nur aktiv, Budget-Neuanage nach Soft-Delete); FTS-Trigger-Tests inkl. Umbenennung von Kategorie/Konto und „Ohne Kategorie“; Restore mit 50k inkl. FTS-Rebuild; 50k-Performancetests auf Midrange-Gerät gemäß Research 03.
- **Glossar/ADRs:** keine neuen Domänenbegriffe; die Schemaentscheidungen leben in diesem Ticket und der Spec. Bestehende ADRs 0001–0007 bleiben unverändert.

## Comments

- 2026-12-19: Klarstellung durch [Ticket 26](26-empty-states-accessibility.md): `reset_pending` ist eine geräte-lokale Betriebsmarkierung in SharedPreferences (nicht exportiert/gesichert, nicht im Backup); keine DB-Schemaänderung, keine neuen Tabellen/Spalten.
