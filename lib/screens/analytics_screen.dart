import 'package:flutter/material.dart';

import '../services/analytics_service.dart';
import '../services/app_state.dart';
import '../widgets/weekly_chart.dart';

/// Weekly analytics: bar charts, totals, comparison with the previous week
/// and workout consistency summary.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: AppState.instance,
          builder: (BuildContext context, Widget? child) {
            final AppState app = AppState.instance;
            final WeeklyStats week = app.currentWeek;
            final WeeklyStats previous = app.previousWeek;

            final double change = AnalyticsService.instance
                .weeklyStepsChangePercent(previous, week);

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: <Widget>[
                Text(
                  'This week',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  formatWeekRange(week.weekStart),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _StatTile(
                        icon: Icons.directions_walk_rounded,
                        label: 'Steps',
                        value: _group(week.totalSteps),
                        sub:
                            'Avg ${_group(week.averageSteps)}/day',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.local_fire_department_rounded,
                        label: 'Calories',
                        value: week.totalCalories.toStringAsFixed(0),
                        sub: 'kcal burned',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _StatTile(
                        icon: Icons.timer_rounded,
                        label: 'Active time',
                        value: '${week.totalMinutes}',
                        sub: 'minutes total',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.emoji_events_rounded,
                        label: 'Most active',
                        value: week.mostActiveDay ?? 'None',
                        sub: 'busiest day',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              change >= 0
                                  ? Icons.trending_up_rounded
                                  : Icons.trending_down_rounded,
                              color: change >= 0
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.error,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Comparison with last week',
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          week.totalSteps == 0
                              ? 'No steps recorded this week yet.'
                              : previous.totalSteps == 0
                                  ? 'No previous week data to compare with '
                                      'yet - keep logging!'
                                  : change >= 0
                                      ? 'Great progress! Your average daily '
                                          'steps increased by '
                                          '${change.toStringAsFixed(1)}% '
                                          'compared with last week.'
                                      : 'Average daily steps decreased by '
                                          '${change.abs().toStringAsFixed(1)}% '
                                          'compared with last week. A couple of '
                                          'extra walks can turn this around.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Weekly steps',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap a bar to see the exact daily total.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                    child: WeeklyChart(stats: week),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Weekly calories',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                    child: WeeklyChart(
                      stats: week,
                      mode: WeeklyChartMode.calories,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Workout consistency',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${week.workoutDays} of 7 days included a workout.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        for (int index = 0;
                            index < week.days.length;
                            index++)
                          Column(
                            children: <Widget>[
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: week.days[index].workouts > 0
                                      ? theme.colorScheme.primaryContainer
                                      : theme.colorScheme
                                          .surfaceContainerHighest,
                                ),
                                child: Icon(
                                  week.days[index].workouts > 0
                                      ? Icons.check_rounded
                                      : Icons.close_rounded,
                                  size: 18,
                                  color: week.days[index].workouts > 0
                                      ? theme.colorScheme.onPrimaryContainer
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AnalyticsService.weekdayNames[index],
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Previous week (${formatWeekRange(previous.weekStart)}): '
                  '${_group(previous.totalSteps)} steps, '
                  '${previous.totalCalories.toStringAsFixed(0)} kcal, '
                  '${previous.totalMinutes} active minutes.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _group(int value) {
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    return value.toString();
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
  });

  final IconData icon;
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              style: theme.textTheme.labelMedium,
            ),
            Text(
              sub,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
