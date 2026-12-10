import '../models/movie.dart';
import 'card_subtitle.dart';

/// The cinema behind the "Questa sera all'Anteo" section.
const anteoCinemaName = 'Anteo Palazzo del Cinema';

/// A film with showings tonight at Anteo, and the times to show for it.
class TonightAtAnteo {
  const TonightAtAnteo(this.availability, this.times);

  final MovieAvailability availability;

  /// Today's showtimes from 21:30 not yet started, in order, e.g. `21:45`.
  final List<String> times;
}

/// Films with a late show (from 21:30, not yet started at [now]) today at
/// Anteo Palazzo del Cinema, earliest first.
List<TonightAtAnteo> tonightAtAnteo(
  Iterable<MovieAvailability> movies, {
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final found = <(DateTime, TonightAtAnteo)>[];
  for (final movie in movies) {
    final shows =
        upcomingShowings(
            movie,
            now: now,
            selectedCinemas: const {anteoCinemaName},
            day: today,
          ).where((e) => isLateShow(e.$2.time)).toList()
          ..sort((a, b) => a.$3.compareTo(b.$3));
    if (shows.isEmpty) continue;
    final times = <String>[];
    for (final (_, s, _) in shows) {
      if (!times.contains(s.time.trim())) times.add(s.time.trim());
    }
    found.add((shows.first.$3, TonightAtAnteo(movie, times)));
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, t) in found) t];
}
