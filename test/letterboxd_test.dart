import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';

void main() {
  lenientParsing();
  group('Movie tmdb_id', () {
    test('round-trips through JSON', () {
      final movie = Movie.fromJson({'title': 'Dune', 'tmdb_id': 438631});
      expect(movie.tmdbId, 438631);
      expect(Movie.fromJson(movie.toJson()).tmdbId, 438631);
    });

    test('JSON without the field still parses', () {
      final movie = Movie.fromJson({'title': 'Dune'});
      expect(movie.tmdbId, isNull);
      expect(Movie.fromJson(movie.toJson()).tmdbId, isNull);
    });

    test('null tmdb_id is valid', () {
      expect(Movie.fromJson({'title': 'Dune', 'tmdb_id': null}).tmdbId, isNull);
    });
  });

  group('Movie.letterboxdUrl', () {
    test('is built from the TMDB id', () {
      expect(
        Movie(title: 'Dune', tmdbId: 438631).letterboxdUrl,
        'https://letterboxd.com/tmdb/438631/',
      );
    });

    test('is null without a TMDB id', () {
      expect(Movie(title: 'Dune').letterboxdUrl, isNull);
    });
  });
}

void lenientParsing() {
  test('tolerates string ids and ignores non-positive ones', () {
    expect(Movie.fromJson({'title': 'x', 'tmdb_id': '603'}).tmdbId, 603);
    expect(Movie(title: 'x', tmdbId: 0).letterboxdUrl, isNull);
  });
}
