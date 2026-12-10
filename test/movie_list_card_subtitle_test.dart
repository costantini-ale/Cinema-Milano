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

// Cards no longer name the cinemas; that lives on the details screen.
void _expectNoCinemaLine(String title) => expect(
  find.descendant(
    of: _card(title),
    matching: find.byKey(PosterCard.subtitleKey),
  ),
  findsNothing,
);

String? _times(WidgetTester t, String title) {
  final f = find.descendant(
    of: _card(title),
    matching: find.byKey(PosterCard.detailKey),
  );
  return f.evaluate().isEmpty ? null : t.widget<Text>(f).data;
}

void main() {
  // Stories 11, 13.
  testWidgets('card shows the times on the selected date, not the cinemas', (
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

    _expectNoCinemaLine('Dune');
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

    _expectNoCinemaLine('Dune');
    expect(_times(tester, 'Dune'), '17:00');
  });

  testWidgets('many cinemas still show no cinema line', (tester) async {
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

    _expectNoCinemaLine('Dune');
    expect(_times(tester, 'Dune'), '17:00 · 18:00 +1');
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

    _expectNoCinemaLine('Dune');
    expect(_times(tester, 'Dune'), 'Tomorrow 20:00 +2');
  });

  testWidgets('Coming Soon cards show no cinema line', (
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

    _expectNoCinemaLine('Tenet');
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
      // The times sit over the poster on a dark scrim, whatever the theme.
      const scrim = Color(0xFF1A1A1A);
      expect(times.style!.color, Colors.white);
      expect(_contrast(times.style!.color!, scrim), greaterThanOrEqualTo(4.5));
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
