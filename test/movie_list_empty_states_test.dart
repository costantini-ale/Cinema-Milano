import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/services/filter_preferences_store.dart';
import 'package:app/theme/app_theme.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

// The test clock is 10 Mar 2026, 15:00 (a Tuesday).
FakeMovieSource _source() => FakeMovieSource(
  current: [
    movieAt('Dune', [
      cinemaOn('Anteo', '10/03/2026', ['18:00']),
    ]),
    movieAt('Heat', [
      cinemaOn('Mexico', '11/03/2026', ['20:00']),
    ]),
  ],
  comingSoon: [
    movieAt('Tenet', [
      cinemaOn('Anteo', '20/03/2026', ['20:00']),
    ]),
  ],
);

FakeMovieSource _onlyTomorrow() => FakeMovieSource(
  current: [
    movieAt('Heat', [
      cinemaOn('Mexico', '11/03/2026', ['20:00']),
    ]),
  ],
);

/// Search, tabs, date chips, late-show chip and the Cinemas control.
void _expectControlsOnScreen() {
  expect(find.byTooltip('Search'), findsOneWidget);
  expect(find.text('Now Showing'), findsOneWidget);
  expect(find.text('Coming Soon'), findsOneWidget);
  expect(find.widgetWithText(ChoiceChip, 'All dates'), findsOneWidget);
  expect(find.widgetWithText(FilterChip, 'From 21:30'), findsOneWidget);
  expect(find.widgetWithText(ActionChip, 'Cinemas'), findsOneWidget);
}

Future<void> _search(WidgetTester tester, String query) async {
  await tester.tap(find.byTooltip('Search'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), query);
  await tester.pumpAndSettle();
}

