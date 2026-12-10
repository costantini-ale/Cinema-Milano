import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';
import 'package:app/widgets/movie_details_header.dart';
import 'package:app/widgets/poster_card.dart';

Future<void> pumpHeader(WidgetTester tester, Movie movie) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MovieDetailsHeader(movie: movie, onLaunchUrl: (_) {}),
        ),
      ),
    ),
  );
}

final longPlot = List.filled(60, 'plot').join(' ');

void main() {
  testWidgets('shows the title in the body', (tester) async {
    await pumpHeader(tester, Movie(title: 'Dune'));
    expect(find.text('Dune'), findsOneWidget);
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

  testWidgets('Letterboxd button stays put with or without credits', (
    tester,
  ) async {
    await pumpHeader(tester, Movie(title: 'Dune', tmdbId: 1));
    final bare = tester.getTopLeft(find.byTooltip('View on Letterboxd'));
    await pumpHeader(
      tester,
      Movie(title: 'Dune', tmdbId: 1, director: 'D', cast: 'A, B'),
    );
    expect(tester.getTopLeft(find.byTooltip('View on Letterboxd')), bare);
  });

  testWidgets('poster hero tag matches the grid card', (tester) async {
    final movie = Movie(title: 'Dune');
    await pumpHeader(tester, movie);
    final header = tester.widget<Hero>(find.byType(Hero));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 300,
            child: PosterCard(movie: movie, onTap: () {}),
          ),
        ),
      ),
    );
    expect(tester.widget<Hero>(find.byType(Hero)).tag, header.tag);
  });
}
