import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/widgets/showtime_chip.dart';

Future<void> pumpChip(
  WidgetTester tester, {
  VoidCallback? onBook,
  VoidCallback? onAddToCalendar,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: ShowtimeChip(
            time: '20:30',
            onBook: onBook,
            onAddToCalendar: onAddToCalendar ?? () {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('has no calendar icon', (tester) async {
    await pumpChip(tester, onBook: () {});
    expect(find.byIcon(Icons.calendar_today), findsNothing);
  });

  testWidgets('tap opens a sheet with Book and Add to calendar', (
    tester,
  ) async {
    await pumpChip(tester, onBook: () {});
    await tester.tap(find.text('20:30'));
    await tester.pumpAndSettle();
    expect(find.text('Book'), findsOneWidget);
    expect(find.text('Add to calendar'), findsOneWidget);
  });

  testWidgets('Book runs the booking callback and closes the sheet', (
    tester,
  ) async {
    var booked = 0;
    await pumpChip(tester, onBook: () => booked++);
    await tester.tap(find.text('20:30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    expect(booked, 1);
    expect(find.text('Add to calendar'), findsNothing);
  });

  testWidgets('Add to calendar runs its callback', (tester) async {
    var added = 0;
    await pumpChip(tester, onBook: () {}, onAddToCalendar: () => added++);
    await tester.tap(find.text('20:30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to calendar'));
    await tester.pumpAndSettle();
    expect(added, 1);
  });

  testWidgets('chip without a booking URL is disabled and sheet omits Book', (
    tester,
  ) async {
    await pumpChip(tester);
    expect(
      find.byKey(const ValueKey('showtime-chip-disabled')),
      findsOneWidget,
    );
    await tester.tap(find.text('20:30'));
    await tester.pumpAndSettle();
    expect(find.text('Book'), findsNothing);
    expect(find.text('Add to calendar'), findsOneWidget);
  });

  testWidgets('chip with a booking URL is not marked disabled', (tester) async {
    await pumpChip(tester, onBook: () {});
    expect(find.byKey(const ValueKey('showtime-chip-disabled')), findsNothing);
  });

  testWidgets('touch target is at least 48dp', (tester) async {
    await pumpChip(tester, onBook: () {});
    final size = tester.getSize(find.byType(ShowtimeChip));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
  });
}