void main() {
  // Stories 29, 30, 31: date.
  testWidgets('a day with no films names the date and Clear filters recovers', (
    tester,
  ) async {
    await pumpMovieList(tester, source: _onlyTomorrow());

    expect(find.text('Nothing showing today'), findsOneWidget);
    _expectControlsOnScreen();

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Heat'), findsOneWidget);
    expect(find.text('Clear filters'), findsNothing);
  });

  testWidgets('a later date is named with its label', (tester) async {
    await pumpMovieList(
      tester,
      source: _source(),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(selectedDate: '2026-03-12'),
      ),
    );
    expect(find.text('Nothing showing on Thu 12 Mar'), findsOneWidget);
  });

  // Stories 29, 30: late show.
  testWidgets('late show names the time and the date', (tester) async {
    final prefs = FakeFilterPreferencesStore(
      const FilterPreferences(selectedDate: '2026-03-11', lateShowsOnly: true),
    );
    await pumpMovieList(tester, source: _source(), preferences: prefs);

    expect(find.text('Nothing after 21:30 tomorrow'), findsOneWidget);
    _expectControlsOnScreen();

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(find.byType(FilterChip)).selected, false);
    expect(find.text('Dune'), findsOneWidget);
    expect(prefs.stored.lateShowsOnly, isFalse);
    expect(prefs.stored.allDates, isTrue);
  });

  testWidgets('late show across all dates', (tester) async {
    await pumpMovieList(
      tester,
      source: _source(),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(allDates: true, lateShowsOnly: true),
      ),
    );
    expect(find.text('Nothing after 21:30'), findsOneWidget);
  });

  // Stories 29, 30: cinema.
  testWidgets('cinema names the cinemas and Clear filters clears them', (
    tester,
  ) async {
    final prefs = FakeFilterPreferencesStore(
      const FilterPreferences(selectedCinemas: {'Mexico'}),
    );
    await pumpMovieList(tester, source: _source(), preferences: prefs);

    // Mexico has Heat, but not today.
    expect(find.text('Nothing showing today at Mexico'), findsOneWidget);
    _expectControlsOnScreen();

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Dune'), findsOneWidget);
    expect(prefs.stored.selectedCinemas, isEmpty);
  });

  testWidgets('a cinema with no films at all is the cause', (tester) async {
    await pumpMovieList(
      tester,
      source: _source(),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(selectedCinemas: {'Colosseo', 'Beltrade'}),
      ),
    );
    expect(find.text('Nothing showing at Beltrade, Colosseo'), findsOneWidget);
  });

  // Stories 29, 32: search.
  testWidgets('search names the query and Clear Search restores results', (
    tester,
  ) async {
    await pumpMovieList(tester, source: _source());
    await _search(tester, 'zzz');

    expect(find.text('No films match “zzz”'), findsOneWidget);
    expect(find.text('Clear filters'), findsNothing);
    expect(find.widgetWithText(ChoiceChip, 'All dates'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'From 21:30'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Cinemas'), findsOneWidget);
    expect(find.text('Now Showing'), findsOneWidget);

    await tester.tap(find.text('Clear Search'));
    await tester.pumpAndSettle();
    expect(find.text('Dune'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  // Story 33.
  testWidgets('Coming Soon with no data says so', (tester) async {
    await pumpMovieList(tester, source: _onlyTomorrow());
    await tester.tap(find.text('Coming Soon'));
    await tester.pumpAndSettle();

    expect(find.text('No upcoming films listed yet'), findsOneWidget);
    expect(find.text('Clear filters'), findsNothing);
    _expectControlsOnScreen();
  });

  testWidgets('Coming Soon explains a cinema filter and clears it', (
    tester,
  ) async {
    final prefs = FakeFilterPreferencesStore(
      const FilterPreferences(selectedCinemas: {'Mexico'}),
    );
    await pumpMovieList(tester, source: _source(), preferences: prefs);
    await tester.tap(find.text('Coming Soon'));
    await tester.pumpAndSettle();

    expect(find.text('No upcoming films at Mexico'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Tenet'), findsOneWidget);
    // The date choice belongs to Now Showing and is left alone.
    expect(prefs.stored.allDates, isFalse);
  });

  testWidgets('Coming Soon explains a search', (tester) async {
    await pumpMovieList(tester, source: _source());
    await tester.tap(find.text('Coming Soon'));
    await tester.pumpAndSettle();
    await _search(tester, 'zzz');

    expect(find.text('No upcoming films match “zzz”'), findsOneWidget);
    await tester.tap(find.text('Clear Search'));
    await tester.pumpAndSettle();
    expect(find.text('Tenet'), findsOneWidget);
  });

  // Story 31: both tabs empty.
  testWidgets('with nothing anywhere, the controls remain', (tester) async {
    await pumpMovieList(tester, source: FakeMovieSource());
    expect(find.text('No films showing right now'), findsOneWidget);
    _expectControlsOnScreen();
    await tester.tap(find.text('Coming Soon'));
    await tester.pumpAndSettle();
    expect(find.text('No upcoming films listed yet'), findsOneWidget);
    _expectControlsOnScreen();
  });

  testWidgets('an empty state still pulls to refresh', (tester) async {
    final source = FakeMovieSource();
    await pumpMovieList(tester, source: source);
    final calls = source.currentCalls;
    await tester.fling(
      find.text('No films showing right now'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(source.currentCalls, calls + 1);
  });

  for (final (name, theme) in [
    ('Light', AppThemes.light()),
    ('Dark', AppThemes.dark()),
    ('Neon', AppThemes.neon()),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('$name at ${scale}x: message uses theme roles, no overflow', (
        tester,
      ) async {
        await pumpMovieList(
          tester,
          source: _onlyTomorrow(),
          theme: theme,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);

        final scheme = theme.colorScheme;
        final message = find.text('Nothing showing today');
        final style = DefaultTextStyle.of(
          tester.element(message),
        ).style.merge(tester.widget<Text>(message).style);
        expect(style.color, scheme.onSurface);
        final icon = tester.widget<Icon>(
          find.byIcon(Icons.event_busy_outlined),
        );
        expect(icon.color, scheme.onSurfaceVariant);
      });
    }
  }
}
