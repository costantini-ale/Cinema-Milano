import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/movie.dart';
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

  const CinemaGroupCard({
    super.key,
    required this.cinemaName,
    required this.availabilities,
    required this.expanded,
    required this.onToggle,
    required this.onLaunchUrl,
    required this.onAddToCalendar,
  });

  static String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('EEEE, d MMM').format(date); // e.g. "Saturday, 19 Apr"
    } catch (_) {
      return dateStr;
    }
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
            InkWell(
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
