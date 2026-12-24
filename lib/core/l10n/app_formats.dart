import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Locale-aware formatting for German UI (de_DE).
abstract final class AppFormats {
  static const String locale = 'de_DE';

  static bool _initialized = false;

  /// Loads German date symbols. Safe to call more than once.
  static Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    await initializeDateFormatting(locale);
    _initialized = true;
  }

  /// Formats integer cents as Euro using de_DE grouping and decimal comma.
  static String currencyCents(int cents) {
    return NumberFormat.currency(
      locale: locale,
      symbol: '€',
      decimalDigits: 2,
    ).format(cents / 100);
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
    return DateFormat('dd.MM.yyyy', locale).format(value);
  }

  /// Formats a local wall-clock date and time with minute precision.
  static String dateTime(DateTime value) {
    return DateFormat('dd.MM.yyyy HH:mm', locale).format(value);
  }

  /// Formats a fraction (0.125 -> 12,5 %) using de_DE.
  static String percent(double fraction) {
    final NumberFormat format = NumberFormat.percentPattern(locale);
    format.maximumFractionDigits = 1;
    format.minimumFractionDigits = 0;
    return format.format(fraction);
  }
}
