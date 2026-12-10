import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../models/movie.dart';
import '../services/showtime_dates.dart';
import '../services/showtime_parser.dart';
import '../theme/app_theme.dart';
import 'poster_card.dart';
import 'showtime_chip.dart';

/// Screening-version badge (e.g. "VO") with a tooltip and screen-reader label
/// explaining what it means.
class VersionBadge extends StatelessWidget {
  final String version;

  const VersionBadge({super.key, required this.version});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: versionExplanation(version, context.l10n),
    triggerMode: TooltipTriggerMode.tap,
    child: CinemaBadge(label: version, color: context.cinemaColors.versionTag),
  );
}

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

  static String _formatDate(String dateStr, DateTime now) {
    final d = parseShowtime(dateStr, '00:00', now: now);
    if (d == null) return dateStr;
    return dayLabel(DateTime(d.year, d.month, d.day), now);
  }

  /// Whether a showtime in [availabilities] is still to come today.
  static bool hasScreeningToday(
    List<CinemaAvailability> availabilities, {
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    return upcoming(availabilities, n, limit: 1).any((u) {
      final d = parseShowtime(u.cinema.date, u.showtime.time, now: n);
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
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          cinemaName,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (firstCinema.version != null) ...[
                        const SizedBox(width: 8),
                        VersionBadge(version: firstCinema.version!),
                      ],
                      Icon(expanded ? Icons.expand_less : Icons.expand_more),
                    ],
                  ),
                ),
              ),
            ),
            if (!expanded) ...[
              Builder(
                builder: (context) {
                  final next = upcoming(availabilities, now ?? DateTime.now());
                  if (next.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        context.l10n.noMoreShowtimesToday,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Wrap(
                      spacing: 8.0,
                      runSpacing: 0,
                      children: [
                        for (final n in next)
                          ShowtimeChip(
                            time: n.showtime.time,
                            onAddToCalendar: () => onAddToCalendar(
                              n.cinema.cinemaName,
                              n.cinema.date,
                              n.showtime.time,
                            ),
                            onBook: n.showtime.bookingUrl != null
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
                        _formatDate(cinema.date, now ?? DateTime.now()),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 0,
                        children: cinema.showtimes.map((showtime) {
                          return ShowtimeChip(
                            time: showtime.time,
                            onAddToCalendar: () => onAddToCalendar(
                              cinema.cinemaName,
                              cinema.date,
                              showtime.time,
                            ),
                            onBook: showtime.bookingUrl != null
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
