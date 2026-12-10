import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/movie.dart';
import 'package:app/screens/cinema_availability_screen.dart';

Future<void> _pump(
  WidgetTester tester,
  Future<bool> Function(String url) launcher,
) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      home: CinemaAvailabilityScreen(
        now: DateTime(2026, 3, 10, 15, 0),
        urlLauncher: launcher,
        movieAvailability: MovieAvailability(
          movie: Movie(title: 'Dune'),
          cinemas: [
            CinemaAvailability(
              cinemaName: 'Anteo',
              date: '10/03/2026',
              showtimes: [
                ShowTime(time: '21:00', bookingUrl: 'https://book.example/1'),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('tapping a bookable showtime launches its URL via the launcher', (
    tester,
  ) async {
    final launched = <String>[];
    await _pump(tester, (url) async {
      launched.add(url);
      return true;
    });
    await tester.tap(find.text('21:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    expect(launched, ['https://book.example/1']);
    expect(find.text("Couldn't open the link."), findsNothing);
  });

  testWidgets('day and view mode persist after an external launch returns', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(null);
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CinemaAvailabilityScreen(
          now: DateTime(2026, 3, 10, 15, 0),
          urlLauncher: (_) async => true,
          movieAvailability: MovieAvailability(
            movie: Movie(title: 'Dune'),
            cinemas: [
              CinemaAvailability(
                cinemaName: 'Anteo',
                date: '10/03/2026',
                showtimes: [ShowTime(time: '21:00')],
              ),
              CinemaAvailability(
                cinemaName: 'Mexico',
                date: '14/03/2026',
                showtimes: [
                  ShowTime(time: '18:15', bookingUrl: 'https://book.example/2'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Sat 14 Mar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('18:15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    // Still on the selected day, by-date view.
    expect(find.text('Mexico'), findsOneWidget);
    expect(find.text('Anteo'), findsNothing);

    await tester.tap(find.text('By cinema'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('By date'));
    await tester.pumpAndSettle();
    expect(find.text('Mexico'), findsOneWidget);
  });

  testWidgets('shows a snackbar when the launcher reports failure', (
    tester,
  ) async {
    await _pump(tester, (url) async => false);
    await tester.tap(find.text('21:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't open the link."), findsOneWidget);
  });
}
