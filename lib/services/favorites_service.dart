import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/movie.dart';
import 'favorites_store.dart';

class FavoritesService implements FavoritesStore {
  static const String _favoritesKey = 'favorite_movies';

  /// [prefs] supplies the preferences; defaults to the platform instance.
  FavoritesService({Future<SharedPreferences> Function()? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefs;

  @override
  Future<List<MovieAvailability>> getFavorites() async {
    final prefs = await _prefs();
    final String? favoritesJson = prefs.getString(_favoritesKey);
    if (favoritesJson == null) {
      return [];
    }
    final List<dynamic> decoded = json.decode(favoritesJson);
    return decoded.map((e) => MovieAvailability.fromJson(e)).toList();
  }

  /// Toggles [movie]; returns whether it is a favorite afterwards.
  @override
  Future<bool> toggleFavorite(MovieAvailability movie) async {
    final prefs = await _prefs();
    final favorites = await getFavorites();

    final index = favorites.indexWhere(
      (m) => m.movie.title == movie.movie.title,
    );

    if (index >= 0) {
      // Remove
      favorites.removeAt(index);
    } else {
      // Add
      favorites.add(movie);
    }

    await _save(prefs, favorites);
    return index < 0;
  }

  /// setString reports a refused write by returning false, not by throwing.
  Future<void> _save(
    SharedPreferences prefs,
    List<MovieAvailability> favorites,
  ) async {
    final saved = await prefs.setString(
      _favoritesKey,
      json.encode(favorites.map((e) => e.toJson()).toList()),
    );
    if (!saved) throw Exception('Could not save favorites');
  }

  Future<void> updateFavorite(MovieAvailability movie) async {
    final prefs = await _prefs();
    final favorites = await getFavorites();

    final index = favorites.indexWhere(
      (m) => m.movie.title == movie.movie.title,
    );

    if (index >= 0) {
      favorites[index] = movie;
      await _save(prefs, favorites);
    }
  }

  Future<bool> isFavorite(String movieTitle) async {
    final favorites = await getFavorites();
    return favorites.any((m) => m.movie.title == movieTitle);
  }
}
