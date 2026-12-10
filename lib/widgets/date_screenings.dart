import 'package:flutter/material.dart';

import '../services/showtime_dates.dart';
import 'cinema_group_card.dart';
import 'showtime_chip.dart';

/// Horizontal row of the dates a film is screening on.
class DateSelector extends StatelessWidget {
  final List<DateTime> days;
  final DateTime selected;
  final DateTime now;
  final ValueChanged<DateTime> onSelected;

  const DateSelector({
    super.key,
    required this.days,
    required this.selected,
    required this.now,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.textScalerOf(context).scale(48),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) => Center(
          child: ChoiceChip(
            label: Text(dayLabel(days[i], now)),
            selected: days[i] == selected,
            // Navigation, not a showtime: no Neon glow (selection reads by fill).
            elevation: 0,
            shadowColor: Colors.transparent,
            onSelected: (_) => onSelected(days[i]),
          ),
        ),
      ),
    );
  }
}

/// Every cinema screening the film on one day, times first.
class DayScreeningsList extends StatelessWidget {
  final List<DayScreening> screenings;

  /// The day as `dd/MM/yyyy`, handed to [onAddToCalendar].
  final String date;
  final void Function(String url) onLaunchUrl;
  final void Function(String cinemaName, String date, String time)
  onAddToCalendar;

  const DayScreeningsList({
    super.key,
    required this.screenings,
    required this.date,
    required this.onLaunchUrl,
    required this.onAddToCalendar,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < screenings.length; i++) ...[
            if (i > 0) const Divider(height: 24),
            Row(
              children: [
                Flexible(
                  child: Text(
                    screenings[i].cinemaName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (screenings[i].version != null) ...[
                  const SizedBox(width: 8),
                  VersionBadge(version: screenings[i].version!),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in screenings[i].showtimes)
                  ShowtimeChip(
                    time: s.time,
                    onAddToCalendar: () =>
                        onAddToCalendar(screenings[i].cinemaName, date, s.time),
                    onBook: s.bookingUrl != null
                        ? () => onLaunchUrl(s.bookingUrl!)
                        : null,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
