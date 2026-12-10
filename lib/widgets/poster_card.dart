import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../models/movie.dart';
import '../theme/app_theme.dart';

/// Hero tag shared by the grid poster and the details header. [scope] must be
/// unique per tile on screen (e.g. list key + index) so duplicate titles never
/// collide; pass the same value to the details screen.
Object posterHeroTag(Movie movie, [String scope = '']) =>
    'poster-$scope-${movie.title}';

/// Poster tile used in the movie and favorites grids: poster on top, title
/// (and optional subtitle) below, with slots for overlays in the top corners.
class PosterCard extends StatelessWidget {
  const PosterCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.subtitle,
    this.detail,
    this.semanticLabel,
    this.topLeft,
    this.topRight,
    this.heroScope = '',
  });

  final Movie movie;
  final VoidCallback onTap;

  /// Secondary line under the title, e.g. the cinemas.
  final String? subtitle;

  /// Third line, e.g. the next showtimes. Stronger than [subtitle] because
  /// times are what the viewer is after.
  final String? detail;

  /// Merged screen-reader label for the whole tile; defaults to the title.
  final String? semanticLabel;

  /// Overlay in the top-left corner (e.g. a [FavoriteHeart]).
  final Widget? topLeft;

  /// Overlay in the top-right corner (e.g. an [EventBadge]).
  final Widget? topRight;

  /// Makes the poster's Hero tag unique per tile; see [posterHeroTag].
  final String heroScope;

  /// Keys for the tile's parts, so tests can find them.
  static const posterAreaKey = ValueKey('poster-area');
  static const placeholderKey = ValueKey('poster-placeholder');
  static const cachedPosterKey = ValueKey('poster-cached');
  static const subtitleKey = ValueKey('poster-subtitle');
  static const detailKey = ValueKey('poster-detail');

  /// Poster artwork is 2:3 (width:height).
  static const posterAspectRatio = 2 / 3;

  /// Grid delegate shared by every poster grid: tiles up to ~180dp wide, so
  /// tablets get more columns, with room under the poster for the title and
  /// [subtitleLines] of secondary text at the current text scale.
  static SliverGridDelegate gridDelegateOf(
    BuildContext context, {
    int subtitleLines = 2,
  }) {
    final theme = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle? style, double fallback) {
      final size = style?.fontSize ?? fallback;
      return scaler.scale(size) * (style?.height ?? 1.4);
    }

    final textBlock =
        _textPadding * 2 +
        line(theme.titleSmall, 14) * _titleLines +
        (subtitleLines > 0
            ? _textGap + line(theme.bodySmall, 12) * subtitleLines
            : 0);
    return PosterGridDelegate(textBlockHeight: textBlock.ceilToDouble());
  }

  static const _textPadding = 8.0;
  static const _textGap = 4.0;
  static const _titleLines = 2;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: onTap,
        excludeFromSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              key: posterAreaKey,
              aspectRatio: posterAspectRatio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeSemantics(
                    child: Hero(
                      tag: posterHeroTag(movie, heroScope),
                      child: _poster(context),
                    ),
                  ),
                  // One merged node for the tile; the overlays (favorite
                  // heart) stay separate controls.
                  Positioned.fill(
                    child: Semantics(
                      container: true,
                      button: true,
                      label: semanticLabel ?? movie.title,
                      onTap: onTap,
                    ),
                  ),
                  if (topRight != null)
                    Positioned(top: 8, right: 8, child: topRight!),
                  if (topLeft != null)
                    Positioned(top: 8, left: 8, child: topLeft!),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(_textPadding),
              child: ExcludeSemantics(child: _textBlock(context)),
            ),
          ],
        ),
      ),
    );
  }

  /// Title plus optional secondary line. Kept separate so richer subtitles
  /// (e.g. filter-aware cinemas and times) only change what is passed in.
  Widget _textBlock(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          movie.title,
          maxLines: _titleLines,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: _textGap),
          Text(
            subtitle!,
            key: subtitleKey,
            maxLines: detail == null ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (detail != null) ...[
          if (subtitle == null) const SizedBox(height: _textGap),
          Text(
            detail!,
            key: detailKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _poster(BuildContext context) {
    final placeholder = Container(
      key: placeholderKey,
      color: context.cinemaColors.posterPlaceholder,
      alignment: Alignment.center,
      child: Icon(
        Icons.movie,
        size: 50,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
    if (movie.posterUrl == null) return placeholder;
    return CachedNetworkImage(
      key: cachedPosterKey,
      imageUrl: movie.posterUrl!,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (context, url) => placeholder,
      errorWidget: (context, url, error) => placeholder,
    );
  }
}

/// Max-cross-axis-extent grid (~180dp tiles) whose rows are one 2:3 poster
/// plus [textBlockHeight].
class PosterGridDelegate extends SliverGridDelegate {
  const PosterGridDelegate({
    required this.textBlockHeight,
    this.maxCrossAxisExtent = 180,
    this.spacing = 8,
  });

  final double textBlockHeight;
  final double maxCrossAxisExtent;
  final double spacing;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final extent = constraints.crossAxisExtent;
    final count = (extent / (maxCrossAxisExtent + spacing)).ceil().clamp(
      1,
      1000,
    );
    final width = (extent - spacing * (count - 1)) / count;
    final height = width / PosterCard.posterAspectRatio + textBlockHeight;
    return SliverGridRegularTileLayout(
      crossAxisCount: count,
      mainAxisStride: height + spacing,
      crossAxisStride: width + spacing,
      childMainAxisExtent: height,
      childCrossAxisExtent: width,
      reverseCrossAxis: axisDirectionIsReversed(constraints.crossAxisDirection),
    );
  }

  @override
  bool shouldRelayout(PosterGridDelegate old) =>
      old.textBlockHeight != textBlockHeight ||
      old.maxCrossAxisExtent != maxCrossAxisExtent ||
      old.spacing != spacing;
}

/// Small rounded label (special event, screening version).
class CinemaBadge extends StatelessWidget {
  const CinemaBadge({
    super.key,
    required this.label,
    required this.color,
    this.fontSize = 12,
  });

  final String label;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: context.cinemaColors.onBadge,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Special-event flag shown over a poster.
class EventBadge extends StatelessWidget {
  const EventBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => CinemaBadge(
    label: label,
    color: context.cinemaColors.eventBadge,
    fontSize: 10,
  );
}

/// Heart toggle. By default it sits on a dark scrim, readable over any
/// poster; with [onScrim] false (app bar) it drops the scrim and takes its
/// colours from the theme's colour scheme.
class FavoriteHeart extends StatelessWidget {
  const FavoriteHeart({
    super.key,
    required this.isFavorite,
    required this.onTap,
    this.onScrim = true,
  });

  final bool isFavorite;
  final VoidCallback onTap;
  final bool onScrim;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: isFavorite ? 'Remove from favorites' : 'Add to favorites',
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(child: onScrim ? _scrimmed(context) : _icon(context)),
        ),
      ),
    );
  }

  Widget _scrimmed(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.black.withOpacity(0.5),
      shape: BoxShape.circle,
    ),
    child: Icon(
      isFavorite ? Icons.favorite : Icons.favorite_border,
      color: isFavorite ? context.cinemaColors.favorite : Colors.white,
      size: 20,
    ),
  );

  Widget _icon(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Icon(
      isFavorite ? Icons.favorite : Icons.favorite_border,
      color: isFavorite ? scheme.error : scheme.onSurface,
      size: 24,
    );
  }
}
