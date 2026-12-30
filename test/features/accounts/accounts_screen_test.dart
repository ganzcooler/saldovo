import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/presentation/account_form_screen.dart';
import 'package:saldovo/features/accounts/presentation/accounts_action_controller.dart';
import 'package:saldovo/features/accounts/presentation/accounts_screen.dart';
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/controllable_account_repository.dart';
import '../../helpers/controllable_recurring_repository.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/router_app.dart';

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

void main() {
  late AppDatabase db;
  late DbFixture fx;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
  });

  tearDown(() => db.close());

  testWidgets('empty state shows full CTA and hides sections; + stays', (
    WidgetTester tester,
  ) async {
    await pumpRouterApp(tester, db, initialLocation: '/more/entry/accounts');
    final AppLocalizations l10n = await _l10n();
    expect(find.byType(AccountsScreen), findsOneWidget);
    expect(find.text(l10n.accountsEmptyTitle), findsOneWidget);
    expect(find.text(l10n.accountsEmptyDescription), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, l10n.accountsCreate),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('accounts-create-button')),
      findsOneWidget,
    );
    expect(find.text(l10n.accountsSectionAssets.toUpperCase()), findsNothing);
    expect(find.text(l10n.accountsSectionArchived.toUpperCase()), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, l10n.accountsCreate));
    await tester.pumpAndSettle();
    expect(find.byType(AccountFormScreen), findsOneWidget);
  });

  testWidgets(
    'shows assets, liabilities and archived with signed balances, badges and '
    'fixed ordering',
    (WidgetTester tester) async {
      final Account giro = await fx.addAccount(
        id: 'giro',
        name: 'Giro',
        sortOrder: 0,
        icon: AccountIcon.bank,
      );
      await fx.addAccount(
        id: 'spar',
        name: 'Sparkonto',
        sortOrder: 1,
        icon: AccountIcon.savings,
      );
      final Account card = await fx.addAccount(
        id: 'card',
        name: 'Kreditkarte',
        type: AccountType.liability,
        icon: AccountIcon.card,
        sortOrder: 0,
      );
      await fx.addAccount(
        id: 'loan',
        name: 'Darlehen',
        type: AccountType.liability,
        icon: AccountIcon.loan,
        sortOrder: 1,
      );
      final Account zeta = await fx.addAccount(
        id: 'zeta',
        name: 'Zeta',
        sortOrder: 0,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addAccount(
        id: 'alpha',
        name: 'Alpha',
        sortOrder: 5,
        archivedAt: DateTime.utc(2026, 1, 2),
      );
      await fx.addTransaction(
        accountId: giro.id,
        type: TransactionType.income,
        amountCents: 10000,
      );
      await fx.addTransaction(
        accountId: giro.id,
        type: TransactionType.expense,
        amountCents: 2500,
      );
      await fx.addTransaction(
        accountId: card.id,
        type: TransactionType.expense,
        amountCents: 3000,
      );
      await fx.addTransaction(
        accountId: zeta.id,
        type: TransactionType.income,
        amountCents: 500,
      );

      await pumpRouterApp(tester, db, initialLocation: '/more/entry/accounts');
      final AppLocalizations l10n = await _l10n();
      expect(
        find.text(l10n.accountsSectionAssets.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(l10n.accountsSectionLiabilities.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(l10n.accountsSectionArchived.toUpperCase()),
        findsOneWidget,
      );
      expect(find.text('Giro'), findsOneWidget);
      expect(find.text('Sparkonto'), findsOneWidget);
      expect(find.text('Kreditkarte'), findsOneWidget);
      expect(find.text('Darlehen'), findsOneWidget);
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('Zeta'), findsOneWidget);
      expect(find.text(AppFormats.currencyCents(7500)), findsWidgets);
      expect(find.text(AppFormats.currencyCents(-3000)), findsWidgets);
      expect(find.text(l10n.accountsArchivedBadge), findsNWidgets(2));

      expect(
        tester.getTopLeft(find.text('Giro')).dy,
        lessThan(tester.getTopLeft(find.text('Sparkonto')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Kreditkarte')).dy,
        lessThan(tester.getTopLeft(find.text('Darlehen')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Alpha')).dy,
        lessThan(tester.getTopLeft(find.text('Zeta')).dy),
      );
    },
  );

  testWidgets('only archived accounts show compact hint and archived section', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(
      id: 'old',
      name: 'Altkonto',
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    await pumpRouterApp(tester, db, initialLocation: '/more/entry/accounts');
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.accountsOnlyArchivedTitle), findsOneWidget);
    expect(find.text(l10n.accountsOnlyArchivedDescription), findsOneWidget);
    expect(
      find.text(l10n.accountsSectionArchived.toUpperCase()),
      findsOneWidget,
    );
    expect(find.text(l10n.accountsSectionAssets.toUpperCase()), findsNothing);
    expect(find.text('Altkonto'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('accounts-create-button')),
      findsOneWidget,
    );
  });

  testWidgets('load error offers retry and recovers', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Giro');
    final ControllableAccountRepository repo = ControllableAccountRepository(
      DriftAccountRepository(db, transactions: DriftTransactionRepository(db)),
    )..failGetAll = true;
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/more/entry/accounts',
      accountRepository: repo,
    );
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.accountsLoadError), findsOneWidget);
    expect(find.text(l10n.actionRetry), findsOneWidget);
    repo.failGetAll = false;
    await tester.tap(find.text(l10n.actionRetry));
    await tester.pumpAndSettle();
    expect(find.text('Giro'), findsOneWidget);
    expect(find.text(l10n.accountsLoadError), findsNothing);
  });

  testWidgets(
    'overflow move alternative disables edges, reorders within type and '
    'announces the new position',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Alpha', sortOrder: 0);
      await fx.addAccount(id: 'b', name: 'Beta', sortOrder: 1);
      await fx.addAccount(
        id: 'l',
        name: 'Karte',
        type: AccountType.liability,
        sortOrder: 0,
      );
      await pumpRouterApp(tester, db, initialLocation: '/more/entry/accounts');
      final AppLocalizations l10n = await _l10n();

      await tester.tap(
        find.byKey(const ValueKey<String>('account-overflow-a')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PopupMenuItem<Object?>>(
              find.byKey(const ValueKey<String>('account-move-up-a')),
            )
            .enabled,
        isFalse,
      );
      expect(
        tester
            .widget<PopupMenuItem<Object?>>(
              find.byKey(const ValueKey<String>('account-move-down-a')),
            )
            .enabled,
        isTrue,
      );
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('account-overflow-b')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PopupMenuItem<Object?>>(
              find.byKey(const ValueKey<String>('account-move-up-b')),
            )
            .enabled,
        isTrue,
      );
      expect(
        tester
            .widget<PopupMenuItem<Object?>>(
              find.byKey(const ValueKey<String>('account-move-down-b')),
            )
            .enabled,
        isFalse,
      );
      await tester.tap(find.byKey(const ValueKey<String>('account-move-up-b')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.accountsMovedAnnouncement(1, 2)), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Beta')).dy,
        lessThan(tester.getTopLeft(find.text('Alpha')).dy),
      );
      final List<Account> assets = (await DriftAccountRepository(
        db,
      ).getAll()).where((Account a) => a.type == AccountType.asset).toList();
      expect(assets.map((Account a) => a.id).toList(), <String>['b', 'a']);
      final Account liability = (await DriftAccountRepository(db)
          .getById('l'))!;
      expect(liability.sortOrder, 0);
    },
  );

  testWidgets('drag handle reorders active accounts within the type group', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'a', name: 'Alpha', sortOrder: 0);
    await fx.addAccount(id: 'b', name: 'Beta', sortOrder: 1);
    await pumpRouterApp(tester, db, initialLocation: '/more/entry/accounts');
    final AppLocalizations l10n = await _l10n();
    final Finder handles = find.bySemanticsLabel(l10n.accountsDragHandle);
    expect(handles, findsNWidgets(2));
    await tester.timedDrag(
      handles.first,
      const Offset(0, 140),
      const Duration(milliseconds: 700),
    );
    await tester.pumpAndSettle();
    final List<Account> assets = (await DriftAccountRepository(
      db,
    ).getAll()).where((Account a) => a.type == AccountType.asset).toList();
    expect(assets.map((Account a) => a.id).toList(), <String>['b', 'a']);
  });

  testWidgets(
    'archive failure keeps row with inline banner and retry completes',
    (WidgetTester tester) async {
      final Account account = await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.income,
        amountCents: 5000,
      );
      final ControllableAccountRepository repo = ControllableAccountRepository(
        DriftAccountRepository(
          db,
          transactions: DriftTransactionRepository(db),
        ),
      )..failArchive = true;
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/accounts',
        accountRepository: repo,
      );
      final AppLocalizations l10n = await _l10n();
      await tester.tap(
        find.byKey(const ValueKey<String>('account-overflow-a')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.actionArchive));
      await tester.pumpAndSettle();
      expect(find.text(l10n.accountsArchiveDialogTitle), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, l10n.actionArchive));
      await tester.pumpAndSettle();
      expect(find.text(l10n.errorStorage), findsOneWidget);
      expect(find.text('Giro'), findsOneWidget);
      expect(find.text(l10n.accountsArchivedBadge), findsNothing);

      repo.failArchive = false;
      await tester.tap(find.text(l10n.actionRetry));
      await tester.pumpAndSettle();
      expect(find.text(l10n.errorStorage), findsNothing);
      expect(find.text(l10n.accountsArchivedBadge), findsOneWidget);
      expect(
        (await DriftAccountRepository(db).getById('a'))?.archivedAt,
        isNotNull,
      );
    },
  );

  testWidgets(
    'restore failure keeps archived row with inline banner and retry completes',
    (WidgetTester tester) async {
      await fx.addAccount(
        id: 'a',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      final ControllableAccountRepository repo = ControllableAccountRepository(
        DriftAccountRepository(
          db,
          transactions: DriftTransactionRepository(db),
        ),
      )..failRestore = true;
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/accounts',
        accountRepository: repo,
      );
      final AppLocalizations l10n = await _l10n();
      await tester.tap(
        find.byKey(const ValueKey<String>('account-overflow-a')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.actionRestore));
      await tester.pumpAndSettle();
      expect(find.text(l10n.errorStorage), findsOneWidget);
      expect(find.text('Alt'), findsOneWidget);

      repo.failRestore = false;
      await tester.tap(find.text(l10n.actionRetry));
      await tester.pumpAndSettle();
      expect(find.text(l10n.errorStorage), findsNothing);
      expect(
        tester.getTopLeft(find.text('Alt')).dy,
        greaterThan(
          tester
              .getTopLeft(find.text(l10n.accountsSectionAssets.toUpperCase()))
              .dy,
        ),
      );
      expect(
        (await DriftAccountRepository(db).getById('a'))?.archivedAt,
        isNull,
      );
    },
  );

  testWidgets(
    'stale confirmation error is cleared after leaving and reopening accounts',
    (WidgetTester tester) async {
      await fx.addAccount(id: 'a', name: 'Giro');
      final DriftTransactionRepository transactions =
          DriftTransactionRepository(db);
      final ControllableRecurringRepository recurring =
          ControllableRecurringRepository(
            DriftRecurringRepository(db, transactions),
          )..failGetAll = true;
      final router = await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/accounts',
        transactionRepository: transactions,
        recurringRepository: recurring,
      );
      final AppLocalizations l10n = await _l10n();
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(AccountsScreen)),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('account-overflow-a')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.actionArchive));
      await tester.pumpAndSettle();
      expect(find.text(l10n.errorStorage), findsOneWidget);

      router.go('/more');
      await tester.pumpAndSettle();
      expect(find.byType(AccountsScreen), findsNothing);
      expect(
        await container.read(accountsActionControllerProvider.notifier).retry(),
        isFalse,
      );
      expect(
        container.read(accountsActionControllerProvider).actionError,
        isNull,
      );

      router.go('/more/entry/accounts');
      await tester.pumpAndSettle();
      expect(find.byType(AccountsScreen), findsOneWidget);
      expect(find.text(l10n.errorStorage), findsNothing);
      expect(find.text(l10n.actionRetry), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'accounts reflow at 200 % text in narrow portrait and landscape',
    (WidgetTester tester) async {
      final Account account = await fx.addAccount(
        id: 'a',
        name: 'Langnamiges Girokonto mit Zusatz',
        iban: 'DE89370400440532013000',
      );
      await fx.addTransaction(
        accountId: account.id,
        type: TransactionType.income,
        amountCents: 1234567,
      );
      await fx.addAccount(
        id: 'archived',
        name: 'Archiviertes Langkonto',
        archivedAt: DateTime.utc(2026, 1, 1),
        sortOrder: 1,
      );
      await pumpRouterApp(
        tester,
        db,
        initialLocation: '/more/entry/accounts',
        textScale: 2,
        surfaceSize: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(800, 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(320, 568));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
