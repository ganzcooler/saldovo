import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';

String _normalizeSpaces(String value) => value.replaceAll('\u00A0', ' ');

void main() {
  test('formats Euro cents with de_DE grouping and decimal comma', () {
    expect(_normalizeSpaces(AppFormats.currencyCents(123456)), '1.234,56 €');
    expect(_normalizeSpaces(AppFormats.currencyCents(0)), '0,00 €');
    expect(_normalizeSpaces(AppFormats.currencyCents(-1250)), '-12,50 €');
  });

  test('formats spoken German amount labels with sign and Euro word', () {
    expect(AppFormats.semanticCurrencyCents(123456), '1.234,56 Euro');
    expect(AppFormats.semanticCurrencyCents(-1250), 'minus 12,50 Euro');
    expect(AppFormats.semanticCurrencyCents(0), '0,00 Euro');
  });

  test('formats dates and times with de_DE patterns', () {
    final DateTime value = DateTime(2026, 12, 24, 9, 5);
    expect(AppFormats.date(value), '24.12.2026');
    expect(AppFormats.dateTime(value), '24.12.2026 09:05');
    expect(AppFormats.dayMonth(value), '24. Dezember');
    expect(AppFormats.shortDate(value), '24. Dez 2026');
    expect(AppFormats.weekdayDate(value), 'Donnerstag, 24. Dezember');
    expect(
      AppFormats.weekdayDate(value, includeYear: true),
      'Donnerstag, 24. Dezember 2026',
    );
  });

  test('formats numbers and percentages with de_DE separators', () {
    expect(AppFormats.number(1234.5), '1.234,5');
    expect(AppFormats.number(1234.56, maxFractionDigits: 1), '1.234,6');
    expect(_normalizeSpaces(AppFormats.percent(0.125)), '12,5 %');
    expect(_normalizeSpaces(AppFormats.percent(0.1)), '10,0 %');
    expect(
      _normalizeSpaces(AppFormats.percent(0.3, fractionDigits: 0)),
      '30 %',
    );
    expect(_normalizeSpaces(AppFormats.percentInt(90)), '90 %');
    expect(_normalizeSpaces(AppFormats.percentInt(-5)), '-5 %');
    expect(_normalizeSpaces(AppFormats.percentInt(1234)), '1.234 %');
  });

  test('formats one-decimal percentages, signed deltas and day ranges', () {
    expect(AppFormats.decimalOne(7.3), '7,3');
    expect(AppFormats.decimalOne(-60.5), '−60,5');
    expect(AppFormats.decimalOne(-0.001), '0,0');
    expect(AppFormats.signedPercent(20), '+20,0 %');
    expect(AppFormats.signedPercent(-60.5), '−60,5 %');
    expect(AppFormats.signedPercent(0), '0,0 %');
    expect(
      AppFormats.dayRangeMonth(
        fromDay: 1,
        toDay: 12,
        month: DateTime(2026, 11),
      ),
      '1.–12. November',
    );
    expect(
      AppFormats.dayRangeMonth(fromDay: 1, toDay: 1, month: DateTime(2026, 11)),
      '1. November',
    );
  });

  test('German ARB strings are loaded as template locale', () async {
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    expect(l10n.appTitle, 'Saldovo');
    expect(l10n.tabStart, 'Start');
    expect(l10n.tabTransactions, 'Buchungen');
    expect(l10n.tabCapture, 'Erfassen');
    expect(l10n.tabReports, 'Auswertungen');
    expect(l10n.tabMore, 'Mehr');
    expect(
      l10n.errorUnexpected,
      'Etwas ist schiefgelaufen. Bitte versuche es erneut.',
    );
  });
}
