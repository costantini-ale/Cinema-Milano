import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/screens/movie_list_screen.dart';
import 'package:app/services/filter_preferences_store.dart';
import 'package:app/services/tonight_at_anteo.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

const _anteo = anteoCinemaName;

List<String> _titles(List<TonightAtAnteo> l) => [
  for (final t in l) t.availability.movie.title,
];

void main() {
  final now = DateTime(2026, 3, 10, 15, 0);

  group('tonightAtAnteo', () {
    test('keeps only today, from 21:30, at Anteo Palazzo del Cinema', () {
      final result = tonightAtAnteo([
        movieAt('Late', [
          cinemaOn(_anteo, '10/03/2026', ['19:00', '21:30', '23:10']),
        ]),
        movieAt('Early', [
          cinemaOn(_anteo, '10/03/2026', ['21:15']),
        ]),
        movieAt('Tomorrow', [
          cinemaOn(_anteo, '11/03/2026', ['22:00']),
        ]),
        movieAt('Elsewhere', [
          cinemaOn('Beltrade', '10/03/2026', ['22:00']),
        ]),
      ], now: now);

      expect(_titles(result), ['Late']);
      expect(result.single.times, ['21:30', '23:10']);
    });

    test('drops shows that already started and orders by first show', () {
      final result = tonightAtAnteo([
        movieAt('B', [
          cinemaOn(_anteo, '10/03/2026', ['22:45']),
        ]),
        movieAt('Started', [
          cinemaOn(_anteo, '10/03/2026', ['21:30']),
        ]),
        movieAt('A', [
          cinemaOn(_anteo, '10/03/2026', ['21:40']),
        ]),
      ], now: DateTime(2026, 3, 10, 21, 35));

      expect(_titles(result), ['A', 'B']);
    });
  });

  group('section on Now Showing', () {
    final source = FakeMovieSource(
      current: [
        movieAt('Dune', [
          cinemaOn(_anteo, '10/03/2026', ['18:00', '21:45']),
        ]),
        movieAt('Heat', [
          cinemaOn('Beltrade', '10/03/2026', ['22:00']),
        ]),
      ],
    );

    testWidgets('shows tonight\'s late Anteo films above the grid', (
      tester,
    ) async {
      await pumpMovieList(tester, source: source);

      expect(find.text('Tonight at Anteo'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(tonightListKey),
          matching: find.text('Dune'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(tonightListKey),
          matching: find.text('Heat'),
        ),
        findsNothing,
      );
      expect(find.text('21:45'), findsWidgets);
    });

    testWidgets('has no late-show filter chip any more', (tester) async {
      await pumpMovieList(tester, source: source);
      expect(find.widgetWithText(FilterChip, 'From 21:30'), findsNothing);
    });

    testWidgets('is hidden when the cinema filter excludes Anteo', (
      tester,
    ) async {
      await pumpMovieList(
        tester,
        source: source,
        preferences: FakeFilterPreferencesStore(
          const FilterPreferences(selectedCinemas: {'Beltrade'}),
        ),
      );
      expect(find.byKey(tonightHeaderKey), findsNothing);
    });

    testWidgets('is hidden when nothing late is left tonight', (tester) async {
      await pumpMovieList(
        tester,
        source: source,
        now: DateTime(2026, 3, 10, 23, 30),
      );
      expect(find.byKey(tonightHeaderKey), findsNothing);
    });

    testWidgets('is not on Coming Soon', (tester) async {
      await pumpMovieList(tester, source: source);
      await tester.tap(find.text('Coming Soon'));
      await tester.pumpAndSettle();
      expect(find.byKey(tonightHeaderKey), findsNothing);
    });
  });
}
