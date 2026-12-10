import '../models/movie.dart';

/// Where the list screen gets its movies from. [ApiService] is the
/// production implementation; tests inject a fake.
abstract class MovieSource {
  Future<List<MovieAvailability>> getCurrentMovies();
  Future<List<MovieAvailability>> getComingSoonMovies();
}
