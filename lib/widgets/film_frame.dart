import 'package:flutter/material.dart';

/// 35mm film stock: the look shared by the poster strip and the details page.
/// The stock is black in every theme (the frame is a physical object, not a
/// themed surface), so text set on it uses [FilmStock] ink, not colorScheme.
abstract final class FilmStock {
  static const rail = 22.0;
  static const black = Color(0xFF000000);
  static const frameGray = Color(0xFF1A1A1A);
  static const holeGray = Color(0xFF3A3A3A);

  /// Ink on [frameGray]: ≥ 8:1 for both.
  static const ink = Color(0xFFEDEBE6);
  static const inkMuted = Color(0xFFB8B6B0);

  /// On black stock the holes must read as lighter than the film; on a light
  /// theme they punch through to the page.
  static Color holeColor(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? holeGray
        : theme.scaffoldBackgroundColor;
  }
}

/// One frame of film: black rails with sprocket holes down both sides around
/// a dark-gray window that holds [child]. With [height] null the frame wraps
/// its child.
class FilmFrame extends StatelessWidget {
  const FilmFrame({
    super.key,
    required this.child,
    this.height,
    this.seed = 0,
    this.gutter = 8,
    this.verticalPadding = 10,
    this.edge,
    this.holeOpacity,
  });

  final Widget child;
  final double? height;

  /// Repaint key for list frames whose holes must stay in phase.
  final int seed;

  /// Space between the rail and the content.
  final double gutter;
  final double verticalPadding;

  /// Optional outline around the whole frame (a theme's card border).
  final BorderSide? edge;

  /// Drives the sprocket holes' opacity (the details page fades them in after
  /// the poster has landed). Null: fully visible.
  final Animation<double>? holeOpacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _SprocketPainter(
          holeColor: FilmStock.holeColor(context),
          seed: seed,
          verticalPadding: verticalPadding,
          edge: edge,
          opacity: holeOpacity,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: FilmStock.rail + gutter,
            vertical: verticalPadding,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SprocketPainter extends CustomPainter {
  _SprocketPainter({
    required this.holeColor,
    required this.seed,
    required this.verticalPadding,
    this.edge,
    this.opacity,
  }) : super(repaint: opacity);

  final Color holeColor;
  final int seed;
  final double verticalPadding;
  final BorderSide? edge;
  final Animation<double>? opacity;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = FilmStock.black);
    // The frame window: dark gray between the black rails, black bars above
    // and below.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          FilmStock.rail,
          verticalPadding / 2,
          size.width - FilmStock.rail,
          size.height - verticalPadding / 2,
        ),
        const Radius.circular(12),
      ),
      Paint()..color = FilmStock.frameGray,
    );
    // Evenly spaced from the frame's own height, so the pitch is continuous
    // from one frame to the next.
    const pitch = 26.0;
    const holeW = 10.0;
    const holeH = 14.0;
    final holes = (size.height / pitch).floor().clamp(1, 1000);
    final step = size.height / holes;
    final paint = Paint()
      ..color = holeColor.withValues(
        alpha: holeColor.a * (opacity?.value ?? 1.0),
      );
    for (var i = 0; i < holes; i++) {
      final cy = step * (i + 0.5);
      for (final cx in [FilmStock.rail / 2, size.width - FilmStock.rail / 2]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, cy),
              width: holeW,
              height: holeH,
            ),
            const Radius.circular(2.5),
          ),
          paint,
        );
      }
    }
    if (edge case final e? when e.style != BorderStyle.none) {
      canvas.drawRect(
        (Offset.zero & size).deflate(e.width / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = e.width
          ..color = e.color,
      );
    }
  }

  @override
  bool shouldRepaint(_SprocketPainter old) =>
      old.holeColor != holeColor ||
      old.seed != seed ||
      old.edge != edge ||
      old.verticalPadding != verticalPadding ||
      old.opacity != opacity;
}

/// A short length of film laid horizontally, sprocket holes along the top and
/// bottom edges, with [child] riding between them. Holds the date selector,
/// so choosing a day reads as picking a frame off a contact sheet.
class FilmBand extends StatelessWidget {
  const FilmBand({super.key, required this.child});

  final Widget child;

  static const edge = 14.0;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BandPainter(FilmStock.holeColor(context)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: edge),
        child: child,
      ),
    );
  }
}

class _BandPainter extends CustomPainter {
  _BandPainter(this.holeColor);

  final Color holeColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = FilmStock.black);
    const pitch = 26.0;
    const holeW = 14.0;
    const holeH = 6.0;
    final holes = (size.width / pitch).floor().clamp(1, 1000);
    final step = size.width / holes;
    final paint = Paint()..color = holeColor;
    for (var i = 0; i < holes; i++) {
      final cx = step * (i + 0.5);
      for (final cy in [FilmBand.edge / 2, size.height - FilmBand.edge / 2]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, cy),
              width: holeW,
              height: holeH,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BandPainter old) => old.holeColor != holeColor;
}
