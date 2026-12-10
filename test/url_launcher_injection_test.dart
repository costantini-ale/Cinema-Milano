import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/foundation.dart';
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
    expect(launched, ['https://book.example/1']);
    expect(find.textContaining("Couldn't open"), findsNothing);
  });

  testWidgets('long-press opens the sheet with Book and Add to calendar', (
    tester,
  ) async {
    final launched = <String>[];
    await _pump(tester, (url) async {
      launched.add(url);
      return true;
    });
    await tester.longPress(find.text('21:00'));
    await tester.pumpAndSettle();
    expect(launched, isEmpty);
    expect(find.text('Book'), findsOneWidget);
    expect(find.text('Add to calendar'), findsOneWidget);
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    expect(launched, ['https://book.example/1']);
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
    expect(
      find.textContaining("Couldn't open the booking page"),
      findsOneWidget,
    );
  });

  group('calendar', () {
    Future<void> pumpCal(
      WidgetTester tester, {
      required Future<bool> Function(Event) adder,
      Future<bool> Function(DateTime)? opener,
    }) {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      return tester.pumpWidget(
        MaterialApp(
          home: CinemaAvailabilityScreen(
            now: DateTime(2026, 3, 10, 15, 0),
            urlLauncher: (_) async => true,
            calendarAdder: adder,
            calendarOpener: opener,
            movieAvailability: MovieAvailability(
              movie: Movie(title: 'Dune'),
              cinemas: [
                CinemaAvailability(
                  cinemaName: 'Anteo',
                  date: '10/03/2026',
                  showtimes: [ShowTime(time: '21:00')],
                ),
              ],
            ),
          ),
        ),
      );
    }

    Future<void> addViaSheet(WidgetTester tester) async {
      await tester.tap(find.text('21:00'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to calendar'));
      await tester.pumpAndSettle();
    }

    testWidgets('success snackbar has an Open action that opens the event', (
      tester,
    ) async {
      final opened = <DateTime>[];
      await pumpCal(
        tester,
        adder: (_) async => true,
        opener: (when) async {
          opened.add(when);
          return true;
        },
      );
      await addViaSheet(tester);
      expect(find.textContaining('Added to calendar'), findsOneWidget);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(opened, [DateTime(2026, 3, 10, 21, 0)]);
    });

    testWidgets('Open action failure shows a calendar snackbar', (
      tester,
    ) async {
      await pumpCal(
        tester,
        adder: (_) async => true,
        opener: (_) async => false,
      );
      await addViaSheet(tester);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.textContaining("Couldn't open the calendar"), findsOneWidget);
    });

    testWidgets('no Open action when the calendar cannot be opened', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      // Without an injected opener, only Android can open the calendar.
      await pumpCal(tester, adder: (_) async => true);
      await addViaSheet(tester);
      expect(find.textContaining('Added to calendar'), findsOneWidget);
      expect(find.text('Open'), findsNothing);
    });

    testWidgets('calendar failures say what went wrong', (tester) async {
      await pumpCal(tester, adder: (_) async => false);
      await addViaSheet(tester);
      expect(
        find.textContaining('no calendar app accepted the event'),
        findsOneWidget,
      );
    });
  });
}
