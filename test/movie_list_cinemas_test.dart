import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/services/filter_preferences_store.dart';
import 'package:app/theme/app_theme.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

// The test clock is 10 Mar 2026, 15:00.
FakeMovieSource _source() => FakeMovieSource(
  current: [
    movieAt('Dune', [
      cinemaOn('Anteo', '10/03/2026', ['18:00']),
    ]),
    movieAt('Heat', [
      cinemaOn('Mexico', '10/03/2026', ['20:00']),
    ]),
    movieAt('Alien', [
      cinemaOn('Colosseo', '10/03/2026', ['19:00']),
    ]),
  ],
  comingSoon: [
    movieAt('Tenet', [
      cinemaOn('Anteo', '20/03/2026', ['20:00']),
    ]),
    movieAt('Memento', [
      cinemaOn('Mexico', '20/03/2026', ['20:00']),
    ]),
  ],
);

Finder _control() => find.widgetWithText(ActionChip, 'Cinemas');
Finder _sheet() => find.byType(BottomSheet);
Finder _chip() => find.byType(InputChip);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(_control());
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String cinema) async {
  await tester.tap(find.descendant(of: _sheet(), matching: find.text(cinema)));
  await tester.pumpAndSettle();
}

Future<void> _dismiss(WidgetTester tester) async {
  await tester.tapAt(const Offset(200, 20)); // scrim
  await tester.pumpAndSettle();
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  // Story 21.
  testWidgets('a labelled Cinemas control opens a bottom sheet', (
    tester,
  ) async {
    await pumpMovieList(tester, source: _source());
    expect(_sheet(), findsNothing);
    await _open(tester);
    expect(_sheet(), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    for (final c in ['Anteo', 'Colosseo', 'Mexico']) {
      expect(
        find.descendant(of: _sheet(), matching: find.text(c)),
        findsOneWidget,
      );
    }
    expect(find.text('Clear'), findsOneWidget);
  });

  // Stories 22, 23, 24.
  testWidgets('badge and named chip appear, with correct plural', (
    tester,
  ) async {
    await pumpMovieList(tester, source: _source());
    expect(_chip(), findsNothing);
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);

    await _open(tester);
    await _pick(tester, 'Anteo');
    await _dismiss(tester);
    expect(_sheet(), findsNothing);
    expect(find.text('1 cinema: Anteo'), findsOneWidget);
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isTrue);
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );

    await _open(tester);
    await _pick(tester, 'Mexico');
    await _dismiss(tester);
    expect(find.text('2 cinemas: Anteo, Mexico'), findsOneWidget);
  });

  // Story 25.
  testWidgets('the chip clears the filter in one tap', (tester) async {
    await pumpMovieList(
      tester,
      source: _source(),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(selectedCinemas: {'Anteo'}),
      ),
    );
    expect(find.text('Heat'), findsNothing);
    await tester.tap(find.byTooltip('Clear cinema filter'));
    await tester.pumpAndSettle();
    expect(_chip(), findsNothing);
    expect(find.text('Heat'), findsOneWidget);
  });

  testWidgets('Clear in the sheet empties the selection', (tester) async {
    final prefs = FakeFilterPreferencesStore(
      const FilterPreferences(selectedCinemas: {'Anteo', 'Mexico'}),
    );
    await pumpMovieList(tester, source: _source(), preferences: prefs);
    await _open(tester);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(prefs.stored.selectedCinemas, isEmpty);
    expect(
      tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .every((t) => t.value == false),
      isTrue,
    );
  });

  // Story 26.
  testWidgets('the chip stays visible while the grid scrolls', (tester) async {
    final many = FakeMovieSource(
      current: [
        for (var i = 0; i < 30; i++)
          movieAt('Film $i', [
            cinemaOn('Anteo', '10/03/2026', ['21:00']),
          ]),
      ],
    );
    await pumpMovieList(
      tester,
      source: many,
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(selectedCinemas: {'Anteo'}),
      ),
    );
    final before = tester.getTopLeft(_chip());
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(find.text('Film 0'), findsNothing);
    // Only the collapsed tabs' height is gone; the chip itself stays on screen.
    final after = tester.getTopLeft(_chip());
    expect(after.dx, before.dx);
    expect(after.dy, lessThanOrEqualTo(before.dy));
    expect(find.byType(InputChip).hitTestable(), findsOneWidget);
  });

  // Story 19.
  testWidgets('selection persists across a rebuilt screen', (tester) async {
    final prefs = FakeFilterPreferencesStore();
    await pumpMovieList(tester, source: _source(), preferences: prefs);
    await _open(tester);
    await _pick(tester, 'Mexico');
    await _dismiss(tester);
    expect(prefs.stored.selectedCinemas, {'Mexico'});

    await tester.pumpWidget(const SizedBox());
    await pumpMovieList(tester, source: _source(), preferences: prefs);
    expect(find.text('1 cinema: Mexico'), findsOneWidget);
    expect(find.text('Heat'), findsOneWidget);
    expect(find.text('Dune'), findsNothing);
  });

  // Story 28.
  testWidgets('applies to both tabs and says so', (tester) async {
    await pumpMovieList(
      tester,
      source: _source(),
      preferences: FakeFilterPreferencesStore(
        const FilterPreferences(selectedCinemas: {'Anteo'}),
      ),
    );
    await tester.tap(find.text('Coming Soon'));
    await tester.pumpAndSettle();
    expect(find.text('Tenet'), findsOneWidget);
    expect(find.text('Memento'), findsNothing);
    expect(_chip(), findsOneWidget);

    await _open(tester);
    expect(find.text('Applies to Now Showing and Coming Soon'), findsOneWidget);
  });

  testWidgets('control is disabled while no cinemas are known', (tester) async {
    await pumpMovieList(tester, source: FakeMovieSource());
    expect(tester.widget<ActionChip>(_control()).onPressed, isNull);
  });

  testWidgets('cinemas of the other tab are listed too', (tester) async {
    final source = FakeMovieSource(
      current: [
        movieAt('Dune', [
          cinemaOn('Anteo', '10/03/2026', ['18:00']),
        ]),
      ],
      comingSoon: [
        movieAt('Tenet', [
          cinemaOn('Mexico', '20/03/2026', ['20:00']),
        ]),
      ],
    );
    await pumpMovieList(tester, source: source);
    await _open(tester);
    expect(
      find.descendant(of: _sheet(), matching: find.text('Mexico')),
      findsOneWidget,
    );
  });

  group('styling', () {
    final themes = {
      'Light': AppThemes.light(),
      'Dark': AppThemes.dark(),
      'Neon': AppThemes.neon(),
    };
    for (final e in themes.entries) {
      testWidgets('${e.key}: chip and control text are readable', (
        tester,
      ) async {
        await pumpMovieList(
          tester,
          theme: e.value,
          source: _source(),
          preferences: FakeFilterPreferencesStore(
            const FilterPreferences(selectedCinemas: {'Anteo'}),
          ),
        );
        final surface = e.value.colorScheme.surface;
        for (final label in ['1 cinema: Anteo', 'Cinemas']) {
          final style = DefaultTextStyle.of(
            tester.element(find.text(label)),
          ).style.merge(tester.widget<Text>(find.text(label)).style);
          expect(
            _contrast(style.color!, surface),
            greaterThanOrEqualTo(4.5),
            reason: '${e.key} $label',
          );
        }
        await _open(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
