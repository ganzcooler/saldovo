import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/presentation/account_detail_screen.dart';
import 'package:saldovo/features/accounts/presentation/account_edit_screen.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';

import '../../helpers/controllable_account_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/router_app.dart';

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterText(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pump();
}

Future<void> _openEditFromDetail(WidgetTester tester) async {
  await _tap(
    tester,
    find.byKey(const ValueKey<String>('account-detail-overflow')),
  );
  await _tap(tester, find.text('Bearbeiten'));
  expect(find.byType(AccountEditScreen), findsOneWidget);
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
    'edits name, icon and IBAN with read-only type; duplicates incl archived '
    'stay inline with inputs',
    (WidgetTester tester) async {
      final Account account = await fx.addAccount(
        id: 'a',
        name: 'Giro',
        icon: AccountIcon.bank,
        sortOrder: 2,
        iban: 'DE89370400440532013000',
      );
      await fx.addAccount(
        id: 'old',
        name: 'Altkonto',
        sortOrder: 0,
        iban: 'GB82WEST12345698765432',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await pumpRouterApp(tester, db, initialLocation: '/accounts/a');
      final AppLocalizations l10n = await _l10n();
      await _openEditFromDetail(tester);

      expect(find.text(l10n.accountEditTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('account-type-readonly')),
        findsOneWidget,
      );
      expect(find.text(l10n.accountTypeAsset), findsOneWidget);
      expect(find.byType(SegmentedButton<AccountType>), findsNothing);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('account-name-field')),
            )
            .controller
            ?.text,
        'Giro',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('account-iban-field')),
            )
            .controller
            ?.text,
        'DE89370400440532013000',
      );

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        '  ALTKONTO ',
      );
      await _tap(tester, find.text(l10n.actionSave));
      expect(find.text(l10n.accountNameDuplicate), findsOneWidget);
      expect(find.byType(AccountEditScreen), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('account-name-field')),
            )
            .controller
            ?.text,
        '  ALTKONTO ',
      );

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Haushalt',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-iban-field')),
        'gb82 west 1234 5698 7654 32',
      );
      await _tap(tester, find.text(l10n.actionSave));
      expect(find.text(l10n.accountIbanDuplicate), findsOneWidget);
      expect(find.byType(AccountEditScreen), findsOneWidget);

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-iban-field')),
        '',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-icon-cash')),
      );
      await _tap(tester, find.text(l10n.actionSave));
      expect(find.byType(AccountDetailScreen), findsOneWidget);
      final Account updated = (await DriftAccountRepository(db).getById('a'))!;
      expect(updated, isNot(account));
      expect(updated.name, 'Haushalt');
      expect(updated.icon, AccountIcon.cash);
      expect(updated.iban, isNull);
      expect(updated.type, AccountType.asset);
      expect(updated.sortOrder, 2);
      expect(find.text('Haushalt'), findsOneWidget);
    },
  );

  testWidgets('save failure keeps inputs, shows banner and retry saves', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    final ControllableAccountRepository repo = ControllableAccountRepository(
      DriftAccountRepository(db, transactions: DriftTransactionRepository(db)),
    )..failUpdateDetails = true;
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/accounts/a',
      accountRepository: repo,
    );
    final AppLocalizations l10n = await _l10n();
    await _openEditFromDetail(tester);
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('account-name-field')),
      'Gespeichert',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('account-icon-wallet')),
    );
    await _tap(tester, find.text(l10n.actionSave));
    expect(find.text(l10n.errorStorage), findsOneWidget);
    expect(find.byType(AccountEditScreen), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('account-name-field')),
          )
          .controller
          ?.text,
      'Gespeichert',
    );
    expect((await DriftAccountRepository(db).getById('a'))?.name, 'Giro');

    repo.failUpdateDetails = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(find.byType(AccountDetailScreen), findsOneWidget);
    final Account updated = (await DriftAccountRepository(db).getById('a'))!;
    expect(updated.name, 'Gespeichert');
    expect(updated.icon, AccountIcon.wallet);
  });
}
