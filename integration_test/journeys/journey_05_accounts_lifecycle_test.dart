import 'package:drift/drift.dart' show QueryRow, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/accounts/presentation/account_detail_screen.dart';
import 'package:saldovo/features/accounts/presentation/account_form_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

import '../support/journey_harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 5: create account with opening balance, reconcile, archive and '
    'restore it',
    (WidgetTester tester) async {
      final JourneyHarness h = await JourneyHarness.start(tester);
      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.text('Noch keine Konten'), findsOneWidget);

      await h.tap(find.text('Konto anlegen'));
      await h.waitFor(find.byType(AccountFormScreen));
      await h.enterText(
        find.byKey(const ValueKey<String>('account-name-field')),
        'Girokonto',
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('account-balance-field')),
        '500,00',
      );
      await h.tap(find.text('Speichern'));

      await h.waitFor(find.byType(StartScreen));
      await h.waitFor(find.text('Girokonto'));

      final QueryRow accountRow = await h.dbOp(
        (AppDatabase db) => db
            .customSelect(
              'SELECT id, archived_at FROM accounts WHERE name = ?',
              variables: <Variable<Object>>[
                const Variable<String>('Girokonto'),
              ],
            )
            .getSingle(),
      );
      final String accountId = accountRow.read<String>('id');
      expect(accountRow.readNullable<String>('archived_at'), isNull);

      QueryRow opening = await h.dbOp(
        (AppDatabase db) => db
            .customSelect(
              'SELECT title, amount_cents FROM transactions '
              'WHERE account_id = ? AND title = ?',
              variables: <Variable<Object>>[
                Variable<String>(accountId),
                const Variable<String>('Anfangsbestand'),
              ],
            )
            .getSingle(),
      );
      expect(opening.read<int>('amount_cents'), 50000);

      await h.tap(find.byKey(ValueKey<String>('start-account-$accountId')));
      await h.waitFor(find.byType(AccountDetailScreen));

      // Reconcile to 550,00 -> Saldenkorrektur +50,00.
      await h.tap(
        find.byKey(const ValueKey<String>('account-reconcile-button')),
      );
      await h.waitFor(
        find.byKey(const ValueKey<String>('reconcile-actual-field')),
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('reconcile-actual-field')),
        '550,00',
      );
      await h.tap(
        find.byKey(const ValueKey<String>('reconcile-submit-button')),
      );
      await h.waitForGone(
        find.byKey(const ValueKey<String>('reconcile-submit-button')),
      );

      final QueryRow correction = await h.dbOp(
        (AppDatabase db) => db
            .customSelect(
              'SELECT title, type, amount_cents FROM transactions '
              'WHERE account_id = ? AND title = ?',
              variables: <Variable<Object>>[
                Variable<String>(accountId),
                const Variable<String>('Saldenabgleich'),
              ],
            )
            .getSingle(),
      );
      expect(correction.read<String>('type'), 'adjustment');
      expect(correction.read<int>('amount_cents'), 5000);

      // Archive (non-zero balance -> confirmation), then restore.
      await h.tap(
        find.byKey(const ValueKey<String>('account-detail-overflow')),
      );
      await h.tap(find.byKey(const ValueKey<String>('account-detail-archive')));
      await h.waitFor(find.text('Konto archivieren?'));
      await h.tap(find.widgetWithText(FilledButton, 'Archivieren'));
      await h.waitFor(find.text('Archiviert'));
      expect(
        find.byKey(const ValueKey<String>('account-reconcile-button')),
        findsNothing,
      );
      QueryRow archived = await h.dbOp(
        (AppDatabase db) => db
            .customSelect(
              'SELECT archived_at FROM accounts WHERE id = ?',
              variables: <Variable<Object>>[Variable<String>(accountId)],
            )
            .getSingle(),
      );
      expect(archived.readNullable<String>('archived_at'), isNotNull);

      await h.tap(
        find.byKey(const ValueKey<String>('account-detail-overflow')),
      );
      await h.tap(find.byKey(const ValueKey<String>('account-detail-restore')));
      await h.waitFor(
        find.byKey(const ValueKey<String>('account-reconcile-button')),
      );
      archived = await h.dbOp(
        (AppDatabase db) => db
            .customSelect(
              'SELECT archived_at FROM accounts WHERE id = ?',
              variables: <Variable<Object>>[Variable<String>(accountId)],
            )
            .getSingle(),
      );
      expect(archived.readNullable<String>('archived_at'), isNull);
    },
  );
}
