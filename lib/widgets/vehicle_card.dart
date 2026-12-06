import 'package:flutter/material.dart';
import '../models/vehicle_spec.dart';

class VehicleCard extends StatelessWidget {
  final VehicleSpec vehicle;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;
  final bool enableSwipeToRemove;
  final VoidCallback? onRemove;

  const VehicleCard({
    super.key,
    required this.vehicle,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSave,
    this.enableSwipeToRemove = false,
    this.onRemove,
  });

  /// VIN when decoded; otherwise only the details we actually have.
  String _subtitle() {
    if (vehicle.vin.isNotEmpty) return 'VIN: ${vehicle.vin}';

    final parts = <String>[
      if (VehicleSpec.isKnown(vehicle.driveType)) vehicle.driveType,
      if (vehicle.numericDisplacement != null) vehicle.displacementLabel,
    ];
    return parts.isEmpty ? 'Basic listing • Tap for details' : parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final cardContent = Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Hero(
                tag: 'vehicle_badge_${vehicle.id}',
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    Icons.directions_car_filled_rounded,
                    color: theme.colorScheme.primary,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            vehicle.year,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.secondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            vehicle.make.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              letterSpacing: 1.0,
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      vehicle.model,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _subtitle(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: isSaved ? 'Remove from Garage' : 'Save to Garage',
                onPressed: onToggleSave,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    key: ValueKey<bool>(isSaved),
                    color: isSaved
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (enableSwipeToRemove && onRemove != null) {
      return Dismissible(
        key: ValueKey('dismiss_${vehicle.id}'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onRemove!(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: theme.colorScheme.error,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  'REMOVE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.colorScheme.onError,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.delete_outline_rounded, color: theme.colorScheme.onError),
            ],
          ),
        ),
        child: cardContent,
      );
    }

    return Dismissible(
      key: ValueKey('swipe_save_${vehicle.id}'),
      direction: DismissDirection.startToEnd,
      confirmDismiss: (_) async {
        onToggleSave();
        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          // Opaque: a translucent orange changes contrast with the background.
          color: theme.colorScheme.primary,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSaved ? Icons.bookmark_remove_rounded : Icons.bookmark_add_rounded,
              color: theme.colorScheme.onPrimary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                isSaved ? 'UNSAVE' : 'SAVE TO GARAGE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
      child: cardContent,
    );
  }
}