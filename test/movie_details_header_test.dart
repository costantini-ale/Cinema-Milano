import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';
import 'package:app/widgets/movie_details_header.dart';
import 'package:app/widgets/poster_card.dart';

Future<void> pumpHeader(
  WidgetTester tester,
  Movie movie, {
  String heroScope = '',
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MovieDetailsHeader(movie: movie, heroScope: heroScope),
        ),
      ),
    ),
  );
}

final longPlot = List.filled(60, 'plot').join(' ');

void main() {
  testWidgets('the frame owns the title, as a heading', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHeader(tester, Movie(title: 'Dune'));
    expect(find.text('Dune'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Dune')).flagsCollection.isHeader,
      isTrue,
    );
    handle.dispose();
  });

  testWidgets('poster takes about 38% of the frame, within 112-200px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpHeader(tester, Movie(title: 'Dune'));
    final w = tester.getSize(find.byKey(MovieDetailsHeader.posterKey)).width;
    expect(w, closeTo((360 - 44) * 0.38, 0.5));
    tester.view.physicalSize = const Size(2000, 800);
    await tester.pump();
    expect(tester.getSize(find.byKey(MovieDetailsHeader.posterKey)).width, 200);
  });

  testWidgets('heart and Letterboxd show in the frame when wired', (
    tester,
  ) async {
    var hearts = 0, opens = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MovieDetailsHeader(
              movie: Movie(title: 'Dune'),
              onToggleFavorite: () => hearts++,
              onOpenLetterboxd: () => opens++,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(FavoriteHeart));
    await tester.tap(find.byTooltip('View on Letterboxd'));
    expect([hearts, opens], [1, 1]);
  });

  testWidgets('header has no Letterboxd control', (tester) async {
    await pumpHeader(tester, Movie(title: 'Dune', tmdbId: 1));
    expect(find.byTooltip('View on Letterboxd'), findsNothing);
  });

  testWidgets('more/less target is at least 48px tall', (tester) async {
    await pumpHeader(tester, Movie(title: 'Dune', plot: longPlot));
    final h = tester.getSize(
      find.ancestor(of: find.text('more'), matching: find.byType(InkWell)),
    );
    expect(h.height, greaterThanOrEqualTo(48));
  });

  testWidgets('poster box size does not depend on the poster', (tester) async {
    await pumpHeader(tester, Movie(title: 'Dune'));
    final without = tester.getSize(find.byKey(MovieDetailsHeader.posterKey));
    await pumpHeader(
      tester,
      Movie(title: 'Dune', posterUrl: 'http://localhost/p.jpg'),
    );
    expect(tester.getSize(find.byKey(MovieDetailsHeader.posterKey)), without);
  });

  testWidgets('long plot is clamped and can be expanded', (tester) async {
    await pumpHeader(tester, Movie(title: 'Dune', plot: longPlot));
    final collapsed = tester.getSize(find.text(longPlot)).height;
    expect(find.text('more'), findsOneWidget);
    await tester.tap(find.text('more'));
    await tester.pump();
    expect(tester.getSize(find.text(longPlot)).height, greaterThan(collapsed));
    expect(find.text('less'), findsOneWidget);
  });

  testWidgets('short plot has no more control', (tester) async {
    await pumpHeader(tester, Movie(title: 'Dune', plot: 'Short.'));
    expect(find.text('more'), findsNothing);
  });

  testWidgets('poster hero tag matches the grid card', (tester) async {
    final movie = Movie(title: 'Dune');
    await pumpHeader(tester, movie, heroScope: 'nowShowing-3');
    final header = tester.widget<Hero>(find.byType(Hero));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 150,
            child: PosterCard(
              movie: movie,
              onTap: () {},
              heroScope: 'nowShowing-3',
            ),
          ),
        ),
      ),
    );
    expect(tester.widget<Hero>(find.byType(Hero)).tag, header.tag);
  });

  test('hero tags differ for duplicate titles in different tiles', () {
    final movie = Movie(title: 'Dune');
    expect(posterHeroTag(movie, 'a-0'), isNot(posterHeroTag(movie, 'a-1')));
  });

  testWidgets('favorite heart is labelled and a 48dp target', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: FavoriteHeart(isFavorite: false, onTap: () => taps++),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Add to favorites'), findsOneWidget);
    final size = tester.getSize(find.byType(FavoriteHeart));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await tester.tapAt(
      tester.getTopLeft(find.byType(FavoriteHeart)) + const Offset(2, 2),
    );
    expect(taps, 1);
    handle.dispose();
  });
}
