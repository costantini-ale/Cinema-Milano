class Movie {
  final String title;
  final String? detailsUrl;
  String? posterUrl;
  String? director;
  String? cast;
  String? plot;
  final String? specialEvent;
  final int? tmdbId;

  Movie({
    required this.title,
    this.detailsUrl,
    this.posterUrl,
    this.director,
    this.cast,
    this.plot,
    this.specialEvent,
    this.tmdbId,
  });

  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      title: json['title'],
      detailsUrl: json['details_url'],
      posterUrl: json['poster_url'],
      director: json['director'],
      cast: json['cast'],
      plot: json['plot'],
      specialEvent: json['special_event'],
      tmdbId: switch (json['tmdb_id']) {
        final num n => n.toInt(),
        final String s => int.tryParse(s),
        _ => null,
      },
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'details_url': detailsUrl,
      'poster_url': posterUrl,
      'director': director,
      'cast': cast,
      'plot': plot,
      'special_event': specialEvent,
      'tmdb_id': tmdbId,
    };
  }

  /// Letterboxd film page, or null when the TMDB id is unknown.
  String? get letterboxdUrl => tmdbId == null || tmdbId! <= 0
      ? null
      : 'https://letterboxd.com/tmdb/$tmdbId/';
}

class ShowTime {
  final String time;
  final String? bookingUrl;

  ShowTime({required this.time, this.bookingUrl});

  factory ShowTime.fromJson(Map<String, dynamic> json) {
    return ShowTime(time: json['time'], bookingUrl: json['booking_url']);
  }

  Map<String, dynamic> toJson() {
    return {'time': time, 'booking_url': bookingUrl};
  }
}

class CinemaAvailability {
  final String cinemaName;
  final String date;
  final List<ShowTime> showtimes;
  final String? version;
  final String? detailsUrl;

  CinemaAvailability({
    required this.cinemaName,
    required this.date,
    required this.showtimes,
    this.version,
    this.detailsUrl,
  });

  factory CinemaAvailability.fromJson(Map<String, dynamic> json) {
    return CinemaAvailability(
      cinemaName: json['cinema_name'],
      date: json['date'],
      showtimes: (json['showtimes'] as List)
          .map((e) => ShowTime.fromJson(e))
          .toList(),
      version: json['version'],
      detailsUrl: json['details_url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cinema_name': cinemaName,
      'date': date,
      'showtimes': showtimes.map((e) => e.toJson()).toList(),
      'version': version,
      'details_url': detailsUrl,
    };
  }
}

class MovieAvailability {
  final Movie movie;
  final List<CinemaAvailability> cinemas;

  MovieAvailability({required this.movie, required this.cinemas});

  factory MovieAvailability.fromJson(Map<String, dynamic> json) {
    return MovieAvailability(
      movie: Movie.fromJson(json['movie']),
      cinemas: (json['cinemas'] as List)
          .map((e) => CinemaAvailability.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'movie': movie.toJson(),
      'cinemas': cinemas.map((e) => e.toJson()).toList(),
    };
  }
}

/// Shows starting at or after this time count as late shows. CityLife Anteo
/// runs a promotion on screenings from 21:30.
const lateShowStartMinutes = 21 * 60 + 30;

/// [lateShowStartMinutes] as shown to the user, e.g. `"21:30"`.
final lateShowStartLabel =
    '${lateShowStartMinutes ~/ 60}:'
    '${(lateShowStartMinutes % 60).toString().padLeft(2, '0')}';

/// Whether a showtime like `"21:45"` starts at or after 21:30.
/// Unparseable times are never late shows.
bool isLateShow(String time) {
  final match = RegExp(r'^\s*(\d{1,2})[:.](\d{2})').firstMatch(time);
  if (match == null) return false;
  final minutes = int.parse(match[1]!) * 60 + int.parse(match[2]!);
  return minutes >= lateShowStartMinutes;
}

extension LateShows on MovieAvailability {
  /// Whether any cinema has a late show. With [date] or [cinemas], the late
  /// show must also be on that date and at one of those cinemas.
  bool hasLateShow({String? date, Set<String> cinemas = const {}}) =>
      this.cinemas.any(
        (c) =>
            (date == null || c.date == date) &&
            (cinemas.isEmpty || cinemas.contains(c.cinemaName)) &&
            c.showtimes.any((s) => isLateShow(s.time)),
      );

  /// A copy keeping only late showtimes, without cinemas/dates left empty.
  MovieAvailability onlyLateShows() => MovieAvailability(
    movie: movie,
    cinemas: [
      for (final c in cinemas)
        if (c.showtimes.any((s) => isLateShow(s.time)))
          CinemaAvailability(
            cinemaName: c.cinemaName,
            date: c.date,
            showtimes: c.showtimes.where((s) => isLateShow(s.time)).toList(),
            version: c.version,
            detailsUrl: c.detailsUrl,
          ),
    ],
  );
}
