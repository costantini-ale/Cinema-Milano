import 'package:flutter/material.dart';

/// A single showtime. Tap opens the booking URL (if any); long-press adds it
/// to the calendar.
class ShowtimeChip extends StatelessWidget {
  final String time;
  final VoidCallback? onTap;
  final VoidCallback onLongPress;

  const ShowtimeChip({
    super.key,
    required this.time,
    required this.onLongPress,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onLongPress: onLongPress,
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Chip(
        avatar: const Icon(Icons.calendar_today, size: 16),
        label: Text(time),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}
