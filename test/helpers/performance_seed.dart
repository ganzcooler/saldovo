import 'package:drift/drift.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/categories/domain/category.dart';

import 'database_fixture.dart';

class PerformanceSeed {
  const PerformanceSeed({
    required this.accountIds,
    required this.categoryIds,
    required this.transactionCount,
  });

  final List<String> accountIds;
  final List<String> categoryIds;
  final int transactionCount;
}

const List<String> _accountNames = <String>[
  'Girokonto',
  'Tagesgeld',
  'Sparkonto',
  'Kreditkarte',
  'Autokredit',
];

const List<(String, String)> _categories = <(String, String)>[
  ('Lebensmittel', 'shopping_cart'),
  ('Wohnen', 'home'),
  ('Mobilität', 'directions_car'),
  ('Haushalt', 'cleaning_services'),
  ('Gesundheit', 'medical_services'),
  ('Kleidung', 'checkroom'),
  ('Freizeit & Hobby', 'sports_esports'),
  ('Restaurants & Cafés', 'restaurant'),
  ('Reisen', 'flight'),
  ('Bildung', 'school'),
  ('Versicherungen', 'shield'),
  ('Abos & Verträge', 'subscriptions'),
  ('Geschenke', 'card_giftcard'),
  ('Gehalt', 'payments'),
  ('Erstattungen', 'currency_exchange'),
  ('Sonstiges', 'category'),
  ('Technik', 'devices'),
  ('Sport', 'fitness_center'),
  ('Kinder', 'child_care'),
];

const List<String> _colors = <String>[
  '#1E5B45',
  '#B4763B',
  '#3D6B8C',
  '#7A4E8C',
  '#8A5526',
];

/// Deterministic 50k seed: 10 years (2017-2026), 5 accounts, 19 categories,
/// mixed income/expense/transfers, a few soft-deleted rows and searchable
/// titles. The same fixture powers query-plan, migration, import, backup and
/// UI benchmarks.
Future<PerformanceSeed> seedPerformanceDatabase(
  AppDatabase db, {
  int transactionCount = 50000,
  bool worstCaseSingleMonth = false,
}) async {
  final DbFixture fx = DbFixture(db);
  final List<String> accountIds = <String>[];
  for (int i = 0; i < _accountNames.length; i++) {
    final bool liability = i >= 3;
    final Account account = await fx.addAccount(
      id: '01900000-0000-7000-8000-${(i + 1).toString().padLeft(12, '0')}',
      name: _accountNames[i],
      type: liability ? AccountType.liability : AccountType.asset,
      icon: liability ? AccountIcon.card : AccountIcon.bank,
      sortOrder: i,
    );
    accountIds.add(account.id);
  }
  final List<String> categoryIds = <String>[];
  for (int i = 0; i < _categories.length; i++) {
    final Category category = await fx.addCategory(
      id: '01900000-0000-7000-8000-${(100 + i).toString().padLeft(12, '0')}',
      name: _categories[i].$1,
      icon: _categories[i].$2,
      color: _colors[i % _colors.length],
    );
    categoryIds.add(category.id);
  }

  final int count = transactionCount;
  await db.batch((Batch batch) {
    for (int i = 0; i < count; i++) {
      final String occurredAt;
      if (worstCaseSingleMonth) {
        final int day = (i % 28) + 1;
        final int hour = i % 24;
        final int minute = i % 60;
        occurredAt =
            '2026-11-${day.toString().padLeft(2, '0')}T'
            '${hour.toString().padLeft(2, '0')}:'
            '${minute.toString().padLeft(2, '0')}';
      } else {
        final int year = 2017 + (i ~/ 5000);
        final int month = (i % 12) + 1;
        final int day = (i % 28) + 1;
        final int hour = i % 24;
        final int minute = i % 60;
        occurredAt =
            '${year.toString().padLeft(4, '0')}-'
            '${month.toString().padLeft(2, '0')}-'
            '${day.toString().padLeft(2, '0')}T'
            '${hour.toString().padLeft(2, '0')}:'
            '${minute.toString().padLeft(2, '0')}';
      }
      final bool income = i % 7 == 0 && i % 13 != 0;
      final bool transfer = !income && i % 13 == 0;
      final int accountIndex = i % accountIds.length;
      final int targetIndex = (accountIndex + 1 + (i % 3)) % accountIds.length;
      final int categoryIndex = (i * 7 + 3) % categoryIds.length;
      final String title;
      if (transfer) {
        title = 'Umbuchung $i';
      } else if (i % 17 == 0) {
        title = 'Buchung Müller $i';
      } else if (i % 101 == 0) {
        title = 'Kaffee $i';
      } else {
        title = 'Buchung $i';
      }
      final bool deleted = i % 5000 == 4999;
      batch.insert(
        db.transactions,
        TransactionsCompanion.insert(
          id: '01900000-0000-7000-8000-${(100000 + i).toString().padLeft(12, '0')}',
          type: transfer
              ? 'transfer'
              : income
              ? 'income'
              : 'expense',
          amountCents: 100 + (i * 37) % 90000,
          occurredAt: occurredAt,
          accountId: accountIds[accountIndex],
          targetAccountId: Value(transfer ? accountIds[targetIndex] : null),
          categoryId: Value(transfer ? null : categoryIds[categoryIndex]),
          title: title,
          payee: Value(
            income || transfer
                ? null
                : (i % 11 == 0 ? 'Müller GmbH' : 'Händler $categoryIndex'),
          ),
          note: Value(i % 23 == 0 ? 'Notiz $i' : null),
          deletedAt: Value(deleted ? '2026-12-24T00:00:00.000Z' : null),
        ),
      );
    }
  });
  return PerformanceSeed(
    accountIds: accountIds,
    categoryIds: categoryIds,
    transactionCount: count,
  );
}
