import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/movie.dart';
import '../theme/app_theme.dart';
import 'poster_card.dart';

/// Poster-led header of the details screen: poster and title side by side,
/// a fixed Letterboxd slot, secondary credits and a clamped plot.
class MovieDetailsHeader extends StatefulWidget {
  final Movie movie;
  final void Function(String url) onLaunchUrl;

  /// Hero scope of the tapped grid tile; see [posterHeroTag].
  final String heroScope;

  /// Key of the fixed-size poster box.
  static const posterKey = ValueKey('details-poster');

  const MovieDetailsHeader({
    super.key,
    required this.movie,
    required this.onLaunchUrl,
    this.heroScope = '',
  });

  @override
  State<MovieDetailsHeader> createState() => _MovieDetailsHeaderState();
}

class _MovieDetailsHeaderState extends State<MovieDetailsHeader> {
  static const _posterWidth = 120.0;
  static const _plotLines = 3;
  bool _plotExpanded = false;

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _poster(context),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      movie.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Fixed slot: the button never moves with the credits.
                    SizedBox(
                      height: 48,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: switch (movie.letterboxdUrl) {
                          final url? => _LetterboxdButton(
                            onPressed: () => widget.onLaunchUrl(url),
                          ),
                          null => null,
                        },
                      ),
                    ),
                    if (movie.director != null) ...[
                      const SizedBox(height: 8),
                      Text('Directed by ${movie.director!}', style: secondary),
                    ],
                    if (movie.cast != null) ...[
                      const SizedBox(height: 4),
                      Text(movie.cast!, style: secondary),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (movie.plot != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _plot(movie.plot!),
          ),
      ],
    );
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
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    _plotExpanded ? 'less' : 'more',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _poster(BuildContext context) {
    final placeholder = Container(
      color: context.cinemaColors.posterPlaceholder,
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, size: 40),
    );
    final url = widget.movie.posterUrl;
    return Hero(
      tag: posterHeroTag(widget.movie, widget.heroScope),
      child: SizedBox(
        key: MovieDetailsHeader.posterKey,
        width: _posterWidth,
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                placeholder,
                if (url != null)
                  Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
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

/// Outlined button with the unmodified official Letterboxd dots decal.
/// The `neg` variant is for dark backgrounds, `pos` for light ones.
class _LetterboxdButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _LetterboxdButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final variant = dark ? 'neg' : 'pos';
    return Tooltip(
      message: 'View on Letterboxd',
      child: OutlinedButton(
        onPressed: onPressed,
        child: SvgPicture.asset(
          'assets/letterboxd/letterboxd-decal-dots-$variant-rgb.svg',
          width: 24,
          height: 24,
          semanticsLabel: 'View on Letterboxd',
        ),
      ),
    );
  }
}
