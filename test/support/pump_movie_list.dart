import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/screens/movie_list_screen.dart';
import 'package:app/services/theme_service.dart';

import 'fakes.dart';

/// Pumps [MovieListScreen] with fake collaborators and settles. The clock
/// defaults to 10 Mar 2026, 15:00.
Future<void> pumpMovieList(
  WidgetTester tester, {
  FakeMovieSource? source,
  FakeFavoritesStore? favorites,
  FakeFilterPreferencesStore? preferences,
  DateTime? now,
  Size size = const Size(400, 800),
  double textScale = 1,
  ThemeData? theme,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: MovieListScreen(
        themeController: ThemeController(),
        movieSource: source ?? FakeMovieSource(),
        favoritesStore: favorites ?? FakeFavoritesStore(),
        filterPreferencesStore: preferences ?? FakeFilterPreferencesStore(),
        now: () => now ?? DateTime(2026, 3, 10, 15, 0),
      ),
    ),
  );
  settle ? await tester.pumpAndSettle() : await tester.pump();
}
