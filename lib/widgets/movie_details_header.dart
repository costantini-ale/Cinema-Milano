import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/movie.dart';

/// Poster, director/cast, Letterboxd button and plot at the top of the
/// details screen.
class MovieDetailsHeader extends StatelessWidget {
  final Movie movie;
  final void Function(String url) onLaunchUrl;

  const MovieDetailsHeader({
    super.key,
    required this.movie,
    required this.onLaunchUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Movie Details Section
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (movie.posterUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8.0),
                  child: Image.network(
                    movie.posterUrl!,
                    width: 120,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.movie, size: 100),
                  ),
                )
              else
                const SizedBox(
                  width: 120,
                  height: 180,
                  child: Icon(Icons.movie, size: 100),
                ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (movie.director != null) ...[
                      const Text(
                        'Director:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(movie.director!),
                      const SizedBox(height: 8),
                    ],
                    if (movie.cast != null) ...[
                      const Text(
                        'Cast:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(movie.cast!),
                      const SizedBox(height: 8),
                    ],
                    if (movie.letterboxdUrl case final url?)
                      _LetterboxdButton(onPressed: () => onLaunchUrl(url)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (movie.plot != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Plot:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(movie.plot!),
                const SizedBox(height: 16),
              ],
            ),
          ),
      ],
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
