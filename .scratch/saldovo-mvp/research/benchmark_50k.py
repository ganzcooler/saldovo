#!/usr/bin/env python3
"""Throw-away benchmark for .scratch/saldovo-mvp/issues/03-sqlite-performance-50k.md.

Generates 50k transactions over ten years in a schema close to the planned
Saldovo schema, then measures the queries that matter for the MVP.  This is a
host-side sanity check (Python's bundled SQLite, warm OS page cache), not an
Android benchmark.  Numbers are useful for orders of magnitude and for
catching pathological query plans, not for asserting device latency.

Run:
    python3 .scratch/saldovo-mvp/research/benchmark_50k.py
"""

from __future__ import annotations

import json
import random
import sqlite3
import statistics
import tempfile
import time
import uuid
from dataclasses import dataclass
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

SEED = 20261206
N_TX = 50_000
START = date(2017, 1, 1)
END = date(2026, 12, 5)
DB_DIR = Path(tempfile.mkdtemp(prefix="saldovo-bench-"))
DB_PATH = DB_DIR / "saldovo-bench-50k.sqlite"
OUT_PATH = Path(__file__).with_name("benchmark_50k_results.json")

random.seed(SEED)

ACCOUNTS = [
    ("acc-giro", "Girokonto", "asset", 250_000),
    ("acc-spar", "Sparkonto", "asset", 800_000),
    ("acc-depot", "Depot", "asset", 1_500_000),
    ("acc-bargeld", "Bargeld", "asset", 20_000),
    ("acc-kredit", "Kreditkarte", "liability", -120_000),
]
CATEGORIES = [
    ("cat-lebensmittel", "Lebensmittel", "expense"),
    ("cat-miete", "Miete", "expense"),
    ("cat-energie", "Energie", "expense"),
    ("cat-mobilitaet", "Mobilität", "expense"),
    ("cat-versicherung", "Versicherung", "expense"),
    ("cat-gesundheit", "Gesundheit", "expense"),
    ("cat-freizeit", "Freizeit", "expense"),
    ("cat-restaurant", "Restaurant", "expense"),
    ("cat-kleidung", "Kleidung", "expense"),
    ("cat-haushalt", "Haushalt", "expense"),
    ("cat-bildung", "Bildung", "expense"),
    ("cat-abo", "Abonnements", "expense"),
    ("cat-geschenke", "Geschenke", "expense"),
    ("cat-sonstiges", "Sonstiges", "expense"),
    ("cat-gehalt", "Gehalt", "income"),
    ("cat-bonus", "Bonus", "income"),
    ("cat-zinsen", "Zinsen", "income"),
    ("cat-erstattung", "Erstattung", "income"),
    ("cat-nebenjob", "Nebenjob", "income"),
]
TITLES = [
    "Wocheneinkauf", "Bäckerei", "Supermarkt", "Miete", "Strom", "Gas",
    "Internet", "Handy", "Tankstelle", "Bahn", "Bus", "Apotheke", "Arzt",
    "Kino", "Konzert", "Restaurant", "Café", "Kleidung", "Schuhe",
    "Drogerie", "Haushaltswaren", "Buch", "Kurs", "Streaming", "Zeitung",
    "Versicherung", "Geschenk", "Gehalt", "Bonus", "Zinsen", "Erstattung",
    "Nebenjob", "Werkstatt", "Fahrrad", "Urlaub", "Hotel", "Möbel",
    "Elektronik", "Spende", "Mitgliedschaft",
]
NOTES = [
    "Monatliche Zahlung", "Einmalige Ausgabe", "Mit Karte bezahlt",
    "Bar bezahlt", "Überweisung", "Lastschrift", "Rückerstattung",
    "Für den Haushalt", "Privat", "Geschäftlich", "Urlaubskasse",
    "Wocheneinkauf mit Obst und Gemüse", "Tankfüllung auf der Autobahn",
    "Geschenk für die Familie", "Rechnung per E-Mail erhalten",
    "Vertrag läuft weiter", "Kündigung geprüft", "Keine Notiz",
]
def iso_now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


