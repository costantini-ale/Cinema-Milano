import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/models/movie.dart';
import 'package:app/screens/favorites_screen.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/poster_card.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

FakeMovieSource _source({int count = 12, String? posterUrl}) => FakeMovieSource(
  current: [
    for (var i = 0; i < count; i++)
      MovieAvailability(
        movie: Movie(title: 'Film $i', posterUrl: posterUrl),
        cinemas: [
          cinemaOn('Anteo', '10/03/2026', ['21:00']),
        ],
      ),
  ],
);

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  // Story 1.
  testWidgets('poster area is 2:3', (tester) async {
    await pumpMovieList(tester, source: _source());
    final size = tester.getSize(find.byKey(PosterCard.posterAreaKey).first);
    expect(size.width / size.height, closeTo(2 / 3, 0.01));
  });

  // Story 2.
  testWidgets('tablet width shows more columns than phone width', (
    tester,
  ) async {
    int columns() => {
      for (final e in find.byType(PosterCard).evaluate())
        tester.getTopLeft(find.byWidget(e.widget)).dx.round(),
    }.length;

    await pumpMovieList(tester, source: _source(), size: const Size(400, 800));
    final phone = columns();
    await pumpMovieList(tester, source: _source(), size: const Size(1000, 800));
    final tablet = columns();
    expect(phone, greaterThanOrEqualTo(2));
    expect(tablet, greaterThan(phone));
    expect(
      tester.getSize(find.byType(PosterCard).first).width,
      lessThanOrEqualTo(180),
    );
  });

  // Story 17: tile text block grows with the system font size.
  testWidgets('tiles do not overflow at 2.0 text scale', (tester) async {
    await pumpMovieList(tester, source: _source(), textScale: 2);
    expect(tester.takeException(), isNull);
  });

  // Story 42.
  testWidgets('movie without a poster shows the placeholder', (tester) async {
    await pumpMovieList(tester, source: _source(count: 1));
    expect(find.byKey(PosterCard.placeholderKey), findsOneWidget);
  });

  testWidgets('failed poster download shows the placeholder', (tester) async {
    await pumpMovieList(
      tester,
      source: _source(count: 1, posterUrl: 'https://invalid.test/p.jpg'),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(PosterCard.placeholderKey), findsOneWidget);
  });

  // Story 43.
  testWidgets('posters load through the on-disk cache', (tester) async {
    await pumpMovieList(
      tester,
      source: _source(count: 1, posterUrl: 'https://invalid.test/p.jpg'),
    );
    expect(find.byKey(PosterCard.cachedPosterKey), findsOneWidget);
  });

  // Stories 16, 17.
  final themes = {
    'Light': AppThemes.light(),
    'Dark': AppThemes.dark(),
    'Neon': AppThemes.neon(),
  };
  for (final entry in themes.entries) {
    testWidgets('tile text is legible over the poster scrim in '
        '${entry.key}', (tester) async {
      final theme = entry.value;
      await pumpMovieList(tester, source: _source(count: 1), theme: theme);
      final sub = tester.widget<Text>(find.byKey(PosterCard.detailKey));
      final title = tester.widget<Text>(find.text('Film 0'));
      // Text sits over the poster on a dark scrim, whatever the theme.
      const scrim = Color(0xFF1A1A1A);
      final subColor = Color.alphaBlend(sub.style!.color!, scrim);
      expect(_contrast(subColor, scrim), greaterThanOrEqualTo(4.5));
      expect(title.style!.color, Colors.white);
      final inTree = Theme.of(
        tester.element(find.byKey(PosterCard.detailKey)),
      );
      expect(sub.style!.fontSize, inTree.textTheme.bodySmall!.fontSize);
      expect(title.style!.fontSize, inTree.textTheme.titleSmall!.fontSize);
    });
  }

  testWidgets('favorites screen renders the shared tile', (tester) async {
    final dune = movieAt('Dune', [
      cinemaOn('Anteo', '10/03/2026', ['21:00']),
    ]);
    SharedPreferences.setMockInitialValues({
      'favorite_movies': jsonEncode([dune.toJson()]),
    });
    await tester.pumpWidget(const MaterialApp(home: FavoritesScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(PosterCard), findsOneWidget);
    expect(find.text('Dune'), findsOneWidget);
    expect(find.byKey(PosterCard.placeholderKey), findsOneWidget);
  });
}
