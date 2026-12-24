String _two(int value) => value.toString().padLeft(2, '0');

String _four(int value) => value.toString().padLeft(4, '0');

/// Returns the next occurrence candidate after [currentDate].
///
/// Dates are local `YYYY-MM-DD` strings. The anchor day is clamped to the
/// target month length without drifting the anchor itself.
String nextRecurringDate(
  String currentDate, {
  required int anchorDay,
  required int intervalMonths,
}) {
  final List<String> parts = currentDate.split('-');
  final int year = int.parse(parts[0]);
  final int month = int.parse(parts[1]);
  final DateTime first = DateTime.utc(year, month + intervalMonths, 1);
  final int daysInMonth = DateTime.utc(first.year, first.month + 1, 0).day;
  final int day = anchorDay > daysInMonth ? daysInMonth : anchorDay;
  return '${_four(first.year)}-${_two(first.month)}-${_two(day)}';
}
