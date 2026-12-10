import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/services/filter_preferences_store.dart';
import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/poster_card.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

// The test clock is 10 Mar 2026, 15:00.
Finder _card(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(PosterCard));

String _cinemas(WidgetTester t, String title) => t
    .widget<Text>(
      find.descendant(
        of: _card(title),
        matching: find.byKey(PosterCard.subtitleKey),
      ),
    )
    .data!;

String? _times(WidgetTester t, String title) {
  final f = find.descendant(
    of: _card(title),
    matching: find.byKey(PosterCard.detailKey),
  );
  return f.evaluate().isEmpty ? null : t.widget<Text>(f).data;
}

void main() {
  // Stories 11, 13.
  testWidgets('card lists only cinemas on the selected date, with times', (
    tester,
  ) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', ['18:00', '20:00']),
            cinemaOn('Mexico', '11/03/2026', ['19:00']),
          ]),
        ],
      ),
    );

    expect(_cinemas(tester, 'Dune'), 'Anteo');
    expect(_times(tester, 'Dune'), '18:00 · 20:00');
  });

  // Stories 13, 14 and the injected clock.
  testWidgets('past times on Today are dropped and extras become +N', (
    tester,
  ) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', [
              '12:00',
              '14:59',
              '15:00',
              '18:00',
              '21:00',
              '23:00',
            ]),
          ]),
        ],
      ),
    );

    expect(_times(tester, 'Dune'), '15:00 · 18:00 +2');
  });

  testWidgets('a late show that already started is not upcoming', (
    tester,
  ) async {
    await pumpMovieList(
      tester,
      now: DateTime(2026, 3, 10, 22, 0),
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', ['21:30']),
          ]),
          movieAt('Heat', [
            cinemaOn('Anteo', '10/03/2026', ['23:00']),
          ]),
        ],
      ),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(lateShowsOnly: true),
      ),
    );

    expect(find.text('Dune'), findsNothing);
    expect(_times(tester, 'Heat'), '23:00');
  });

  testWidgets('only a past showing at the chosen cinema hides the film', (
    tester,
  ) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', ['12:00']),
            cinemaOn('Mexico', '11/03/2026', ['19:00']),
          ]),
        ],
      ),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(selectedCinemas: {'Mexico'}),
      ),
    );

    expect(find.text('Dune'), findsNothing);
    expect(find.text('Nothing showing today at Mexico'), findsOneWidget);
  });

  testWidgets('a film with nothing left today is not listed', (tester) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', ['12:00']),
          ]),
        ],
      ),
    );

    expect(find.text('Dune'), findsNothing);
    expect(find.text('No more showings today'), findsNothing);
    expect(find.text('Nothing showing today'), findsOneWidget);
  });

  // Story 11: a later day shows all its times, none are "past".
  testWidgets('a future date keeps early times', (tester) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '11/03/2026', ['10:00', '12:00']),
          ]),
        ],
      ),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(selectedDate: '2026-03-11'),
      ),
    );

    expect(_times(tester, 'Dune'), '10:00 · 12:00');
  });

  // Story 12.
  testWidgets('card shows only the selected cinemas', (tester) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', ['18:00']),
            cinemaOn('Mexico', '10/03/2026', ['17:00']),
          ]),
        ],
      ),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(selectedCinemas: {'Mexico'}),
      ),
    );

    expect(_cinemas(tester, 'Dune'), 'Mexico');
    expect(_times(tester, 'Dune'), '17:00');
  });

  testWidgets('many cinemas collapse to a count', (tester) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', ['18:00']),
            cinemaOn('Mexico', '10/03/2026', ['17:00']),
            cinemaOn('Colosseo', '10/03/2026', ['19:00']),
          ]),
        ],
      ),
    );

    expect(_cinemas(tester, 'Dune'), '3 cinemas');
    expect(_times(tester, 'Dune'), '17:00 · 18:00 +1');
  });

  // Story 15.
  testWidgets('late-show filter keeps only late times and their cinemas', (
    tester,
  ) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', ['18:00', '21:30']),
            cinemaOn('Mexico', '10/03/2026', ['20:00']),
          ]),
        ],
      ),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(lateShowsOnly: true),
      ),
    );

    expect(_cinemas(tester, 'Dune'), 'Anteo');
    expect(_times(tester, 'Dune'), '21:30');
  });

  testWidgets('All dates shows the next time with its day', (tester) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '11/03/2026', ['20:00', '22:00']),
            cinemaOn('Mexico', '12/03/2026', ['19:00']),
          ]),
        ],
      ),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(allDates: true),
      ),
    );

    expect(_cinemas(tester, 'Dune'), 'Anteo, Mexico');
    expect(_times(tester, 'Dune'), 'Tomorrow 20:00 +2');
  });

  testWidgets('Coming Soon cards list cinemas under the cinema filter only', (
    tester,
  ) async {
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        comingSoon: [
          movieAt('Tenet', [
            cinemaOn('Anteo', '20/03/2026', ['20:00']),
            cinemaOn('Mexico', '20/03/2026', ['20:00']),
          ]),
        ],
      ),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(selectedCinemas: {'Mexico'}),
      ),
    );
    await tester.tap(find.text('Coming Soon'));
    await tester.pumpAndSettle();

    expect(_cinemas(tester, 'Tenet'), 'Mexico');
    expect(_times(tester, 'Tenet'), isNull);
  });

  // Story 45.
  testWidgets('card announces title, cinemas and next time as one node', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', ['18:00', '20:00']),
            cinemaOn('Mexico', '10/03/2026', ['19:00']),
            cinemaOn('Colosseo', '10/03/2026', ['21:00']),
          ]),
        ],
      ),
    );

    expect(
      find.bySemanticsLabel(
        'Dune, at Anteo, Mexico, Colosseo, next showtime 18:00',
      ),
      findsOneWidget,
    );
    // The favorite heart stays its own control.
    expect(find.bySemanticsLabel('Add to favorites'), findsOneWidget);
    handle.dispose();
  });

  // Story 16.
  final themes = {
    'Light': AppThemes.light(),
    'Dark': AppThemes.dark(),
    'Neon': AppThemes.neon(),
  };
  for (final entry in themes.entries) {
    testWidgets('times line uses theme roles with contrast in ${entry.key}', (
      tester,
    ) async {
      final theme = entry.value;
      await pumpMovieList(
        tester,
        theme: theme,
        source: FakeMovieSource(
          current: [
            movieAt('Dune', [
              cinemaOn('Anteo', '10/03/2026', ['18:00']),
            ]),
          ],
        ),
      );
      final times = tester.widget<Text>(find.byKey(PosterCard.detailKey));
      final bg = theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow;
      expect(times.style!.color, theme.colorScheme.onSurface);
      expect(_contrast(times.style!.color!, bg), greaterThanOrEqualTo(4.5));
      final inTree = Theme.of(tester.element(find.byKey(PosterCard.detailKey)));
      expect(times.style!.fontSize, inTree.textTheme.bodySmall!.fontSize);
    });
  }
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
