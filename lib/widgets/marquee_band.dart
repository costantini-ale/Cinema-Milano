import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A theatre marquee: a black board with a row of lamps along its top and
/// bottom edge, for the one section that is about tonight. Like the film
/// stock, the board is a physical object and stays black in every theme; only
/// the lamp color follows the theme (ticket gold, or Neon's yellow).
class MarqueeBand extends StatelessWidget {
  const MarqueeBand({super.key, required this.child});

  final Widget child;

  static const lampRow = 16.0;

  /// Lit lamps and the text set on the board.
  static Color lampColor(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.secondary
        : DarkColors.gold;
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(child: _LampRow(color: lampColor(context))),
          child,
          ExcludeSemantics(child: _LampRow(color: lampColor(context))),
        ],
      ),
    );
  }
}

class _LampRow extends StatelessWidget {
  const _LampRow({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MarqueeBand.lampRow,
    child: CustomPaint(painter: _LampPainter(color)),
  );
}

class _LampPainter extends CustomPainter {
  _LampPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const pitch = 20.0;
    final count = (size.width / pitch).floor().clamp(1, 1000);
    final step = size.width / count;
    final glow = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    final lit = Paint()..color = color;
    // Every other lamp burns a little lower, so the row reads as a chase
    // frozen mid-step rather than a dotted rule.
    final low = Paint()..color = color.withValues(alpha: 0.55);
    for (var i = 0; i < count; i++) {
      final c = Offset(step * (i + 0.5), size.height / 2);
      final bright = i.isEven;
      if (bright) canvas.drawCircle(c, 4.5, glow);
      canvas.drawCircle(c, 2.5, bright ? lit : low);
    }
  }

  @override
  bool shouldRepaint(_LampPainter old) => old.color != color;
}
