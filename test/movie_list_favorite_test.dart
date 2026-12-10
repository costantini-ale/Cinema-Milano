import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';
import 'package:app/theme/app_theme.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

/// Store whose toggle completes only when the test says so.
class _SlowStore extends FakeFavoritesStore {
  final gate = Completer<void>();

  @override
  Future<bool> toggleFavorite(MovieAvailability movie) async {
    await gate.future;
    return super.toggleFavorite(movie);
  }
}

void main() {
  Finder add() => find.bySemanticsLabel('Add to favorites');
  Finder remove() => find.bySemanticsLabel('Remove from favorites');
  FakeMovieSource source() => FakeMovieSource(
    current: [
      movieAt('Dune', [
        cinemaOn('Anteo', '10/03/2026', ['21:00']),
      ]),
    ],
  );

  // Stories 47-49.
  testWidgets('heart flips immediately, before the save completes', (t) async {
    final store = _SlowStore();
    await pumpMovieList(t, source: source(), favorites: store);
    await t.tap(add());
    await t.pump();
    expect(remove(), findsOneWidget);
    store.gate.complete();
    await t.pumpAndSettle();
    expect(remove(), findsOneWidget);
    expect(store.favorites.single.movie.title, 'Dune');
  });

  testWidgets('adding shows a confirmation without Undo', (t) async {
    await pumpMovieList(t, source: source());
    await t.tap(add());
    await t.pumpAndSettle();
    expect(find.text('Added to favorites'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('removing shows Undo, which restores the favorite', (t) async {
    final favorites = FakeFavoritesStore([movieAt('Dune')]);
    await pumpMovieList(t, source: source(), favorites: favorites);
    await t.tap(remove());
    await t.pumpAndSettle();
    expect(find.text('Removed from favorites'), findsOneWidget);
    expect(add(), findsOneWidget);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(remove(), findsOneWidget);
    expect(favorites.favorites, hasLength(1));
  });

  testWidgets('failed save reverts the heart and says so', (t) async {
    final favorites = FakeFavoritesStore()..failOnToggle = true;
    await pumpMovieList(t, source: source(), favorites: favorites);
    await t.tap(add());
    await t.pumpAndSettle();
    expect(add(), findsOneWidget);
    expect(find.text("Couldn't save favorite. Try again."), findsOneWidget);
    expect(find.text('Added to favorites'), findsNothing);
  });

  testWidgets('a second tap while a save is pending is ignored', (t) async {
    final store = _SlowStore();
    await pumpMovieList(t, source: source(), favorites: store);
    await t.tap(add());
    await t.pump();
    await t.tap(remove());
    await t.pump();
    store.gate.complete();
    await t.pumpAndSettle();
    expect(remove(), findsOneWidget);
    expect(store.favorites, hasLength(1));
  });

  testWidgets('failed removal keeps the film favorited', (t) async {
    final favorites = FakeFavoritesStore([movieAt('Dune')])
      ..failOnToggle = true;
    await pumpMovieList(t, source: source(), favorites: favorites);
    await t.tap(remove());
    await t.pumpAndSettle();
    expect(remove(), findsOneWidget);
    expect(find.text("Couldn't save favorite. Try again."), findsOneWidget);
  });

  for (final entry in {
    'Light': AppThemes.light(),
    'Dark': AppThemes.dark(),
    'Neon': AppThemes.neon(),
  }.entries) {
    testWidgets('snackbar text is readable under ${entry.key}', (t) async {
      await pumpMovieList(t, source: source(), theme: entry.value);
      await t.tap(add());
      await t.pumpAndSettle();
      final theme = Theme.of(t.element(find.byType(SnackBar)));
      final bg =
          theme.snackBarTheme.backgroundColor ??
          theme.colorScheme.inverseSurface;
      final fg =
          theme.snackBarTheme.contentTextStyle?.color ??
          theme.colorScheme.onInverseSurface;
      expect(
        (bg.computeLuminance() - fg.computeLuminance()).abs(),
        greaterThan(0.3),
      );
    });
  }
}
