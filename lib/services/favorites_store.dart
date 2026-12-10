import '../models/movie.dart';

/// Favorites persistence as seen by the list screen. [FavoritesService] is
/// the production implementation.
abstract class FavoritesStore {
  Future<List<MovieAvailability>> getFavorites();

  /// Toggles [movie]; returns whether it is a favorite afterwards.
  Future<bool> toggleFavorite(MovieAvailability movie);
}
