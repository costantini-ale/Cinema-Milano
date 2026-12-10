import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/services/filter_preferences_store.dart';
import 'package:app/theme/app_theme.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

// The test clock is 10 Mar 2026, 15:00.
FakeMovieSource _source() => FakeMovieSource(
  current: [
    movieAt('Dune', [
      cinemaOn('Anteo', '10/03/2026', ['18:00', '22:00']),
    ]),
    movieAt('Heat', [
      cinemaOn('Mexico', '11/03/2026', ['20:00']),
    ]),
    movieAt('Alien', [
      cinemaOn('Anteo', '10/03/2026', ['19:00']),
      cinemaOn('Anteo', '11/03/2026', ['23:00']),
    ]),
  ],
  comingSoon: [movieAt('Tenet')],
);

Finder _chip(String label) => find.widgetWithText(ChoiceChip, label);
Finder _late() => find.widgetWithText(FilterChip, 'From 21:30');

bool _selected(WidgetTester t, String label) =>
    t.widget<ChoiceChip>(_chip(label)).selected;

void main() {
  tearDown(() => Intl.defaultLocale = null);

  testWidgets('no default filters flash before saved ones load', (
    tester,
  ) async {
    final prefs = FakeFilterPreferencesStore(
      const FilterPreferences(allDates: true),
    )..loadGate = Completer<void>();
    await pumpMovieList(
      tester,
      source: _source(),
      preferences: prefs,
      settle: false,
    );
    await tester.pump();

    expect(find.text('Dune'), findsNothing);
    expect(_chip('Today'), findsNothing);
    expect(find.byKey(const ValueKey('skeleton-nowShowing')), findsOneWidget);

    prefs.loadGate!.complete();
    await tester.pumpAndSettle();
    expect(_selected(tester, 'All dates'), isTrue);
    expect(find.text('Heat'), findsOneWidget);
  });

  // Story 18.
  testWidgets('opens on Today', (tester) async {
    await pumpMovieList(tester, source: _source());

    expect(_selected(tester, 'Today'), isTrue);
    expect(find.text('Dune'), findsOneWidget);
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('Heat'), findsNothing);
  });

  // Stories 18, 20.
  testWidgets('choices survive a rebuilt screen', (tester) async {
    final prefs = FakeFilterPreferencesStore();
    await pumpMovieList(tester, source: _source(), preferences: prefs);
    await tester.ensureVisible(_chip('Tomorrow'));
    await tester.tap(_chip('Tomorrow'));
    await tester.pumpAndSettle();
    await tester.tap(_late());
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await pumpMovieList(tester, source: _source(), preferences: prefs);

    expect(_selected(tester, 'Tomorrow'), isTrue);
    expect(tester.widget<FilterChip>(_late()).selected, isTrue);
    expect(find.text('Alien'), findsOneWidget); // 23:00 tomorrow
    expect(find.text('Heat'), findsNothing); // 20:00 is not late
  });

  // Story 18.
  testWidgets('a persisted past date falls back to Today', (tester) async {
    final prefs = FakeFilterPreferencesStore(
      const FilterPreferences(selectedDate: '2026-03-01'),
    );
    await pumpMovieList(tester, source: _source(), preferences: prefs);

    expect(_selected(tester, 'Today'), isTrue);
    expect(find.text('Dune'), findsOneWidget);
  });

  // Story 20.
  testWidgets('"All dates" shows every date and is remembered', (tester) async {
    final prefs = FakeFilterPreferencesStore();
    await pumpMovieList(tester, source: _source(), preferences: prefs);
    await tester.tap(_chip('All dates'));
    await tester.pumpAndSettle();
    expect(find.text('Heat'), findsOneWidget);
    expect(find.text('Dune'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpMovieList(tester, source: _source(), preferences: prefs);
    expect(_selected(tester, 'All dates'), isTrue);
    expect(find.text('Heat'), findsOneWidget);
  });

  // Story 27.
  testWidgets('date and late-show controls are inert on Coming Soon', (
    tester,
  ) async {
    final prefs = FakeFilterPreferencesStore();
    await pumpMovieList(tester, source: _source(), preferences: prefs);
    await tester.tap(find.text('Coming Soon'));
    await tester.pumpAndSettle();

    expect(find.text('Tenet'), findsOneWidget);
    expect(tester.widget<ChoiceChip>(_chip('Tomorrow')).onSelected, isNull);
    expect(tester.widget<FilterChip>(_late()).onSelected, isNull);
    await tester.tap(_chip('Tomorrow'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(prefs.stored.selectedDate, isNull);
  });

  // Stories 5, 27: the row does not change size between tabs.
  testWidgets('filter row stays put between tabs', (tester) async {
    await pumpMovieList(tester, source: _source());
    final before = tester.getRect(_chip('Today'));
    await tester.tap(find.text('Coming Soon'));
    await tester.pumpAndSettle();
    expect(tester.getRect(_chip('Today')), before);
  });

  // Story 26: the row stays on screen while the grid scrolls.
  testWidgets('filter row is pinned while scrolling', (tester) async {
    final many = [
      for (var i = 0; i < 30; i++)
        movieAt('Film $i', [
          cinemaOn('Anteo', '10/03/2026', ['18:00']),
        ]),
    ];
    await pumpMovieList(tester, source: FakeMovieSource(current: many));
    final before = tester.getRect(_chip('Today'));
    await tester.drag(find.byType(GridView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.getRect(_chip('Today')), before);
  });

  // Story 50.
  testWidgets('labels follow the device locale', (tester) async {
    await initializeDateFormatting('it');
    Intl.defaultLocale = 'it';
    await pumpMovieList(
      tester,
      source: FakeMovieSource(
        current: [
          movieAt('Dune', [
            cinemaOn('Anteo', '10/03/2026', ['18:00']),
            cinemaOn('Anteo', '11/03/2026', ['18:00']),
            cinemaOn('Anteo', '14/03/2026', ['18:00']),
          ]),
        ],
      ),
    );

    expect(_chip('Oggi'), findsOneWidget);
    expect(_chip('Domani'), findsOneWidget);
    expect(
      _chip(DateFormat('EEE d MMM', 'it').format(DateTime(2026, 3, 14))),
      findsOneWidget,
    );
    expect(_chip('Today'), findsNothing);
  });

  // Stories 46, 51.
  testWidgets('chips announce selected state and have 48dp targets', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpMovieList(tester, source: _source());

    expect(
      tester.getSemantics(_chip('Today')),
      containsSemantics(
        label: 'Today',
        isSelected: true,
        hasSelectedState: true,
      ),
    );
    expect(
      tester.getSemantics(_chip('Tomorrow')),
      containsSemantics(
        label: 'Tomorrow',
        isSelected: false,
        hasSelectedState: true,
      ),
    );
    for (final f in [_chip('Today'), _chip('All dates'), _late()]) {
      expect(tester.getSize(f).height, greaterThanOrEqualTo(48));
    }
    handle.dispose();
  });

  // Stories 6, 53 under every theme.
  for (final (name, theme) in [
    ('Light', AppThemes.light()),
    ('Dark', AppThemes.dark()),
    ('Neon', AppThemes.neon()),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('$name at ${scale}x: filter row lays out, selection shown', (
        tester,
      ) async {
        await pumpMovieList(
          tester,
          source: _source(),
          theme: theme,
          textScale: scale,
          preferences: FakeFilterPreferencesStore(
            const FilterPreferences(
              lateShowsOnly: true,
              selectedCinemas: {'Anteo'},
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(_selected(tester, 'Today'), isTrue);
        expect(tester.widget<FilterChip>(_late()).selected, isTrue);
      });
    }
  }

  group('SharedPreferencesFilterPreferencesStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('starts with defaults', () async {
      final loaded = await SharedPreferencesFilterPreferencesStore().load();
      expect(loaded.selectedCinemas, isEmpty);
      expect(loaded.lateShowsOnly, isFalse);
      expect(loaded.selectedDate, isNull);
      expect(loaded.allDates, isFalse);
    });

    test('round-trips every choice, including cinemas', () async {
      await SharedPreferencesFilterPreferencesStore().save(
        const FilterPreferences(
          selectedCinemas: {'Anteo', 'Mexico'},
          lateShowsOnly: true,
          selectedDate: '2026-03-11',
          allDates: true,
        ),
      );
      final loaded = await SharedPreferencesFilterPreferencesStore().load();
      expect(loaded.selectedCinemas, {'Anteo', 'Mexico'});
      expect(loaded.lateShowsOnly, isTrue);
      expect(loaded.selectedDate, '2026-03-11');
      expect(loaded.allDates, isTrue);
    });
  });
}
