import 'package:flutter/material.dart';

import 'film_frame.dart';
import 'poster_card.dart';

/// Poster grid laid out as a strip of 35mm film: each row of posters is one
/// frame, with black borders and sprocket holes down both sides. Rows are
/// built lazily, so the strip scrolls with the list and holes stay in phase
/// across frames.
class FilmStripSliver extends StatelessWidget {
  const FilmStripSliver({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.subtitleLines = 2,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final int subtitleLines;

  static const _rail = FilmStock.rail;
  static const _gutter = 8.0;
  static const _framePadding = 10.0;

  @override
  Widget build(BuildContext context) {
    final delegate =
        PosterCard.gridDelegateOf(context, subtitleLines: subtitleLines)
            as PosterGridDelegate;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final inner = constraints.crossAxisExtent - _rail * 2 - _gutter * 2;
        final count =
            ((inner + _gutter) / (delegate.maxCrossAxisExtent + _gutter))
                .ceil()
                .clamp(1, 1000);
        final width = (inner - _gutter * (count - 1)) / count;
        final cardHeight =
            width / PosterCard.posterAspectRatio + delegate.textBlockHeight;
        final rows = (itemCount / count).ceil();
        return SliverList.builder(
          itemCount: rows,
          itemBuilder: (context, row) {
            return FilmFrame(
              seed: row,
              height: cardHeight + _framePadding * 2,
              child: Row(
                children: [
                  for (var i = 0; i < count; i++) ...[
                    if (i > 0) const SizedBox(width: _gutter),
                    SizedBox(
                      width: width,
                      height: cardHeight,
                      child: row * count + i < itemCount
                          ? itemBuilder(context, row * count + i)
                          : null,
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}
