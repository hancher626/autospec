import 'package:flutter/material.dart';

class AnimatedSpecGauge extends StatelessWidget {
  final String label;
  final String valueText;
  final double? progress; //0.0 - 1.0, or null when unknown
  final IconData icon;
  final Color? accentColor;

  const AnimatedSpecGauge({
    super.key,
    required this.label,
    required this.valueText,
    required this.progress,
    required this.icon,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final barColor = accentColor ?? theme.colorScheme.primary;
    final target = progress;

    if (target == null) {
      return _buildShell(
        theme: theme,
        barColor: theme.colorScheme.onSurfaceVariant,
        bottom: Text(
          'Not reported for this vehicle',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: target.clamp(0.05, 1.0)),
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, child) {
        return _buildShell(
          theme: theme,
          barColor: barColor,
          bottom: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: animatedValue,
              minHeight: 8,
              backgroundColor: theme.colorScheme.outline.withValues(alpha: 0.45),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShell({
    required ThemeData theme,
    required Color barColor,
    required Widget bottom,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: barColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                valueText,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: barColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          bottom,
        ],
      ),
    );
  }
}