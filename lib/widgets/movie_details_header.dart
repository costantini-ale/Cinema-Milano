import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../l10n/l10n.dart';
import '../models/movie.dart';
import '../theme/app_theme.dart';
import 'details_route.dart';
import 'film_frame.dart';
import 'poster_card.dart';

/// Header of the details screen: the title on the page, then the frame you
/// tapped, enlarged. One piece of film holds the poster beside the credits and
/// actions, with the plot clamped underneath.
class MovieDetailsHeader extends StatefulWidget {
  final Movie movie;

  /// Hero scope of the tapped grid tile; see [posterHeroTag].
  final String heroScope;

  /// Favorite state and toggle for the heart in the frame; null hides it.
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;

  /// Opens the film on Letterboxd; null hides the action.
  final VoidCallback? onOpenLetterboxd;

  /// Key of the fixed-size poster box.
  static const posterKey = ValueKey('details-poster');

  const MovieDetailsHeader({
    super.key,
    required this.movie,
    this.heroScope = '',
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onOpenLetterboxd,
  });

  @override
  State<MovieDetailsHeader> createState() => _MovieDetailsHeaderState();
}

class _MovieDetailsHeaderState extends State<MovieDetailsHeader> {
  static const _plotLines = 3;
  bool _plotExpanded = false;

  /// Poster share of the frame's width, kept within a phone-to-tablet range.
  static double _posterWidth(double frameWidth) =>
      ((frameWidth - FilmStock.rail * 2) * 0.38).clamp(112.0, 200.0);

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: FilmStock.inkMuted,
    );
    final route = ModalRoute.of(context)?.animation;
    final calm = MediaQuery.disableAnimationsOf(context);
    final holeOpacity = route == null || calm
        ? null
        : CurvedAnimation(
            parent: route,
            curve: const Interval(0.7, 1.0, curve: Curves.easeOut),
            reverseCurve: const Interval(0.7, 1.0, curve: Curves.easeIn),
          );
    return LayoutBuilder(
      builder: (context, constraints) {
        final posterWidth = _posterWidth(constraints.maxWidth);
        final frame = FilmFrame(
          holeOpacity: holeOpacity,
          gutter: 12,
          verticalPadding: 18,
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: FilmStock.ink),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _poster(context, posterWidth),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (movie.director != null) ...[
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: context.l10n.directedBy,
                                    style: muted,
                                  ),
                                  TextSpan(
                                    text: movie.director!,
                                    style: muted?.copyWith(
                                      color: FilmStock.ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (movie.cast != null) ...[
                            const SizedBox(height: 4),
                            Text(movie.cast!, style: muted),
                          ],
                          _actions(context),
                        ],
                      ),
                    ),
                  ],
                ),
                if (movie.plot != null) ...[
                  const SizedBox(height: 12),
                  _plot(movie.plot!),
                ],
              ],
            ),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Semantics(
                header: true,
                child: Text(
                  movie.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            frame,
          ],
        );
      },
    );
  }

  Widget _actions(BuildContext context) {
    final onToggle = widget.onToggleFavorite;
    final onLetterboxd = widget.onOpenLetterboxd;
    if (onToggle == null && onLetterboxd == null) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          if (onToggle != null)
            FavoriteHeart(
              isFavorite: widget.isFavorite,
              onTap: onToggle,
              onScrim: false,
              inkColor: FilmStock.ink,
            ),
          if (onLetterboxd != null)
            LetterboxdAction(onPressed: onLetterboxd, onDark: true),
        ],
      ),
    );
  }

  Color _accent(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.primary
        : DarkColors.silver;
  }

  Widget _plot(String plot) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final style = DefaultTextStyle.of(context).style;
        final painter = TextPainter(
          text: TextSpan(text: plot, style: style),
          maxLines: _plotLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              plot,
              maxLines: _plotExpanded ? null : _plotLines,
              overflow: _plotExpanded ? null : TextOverflow.ellipsis,
            ),
            if (overflows)
              InkWell(
                onTap: () => setState(() => _plotExpanded = !_plotExpanded),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: 48,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1,
                    child: Text(
                      _plotExpanded
                          ? context.l10n.plotLess
                          : context.l10n.plotMore,
                      style: TextStyle(
                        color: _accent(context),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _poster(BuildContext context, double width) {
    final placeholder = Container(
      color: context.cinemaColors.posterPlaceholder,
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, size: 40),
    );
    final url = widget.movie.posterUrl;
    return Hero(
      tag: posterHeroTag(widget.movie, widget.heroScope),
      createRectTween: evenPosterRectTween,
      child: SizedBox(
        key: MovieDetailsHeader.posterKey,
        width: width,
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                placeholder,
                // Same cache as the grid tile, no fade: the poster is already
                // in memory when the Hero lands, so nothing pops in.
                if (url != null)
                  CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    fadeInDuration: Duration.zero,
                    fadeOutDuration: Duration.zero,
                    placeholder: (context, url) => const SizedBox.shrink(),
                    errorWidget: (context, url, error) =>
                        const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Letterboxd action with the unmodified official dots decal. The `neg`
/// variant is for dark backgrounds, `pos` for light ones; [onDark] forces the
/// choice when the background is fixed (film stock) rather than themed.
class LetterboxdAction extends StatelessWidget {
  final VoidCallback onPressed;
  final bool? onDark;

  const LetterboxdAction({super.key, required this.onPressed, this.onDark});

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? Theme.of(context).brightness == Brightness.dark;
    final variant = dark ? 'neg' : 'pos';
    return Tooltip(
      message: context.l10n.viewOnLetterboxd,
      child: IconButton(
        onPressed: onPressed,
        icon: SvgPicture.asset(
          'assets/letterboxd/letterboxd-decal-dots-$variant-rgb.svg',
          width: 24,
          height: 24,
          semanticsLabel: context.l10n.viewOnLetterboxd,
        ),
      ),
    );
  }
}
