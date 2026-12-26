/// Local wall-clock and UTC timestamp formatting for the persistence boundary.
///
/// `occurred_at` is stored as local wall-clock `YYYY-MM-DDTHH:mm` with minute
/// precision. Lifecycle timestamps are UTC RFC-3339 strings with exactly three
/// fractional digits (`YYYY-MM-DDTHH:mm:ss.sssZ`).
abstract final class WallClock {
  static final RegExp minutePattern = RegExp(
    r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$',
  );
  static final RegExp datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final RegExp monthPattern = RegExp(r'^\d{4}-\d{2}$');

  static String _two(int value) => value.toString().padLeft(2, '0');

  static String _three(int value) => value.toString().padLeft(3, '0');

  static String _four(int value) => value.toString().padLeft(4, '0');

  static String formatMinute(DateTime value) {
    final DateTime local = value.isUtc ? value.toLocal() : value;
    return '${_four(local.year)}-${_two(local.month)}-${_two(local.day)}'
        'T${_two(local.hour)}:${_two(local.minute)}';
  }

  static String formatDate(DateTime value) {
    final DateTime local = value.isUtc ? value.toLocal() : value;
    return '${_four(local.year)}-${_two(local.month)}-${_two(local.day)}';
  }

  /// Local calendar date with time-of-day stripped.
  static DateTime dateOnly(DateTime value) {
    final DateTime local = value.isUtc ? value.toLocal() : value;
    return DateTime(local.year, local.month, local.day);
  }

  static String formatMonth(DateTime value) {
    final DateTime local = value.isUtc ? value.toLocal() : value;
    return '${_four(local.year)}-${_two(local.month)}';
  }

  static String formatUtc(DateTime value) {
    final DateTime utc = value.toUtc();
    return '${_four(utc.year)}-${_two(utc.month)}-${_two(utc.day)}'
        'T${_two(utc.hour)}:${_two(utc.minute)}:${_two(utc.second)}.'
        '${_three(utc.millisecond)}Z';
  }

  static DateTime parseUtc(String value) => DateTime.parse(value).toUtc();

  static bool isValidMinute(String value) => minutePattern.hasMatch(value);

  static bool isValidDate(String value) => datePattern.hasMatch(value);

  static bool isValidMonth(String value) => monthPattern.hasMatch(value);

  /// Whether [value] is a real local `YYYY-MM-DD` date not after [now]'s day.
  static bool isValidDateNotFuture(String value, DateTime now) {
    if (!isValidDate(value)) {
      return false;
    }
    final DateTime? parsed = DateTime.tryParse(value);
    if (parsed == null || formatDate(parsed) != value) {
      return false;
    }
    final DateTime localNow = now.isUtc ? now.toLocal() : now;
    return value.compareTo(formatDate(localNow)) <= 0;
  }
}
