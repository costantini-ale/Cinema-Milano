/// Parses a showtime's [date] and [time] strings into a local [DateTime].
///
/// Returns null when either part can't be understood; it never falls back to
/// today. [now] is injected so relative dates ("today", "tomorrow") are
/// deterministic.
DateTime? parseShowtime(String date, String time, {required DateTime now}) {
  final day = _parseDay(date, now);
  final clock = _parseClock(time);
  if (day == null || clock == null) return null;
  return DateTime(day.year, day.month, day.day, clock.$1, clock.$2);
}

DateTime? _parseDay(String date, DateTime now) {
  final lower = date.toLowerCase().trim();
  if (lower == 'today' || lower == 'oggi') return now;
  if (lower == 'tomorrow' || lower == 'domani') {
    return DateTime(now.year, now.month, now.day + 1);
  }
  final iso = DateTime.tryParse(date.trim());
  if (iso != null) return iso;
  final parts = lower.split('/');
  if (parts.length == 3) {
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d != null && m != null && y != null) {
      final date = DateTime(y, m, d);
      if (date.year == y && date.month == m && date.day == d) return date;
    }
  }
  return null;
}

(int, int)? _parseClock(String time) {
  final match = RegExp(
    r'^(\d{1,2})[:.](\d{2})\s*([AaPp][Mm])?',
  ).firstMatch(time.trim());
  if (match == null) return null;
  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final meridiem = match.group(3)?.toUpperCase();
  if (minute > 59) return null;
  if (meridiem == null) {
    if (hour > 23) return null;
  } else {
    if (hour < 1 || hour > 12) return null;
    if (meridiem == 'PM' && hour != 12) hour += 12;
    if (meridiem == 'AM' && hour == 12) hour = 0;
  }
  return (hour, minute);
}