@dataclass
class Stats:
    median_ms: float
    p95_ms: float
    rows: int


def time_query(conn: sqlite3.Connection, sql: str, params=(), repeats: int = 25) -> Stats:
    # Warm the statement/page cache once, then measure.
    cur = conn.execute(sql, params)
    rows = cur.fetchall()
    times = []
    for _ in range(repeats):
        t0 = time.perf_counter()
        cur = conn.execute(sql, params)
        rows = cur.fetchall()
        times.append((time.perf_counter() - t0) * 1000)
    return Stats(
        median_ms=round(statistics.median(times), 3),
        p95_ms=round(sorted(times)[max(0, int(len(times) * 0.95) - 1)], 3),
        rows=len(rows),
    )


def build() -> sqlite3.Connection:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    for suffix in ("", "-wal", "-shm"):
        p = Path(str(DB_PATH) + suffix)
        if p.exists():
            p.unlink()

    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    conn.executescript(
        """
        PRAGMA journal_mode=WAL;
        PRAGMA synchronous=NORMAL;
        PRAGMA foreign_keys=ON;
        PRAGMA busy_timeout=5000;
        PRAGMA cache_size=-8000;
        PRAGMA temp_store=MEMORY;

        CREATE TABLE accounts (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          kind TEXT NOT NULL CHECK (kind IN ('asset','liability')),
          opening_balance_cents INTEGER NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT
        );

        CREATE TABLE categories (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          kind TEXT NOT NULL CHECK (kind IN ('expense','income')),
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT
        );

        CREATE TABLE transactions (
          row_id INTEGER PRIMARY KEY,
          id TEXT NOT NULL UNIQUE,
          type TEXT NOT NULL CHECK (type IN ('expense','income','transfer')),
          amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
          date TEXT NOT NULL,
          title TEXT NOT NULL,
          note TEXT,
          account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
          target_account_id TEXT REFERENCES accounts(id) ON DELETE RESTRICT,
          category_id TEXT REFERENCES categories(id) ON DELETE RESTRICT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT,
          CHECK (type <> 'transfer' OR (target_account_id IS NOT NULL AND target_account_id <> account_id)),
          CHECK (type = 'transfer' OR target_account_id IS NULL)
        );

        -- Historical benchmark schema: budget rows were month-scoped when this
        -- ran. Ticket 11 (2026-12-12) replaced this with effective_month
        -- versions. Budgets are tiny, so the budget index timings are unaffected.
        CREATE TABLE budgets (
          id TEXT PRIMARY KEY,
          category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
          month TEXT NOT NULL,
          amount_cents INTEGER NOT NULL CHECK (amount_cents >= 0),
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          deleted_at TEXT
        );

        CREATE INDEX idx_tx_date ON transactions(date DESC, id DESC)
          WHERE deleted_at IS NULL;
        CREATE INDEX idx_tx_account_date ON transactions(account_id, date DESC, id DESC)
          WHERE deleted_at IS NULL;
        CREATE INDEX idx_tx_target_date ON transactions(target_account_id, date DESC, id DESC)
          WHERE deleted_at IS NULL AND target_account_id IS NOT NULL;
        CREATE INDEX idx_tx_category_date ON transactions(category_id, date DESC, id DESC)
          WHERE deleted_at IS NULL AND category_id IS NOT NULL;
        CREATE INDEX idx_tx_type_date ON transactions(type, date DESC, id DESC)
          WHERE deleted_at IS NULL;
        -- Covering indexes for the per-account balance query.  The list
        -- indexes above cannot cover SUM because they do not contain
        -- type/amount_cents.
        CREATE INDEX idx_tx_account_cover ON transactions(account_id, type, amount_cents)
          WHERE deleted_at IS NULL;
        CREATE INDEX idx_tx_target_cover ON transactions(target_account_id, type, amount_cents)
          WHERE deleted_at IS NULL AND target_account_id IS NOT NULL;
        CREATE UNIQUE INDEX idx_budget_cat_month ON budgets(category_id, month)
          WHERE deleted_at IS NULL;
        CREATE INDEX idx_budget_month ON budgets(month)
          WHERE deleted_at IS NULL;
        """
    )

    now = iso_now()
    conn.executemany(
        "INSERT INTO accounts VALUES (?,?,?,?,?,?,NULL)",
        [(a, n, k, o, now, now) for a, n, k, o in ACCOUNTS],
    )
    conn.executemany(
        "INSERT INTO categories VALUES (?,?,?,?,?,NULL)",
        [(c, n, k, now, now) for c, n, k in CATEGORIES],
    )
    # A handful of budgets for the current and previous months.
    budget_rows = []
    for m in ("2026-10", "2026-11", "2026-12"):
        for c, _, k in CATEGORIES:
            if k == "expense":
                budget_rows.append(
                    (str(uuid.uuid4()), c, m, random.randrange(20_000, 150_000), now, now)
                )
    conn.executemany("INSERT INTO budgets VALUES (?,?,?,?,?,?,NULL)", budget_rows)

    days = (END - START).days + 1
    tx_rows = []
    for i in range(N_TX):
        d = START + timedelta(days=random.randrange(days))
        r = random.random()
        if r < 0.08:
            typ = "transfer"
            src, dst = random.sample([a[0] for a in ACCOUNTS], 2)
            category = None
            amount = random.randrange(5_000, 300_000)
        elif r < 0.18:
            typ = "income"
            src = random.choices(
                [a[0] for a in ACCOUNTS], weights=[7, 1, 1, 0.2, 0.2], k=1
            )[0]
            dst = None
            category = random.choice([c[0] for c in CATEGORIES if c[2] == "income"])
            amount = random.randrange(50_000, 450_000)
        else:
            typ = "expense"
            src = random.choices(
                [a[0] for a in ACCOUNTS], weights=[9, 0.5, 0.2, 2, 2], k=1
            )[0]
            dst = None
            category = random.choice([c[0] for c in CATEGORIES if c[2] == "expense"])
            amount = random.randrange(300, 25_000)
        title = random.choice(TITLES)
        note = random.choice(NOTES)
        tx_rows.append(
            (
                str(uuid.UUID(int=random.getrandbits(128))),
                typ,
                amount,
                d.isoformat(),
                title,
                note,
                src,
                dst,
                category,
                now,
                now,
                None,
            )
        )
    conn.executemany(
        """INSERT INTO transactions
           (id,type,amount_cents,date,title,note,account_id,target_account_id,
            category_id,created_at,updated_at,deleted_at)
           VALUES (?,?,?,?,?,?,?,?,?,?,?,?)""",
        tx_rows,
    )
    conn.commit()
    return conn


