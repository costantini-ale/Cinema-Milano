import 'package:flutter/material.dart';

/// A single showtime. With [onBook] set, tap books directly and long-press
/// opens a sheet with Book and Add to calendar. A chip without [onBook] looks
/// flat and disabled; tap and long-press both open the sheet, which says
/// "No booking link" and omits Book.
class ShowtimeChip extends StatelessWidget {
  final String time;
  final VoidCallback? onBook;
  final VoidCallback onAddToCalendar;

  const ShowtimeChip({
    super.key,
    required this.time,
    required this.onAddToCalendar,
    this.onBook,
  });

  void _openSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(time, style: theme.textTheme.titleMedium),
              ),
              if (onBook == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'No booking link',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ListTile(
                  minTileHeight: 48,
                  iconColor: theme.colorScheme.primary,
                  textColor: theme.colorScheme.primary,
                  leading: const Icon(Icons.open_in_new),
                  title: const Text('Book'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    onBook!();
                  },
                ),
              ListTile(
                minTileHeight: 48,
                leading: const Icon(Icons.event),
                title: const Text('Add to calendar'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onAddToCalendar();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final disabled = onBook == null;
    final scheme = Theme.of(context).colorScheme;
    final VoidCallback? onTap = disabled ? () => _openSheet(context) : onBook;
    void onLongPress() => _openSheet(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Semantics(
        container: true,
        button: true,
        excludeSemantics: true,
        label: disabled ? '$time, no booking link' : '$time, bookable',
        hint: disabled
            ? 'Opens options'
            : 'Double tap to book. Long press for more options',
        onTap: onTap,
        onLongPress: onLongPress,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(16),
          // Shrink-wrap: a bare Center takes the Wrap's full width, so every
          // chip would claim its own row.
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Chip(
              key: disabled ? const ValueKey('showtime-chip-disabled') : null,
              label: Text(time),
              labelStyle: TextStyle(
                color: disabled
                    ? scheme.onSurface.withValues(alpha: 0.38)
                    : scheme.onSurface,
              ),
              side: disabled
                  ? BorderSide(color: scheme.onSurface.withValues(alpha: 0.12))
                  : null,
              // A disabled time must not glow in Neon: light means "bookable".
              elevation: disabled ? 0 : null,
              shadowColor: disabled ? Colors.transparent : null,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
      ),
    );
  }
}
