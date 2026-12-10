import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';
import 'package:app/screens/cinema_availability_screen.dart';

Future<void> pumpDetails(WidgetTester tester, Movie movie) {
  return tester.pumpWidget(
    MaterialApp(
      home: CinemaAvailabilityScreen(
        movieAvailability: MovieAvailability(movie: movie, cinemas: []),
      ),
    ),
  );
}

void main() {
  testWidgets('shows View on Letterboxd when the movie has a TMDB id', (
    tester,
  ) async {
    await pumpDetails(tester, Movie(title: 'Dune', cast: 'A, B', tmdbId: 1));
    expect(find.byTooltip('View on Letterboxd'), findsOneWidget);
  });

  testWidgets('hides View on Letterboxd without a TMDB id', (tester) async {
    await pumpDetails(tester, Movie(title: 'Dune', cast: 'A, B'));
    expect(find.byTooltip('View on Letterboxd'), findsNothing);
  });
}
