import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../models/movie.dart';
import 'showtime_parser.dart';

DateTime? _dayOf(String date, DateTime now) {
  final d = parseShowtime(date, '00:00', now: now);
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

bool _notStarted(CinemaAvailability c, ShowTime s, DateTime now) {
  final at = parseShowtime(c.date, s.time, now: now);
  return at != null && !at.isBefore(now);
}

/// Distinct calendar days (today onwards) that have at least one showtime,
/// earliest first.
List<DateTime> showDays(List<CinemaAvailability> availabilities, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final days = <DateTime>{};
  for (final c in availabilities) {
    if (!c.showtimes.any((s) => _notStarted(c, s, now))) continue;
    final day = _dayOf(c.date, now);
    if (day != null && !day.isBefore(today)) days.add(day);
  }
  return days.toList()..sort();
}

/// "Today"/"Tomorrow" (Oggi/Domani in Italian), otherwise a short date in [locale] (defaults to the
/// app's current locale), e.g. "Sat 14 Mar".
String dayLabel(DateTime day, DateTime now, {String? locale}) {
  final today = DateTime(now.year, now.month, now.day);
  if (day == today) return currentL10n(locale).today;
  if (day == DateTime(today.year, today.month, today.day + 1)) {
    return currentL10n(locale).tomorrow;
  }
  return DateFormat('EEE d MMM', locale).format(day);
}

/// One cinema (and version) screening on a given day.
typedef DayScreening = ({
  String cinemaName,
  String? version,
  List<ShowTime> showtimes,
});

/// Every cinema screening on [day], showtimes in time order. A cinema shown in
/// several versions appears once per version.
List<DayScreening> screeningsOn(
  DateTime day,
  List<CinemaAvailability> availabilities,
  DateTime now,
) {
  final grouped =
      <String, ({String name, String? version, List<ShowTime> t})>{};
  for (final c in availabilities) {
    if (_dayOf(c.date, now) != day) continue;
    final upcomingTimes = c.showtimes.where((s) => _notStarted(c, s, now));
    if (upcomingTimes.isEmpty) continue;
    final g = grouped.putIfAbsent(
      '${c.cinemaName}\u0000${c.version}',
      () => (name: c.cinemaName, version: c.version, t: <ShowTime>[]),
    );
    g.t.addAll(upcomingTimes);
  }
  int minutes(ShowTime s) {
    final d = parseShowtime('today', s.time, now: now);
    return d == null ? 1 << 30 : d.hour * 60 + d.minute;
  }

  return [
    for (final g in grouped.values)
      (
        cinemaName: g.name,
        version: g.version,
        showtimes: [...g.t]..sort((a, b) => minutes(a).compareTo(minutes(b))),
      ),
  ];
}

/// Plain-language explanation of a version badge such as "VO" or "3D".
String versionExplanation(String version, [AppLocalizations? l10n]) =>
    (l10n ?? currentL10n()).versionExplanation(version);

/// The earliest showtime not yet started at [now], across all cinemas.
({DateTime at, String cinemaName, String time})? nextShow(
  List<CinemaAvailability> availabilities,
  DateTime now,
) {
  ({DateTime at, String cinemaName, String time})? best;
  for (final c in availabilities) {
    for (final s in c.showtimes) {
      final at = parseShowtime(c.date, s.time, now: now);
      if (at == null || at.isBefore(now)) continue;
      if (best == null || at.isBefore(best.at)) {
        best = (at: at, cinemaName: c.cinemaName, time: s.time.trim());
      }
    }
  }
  return best;
}
