import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/models/movie.dart';
import 'package:app/screens/cinema_availability_screen.dart';
import 'package:app/services/favorites_service.dart';

Future<void> _pump(WidgetTester tester, {required bool withShowtimes}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: CinemaAvailabilityScreen(
        now: DateTime(2026, 3, 10, 15, 0),
        movieAvailability: MovieAvailability(
          movie: Movie(title: 'Dune'),
          cinemas: withShowtimes
              ? [
                  CinemaAvailability(
                    cinemaName: 'Anteo',
                    date: '10/03/2026',
                    showtimes: [ShowTime(time: '21:00')],
                  ),
                ]
              : [],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Finder add() => find.bySemanticsLabel('Add to favorites');
  Finder remove() => find.bySemanticsLabel('Remove from favorites');

  testWidgets('app bar heart toggles and flips its label', (tester) async {
    await _pump(tester, withShowtimes: true);
    expect(add(), findsOneWidget);
    await tester.tap(add());
    await tester.pumpAndSettle();
    expect(remove(), findsOneWidget);
    await tester.tap(remove());
    await tester.pumpAndSettle();
    expect(add(), findsOneWidget);
  });

  testWidgets('favorite persists when the film is reopened', (tester) async {
    await _pump(tester, withShowtimes: true);
    await tester.tap(add());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, withShowtimes: true);
    expect(remove(), findsOneWidget);
  });

  testWidgets('empty state Alert me favorites the film and confirms', (
    tester,
  ) async {
    await _pump(tester, withShowtimes: false);
    expect(find.text('Alert me'), findsOneWidget);
    await tester.tap(find.text('Alert me'));
    await tester.pumpAndSettle();
    expect(find.text('Alert me'), findsNothing);
    expect(find.textContaining("We'll notify you"), findsOneWidget);
    expect(remove(), findsOneWidget);
  });

  testWidgets('heart and Alert me stay in sync', (tester) async {
    await _pump(tester, withShowtimes: false);
    await tester.tap(add());
    await tester.pumpAndSettle();
    expect(find.textContaining("We'll notify you"), findsOneWidget);
    expect(find.text('Turn off'), findsNothing);
    await tester.tap(remove());
    await tester.pumpAndSettle();
    expect(find.text('Alert me'), findsOneWidget);
    expect(add(), findsOneWidget);
  });

  testWidgets('no Alert me when the film has showtimes', (tester) async {
    await _pump(tester, withShowtimes: true);
    expect(find.text('Alert me'), findsNothing);
  });

  testWidgets('heart saves favoriteSource, not the filtered view', (
    tester,
  ) async {
    CinemaAvailability a(String t) => CinemaAvailability(
      cinemaName: 'Anteo',
      date: '10/03/2026',
      showtimes: [ShowTime(time: t)],
    );
    final movie = Movie(title: 'Dune');
    await tester.pumpWidget(
      MaterialApp(
        home: CinemaAvailabilityScreen(
          now: DateTime(2026, 3, 10, 15, 0),
          movieAvailability: MovieAvailability(
            movie: movie,
            cinemas: [a('23:00')],
          ),
          favoriteSource: MovieAvailability(
            movie: movie,
            cinemas: [a('18:00'), a('23:00')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(add());
    await tester.pumpAndSettle();
    final saved = (await FavoritesService().getFavorites()).single;
    expect(saved.cinemas, hasLength(2));
  });
}
