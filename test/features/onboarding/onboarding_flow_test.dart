import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/accounts/domain/account_opening.dart';
import 'package:saldovo/features/accounts/presentation/account_form_screen.dart';
import 'package:saldovo/features/onboarding/data/drift_onboarding_repository.dart';
import 'package:saldovo/features/onboarding/data/onboarding_repository_provider.dart';
import 'package:saldovo/features/onboarding/domain/onboarding_repository.dart';
import 'package:saldovo/features/onboarding/presentation/onboarding_welcome_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

class _FlakyOnboardingRepository implements OnboardingRepository {
  _FlakyOnboardingRepository(this.delegate);

  final OnboardingRepository delegate;
  bool failNextAccount = false;
  bool failNextSkip = false;

  @override
  Future<void> completeWithAccount(AccountOpening opening) async {
    if (failNextAccount) {
      failNextAccount = false;
      throw const StorageFailure();
    }
    await delegate.completeWithAccount(opening);
  }

  @override
  Future<void> completeWithoutAccount() async {
    if (failNextSkip) {
      failNextSkip = false;
      throw const StorageFailure();
    }
    await delegate.completeWithoutAccount();
  }
}

Future<void> _pumpApp(
  WidgetTester tester,
  AppDatabase db, {
  List<Override> overrides = const <Override>[],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: <Override>[
        appDatabaseOpenerProvider.overrideWithValue(() async => db),
        ...overrides,
      ],
      child: const SaldovoApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<int> _count(AppDatabase db, String table) async {
  final row = await db
      .customSelect('SELECT COUNT(*) AS c FROM $table')
      .getSingle();
  return row.read<int>('c');
}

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

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  testWidgets(
    'fresh start shows welcome screen with icon, locality, terms and actions, '
    'including the restore entry',
    (WidgetTester tester) async {
      await _pumpApp(tester, db);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.text(l10n.appTitle), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text(l10n.onboardingLocality), findsOneWidget);
      expect(find.text(l10n.onboardingTermAsset), findsOneWidget);
      expect(find.text(l10n.onboardingTermLiability), findsOneWidget);
      expect(find.text(l10n.onboardingTermTransfer), findsOneWidget);
      expect(find.text(l10n.onboardingTermCategories), findsOneWidget);
      expect(find.text(l10n.onboardingCreateAccount), findsOneWidget);
      expect(find.text(l10n.onboardingRestoreBackup), findsOneWidget);
      expect(find.text(l10n.onboardingSkip), findsOneWidget);

      final SemanticsHandle handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.text(l10n.appTitle)),
        isSemantics(label: l10n.appTitle, isHeader: true, isFocused: true),
      );
      expect(
        tester.getSemantics(find.text(l10n.onboardingCreateAccount)),
        isSemantics(
          label: l10n.onboardingCreateAccount,
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text(l10n.onboardingRestoreBackup)),
        isSemantics(
          label: l10n.onboardingRestoreBackup,
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text(l10n.onboardingSkip)),
        isSemantics(
          label: l10n.onboardingSkip,
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    },
  );

  testWidgets(
    'skip atomically completes onboarding, seeds 16 categories, creates no '
    'account and opens the start empty state',
    (WidgetTester tester) async {
      await _pumpApp(tester, db);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      await _tap(tester, find.text(l10n.onboardingSkip));

      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.text(l10n.startNoAccountsTitle), findsOneWidget);
      expect(find.text(l10n.onboardingCreateAccount), findsOneWidget);
      expect(await _count(db, 'accounts'), 0);
      expect(await _count(db, 'transactions'), 0);
      expect(await _count(db, 'categories'), 16);
      final UserPreferencesRow prefs = await db
          .select(db.userPreferencesTable)
          .getSingle();
      expect(prefs.onboardingCompleted, isTrue);
    },
  );

  testWidgets(
    'onboarding account creation creates account, opening balance, seed and '
    'preference atomically, then opens start with the account',
    (WidgetTester tester) async {
      await _pumpApp(tester, db);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      await _tap(tester, find.text(l10n.onboardingCreateAccount));
      expect(find.byType(AccountFormScreen), findsOneWidget);

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Girokonto',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-balance-field')),
        '1.234,56',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-iban-field')),
        'de89 3704 0044 0532 0130 00',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(l10n.actionSave));

      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.text('Girokonto'), findsOneWidget);
      expect(find.text(AppFormats.currencyCents(123456)), findsNWidgets(2));

      final AccountRow account = await db.select(db.accounts).getSingle();
      expect(account.name, 'Girokonto');
      expect(account.iban, 'DE89370400440532013000');
      final TransactionRow opening = await db
          .select(db.transactions)
          .getSingle();
      expect(opening.title, 'Anfangsbestand');
      expect(opening.amountCents, 123456);
      expect(opening.type, 'adjustment');
      expect(opening.occurredAt, endsWith('T00:00'));
      expect(await _count(db, 'categories'), 16);
      final UserPreferencesRow prefs = await db
          .select(db.userPreferencesTable)
          .getSingle();
      expect(prefs.onboardingCompleted, isTrue);
    },
  );

  testWidgets(
    'back from the onboarding account form returns to welcome without '
    'completing or seeding',
    (WidgetTester tester) async {
      await _pumpApp(tester, db);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await _tap(tester, find.text(l10n.onboardingCreateAccount));
      expect(find.byType(AccountFormScreen), findsOneWidget);

      await _tap(tester, find.bySemanticsLabel(l10n.actionBack));
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.byType(AccountFormScreen), findsNothing);
      expect(await _count(db, 'accounts'), 0);
      expect(await _count(db, 'categories'), 0);
      final UserPreferencesRow prefs = await db
          .select(db.userPreferencesTable)
          .getSingle();
      expect(prefs.onboardingCompleted, isFalse);
    },
  );

  testWidgets(
    'skip failure keeps the welcome screen with persistent banner and retry '
    'is idempotent and atomic',
    (WidgetTester tester) async {
      final _FlakyOnboardingRepository repo = _FlakyOnboardingRepository(
        DriftOnboardingRepository(db),
      )..failNextSkip = true;
      await _pumpApp(
        tester,
        db,
        overrides: <Override>[
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
      );
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      await _tap(tester, find.text(l10n.onboardingSkip));
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(
        find.text(
          'Die Daten konnten nicht gespeichert werden. Es wurden keine Änderungen übernommen. Bitte versuche es erneut.',
        ),
        findsOneWidget,
      );
      expect(await _count(db, 'categories'), 0);
      final UserPreferencesRow failedPrefs = await db
          .select(db.userPreferencesTable)
          .getSingle();
      expect(failedPrefs.onboardingCompleted, isFalse);

      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.byType(StartScreen), findsOneWidget);
      expect(await _count(db, 'categories'), 16);
      final UserPreferencesRow prefs = await db
          .select(db.userPreferencesTable)
          .getSingle();
      expect(prefs.onboardingCompleted, isTrue);
    },
  );

  testWidgets(
    'account form save failure keeps inputs, shows persistent banner and retry '
    'creates exactly one account and seed',
    (WidgetTester tester) async {
      final _FlakyOnboardingRepository repo = _FlakyOnboardingRepository(
        DriftOnboardingRepository(db),
      )..failNextAccount = true;
      await _pumpApp(
        tester,
        db,
        overrides: <Override>[
          onboardingRepositoryProvider.overrideWithValue(repo),
        ],
      );
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      await _tap(tester, find.text(l10n.onboardingCreateAccount));
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Girokonto',
      );
      await _tap(tester, find.text(l10n.actionSave));

      expect(find.byType(AccountFormScreen), findsOneWidget);
      expect(
        find.text(
          'Die Daten konnten nicht gespeichert werden. Es wurden keine Änderungen übernommen. Bitte versuche es erneut.',
        ),
        findsOneWidget,
      );
      expect(find.text('Girokonto'), findsOneWidget);
      expect(await _count(db, 'accounts'), 0);
      expect(await _count(db, 'categories'), 0);

      await _tap(tester, find.text(l10n.actionRetry));
      expect(find.byType(StartScreen), findsOneWidget);
      expect(await _count(db, 'accounts'), 1);
      expect(await _count(db, 'categories'), 16);
      expect(await _count(db, 'transactions'), 0);
      final UserPreferencesRow prefs = await db
          .select(db.userPreferencesTable)
          .getSingle();
      expect(prefs.onboardingCompleted, isTrue);
    },
  );

  testWidgets(
    'app restart keeps onboarding open mid-flow and opens shell directly once '
    'completed',
    (WidgetTester tester) async {
      await _pumpApp(tester, db);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await _tap(tester, find.text(l10n.onboardingCreateAccount));
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Nicht gespeichert',
      );

      // Simulate an app kill before saving: a fresh scope on the same database
      // still shows onboarding because the preference was never set.
      await _pumpApp(tester, db);
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.byType(StartScreen), findsNothing);
      expect(await _count(db, 'accounts'), 0);

      await _tap(tester, find.text(l10n.onboardingSkip));
      expect(find.byType(StartScreen), findsOneWidget);

      await _pumpApp(tester, db);
      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.byType(OnboardingWelcomeScreen), findsNothing);
    },
  );

  testWidgets(
    'onboarding, form and start reflow at 200 % text in narrow landscape and '
    'portrait',
    (WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await _pumpApp(tester, db);
      expect(tester.takeException(), isNull);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await tester.ensureVisible(find.text(l10n.onboardingSkip));
      await _tap(tester, find.text(l10n.onboardingCreateAccount));
      expect(find.byType(AccountFormScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.binding.setSurfaceSize(const Size(800, 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(320, 568));
      await tester.pumpAndSettle();
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Girokonto',
      );
      await tester.ensureVisible(find.text(l10n.actionSave));
      await _tap(tester, find.text(l10n.actionSave));
      expect(find.byType(StartScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
