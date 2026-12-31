import 'package:flutter/material.dart';

import '../models/activity_model.dart';
import '../services/activity_service.dart';
import '../services/app_state.dart';
import '../utils/constants.dart';
import '../widgets/goal_progress.dart';

/// Daily fitness goals management: shows live progress for each target and
/// lets the user edit targets at any time.
class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  Future<void> _editGoal(
    BuildContext context,
    String goalType,
    String label,
    double currentTarget,
  ) async {
    final TextEditingController controller = TextEditingController(
      text: currentTarget.round().toString(),
    );
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final double? target = double.tryParse(controller.text.trim());
    controller.dispose();

    if (saved == true && target != null && target >= 1) {
      await ActivityService.instance.setGoal(goalType, target);
      await AppState.instance.refresh();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$label updated to ${target.round()}.'),
        ));
      }
    } else if (saved == true) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please enter a target greater than zero.'),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Fitness goals')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: AppState.instance,
          builder: (BuildContext context, Widget? child) {
            final AppState app = AppState.instance;
            final DaySummary summary = app.today;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: <Widget>[
                Text(
                  'Daily goals',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Progress updates automatically as you record activities '
                  'and workouts.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                GoalProgress(
                  label: 'Daily steps',
                  current: summary.steps.toDouble(),
                  target: app.goals.stepGoal,
                  unit: 'steps',
                  accent: theme.colorScheme.primary,
                  onEdit: () => _editGoal(
                    context,
                    AppConstants.goalTypeSteps,
                    'Daily step goal',
                    app.goals.stepGoal,
                  ),
                ),
                GoalProgress(
                  label: 'Daily calories burned',
                  current: summary.calories,
                  target: app.goals.calorieGoal,
                  unit: 'kcal',
                  accent: theme.colorScheme.tertiary,
                  onEdit: () => _editGoal(
                    context,
                    AppConstants.goalTypeCalories,
                    'Daily calorie goal',
                    app.goals.calorieGoal,
                  ),
                ),
                GoalProgress(
                  label: 'Daily workout duration',
                  current: summary.durationMinutes.toDouble(),
                  target: app.goals.durationGoal,
                  unit: 'min',
                  accent: theme.colorScheme.secondary,
                  onEdit: () => _editGoal(
                    context,
                    AppConstants.goalTypeDuration,
                    'Daily duration goal',
                    app.goals.durationGoal,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  color: theme.colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.lightbulb_rounded,
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Coach suggestion',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color:
                                      theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your average daily steps this week are '
                          '${app.goalSuggestion.currentAverage}. A realistic '
                          'next target could be '
                          '${app.goalSuggestion.suggestedTarget} steps per day.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await ActivityService.instance.setGoal(
                              AppConstants.goalTypeSteps,
                              app.goalSuggestion.suggestedTarget.toDouble(),
                            );
                            await AppState.instance.refresh();
                          },
                          icon: const Icon(Icons.check_rounded),
                          label: Text(
                            'Set target to '
                            '${app.goalSuggestion.suggestedTarget}',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
