import 'dart:async';

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Locale-aware formatting for German UI (de_DE).
abstract final class AppFormats {
  static const String locale = 'de_DE';
  static const String euroSymbol = '€';

  static bool _initialized = false;

  /// Loads German date symbols. Safe to call more than once; called lazily by
  /// date formatting so `main()` can start rendering immediately.
  static void initialize() {
    if (_initialized) {
      return;
    }
    unawaited(initializeDateFormatting(locale));
    _initialized = true;
  }

  static void _ensureInitialized() {
    if (!_initialized) {
      initialize();
    }
  }

  /// Formats integer cents as Euro using de_DE grouping and decimal comma.
  ///
  /// Splits cents with integer arithmetic so money never becomes a float.
  static String currencyCents(int cents) {
    final bool negative = cents < 0;
    final int absolute = cents.abs();
    final int euros = absolute ~/ 100;
    final int centPart = absolute % 100;
    final String euroText = NumberFormat.decimalPattern(locale).format(euros);
    final String centText = centPart.toString().padLeft(2, '0');
    final String sign = negative ? '-' : '';
    return '$sign$euroText,$centText\u00A0€';
  }

  /// Spoken German amount label, e.g. `minus 12,50 Euro` or `12,50 Euro`.
  static String semanticCurrencyCents(int cents) {
    final String amount = currencyCents(cents.abs())
        .replaceAll('\u00A0€', ' Euro');
    return cents < 0 ? 'minus $amount' : amount;
  }

  /// Formats a number using de_DE decimal comma and grouping.
  static String number(num value, {int? maxFractionDigits}) {
    final NumberFormat format = NumberFormat.decimalPattern(locale);
    if (maxFractionDigits != null) {
      format.maximumFractionDigits = maxFractionDigits;
      format.minimumFractionDigits = 0;
    }
    return format.format(value);
  }

  /// Formats a local wall-clock date as dd.MM.yyyy.
  static String date(DateTime value) {
    _ensureInitialized();
    return DateFormat('dd.MM.yyyy', locale).format(value);
  }

  /// Formats a local wall-clock date and time with minute precision.
  static String dateTime(DateTime value) {
    _ensureInitialized();
    return DateFormat('dd.MM.yyyy HH:mm', locale).format(value);
  }

  /// Formats a month title such as `Dezember 2026`.
  static String monthYear(DateTime value) {
    _ensureInitialized();
    return DateFormat('MMMM yyyy', locale).format(value);
  }

  /// Formats a German month name such as `Dezember`.
  static String monthName(DateTime value) {
    _ensureInitialized();
    return DateFormat('MMMM', locale).format(value);
  }

  /// Formats a day range against a month, e.g. `1.–12. November` or `1. November`.
  static String dayRangeMonth({
    required int fromDay,
    required int toDay,
    required DateTime month,
  }) {
    final String name = monthName(month);
    if (fromDay == toDay) {
      return '$fromDay. $name';
    }
    return '$fromDay.\u2013$toDay. $name';
  }

  /// Formats a percentage with exactly one decimal place and German comma,
  /// without a percent sign (e.g. `7,3` or `−60,5`).
  static String decimalOne(double value) {
    final NumberFormat format = NumberFormat.decimalPattern(locale)
      ..minimumFractionDigits = 1
      ..maximumFractionDigits = 1;
    final String magnitude = format.format(value.abs());
    if (value < 0 && magnitude != '0,0') {
      return '\u2212$magnitude';
    }
    return magnitude;
  }

  /// Signed one-decimal German percent with a Unicode minus for negatives.
  static String signedPercent(double percent) {
    final String magnitude = decimalOne(percent.abs());
    final String sign = percent > 0
        ? '+'
        : percent < 0
        ? '\u2212'
        : '';
    return '$sign$magnitude %';
  }

  /// Formats a day and month such as `18. Dezember`.
  static String dayMonth(DateTime value) {
    _ensureInitialized();
    return DateFormat('d. MMMM', locale).format(value);
  }

  /// Formats a compact German date such as `1. Jan 2027`.
  static String shortDate(DateTime value) {
    final DateTime local = value.isUtc ? value.toLocal() : value;
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mär',
      'Apr',
      'Mai',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Okt',
      'Nov',
      'Dez',
    ];
    return '${local.day}. ${months[local.month - 1]} ${local.year}';
  }

  /// Formats a weekday and date, e.g. `Montag, 15. Dezember`.
  static String weekdayDate(DateTime value, {bool includeYear = false}) {
    _ensureInitialized();
    return DateFormat(
      includeYear ? 'EEEE, d. MMMM y' : 'EEEE, d. MMMM',
      locale,
    ).format(value);
  }

  /// Formats an integer percentage with German grouping and decimal comma.
  ///
  /// Used for budget percentages, which are whole numbers and may be negative.
  static String percentInt(int percent) {
    final NumberFormat format = NumberFormat.decimalPattern(locale);
    return '${format.format(percent)}\u00A0%';
  }

  /// Formats a fraction (0.125 -> 12,5 %) using de_DE.
  ///
  /// Percent values use one decimal place by default per the calculation
  /// rules; pass `fractionDigits: 0` for integer budget percentages.
  static String percent(double fraction, {int fractionDigits = 1}) {
    final NumberFormat format = NumberFormat.percentPattern(locale);
    format.maximumFractionDigits = fractionDigits;
    format.minimumFractionDigits = fractionDigits;
    return format.format(fraction);
  }
}