def add_fts(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        CREATE VIRTUAL TABLE transactions_fts USING fts5(
          title, note,
          content='transactions',
          content_rowid='row_id',
          tokenize='unicode61 remove_diacritics 2',
          prefix='2 3'
        );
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
        """
    )
    t0 = time.perf_counter()
    conn.execute("INSERT INTO transactions_fts(transactions_fts) VALUES('rebuild')")
    conn.commit()
    print(f"FTS rebuild: {(time.perf_counter()-t0)*1000:.1f} ms")


def main() -> None:
    t0 = time.perf_counter()
    conn = build()
    build_ms = (time.perf_counter() - t0) * 1000
    print(f"build+insert 50k: {build_ms:.1f} ms")

    # Pick a cursor 51 rows before the end of the list for the deep-page test.
    cursor = conn.execute(
        """SELECT date, id FROM transactions WHERE deleted_at IS NULL
           ORDER BY date DESC, id DESC LIMIT 1 OFFSET ?""",
        (N_TX - 51,),
    ).fetchone()
    last_page_cursor = (cursor["date"], cursor["id"])

    queries = {
        "list_first_page": (
            """SELECT * FROM transactions WHERE deleted_at IS NULL
               ORDER BY date DESC, id DESC LIMIT 51""",
            (),
        ),
        "list_offset_49950": (
            """SELECT * FROM transactions WHERE deleted_at IS NULL
               ORDER BY date DESC, id DESC LIMIT 51 OFFSET 49950""",
            (),
        ),
        "list_keyset_deep": (
            """SELECT * FROM transactions WHERE deleted_at IS NULL
               AND (date, id) < (?, ?)
               ORDER BY date DESC, id DESC LIMIT 51""",
            last_page_cursor,
        ),
        "month_report": (
            """SELECT category_id, type, SUM(amount_cents) AS total, COUNT(*) AS n
               FROM transactions
               WHERE deleted_at IS NULL AND date >= ? AND date < ?
                 AND type IN ('expense','income')
               GROUP BY category_id, type""",
            ("2026-11-01", "2026-12-01"),
        ),
        "month_report_account": (
            """SELECT category_id, type, SUM(amount_cents) AS total, COUNT(*) AS n
               FROM transactions
               WHERE deleted_at IS NULL AND date >= ? AND date < ?
                 AND account_id = ? AND type IN ('expense','income')
               GROUP BY category_id, type""",
            ("2026-11-01", "2026-12-01", "acc-giro"),
        ),
        "trend_12m": (
            """SELECT substr(date,1,7) AS month,
                      SUM(CASE WHEN type='income' THEN amount_cents
                               ELSE -amount_cents END) AS net
               FROM transactions
               WHERE deleted_at IS NULL AND date >= ? AND date < ?
                 AND type IN ('income','expense')
               GROUP BY month ORDER BY month""",
            ("2025-12-01", "2026-12-01"),
        ),
        "balances_naive": (
            """WITH deltas AS (
                 SELECT account_id AS account_id,
                        CASE type WHEN 'expense' THEN -amount_cents
                                  WHEN 'transfer' THEN -amount_cents
                                  ELSE amount_cents END AS delta
                 FROM transactions WHERE deleted_at IS NULL
                 UNION ALL
                 SELECT target_account_id, amount_cents
                 FROM transactions
                 WHERE deleted_at IS NULL AND type='transfer'
                   AND target_account_id IS NOT NULL
               )
               SELECT a.id, a.opening_balance_cents + COALESCE(SUM(d.delta),0) AS balance
               FROM accounts a LEFT JOIN deltas d ON d.account_id = a.id
               WHERE a.deleted_at IS NULL
               GROUP BY a.id""",
            (),
        ),
        "balances_correlated": (
            """SELECT a.id,
                 a.opening_balance_cents
                 + COALESCE((SELECT SUM(CASE type
                       WHEN 'expense' THEN -amount_cents
                       WHEN 'transfer' THEN -amount_cents
                       ELSE amount_cents END)
                     FROM transactions t
                     WHERE t.account_id = a.id AND t.deleted_at IS NULL), 0)
                 + COALESCE((SELECT SUM(amount_cents)
                     FROM transactions t
                     WHERE t.target_account_id = a.id
                       AND t.type = 'transfer' AND t.deleted_at IS NULL), 0)
               FROM accounts a WHERE a.deleted_at IS NULL""",
            (),
        ),
        "wealth_history_12m": (
            """WITH monthly AS (
                 SELECT substr(date,1,7) AS month,
                        SUM(CASE WHEN type='income' THEN amount_cents
                                 ELSE -amount_cents END) AS delta
                 FROM transactions
                 WHERE deleted_at IS NULL AND date >= ? AND date < ?
                   AND type IN ('income','expense')
                 GROUP BY month
               )
               SELECT month,
                      (SELECT SUM(opening_balance_cents) FROM accounts WHERE deleted_at IS NULL)
                      + SUM(delta) OVER (ORDER BY month) AS net_worth
               FROM monthly ORDER BY month""",
            ("2025-12-01", "2026-12-01"),
        ),
        "search_like_prefix": (
            """SELECT * FROM transactions
               WHERE deleted_at IS NULL AND title LIKE ? || '%'
               ORDER BY date DESC, id DESC LIMIT 51""",
            ("Wochen",),
        ),
        "search_like_contains": (
            """SELECT * FROM transactions
               WHERE deleted_at IS NULL
                 AND (title LIKE '%' || ? || '%' OR note LIKE '%' || ? || '%')
               ORDER BY date DESC, id DESC LIMIT 51""",
            ("einkauf", "einkauf"),
        ),
        "search_like_contains_nomatch": (
            """SELECT * FROM transactions
               WHERE deleted_at IS NULL
                 AND (title LIKE '%' || ? || '%' OR note LIKE '%' || ? || '%')
               ORDER BY date DESC, id DESC LIMIT 51""",
            ("zzzznomatch", "zzzznomatch"),
        ),
        "search_like_prefix_nomatch": (
            """SELECT * FROM transactions
               WHERE deleted_at IS NULL AND title LIKE ? || '%'
               ORDER BY date DESC, id DESC LIMIT 51""",
            ("Zzzz",),
        ),
        "count_all": (
            "SELECT COUNT(*) FROM transactions WHERE deleted_at IS NULL",
            (),
        ),
    }

    results = {"build_ms": round(build_ms, 1), "n_tx": N_TX}
    for name, (sql, params) in queries.items():
        results[name] = vars(time_query(conn, sql, params))
        print(name, results[name])

    # Capture plans for the important access paths.
    plans = {}
    for name, (sql, params) in queries.items():
        plans[name] = [
            r[3] for r in conn.execute("EXPLAIN QUERY PLAN " + sql, params).fetchall()
        ]
    results["plans"] = plans

    # Database size before FTS.
    page_count = conn.execute("PRAGMA page_count").fetchone()[0]
    page_size = conn.execute("PRAGMA page_size").fetchone()[0]
    results["db_size_mb_before_fts"] = round(page_count * page_size / 1e6, 2)

    add_fts(conn)

    fts_queries = {
        "fts_prefix": (
            "SELECT rowid FROM transactions_fts WHERE transactions_fts MATCH ? LIMIT 51",
            ("Wochen*",),
        ),
        "fts_word": (
            "SELECT rowid FROM transactions_fts WHERE transactions_fts MATCH ? LIMIT 51",
            ("Miete",),
        ),
        "fts_phrase": (
            "SELECT rowid FROM transactions_fts WHERE transactions_fts MATCH ? LIMIT 51",
            ('"Wocheneinkauf"',),
        ),
        "fts_join_list": (
            """SELECT t.* FROM transactions_fts f
               JOIN transactions t ON t.row_id = f.rowid
               WHERE transactions_fts MATCH ? AND t.deleted_at IS NULL
               ORDER BY t.date DESC, t.id DESC LIMIT 51""",
            ("Wochen*",),
        ),
        "fts_nomatch": (
            "SELECT rowid FROM transactions_fts WHERE transactions_fts MATCH ? LIMIT 51",
            ("zzzznomatch*",),
        ),
    }
    for name, (sql, params) in fts_queries.items():
        results[name] = vars(time_query(conn, sql, params))
        print(name, results[name])
        results.setdefault("plans", {})[name] = [
            r[3] for r in conn.execute("EXPLAIN QUERY PLAN " + sql, params).fetchall()
        ]

    fts_pages = conn.execute("PRAGMA page_count").fetchone()[0]
    results["db_size_mb_with_fts"] = round(fts_pages * page_size / 1e6, 2)

    # Per-object size breakdown (dbstat is enabled in the Python build).
    try:
        results["object_sizes_kb"] = {
            row[0]: round(row[1] / 1024, 1)
            for row in conn.execute(
                """SELECT name, SUM(pgsize) FROM dbstat
                   GROUP BY name ORDER BY SUM(pgsize) DESC"""
            )
        }
    except sqlite3.OperationalError as exc:
        results["object_sizes_kb"] = f"dbstat unavailable: {exc}"

    # Write path: single insert/update in autocommit mode (worst case for UI save),
    # then the same 500 rows in one transaction (CSV import pattern).
    now = iso_now()
    insert_sql = """INSERT INTO transactions
        (id,type,amount_cents,date,title,note,account_id,target_account_id,
         category_id,created_at,updated_at,deleted_at)
        VALUES (?,?,?,?,?,?,?,?,?,?,?,NULL)"""
    single = []
    for i in range(100):
        params = (
            str(uuid.uuid4()), "expense", 1234, "2026-12-06", "Benchmark",
            "Einzelinsert", "acc-giro", None, "cat-sonstiges", now, now,
        )
        t0 = time.perf_counter()
        conn.execute(insert_sql, params)
        conn.commit()
        single.append((time.perf_counter() - t0) * 1000)
    results["single_insert"] = {
        "median_ms": round(statistics.median(single), 3),
        "p95_ms": round(sorted(single)[94], 3),
    }

    t0 = time.perf_counter()
    with conn:
        for _ in range(500):
            conn.execute(
                insert_sql,
                (
                    str(uuid.uuid4()), "expense", 1234, "2026-12-06", "Benchmark",
                    "Batchinsert", "acc-giro", None, "cat-sonstiges", now, now,
                ),
            )
    results["batch_500_insert"] = round((time.perf_counter() - t0) * 1000, 1)

    # Update title triggers FTS delete+insert.
    rid = conn.execute("SELECT row_id FROM transactions LIMIT 1").fetchone()[0]
    times = []
    for i in range(50):
        t0 = time.perf_counter()
        conn.execute(
            "UPDATE transactions SET title=?, updated_at=? WHERE row_id=?",
            (f"Benchmark {i}", now, rid),
        )
        conn.commit()
        times.append((time.perf_counter() - t0) * 1000)
    results["update_title"] = {
        "median_ms": round(statistics.median(times), 3),
        "p95_ms": round(sorted(times)[47], 3),
    }

    # Soft delete, the common delete path.
    times = []
    for i in range(50):
        t0 = time.perf_counter()
        conn.execute(
            "UPDATE transactions SET deleted_at=?, updated_at=? WHERE row_id=?",
            (now, now, rid),
        )
        conn.commit()
        times.append((time.perf_counter() - t0) * 1000)
        conn.execute("UPDATE transactions SET deleted_at=NULL WHERE row_id=?", (rid,))
        conn.commit()
    results["soft_delete"] = {
        "median_ms": round(statistics.median(times), 3),
        "p95_ms": round(sorted(times)[47], 3),
    }

    # Open + first query, warm OS cache.  This is only a lower bound.
    open_times = []
    for _ in range(20):
        t0 = time.perf_counter()
        c = sqlite3.connect(DB_PATH)
        c.execute("PRAGMA foreign_keys=ON")
        c.execute(
            """SELECT * FROM transactions WHERE deleted_at IS NULL
               ORDER BY date DESC, id DESC LIMIT 51"""
        ).fetchall()
        open_times.append((time.perf_counter() - t0) * 1000)
        c.close()
    results["open_and_first_page"] = {
        "median_ms": round(statistics.median(open_times), 3),
        "p95_ms": round(sorted(open_times)[18], 3),
    }

    conn.close()
    OUT_PATH.write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {OUT_PATH}")


if __name__ == "__main__":
    main()
