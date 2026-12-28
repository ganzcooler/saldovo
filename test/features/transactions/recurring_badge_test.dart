import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/categories/data/category_repository_provider.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/data/transaction_repository_provider.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/presentation/transactions_screen.dart';

import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';

DateTime _fixedNow() => DateTime(2026, 12, 18, 12);

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  late DbFixture fx;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
  });

  tearDown(() => db.close());

  testWidgets(
    'generated booking shows the recurring badge and repeat icon in list and '
    'detail, surviving edits, rule deletion and undo',
    (WidgetTester tester) async {
      final String accountId = (await fx.addAccount(id: 'a', name: 'Giro')).id;
      final String categoryId = (await fx.addCategory(
        id: 'c',
        name: 'Wohnen',
      )).id;
      await fx.addRecurringRule(
        id: 'r-miete',
        accountId: accountId,
        categoryId: categoryId,
        title: 'Miete',
        amountCents: 2500,
        startDate: '2026-12-18',
        anchorMonth: 12,
        anchorDay: 18,
        nextDueDate: '2026-12-18',
      );
      final DriftTransactionRepository transactions =
          DriftTransactionRepository(db);
      final DriftRecurringRepository recurring = DriftRecurringRepository(
        db,
        transactions,
      );
      await recurring.catchUpDue(today: '2026-12-18');
      final String generated =
          (await db
                  .customSelect(
                    'SELECT id FROM transactions WHERE recurring_rule_id = ?',
                    variables: <Variable<Object>>[
                      const Variable<String>('r-miete'),
                    ],
                  )
                  .getSingle())
              .read<String>('id');
      // There is no dedicated recurring search term.
      expect(
        (await transactions.listPage(search: 'Wiederkehrend')).items,
        isEmpty,
      );
      expect(
        (await transactions.listPage(search: 'Miete')).items.single.id,
        generated,
      );

      await pumpTestApp(
        tester,
        const TransactionsScreen(clock: _fixedNow),
        surfaceSize: const Size(800, 1000),
        overrides: <Override>[
          transactionRepositoryProvider.overrideWithValue(transactions),
          accountRepositoryProvider.overrideWithValue(
            DriftAccountRepository(db, transactions: transactions),
          ),
          categoryRepositoryProvider.overrideWithValue(
            DriftCategoryRepository(db),
          ),
        ],
      );
      await tester.pumpAndSettle();
      final AppLocalizations l10n = await _l10n();
      final Finder row = find.byKey(
        ValueKey<String>('transaction-row-$generated'),
      );
      expect(row, findsOneWidget);
      expect(
        find.descendant(
          of: row,
          matching: find.text(l10n.recurringTransactionBadge),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.byIcon(Icons.repeat)),
        findsOneWidget,
      );

      await _tap(tester, row);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(l10n.recurringTransactionBadge),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byIcon(Icons.repeat),
        ),
        findsOneWidget,
      );

      // Editing the generated booking keeps the recurring reference/badge.
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('transaction-edit-title')),
        'Miete angepasst',
      );
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-edit-save')),
      );
      final Transaction edited = (await transactions.getById(generated))!;
      expect(edited.title, 'Miete angepasst');
      expect(edited.recurringRuleId, 'r-miete');
      expect(
        find.descendant(
          of: find.byKey(ValueKey<String>('transaction-row-$generated')),
          matching: find.text(l10n.recurringTransactionBadge),
        ),
        findsOneWidget,
      );

      // Deleting the rule keeps the booking and badge.
      await recurring.softDelete(
        id: 'r-miete',
        deletedAt: DateTime.utc(2026, 12, 18),
      );
      await _tap(
        tester,
        find.byKey(ValueKey<String>('transaction-row-$generated')),
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(l10n.recurringTransactionBadge),
        ),
        findsOneWidget,
      );

      // Deleting the booking removes it; undo restores it with the badge.
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transaction-detail-delete')),
      );
      expect(
        find.byKey(ValueKey<String>('transaction-row-$generated')),
        findsNothing,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('transactions-delete-undo')),
      );
      expect(
        find.descendant(
          of: find.byKey(ValueKey<String>('transaction-row-$generated')),
          matching: find.text(l10n.recurringTransactionBadge),
        ),
        findsOneWidget,
      );
    },
  );
}
