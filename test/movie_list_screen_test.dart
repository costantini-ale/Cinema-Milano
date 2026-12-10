import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';
import 'support/pump_movie_list.dart';

void main() {
  testWidgets('shows the movie grid from the injected source', (tester) async {
    final source = FakeMovieSource(
      current: [
        movieAt('Dune', [
          cinemaOn('Anteo', '10/03/2026', ['21:00']),
        ]),
        movieAt('Heat', [
          cinemaOn('Mexico', '10/03/2026', ['20:00']),
        ]),
      ],
      comingSoon: [movieAt('Tenet')],
    );
    await pumpMovieList(tester, source: source);

    expect(find.text('Dune'), findsOneWidget);
    expect(find.text('Heat'), findsOneWidget);
    expect(find.text('Tenet'), findsNothing); // other tab
    expect(source.currentCalls, 1);
  });

  testWidgets('favorite hearts come from the injected store', (tester) async {
    final dune = movieAt('Dune', [
      cinemaOn('Anteo', '10/03/2026', ['21:00']),
    ]);
    await pumpMovieList(
      tester,
      source: FakeMovieSource(current: [dune]),
      favorites: FakeFavoritesStore([dune]),
    );
    expect(find.byIcon(Icons.favorite_border), findsNothing);
  });
}
