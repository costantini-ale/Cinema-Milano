import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../models/movie.dart';
import '../services/favorites_service.dart';
import '../theme/app_theme.dart';
import '../widgets/details_route.dart';
import '../widgets/poster_card.dart';
import 'cinema_availability_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final FavoritesService _favoritesService = FavoritesService();
  late Future<List<MovieAvailability>> _favoritesFuture;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  void _loadFavorites() {
    setState(() {
      _favoritesFuture = _favoritesService.getFavorites();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.favorites)),
      body: FutureBuilder<List<MovieAvailability>>(
        future: _favoritesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Text(context.l10n.favoritesError('${snapshot.error}')),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text(context.l10n.noFavoritesYet));
          }

          final movies = snapshot.data!;

          return GridView.builder(
            padding: const EdgeInsets.all(8.0),
            gridDelegate: PosterCard.gridDelegateOf(context, subtitleLines: 0),
            itemCount: movies.length,
            itemBuilder: (context, index) {
              final movieAvail = movies[index];
              final movie = movieAvail.movie;

              final heroScope = 'favorites-$index';
              return PosterCard(
                movie: movie,
                heroScope: heroScope,
                topRight: IconButton(
                  icon: Icon(
                    Icons.favorite,
                    color: context.cinemaColors.favorite,
                  ),
                  onPressed: () async {
                    await _favoritesService.toggleFavorite(movieAvail);
                    _loadFavorites();
                  },
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    detailsRoute(
                      (context) => CinemaAvailabilityScreen(
                        heroScope: heroScope,
                        movieAvailability: movieAvail,
                      ),
                    ),
                  ).then((_) => _loadFavorites()); // Refresh on return
                },
              );
            },
          );
        },
      ),
    );
  }
}
