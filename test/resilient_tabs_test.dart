import 'dart:async';

import 'package:app/models/movie.dart';
import 'package:app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

final _themes = {
  'Light': AppThemes.light(),
  'Dark': AppThemes.dark(),
  'Neon': AppThemes.neon(),
};

List<MovieAvailability> _many(String prefix, int n) => [
  for (var i = 0; i < n; i++)
    movieAt('$prefix $i', [
      cinemaOn('Anteo', '10/03/2026', ['21:00']),
    ]),
];

const _skeleton = ValueKey('skeleton-nowShowing');

void main() {
  final dune = movieAt('Dune', [
    cinemaOn('Anteo', '10/03/2026', ['21:00']),
  ]);
  final tenet = movieAt('Tenet');

  group('first load (story 41)', () {
    testWidgets('shows poster skeletons, not a spinner, until data arrives', (
      tester,
    ) async {
      final gate = Completer<void>();
      final source = FakeMovieSource(current: [dune], comingSoon: [tenet])
        ..currentGate = gate;
      await pumpMovieList(tester, source: source, settle: false);
      expect(find.byKey(_skeleton), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Dune'), findsNothing);
      // The tabs are on screen while loading.
      expect(find.text('Coming Soon'), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(_skeleton), findsNothing);
      expect(find.text('Dune'), findsOneWidget);
    });

    for (final entry in _themes.entries) {
      testWidgets('skeleton uses the ${entry.key} surface role', (
        tester,
      ) async {
        final source = FakeMovieSource(current: [dune])
          ..currentGate = Completer<void>();
        await pumpMovieList(
          tester,
          source: source,
          theme: entry.value,
          settle: false,
        );
        final box = tester.widget<ColoredBox>(
          find
              .descendant(
                of: find.byKey(_skeleton),
                matching: find.byType(ColoredBox),
              )
              .first,
        );
        expect(box.color, entry.value.colorScheme.surfaceContainerHighest);
      });
    }
  });

  group('per-tab errors (stories 34-37)', () {
    testWidgets('a failing tab shows plain language and Retry while the other '
        'tab works', (tester) async {
      final source = FakeMovieSource(
        current: [dune],
        comingSoon: [tenet],
        currentError: Exception('SocketException: boom 10.0.0.1'),
      );
      await pumpMovieList(tester, source: source);

      expect(find.textContaining("Couldn't load"), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      expect(find.textContaining('boom'), findsNothing);
      // Header stays.
      expect(find.text('Now Showing'), findsOneWidget);

      await tester.tap(find.text('Coming Soon'));
      await tester.pumpAndSettle();
      expect(find.text('Tenet'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('Coming Soon failing leaves Now Showing usable', (
      tester,
    ) async {
      final source = FakeMovieSource(
        current: [dune],
        comingSoonError: Exception('nope'),
      );
      await pumpMovieList(tester, source: source);
      expect(find.text('Dune'), findsOneWidget);
      await tester.tap(find.text('Coming Soon'));
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);
      expect(find.textContaining('nope'), findsNothing);
    });

    testWidgets('Retry reloads only that tab and recovers it', (tester) async {
      final source = FakeMovieSource(
        current: [dune],
        comingSoon: [tenet],
        currentError: Exception('boom'),
      );
      await pumpMovieList(tester, source: source);

      source.currentError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Dune'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(source.currentCalls, 2);
      expect(source.comingSoonCalls, 1);
    });

    for (final entry in _themes.entries) {
      testWidgets('error message follows the ${entry.key} theme', (
        tester,
      ) async {
        final source = FakeMovieSource(currentError: Exception('x'));
        await pumpMovieList(tester, source: source, theme: entry.value);
        final finder = find.textContaining("Couldn't load");
        final color = DefaultTextStyle.of(tester.element(finder)).style.color;
        final style = tester.widget<Text>(finder).style;
        expect(style?.color ?? color, entry.value.colorScheme.onSurface);
      });
    }
  });

  group('refresh (stories 38-40)', () {
    testWidgets('app bar refresh keeps films and scroll position', (
      tester,
    ) async {
      final source = FakeMovieSource(current: _many('Film', 40));
      await pumpMovieList(tester, source: source);

      final scrollable = find.byType(Scrollable).last;
      await tester.drag(scrollable, const Offset(0, -900));
      await tester.pumpAndSettle();
      double offset() =>
          tester.state<ScrollableState>(scrollable).position.pixels;
      final before = offset();
      expect(before, greaterThan(500));

      final gate = Completer<void>();
      source.currentGate = gate;
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(source.currentCalls, 2);
      expect(find.byKey(_skeleton), findsNothing);
      expect(find.byType(CustomScrollView), findsOneWidget);
      expect(offset(), before);

      gate.complete();
      await tester.pumpAndSettle();
      expect(offset(), before);
    });

    testWidgets('pull-to-refresh keeps old films visible while loading', (
      tester,
    ) async {
      final source = FakeMovieSource(current: [dune]);
      await pumpMovieList(tester, source: source);

      final gate = Completer<void>();
      source.currentGate = gate;
      source.current = [
        dune,
        movieAt('Heat', [
          cinemaOn('Mexico', '10/03/2026', ['20:00']),
        ]),
      ];
      await tester.fling(find.text('Dune'), const Offset(0, 400), 1000);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(source.currentCalls, 2);
      expect(find.text('Dune'), findsOneWidget);
      expect(find.byType(RefreshProgressIndicator), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Heat'), findsOneWidget);
    });

    testWidgets('a failed refresh keeps the films and says so', (tester) async {
      final source = FakeMovieSource(current: [dune]);
      await pumpMovieList(tester, source: source);

      source.currentError = Exception('boom');
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();

      expect(find.text('Dune'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(find.textContaining("Couldn't refresh"), findsOneWidget);
      expect(find.textContaining('boom'), findsNothing);
    });

    testWidgets('refresh keeps the search query', (tester) async {
      final source = FakeMovieSource(
        current: [
          dune,
          movieAt('Heat', [
            cinemaOn('Mexico', '10/03/2026', ['20:00']),
          ]),
        ],
      );
      await pumpMovieList(tester, source: source);
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Dun');
      await tester.pump();
      await tester.fling(find.text('Dune'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(source.currentCalls, 2);
      expect(find.text('Dune'), findsOneWidget);
      expect(find.text('Heat'), findsNothing);
    });
  });
}
