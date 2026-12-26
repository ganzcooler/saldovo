import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/time/wall_clock.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/domain/account_form_validation.dart';
import 'package:saldovo/features/accounts/domain/account_opening.dart';
import 'package:saldovo/features/accounts/presentation/account_form_screen.dart';

import '../../helpers/pump_app.dart';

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

void main() {
  group('parseAccountAmountToCents', () {
    test('parses German and plain decimal inputs without floating point', () {
      expect(parseAccountAmountToCents('1.234,56'), 123456);
      expect(parseAccountAmountToCents('1234,56'), 123456);
      expect(parseAccountAmountToCents('1234.56'), 123456);
      expect(parseAccountAmountToCents('100 €'), 10000);
      expect(parseAccountAmountToCents(' 12,5 '), 1250);
      expect(parseAccountAmountToCents('0,01'), 1);
      expect(parseAccountAmountToCents('0'), 0);
    });

    test('rejects malformed inputs and more than two decimals', () {
      expect(parseAccountAmountToCents(''), isNull);
      expect(parseAccountAmountToCents('abc'), isNull);
      expect(parseAccountAmountToCents('12,345'), isNull);
      expect(parseAccountAmountToCents('-12,00'), isNull);
      expect(parseAccountAmountToCents('1,2,3'), isNull);
    });
  });

  testWidgets(
    'validates name, amount and IBAN inline and focuses first error',
    (WidgetTester tester) async {
      AccountOpening? submitted;
      await pumpTestApp(
        tester,
        AccountFormScreen(
          onSubmit: (AccountOpening opening) async => submitted = opening,
        ),
      );
      final AppLocalizations l10n = await _l10n();

      await _tap(tester, find.text(l10n.actionSave));
      expect(find.text(l10n.accountNameRequired), findsOneWidget);
      expect(submitted, isNull);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('account-name-field')),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Girokonto',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-balance-field')),
        'kein betrag',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-iban-field')),
        'DE00370400440532013000',
      );
      await _tap(tester, find.text(l10n.actionSave));
      expect(find.text(l10n.accountNameRequired), findsNothing);
      expect(find.text(l10n.accountBalanceInvalid), findsOneWidget);
      expect(find.text(l10n.accountIbanInvalid), findsOneWidget);
      expect(submitted, isNull);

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
      await _tap(tester, find.text(l10n.actionSave));
      expect(submitted, isNotNull);
      expect(submitted!.name, 'Girokonto');
      expect(submitted!.type, AccountType.asset);
      expect(submitted!.icon, AccountIcon.bank);
      expect(submitted!.openingBalanceCents, 123456);
      expect(
        submitted!.openingBalanceDate,
        WallClock.formatDate(DateTime.now()),
      );
      expect(submitted!.iban, 'DE89370400440532013000');
    },
  );

  testWidgets(
    'type selection sets default icon and sign; user choices persist; zero '
    'balance hides and clears the date',
    (WidgetTester tester) async {
      AccountOpening? submitted;
      await pumpTestApp(
        tester,
        AccountFormScreen(
          onSubmit: (AccountOpening opening) async => submitted = opening,
        ),
      );
      final AppLocalizations l10n = await _l10n();
      final SemanticsHandle handle = tester.ensureSemantics();

      expect(
        tester.getSemantics(
          find.byKey(const ValueKey<String>('account-icon-bank')),
        ),
        isSemantics(
          label: l10n.accountIconBank,
          isButton: true,
          isSelected: true,
        ),
      );
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey<String>('account-sign-positive')),
        ),
        isSemantics(
          label: l10n.accountSignPositive,
          isButton: true,
          isSelected: true,
        ),
      );

      await _tap(tester, find.text(l10n.accountTypeLiability));
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey<String>('account-icon-card')),
        ),
        isSemantics(
          label: l10n.accountIconCard,
          isButton: true,
          isSelected: true,
        ),
      );
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey<String>('account-sign-negative')),
        ),
        isSemantics(
          label: l10n.accountSignNegative,
          isButton: true,
          isSelected: true,
        ),
      );

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Kreditkarte',
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-balance-field')),
        '500',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('account-opening-date-field')),
        findsOneWidget,
      );
      expect(find.text(AppFormats.date(DateTime.now())), findsOneWidget);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-icon-cash')),
      );
      await _tap(tester, find.text(l10n.accountTypeAsset));
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey<String>('account-icon-cash')),
        ),
        isSemantics(
          label: l10n.accountIconCash,
          isButton: true,
          isSelected: true,
        ),
      );

      await _tap(tester, find.text(l10n.accountTypeLiability));
      await _tap(tester, find.text(l10n.actionSave));
      expect(submitted?.type, AccountType.liability);
      expect(submitted?.icon, AccountIcon.cash);
      expect(submitted?.openingBalanceCents, -50000);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('account-sign-positive')),
      );
      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-balance-field')),
        '0',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('account-opening-date-field')),
        findsNothing,
      );
      await _tap(tester, find.text(l10n.actionSave));
      expect(submitted?.openingBalanceCents, isNull);
      expect(submitted?.openingBalanceDate, isNull);
      handle.dispose();
    },
  );

  testWidgets('opening date defaults to today and blocks future dates', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(
      tester,
      AccountFormScreen(onSubmit: (AccountOpening opening) async {}),
    );
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('account-balance-field')),
      '100',
    );
    await tester.pumpAndSettle();
    expect(find.text(AppFormats.date(today)), findsOneWidget);

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('account-opening-date-field')),
    );
    final DatePickerDialog dialog = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(dialog.lastDate, today);
    expect(dialog.initialDate, today);
    expect(dialog.firstDate.isAfter(today), isFalse);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
  });

  testWidgets('repository duplicate validation maps to inline field errors', (
    WidgetTester tester,
  ) async {
    ValidationFailure nextFailure = const ValidationFailure(
      field: 'nameDuplicate',
    );
    await pumpTestApp(
      tester,
      AccountFormScreen(
        onSubmit: (AccountOpening opening) async {
          throw nextFailure;
        },
      ),
    );
    final AppLocalizations l10n = await _l10n();
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('account-name-field')),
      'Girokonto',
    );
    await _tap(tester, find.text(l10n.actionSave));
    expect(find.text(l10n.accountNameDuplicate), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('account-name-field')),
          )
          .focusNode
          ?.hasFocus,
      isTrue,
    );

    nextFailure = const ValidationFailure(field: 'ibanDuplicate');
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('account-iban-field')),
      'DE89370400440532013000',
    );
    await _tap(tester, find.text(l10n.actionSave));
    expect(find.text(l10n.accountIbanDuplicate), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('account-iban-field')),
          )
          .focusNode
          ?.hasFocus,
      isTrue,
    );

    nextFailure = const ValidationFailure(field: 'name');
    await _tap(tester, find.text(l10n.actionSave));
    expect(find.text(l10n.accountNameRequired), findsOneWidget);
  });

  testWidgets('touch targets for icon and sign choices are at least 48 dp', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(
      tester,
      AccountFormScreen(onSubmit: (AccountOpening opening) async {}),
    );
    for (final String key in <String>[
      'account-icon-bank',
      'account-icon-other',
      'account-sign-positive',
      'account-sign-negative',
    ]) {
      final Size size = tester.getSize(find.byKey(ValueKey<String>(key)));
      expect(size.width, greaterThanOrEqualTo(48), reason: key);
      expect(size.height, greaterThanOrEqualTo(48), reason: key);
    }
  });
}
