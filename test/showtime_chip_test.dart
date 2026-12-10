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

  testWidgets('tap on a bookable chip books directly without a sheet', (
    tester,
  ) async {
    var booked = 0;
    await pumpChip(tester, onBook: () => booked++);
    await tester.tap(find.text('20:30'));
    await tester.pumpAndSettle();
    expect(booked, 1);
    expect(find.text('Add to calendar'), findsNothing);
  });

  testWidgets('long-press opens a sheet with Book and Add to calendar', (
    tester,
  ) async {
    await pumpChip(tester, onBook: () {});
    await tester.longPress(find.text('20:30'));
    await tester.pumpAndSettle();
    expect(find.text('Book'), findsOneWidget);
    expect(find.text('Add to calendar'), findsOneWidget);
    expect(find.text('No booking link'), findsNothing);
  });

  testWidgets('Book in the sheet runs the callback and closes the sheet', (
    tester,
  ) async {
    var booked = 0;
    await pumpChip(tester, onBook: () => booked++);
    await tester.longPress(find.text('20:30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    expect(booked, 1);
    expect(find.text('Add to calendar'), findsNothing);
  });

  testWidgets('Add to calendar runs its callback', (tester) async {
    var added = 0;
    await pumpChip(tester, onBook: () {}, onAddToCalendar: () => added++);
    await tester.longPress(find.text('20:30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to calendar'));
    await tester.pumpAndSettle();
    expect(added, 1);
  });

  testWidgets('no-link chip is flat; tap opens sheet with note, no Book', (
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
    expect(find.text('No booking link'), findsOneWidget);
    expect(find.text('Add to calendar'), findsOneWidget);
  });

  testWidgets('no-link chip opens the sheet on long-press', (tester) async {
    await pumpChip(tester);
    await tester.longPress(find.text('20:30'));
    await tester.pumpAndSettle();
    expect(find.text('Book'), findsNothing);
    expect(find.text('No booking link'), findsOneWidget);
    expect(find.text('Add to calendar'), findsOneWidget);
  });

  testWidgets('chips expose bookable / not-bookable semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpChip(tester, onBook: () {});
    expect(find.bySemanticsLabel('20:30, bookable'), findsOneWidget);
    await pumpChip(tester);
    expect(find.bySemanticsLabel('20:30, no booking link'), findsOneWidget);
    handle.dispose();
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
