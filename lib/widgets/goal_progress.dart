import 'package:flutter/material.dart';

/// Linear goal progress row with completion percentage and an achievement
/// chip when the target is reached.
class GoalProgress extends StatelessWidget {
  const GoalProgress({
    super.key,
    required this.label,
    required this.current,
    required this.target,
    required this.unit,
    required this.accent,
    this.onEdit,
  });

  final String label;
  final double current;
  final double target;
  final String unit;
  final Color accent;
  final VoidCallback? onEdit;

  bool get achieved => target > 0 && current >= target;

  double get progress {
    if (target <= 0) {
      return 0;
    }
    final double value = current / target;
    if (value.isNaN) {
      return 0;
    }
    return value.clamp(0.0, 1.0).toDouble();
  }

  String format(double value) {
    if (unit == 'steps' || unit == 'min') {
      return value.round().toString();
    }
    return value.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (achieved)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Achieved',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  Text(
                    '${(progress * 100).round()}%',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onEdit,
                  icon: Icon(
                    Icons.edit_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${format(current)} / ${format(target)} $unit',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: accent,
              ),
            ),
            if (achieved)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Congratulations! You achieved today\'s target.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
