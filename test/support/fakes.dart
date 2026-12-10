import 'dart:async';

import 'package:app/models/movie.dart';
import 'package:app/services/favorites_store.dart';
import 'package:app/services/filter_preferences_store.dart';
import 'package:app/services/movie_source.dart';

/// Builds one cinema/date entry with plain showtimes.
CinemaAvailability cinemaOn(
  String cinema,
  String date,
  List<String> times, {
  String? version,
}) => CinemaAvailability(
  cinemaName: cinema,
  date: date,
  version: version,
  showtimes: times.map((t) => ShowTime(time: t)).toList(),
);

MovieAvailability movieAt(
  String title, [
  List<CinemaAvailability> cinemas = const [],
]) => MovieAvailability(
  movie: Movie(title: title),
  cinemas: cinemas,
);

/// In-memory [MovieSource]. Set [currentError] / [comingSoonError] to make a
/// list fail; every call is counted so tests can assert on refreshes.
class FakeMovieSource implements MovieSource {
  FakeMovieSource({
    this.current = const [],
    this.comingSoon = const [],
    this.currentError,
    this.comingSoonError,
  });

  List<MovieAvailability> current;
  List<MovieAvailability> comingSoon;
  Object? currentError;
  Object? comingSoonError;
  int currentCalls = 0;
  int comingSoonCalls = 0;

  /// When set, calls to that list wait for the completer. Lets a test hold a
  /// load in flight.
  Completer<void>? currentGate;
  Completer<void>? comingSoonGate;

  @override
  Future<List<MovieAvailability>> getCurrentMovies() async {
    currentCalls++;
    await currentGate?.future;
    if (currentError != null) throw currentError!;
    return current;
  }

  @override
  Future<List<MovieAvailability>> getComingSoonMovies() async {
    comingSoonCalls++;
    await comingSoonGate?.future;
    if (comingSoonError != null) throw comingSoonError!;
    return comingSoon;
  }
}

/// In-memory [FavoritesStore]. Set [failOnToggle] to simulate a failed save.
class FakeFavoritesStore implements FavoritesStore {
  FakeFavoritesStore([Iterable<MovieAvailability> initial = const []])
    : favorites = [...initial];

  final List<MovieAvailability> favorites;
  bool failOnToggle = false;

  @override
  Future<List<MovieAvailability>> getFavorites() async => [...favorites];

  @override
  Future<bool> toggleFavorite(MovieAvailability movie) async {
    if (failOnToggle) throw Exception('save failed');
    final i = favorites.indexWhere((m) => m.movie.title == movie.movie.title);
    if (i >= 0) {
      favorites.removeAt(i);
      return false;
    }
    favorites.add(movie);
    return true;
  }
}

/// In-memory [FilterPreferencesStore] that records what the screen saves.
class FakeFilterPreferencesStore implements FilterPreferencesStore {
  FakeFilterPreferencesStore([this.stored = const FilterPreferences()]);

  FilterPreferences stored;

  /// When set, [load] waits for it; lets a test hold the first build.
  Completer<void>? loadGate;

  @override
  Future<FilterPreferences> load() async {
    await loadGate?.future;
    return stored;
  }

  @override
  Future<void> save(FilterPreferences preferences) async {
    stored = preferences;
  }
}
