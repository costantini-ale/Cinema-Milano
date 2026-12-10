import 'dart:io';

import 'package:app/theme/app_theme.dart';
import 'package:app/widgets/showtime_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Neon theme', () {
    final neon = AppThemes.neon();

    test('cards are framed in cyan with a cyan glow', () {
      final card = neon.cardTheme;
      final shape = card.shape! as RoundedRectangleBorder;
      expect(shape.side.color, NeonColors.cyan);
      expect(card.shadowColor!.toARGB32() & 0x00FFFFFF, 0x0000FFFF);
    });

    test('chips are framed in cyan with a cyan glow', () {
      final chip = neon.chipTheme;
      expect(chip.side?.color, NeonColors.cyan);
      expect(chip.shadowColor!.toARGB32() & 0x00FFFFFF, 0x0000FFFF);
      expect(chip.elevation, greaterThan(0));
    });

    test('snack bar actions are pink', () {
      expect(neon.snackBarTheme.actionTextColor, NeonColors.pink);
    });
  });

  group('Light and Dark carry no Neon-only styling', () {
    for (final theme in [AppThemes.light(), AppThemes.dark()]) {
      test('${theme.brightness} chips and snack bars are stock', () {
        expect(theme.chipTheme.side, isNull);
        expect(theme.chipTheme.shadowColor, isNull);
        expect(theme.snackBarTheme.actionTextColor, isNull);
        expect(theme.cardTheme.shadowColor, isNull);
        expect(theme.iconButtonTheme.style, isNull);
      });
    }
  });

  testWidgets('showtime chip falls through to the Neon chip theme', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemes.neon(),
        home: Scaffold(
          body: ShowtimeChip(
            time: '20:30',
            onBook: () {},
            onAddToCalendar: () {},
          ),
        ),
      ),
    );
    expect(tester.widget<Chip>(find.byType(Chip)).side, isNull);
    final ctx = tester.element(find.byType(Chip));
    expect(Theme.of(ctx).chipTheme.side?.color, NeonColors.cyan);
  });

  testWidgets('disabled showtime chip does not glow in Neon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemes.neon(),
        home: Scaffold(
          body: ShowtimeChip(time: '20:30', onAddToCalendar: () {}),
        ),
      ),
    );
    final chip = tester.widget<Chip>(find.byType(Chip));
    expect(chip.elevation, 0);
    expect(chip.shadowColor, Colors.transparent);
  });

  test(
    'Neon icon buttons (Letterboxd) press in a cyan glow via theme data',
    () {
      final style = AppThemes.neon().iconButtonTheme.style!;
      final overlay = style.overlayColor!.resolve({WidgetState.pressed})!;
      expect(
        overlay.toARGB32() & 0x00FFFFFF,
        NeonColors.cyan.toARGB32() & 0x00FFFFFF,
      );
    },
  );

  for (final e in {
    'Light': AppThemes.light(),
    'Dark': AppThemes.dark(),
    'Neon': AppThemes.neon(),
  }.entries) {
    testWidgets('${e.key}: sheet Book action uses the primary role', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: e.value,
          home: Scaffold(
            body: ShowtimeChip(
              time: '20:30',
              onBook: () {},
              onAddToCalendar: () {},
            ),
          ),
        ),
      );
      await tester.longPress(find.text('20:30'));
      await tester.pumpAndSettle();
      final tile = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Book'),
      );
      final primary = e.value.colorScheme.primary;
      expect(tile.iconColor, primary);
      expect(tile.textColor, primary);
      if (e.key == 'Neon') expect(primary, NeonColors.pink);
    });
  }

  test('Neon segmented toggle is pink when selected', () {
    final style = AppThemes.neon().segmentedButtonTheme.style!;
    expect(
      style.foregroundColor!.resolve({WidgetState.selected}),
      NeonColors.pink,
    );
    expect(AppThemes.light().segmentedButtonTheme.style, isNull);
  });

  test('details screen has no literal Colors.* usage', () {
    final src = File(
      'lib/screens/cinema_availability_screen.dart',
    ).readAsStringSync();
    expect(RegExp(r'\bColors\.').hasMatch(src), isFalse);
  });
}
