import '../models/movie.dart';
import 'showtime_dates.dart';
import 'showtime_parser.dart';

/// What a poster card says under the title: where and when, for the filters
/// that are active.
class CardSubtitle {
  const CardSubtitle({this.cinemas, this.times, this.spokenCinemas, this.next});

  /// Short cinema line: the names, or a count when there are many.
  final String? cinemas;

  /// Next upcoming times with a "+N" overflow, or why there are none.
  final String? times;

  /// Every cinema name, for the screen reader.
  final String? spokenCinemas;

  /// The single next showtime, spoken in full.
  final String? next;

  /// Merged screen-reader label for a card.
  String semanticsLabel(String title) => [
    title,
    if (spokenCinemas != null) 'at $spokenCinemas',
    if (next != null) 'next showtime $next' else if (times != null) times!,
  ].join(', ');
}

/// Builds the subtitle for [movie] under the active filters.
///
/// With [day] (a calendar day) or [allDates], only showings on that day (or
/// any day) count and showtimes already started at [now] are dropped.
/// [lateOnly] keeps showtimes from 21:30. [selectedCinemas] empty means all.
/// Set [timed] false for lists without date filters (Coming Soon): cinemas
/// only, no times.
CardSubtitle cardSubtitle(
  MovieAvailability movie, {
  required DateTime now,
  required Set<String> selectedCinemas,
  DateTime? day,
  bool allDates = false,
  bool lateOnly = false,
  bool timed = true,
}) {
  final names = <String>[];
  void addName(String n) {
    if (!names.contains(n)) names.add(n);
  }

  if (!timed) {
    for (final c in movie.cinemas) {
      if (selectedCinemas.isEmpty || selectedCinemas.contains(c.cinemaName)) {
        addName(c.cinemaName);
      }
    }
    return _result(names, const []);
  }

  final today = DateTime(now.year, now.month, now.day);
  final upcoming = <(DateTime, String)>[];
  for (final (c, s, at) in upcomingShowings(
    movie,
    now: now,
    selectedCinemas: selectedCinemas,
    day: day,
    allDates: allDates,
    lateOnly: lateOnly,
  )) {
    addName(c.cinemaName);
    upcoming.add((at, s.time.trim()));
  }
  upcoming.sort((a, b) => a.$1.compareTo(b.$1));

  // One day: up to two times. Several days: the next one, with its day.
  final shown = upcoming.take(allDates ? 1 : 2).toList();
  String label((DateTime, String) t) {
    final d = DateTime(t.$1.year, t.$1.month, t.$1.day);
    return allDates && d != today ? '${dayLabel(d, now)} ${t.$2}' : t.$2;
  }

  final labels = [for (final t in shown) label(t)];
  final more = upcoming.length - shown.length;
  return _result(names, labels, more: more);
}

/// The showings of [movie] that count under the filters: not yet started at
/// [now], at one of [selectedCinemas] (empty = any), on [day] unless
/// [allDates], and from the late-show time when [lateOnly]. The grid filter
/// and the card subtitle both use this, so a film listed always has a time to
/// show.
Iterable<(CinemaAvailability, ShowTime, DateTime)> upcomingShowings(
  MovieAvailability movie, {
  required DateTime now,
  Set<String> selectedCinemas = const {},
  DateTime? day,
  bool allDates = false,
  bool lateOnly = false,
}) sync* {
  for (final c in movie.cinemas) {
    if (selectedCinemas.isNotEmpty && !selectedCinemas.contains(c.cinemaName)) {
      continue;
    }
    for (final s in c.showtimes) {
      if (lateOnly && !isLateShow(s.time)) continue;
      final at = parseShowtime(c.date, s.time, now: now);
      if (at == null) continue;
      if (!allDates && DateTime(at.year, at.month, at.day) != day) continue;
      if (at.isBefore(now)) continue;
      yield (c, s, at);
    }
  }
}

CardSubtitle _result(List<String> names, List<String> labels, {int more = 0}) {
  final cinemas = names.isEmpty
      ? null
      : names.length <= 2
      ? names.join(', ')
      : '${names.length} cinemas';
  final times = labels.isEmpty
      ? null
      : '${labels.join(' · ')}${more > 0 ? ' +$more' : ''}';
  return CardSubtitle(
    cinemas: cinemas,
    times: times,
    spokenCinemas: names.isEmpty ? null : names.join(', '),
    next: labels.isEmpty ? null : labels.first,
  );
}
