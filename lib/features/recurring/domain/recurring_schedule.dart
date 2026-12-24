String _two(int value) => value.toString().padLeft(2, '0');

String _four(int value) => value.toString().padLeft(4, '0');

String _formatDate(DateTime date) {
  return '${_four(date.year)}-${_two(date.month)}-${_two(date.day)}';
}

/// Returns the next occurrence candidate strictly after [currentDate].
///
/// Candidates derive from the anchor (`startDate` year, [anchorMonth],
/// [anchorDay]) plus `k × intervalMonths`. The anchor day is clamped to the
/// target month length without drifting the anchor itself.
String nextRecurringDate(
  String currentDate, {
  required String startDate,
  required int anchorMonth,
  required int anchorDay,
  required int intervalMonths,
}) {
  final int startYear = int.parse(startDate.substring(0, 4));
  final DateTime current = DateTime.utc(
    int.parse(currentDate.substring(0, 4)),
    int.parse(currentDate.substring(5, 7)),
    int.parse(currentDate.substring(8, 10)),
  );
  int k =
      ((current.year - startYear) * 12 + (current.month - anchorMonth)) ~/
      intervalMonths;
  if (k < 0) {
    k = 0;
  }
  while (true) {
    final DateTime first = DateTime.utc(
      startYear,
      anchorMonth + k * intervalMonths,
      1,
    );
    final int daysInMonth = DateTime.utc(first.year, first.month + 1, 0).day;
    final int day = anchorDay > daysInMonth ? daysInMonth : anchorDay;
    final DateTime candidate = DateTime.utc(first.year, first.month, day);
    if (candidate.isAfter(current)) {
      return _formatDate(candidate);
    }
    k++;
  }
}
