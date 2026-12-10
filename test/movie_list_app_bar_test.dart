import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/theme/app_theme.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

FakeMovieSource _source({int count = 3}) => FakeMovieSource(
  current: [
    for (var i = 0; i < count; i++)
      movieAt('Film ${i.toString().padLeft(2, '0')}', [
        cinemaOn('Anteo', '10/03/2026', ['21:00']),
      ]),
  ],
  comingSoon: [movieAt('Tenet')],
);

void main() {
  final themes = {
    'Light': AppThemes.light(),
    'Dark': AppThemes.dark(),
    'Neon': AppThemes.neon(),
  };

  for (final e in themes.entries) {
    testWidgets('${e.key}: app bar is titled CineMilano, Neon-only Courier', (
      tester,
    ) async {
      await pumpMovieList(tester, source: _source(), theme: e.value);
      final title = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('CineMilano'),
      );
      expect(title, findsOneWidget);
      expect(find.text('Movies'), findsNothing);
      final style =
          tester.widget<Text>(title).style ??
          DefaultTextStyle.of(tester.element(title)).style;
      if (e.key == 'Neon') {
        expect(style.fontFamily, 'Courier');
      } else {
        expect(style.fontFamily, isNot('Courier'));
      }
    });
  }

  testWidgets('tabs are text-only (story 10)', (tester) async {
    await pumpMovieList(tester, source: _source());
    final tabs = find.descendant(
      of: find.byType(TabBar),
      matching: find.byType(Icon),
    );
    expect(tabs, findsNothing);
    expect(find.text('Now Showing'), findsOneWidget);
    expect(find.text('Coming Soon'), findsOneWidget);
  });

  testWidgets('header height is identical on both tabs (story 5)', (
    tester,
  ) async {
    await pumpMovieList(tester, source: _source());
    double headerBottom() => tester.getBottomLeft(find.byType(TabBar)).dy;
    final appBarHeight = tester.getSize(find.byType(AppBar)).height;
    final before = headerBottom();
    await tester.tap(find.text('Coming Soon'));
    await tester.pumpAndSettle();
    expect(headerBottom(), before);
    expect(tester.getSize(find.byType(AppBar)).height, appBarHeight);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('no overflow at text scale $scale (story 6)', (tester) async {
      await pumpMovieList(tester, source: _source(), textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tabs collapse on scroll down and return on scroll up', (
    tester,
  ) async {
    await pumpMovieList(tester, source: _source(count: 30));
    expect(
      find.widgetWithText(Tab, 'Now Showing').hitTestable(),
      findsOneWidget,
    );
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(find.text('Film 00'), findsNothing);
    expect(find.widgetWithText(Tab, 'Now Showing').hitTestable(), findsNothing);
    // Scrolling back up brings the tabs straight back.
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, 100),
    );
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(Tab, 'Now Showing').hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('every app bar action has a tooltip (story 44)', (tester) async {
    await pumpMovieList(tester, source: _source());
    for (final label in ['Search', 'Refresh', 'Favorites', 'Settings']) {
      expect(find.byTooltip(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('search expands from the app bar and filters', (tester) async {
    await pumpMovieList(tester, source: _source());
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Film 01');
    await tester.pumpAndSettle();
    expect(find.byType(CustomScrollView), findsOneWidget);
    expect(find.widgetWithText(CustomScrollView, 'Film 01'), findsOneWidget);
    expect(find.text('Film 00'), findsNothing);

    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('CineMilano'), findsOneWidget);
    expect(find.text('Film 00'), findsOneWidget);
  });
}
