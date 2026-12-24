/// FTS5 search objects for schema v1.
///
/// The FTS index is external-content backed by [transactionsSearchView] and
/// synchronised by triggers. Soft-deleted rows stay in the index; queries must
/// exclude them with `t.deleted_at IS NULL`.
abstract final class SearchSchema {
  static const String viewName = 'transactions_search_view';
  static const String ftsTableName = 'transactions_fts';

  static const String createView = '''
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
LEFT JOIN accounts ta ON ta.id = t.target_account_id''';

  static const String createFtsTable = '''
CREATE VIRTUAL TABLE transactions_fts USING fts5(
  title, payee, note, category_name, account_name, target_account_name,
  content = 'transactions_search_view',
  content_rowid = 'row_id',
  tokenize = 'unicode61 remove_diacritics 2',
  prefix = '2 3'
)''';

  static const String createTransactionsInsertTrigger = '''
CREATE TRIGGER transactions_ai AFTER INSERT ON transactions BEGIN
  INSERT INTO transactions_fts(
    rowid, title, payee, note, category_name, account_name, target_account_name
  )
  VALUES (
    NEW.row_id,
    NEW.title,
    NEW.payee,
    NEW.note,
    CASE WHEN NEW.type IN ('expense','income')
      THEN COALESCE(
        (SELECT name FROM categories WHERE id = NEW.category_id),
        'Ohne Kategorie'
      )
      ELSE NULL END,
    (SELECT name FROM accounts WHERE id = NEW.account_id),
    CASE WHEN NEW.target_account_id IS NULL THEN NULL
      ELSE (SELECT name FROM accounts WHERE id = NEW.target_account_id) END
  );
END''';

  static const String createTransactionsDeleteTrigger = '''
CREATE TRIGGER transactions_ad AFTER DELETE ON transactions BEGIN
  INSERT INTO transactions_fts(
    transactions_fts, rowid, title, payee, note,
    category_name, account_name, target_account_name
  )
  VALUES (
    'delete',
    OLD.row_id,
    OLD.title,
    OLD.payee,
    OLD.note,
    CASE WHEN OLD.type IN ('expense','income')
      THEN COALESCE(
        (SELECT name FROM categories WHERE id = OLD.category_id),
        'Ohne Kategorie'
      )
      ELSE NULL END,
    (SELECT name FROM accounts WHERE id = OLD.account_id),
    CASE WHEN OLD.target_account_id IS NULL THEN NULL
      ELSE (SELECT name FROM accounts WHERE id = OLD.target_account_id) END
  );
END''';

  static const String createTransactionsUpdateTrigger = '''
CREATE TRIGGER transactions_au
AFTER UPDATE OF title, payee, note, category_id, account_id,
  target_account_id, type ON transactions
BEGIN
  INSERT INTO transactions_fts(
    transactions_fts, rowid, title, payee, note,
    category_name, account_name, target_account_name
  )
  VALUES (
    'delete',
    OLD.row_id,
    OLD.title,
    OLD.payee,
    OLD.note,
    CASE WHEN OLD.type IN ('expense','income')
      THEN COALESCE(
        (SELECT name FROM categories WHERE id = OLD.category_id),
        'Ohne Kategorie'
      )
      ELSE NULL END,
    (SELECT name FROM accounts WHERE id = OLD.account_id),
    CASE WHEN OLD.target_account_id IS NULL THEN NULL
      ELSE (SELECT name FROM accounts WHERE id = OLD.target_account_id) END
  );
  INSERT INTO transactions_fts(
    rowid, title, payee, note, category_name, account_name, target_account_name
  )
  VALUES (
    NEW.row_id,
    NEW.title,
    NEW.payee,
    NEW.note,
    CASE WHEN NEW.type IN ('expense','income')
      THEN COALESCE(
        (SELECT name FROM categories WHERE id = NEW.category_id),
        'Ohne Kategorie'
      )
      ELSE NULL END,
    (SELECT name FROM accounts WHERE id = NEW.account_id),
    CASE WHEN NEW.target_account_id IS NULL THEN NULL
      ELSE (SELECT name FROM accounts WHERE id = NEW.target_account_id) END
  );
END''';

