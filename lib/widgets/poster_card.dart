import 'package:flutter/material.dart';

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
    this.topLeft,
    this.topRight,
    this.heroScope = '',
  });

  final Movie movie;
  final VoidCallback onTap;
  final String? subtitle;

  /// Overlay in the top-left corner (e.g. a [FavoriteHeart]).
  final Widget? topLeft;

  /// Overlay in the top-right corner (e.g. an [EventBadge]).
  final Widget? topRight;

  /// Makes the poster's Hero tag unique per tile; see [posterHeroTag].
  final String heroScope;

  /// Grid delegate shared by every poster grid.
  static const gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    childAspectRatio: 0.7,
    crossAxisSpacing: 8.0,
    mainAxisSpacing: 8.0,
  );

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: posterHeroTag(movie, heroScope),
                    child: _poster(context),
                  ),
                  if (topRight != null)
                    Positioned(top: 8, right: 8, child: topRight!),
                  if (topLeft != null)
                    Positioned(top: 8, left: 8, child: topLeft!),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _poster(BuildContext context) {
    final placeholder = Container(
      color: context.cinemaColors.posterPlaceholder,
      child: const Icon(Icons.movie, size: 50),
    );
    if (movie.posterUrl == null) return placeholder;
    return Image.network(
      movie.posterUrl!,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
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
          child: Center(
            child: onScrim ? _scrimmed(context) : _icon(context),
          ),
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
