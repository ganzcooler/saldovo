import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/accounts/data/account_repository_provider.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/presentation/account_detail_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/router_app.dart';

void main() {
  late AppDatabase db;
  late DbFixture fx;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
  });

  tearDown(() => db.close());

  Future<void> pumpStart(WidgetTester tester) {
    return pumpTestApp(
      tester,
      const StartScreen(),
      overrides: <Override>[
        accountRepositoryProvider.overrideWithValue(DriftAccountRepository(db)),
      ],
    );
  }

  testWidgets('without accounts shows the Noch keine Konten empty state with '
      'account CTA', (WidgetTester tester) async {
    await pumpStart(tester);
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    expect(find.text(l10n.startNoAccountsTitle), findsOneWidget);
    expect(find.text(l10n.startNoAccountsDescription), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, l10n.onboardingCreateAccount),
      findsOneWidget,
    );
  });

  testWidgets(
    'shows active accounts two-column with signed balances and net worth '
    'including archived accounts',
    (WidgetTester tester) async {
      final Account asset = await fx.addAccount(
        id: 'asset',
        name: 'Girokonto',
        sortOrder: 0,
      );
      final Account liability = await fx.addAccount(
        id: 'liability',
        name: 'Kreditkarte',
        type: AccountType.liability,
        icon: AccountIcon.card,
        sortOrder: 0,
      );
      await fx.addAccount(
        id: 'archived',
        name: 'Altkonto',
        sortOrder: 1,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addTransaction(
        accountId: asset.id,
        type: TransactionType.income,
        amountCents: 10000,
      );
      await fx.addTransaction(
        accountId: asset.id,
        type: TransactionType.expense,
        amountCents: 2500,
      );
      await fx.addTransaction(
        accountId: liability.id,
        type: TransactionType.expense,
        amountCents: 3000,
      );
      await fx.addTransaction(
        accountId: 'archived',
        type: TransactionType.income,
        amountCents: 2000,
      );

      await pumpStart(tester);
      await tester.pumpAndSettle();
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      expect(find.text('Girokonto'), findsOneWidget);
      expect(find.text('Kreditkarte'), findsOneWidget);
      expect(find.text('Altkonto'), findsNothing);
      expect(find.text(AppFormats.currencyCents(7500)), findsOneWidget);
      expect(find.text(AppFormats.currencyCents(-3000)), findsOneWidget);
      expect(find.text(l10n.startNetWorthTitle.toUpperCase()), findsOneWidget);
      expect(find.text(AppFormats.currencyCents(6500)), findsOneWidget);

      final Offset giro = tester.getTopLeft(find.text('Girokonto'));
      final Offset karte = tester.getTopLeft(find.text('Kreditkarte'));
      expect(karte.dx, greaterThan(giro.dx + 50));
      expect((karte.dy - giro.dy).abs(), lessThan(1));
    },
  );

  testWidgets('only archived accounts show active-empty hint and net worth', (
    WidgetTester tester,
  ) async {
    final Account archived = await fx.addAccount(
      id: 'archived',
      name: 'Altkonto',
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    await fx.addTransaction(
      accountId: archived.id,
      type: TransactionType.income,
      amountCents: 4200,
    );
    await pumpStart(tester);
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    expect(find.text(l10n.startActiveAccountsEmpty), findsOneWidget);
    expect(find.text('Altkonto'), findsNothing);
    expect(find.text(AppFormats.currencyCents(4200)), findsOneWidget);
  });

  testWidgets('tapping an account card opens the account detail', (
    WidgetTester tester,
  ) async {
    await fx.addAccount(id: 'giro', name: 'Girokonto');
    await pumpRouterApp(tester, db, initialLocation: '/start');
    await tester.tap(find.text('Girokonto'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountDetailScreen), findsOneWidget);
    expect(find.text('Girokonto'), findsOneWidget);
  });
}
