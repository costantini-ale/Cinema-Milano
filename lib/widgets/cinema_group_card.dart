import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/movie.dart';
import '../services/showtime_parser.dart';
import '../theme/app_theme.dart';
import 'poster_card.dart';
import 'showtime_chip.dart';

/// One cinema (and version) with its collapsible list of dates and showtimes.
class CinemaGroupCard extends StatelessWidget {
  final String cinemaName;
  final List<CinemaAvailability> availabilities;
  final bool expanded;
  final VoidCallback onToggle;
  final void Function(String url) onLaunchUrl;
  final void Function(String cinemaName, String date, String time)
  onAddToCalendar;

  /// Clock used to decide which showtimes are upcoming (injectable for tests).
  final DateTime? now;

  const CinemaGroupCard({
    super.key,
    required this.cinemaName,
    required this.availabilities,
    required this.expanded,
    required this.onToggle,
    required this.onLaunchUrl,
    required this.onAddToCalendar,
    this.now,
  });

  static String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('EEEE, d MMM').format(date); // e.g. "Saturday, 19 Apr"
    } catch (_) {
      return dateStr;
    }
  }

  /// Whether any showtime in [availabilities] is dated today.
  static bool hasScreeningToday(
    List<CinemaAvailability> availabilities, {
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    return availabilities.any((a) {
      final d = parseShowtime(a.date, '00:00', now: n);
      return d != null &&
          d.year == n.year &&
          d.month == n.month &&
          d.day == n.day;
    });
  }

  /// Up to [limit] showtimes that have not started yet, in chronological order.
  static List<({CinemaAvailability cinema, ShowTime showtime})> upcoming(
    List<CinemaAvailability> availabilities,
    DateTime now, {
    int limit = 3,
  }) {
    final items =
        <({DateTime at, CinemaAvailability cinema, ShowTime showtime})>[];
    for (final c in availabilities) {
      for (final s in c.showtimes) {
        final at = parseShowtime(c.date, s.time, now: now);
        if (at != null && !at.isBefore(now)) {
          items.add((at: at, cinema: c, showtime: s));
        }
      }
    }
    items.sort((a, b) => a.at.compareTo(b.at));
    return [
      for (final i in items.take(limit))
        (cinema: i.cinema, showtime: i.showtime),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final firstCinema = availabilities.first;

    // Get booking URL from first showtime if available
    final bookingUrl =
        firstCinema.showtimes.isNotEmpty &&
            firstCinema.showtimes.first.bookingUrl != null
        ? firstCinema.showtimes.first.bookingUrl
        : null;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: cinemaName,
              expanded: expanded,
              button: true,
              onTap: onToggle,
              excludeSemantics: true,
              child: InkWell(
                onTap: onToggle,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        cinemaName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (firstCinema.version != null) ...[
                      const SizedBox(width: 8),
                      CinemaBadge(
                        label: firstCinema.version!,
                        color: context.cinemaColors.versionTag,
                      ),
                    ],
                    if (bookingUrl != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.open_in_new,
                          size: 16,
                          color: Colors.blue,
                        ),
                        onPressed: () => onLaunchUrl(bookingUrl),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                    Icon(expanded ? Icons.expand_less : Icons.expand_more),
                  ],
                ),
              ),
            ),
            if (!expanded) ...[
              Builder(
                builder: (context) {
                  final next = upcoming(availabilities, now ?? DateTime.now());
                  if (next.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Wrap(
                      spacing: 8.0,
                      runSpacing: 4.0,
                      children: [
                        for (final n in next)
                          ShowtimeChip(
                            time: n.showtime.time,
                            onLongPress: () => onAddToCalendar(
                              n.cinema.cinemaName,
                              n.cinema.date,
                              n.showtime.time,
                            ),
                            onTap: n.showtime.bookingUrl != null
                                ? () => onLaunchUrl(n.showtime.bookingUrl!)
                                : null,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
            if (expanded) ...[
              const SizedBox(height: 12),
              // Display all dates for this cinema
              ...availabilities.map((cinema) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatDate(cinema.date),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 4.0,
                        children: cinema.showtimes.map((showtime) {
                          return ShowtimeChip(
                            time: showtime.time,
                            onLongPress: () => onAddToCalendar(
                              cinema.cinemaName,
                              cinema.date,
                              showtime.time,
                            ),
                            onTap: showtime.bookingUrl != null
                                ? () => onLaunchUrl(showtime.bookingUrl!)
                                : null,
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