  static const String createCategoriesRenameTrigger = '''
CREATE TRIGGER categories_au_name
AFTER UPDATE OF name ON categories
WHEN OLD.name IS NOT NEW.name
BEGIN
  INSERT INTO transactions_fts(
    transactions_fts, rowid, title, payee, note,
    category_name, account_name, target_account_name
  )
  SELECT
    'delete',
    t.row_id,
    t.title,
    t.payee,
    t.note,
    OLD.name,
    a.name,
    ta.name
  FROM transactions t
  JOIN accounts a ON a.id = t.account_id
  LEFT JOIN accounts ta ON ta.id = t.target_account_id
  WHERE t.category_id = OLD.id AND t.type IN ('expense','income');

  INSERT INTO transactions_fts(
    rowid, title, payee, note, category_name, account_name, target_account_name
  )
  SELECT
    t.row_id,
    t.title,
    t.payee,
    t.note,
    NEW.name,
    a.name,
    ta.name
  FROM transactions t
  JOIN accounts a ON a.id = t.account_id
  LEFT JOIN accounts ta ON ta.id = t.target_account_id
  WHERE t.category_id = NEW.id AND t.type IN ('expense','income');
END''';

  static const String createAccountsRenameTrigger = '''
CREATE TRIGGER accounts_au_name
AFTER UPDATE OF name ON accounts
WHEN OLD.name IS NOT NEW.name
BEGIN
  INSERT INTO transactions_fts(
    transactions_fts, rowid, title, payee, note,
    category_name, account_name, target_account_name
  )
  SELECT
    'delete',
    t.row_id,
    t.title,
    t.payee,
    t.note,
    CASE WHEN t.type IN ('expense','income')
      THEN COALESCE(c.name, 'Ohne Kategorie') ELSE NULL END,
    CASE WHEN t.account_id = OLD.id THEN OLD.name ELSE a.name END,
    CASE WHEN t.target_account_id IS NULL THEN NULL
         WHEN t.target_account_id = OLD.id THEN OLD.name
         ELSE ta.name END
  FROM transactions t
  JOIN accounts a ON a.id = t.account_id
  LEFT JOIN categories c ON c.id = t.category_id
  LEFT JOIN accounts ta ON ta.id = t.target_account_id
  WHERE t.account_id = OLD.id OR t.target_account_id = OLD.id;

  INSERT INTO transactions_fts(
    rowid, title, payee, note, category_name, account_name, target_account_name
  )
  SELECT
    t.row_id,
    t.title,
    t.payee,
    t.note,
    CASE WHEN t.type IN ('expense','income')
      THEN COALESCE(c.name, 'Ohne Kategorie') ELSE NULL END,
    CASE WHEN t.account_id = NEW.id THEN NEW.name ELSE a.name END,
    CASE WHEN t.target_account_id IS NULL THEN NULL
         WHEN t.target_account_id = NEW.id THEN NEW.name
         ELSE ta.name END
  FROM transactions t
  JOIN accounts a ON a.id = t.account_id
  LEFT JOIN categories c ON c.id = t.category_id
  LEFT JOIN accounts ta ON ta.id = t.target_account_id
  WHERE t.account_id = NEW.id OR t.target_account_id = NEW.id;
END''';

  static const List<String> createStatements = <String>[
    createView,
    createFtsTable,
    createTransactionsInsertTrigger,
    createTransactionsDeleteTrigger,
    createTransactionsUpdateTrigger,
    createCategoriesRenameTrigger,
    createAccountsRenameTrigger,
  ];

  static const List<String> dropStatements = <String>[
    'DROP TRIGGER IF EXISTS accounts_au_name',
    'DROP TRIGGER IF EXISTS categories_au_name',
    'DROP TRIGGER IF EXISTS transactions_au',
    'DROP TRIGGER IF EXISTS transactions_ad',
    'DROP TRIGGER IF EXISTS transactions_ai',
    'DROP TABLE IF EXISTS transactions_fts',
    'DROP VIEW IF EXISTS transactions_search_view',
  ];
}
