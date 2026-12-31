import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/activity_model.dart';
import '../models/workout_model.dart';
import '../services/activity_service.dart';
import '../services/analytics_service.dart';
import '../services/app_state.dart';
import '../utils/app_theme.dart';
import '../widgets/activity_card.dart';
import '../widgets/goal_progress.dart';
import '../widgets/progress_card.dart';

/// Daily fitness overview. Every value is computed from the SQLite database;
/// nothing on this screen is hardcoded.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<FitnessActivity> _recentActivities = <FitnessActivity>[];
  List<WorkoutRecord> _recentWorkouts = <WorkoutRecord>[];

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    final DateTime today = DateTime.now();
    final List<FitnessActivity> activities =
        await ActivityService.instance.getActivitiesForDate(today);
    final List<WorkoutRecord> workouts =
        await ActivityService.instance.getWorkoutsForDate(today);
    if (!mounted) {
      return;
    }
    setState(() {
      _recentActivities = activities;
      _recentWorkouts = workouts;
    });
  }

  Future<void> _refreshAll() async {
    await AppState.instance.refresh();
    await _loadRecent();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DateTime now = DateTime.now();
    final String todayLabel = DateFormat('EEEE, d MMMM yyyy').format(now);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshAll,
          child: ListenableBuilder(
            listenable: AppState.instance,
            builder: (BuildContext context, Widget? child) {
              final AppState app = AppState.instance;
              final DaySummary today = app.today;
              final GoalsSnapshot goals = app.goals;

              final double stepPercent =
                  AnalyticsService.goalCompletionPercent(
                      today.steps.toDouble(), goals.stepGoal);
              final double caloriePercent =
                  AnalyticsService.goalCompletionPercent(
                      today.calories, goals.calorieGoal);
              final double durationPercent =
                  AnalyticsService.goalCompletionPercent(
                      today.durationMinutes.toDouble(), goals.durationGoal);
              final double overall = (stepPercent + caloriePercent + durationPercent) / 3;

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Hi, ${app.profile?.name ?? 'athlete'}',
                              style: theme.textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              todayLabel,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: <Color>[
                              AppTheme.seedColor,
                              Color(0xFF00795A),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.fitness_center_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: theme.colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                app.headlineInsight.icon,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  app.headlineInsight.title,
                                  style:
                                      theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme
                                        .onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            app.headlineInsight.message,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer
                                  .withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Today\'s progress',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${overall.round()}% of all daily goals completed',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(
                          child: ProgressCard(
                            icon: Icons.directions_walk_rounded,
                            title: 'Steps',
                            valueText: _compact(today.steps),
                            goalText: '/ ${_compact(goals.stepGoal.round())}',
                            progress: stepPercent / 100,
                            accent: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ProgressCard(
                            icon: Icons.local_fire_department_rounded,
                            title: 'Calories',
                            valueText: '${today.calories.toStringAsFixed(0)}',
                            goalText: '/ ${goals.calorieGoal.round()} kcal',
                            progress: caloriePercent / 100,
                            accent: theme.colorScheme.tertiary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ProgressCard(
                            icon: Icons.timer_rounded,
                            title: 'Workout',
                            valueText: '${today.durationMinutes} min',
                            goalText: '/ ${goals.durationGoal.round()} min',
                            progress: durationPercent / 100,
                            accent: theme.colorScheme.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  GoalProgress(
                    label: 'Daily step goal',
                    current: today.steps.toDouble(),
                    target: goals.stepGoal,
                    unit: 'steps',
                    accent: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Recent activities today',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (_recentActivities.isEmpty && _recentWorkouts.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: <Widget>[
                            Icon(
                              Icons.directions_run_outlined,
                              size: 40,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No records yet today.',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Open the Activity tab to log steps or a workout.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...<Widget>[
                    for (final WorkoutRecord workout in _recentWorkouts)
                      ActivityCard(
                        icon: _categoryIcon(workout.category),
                        color: theme.colorScheme.secondary,
                        title: workout.workoutName,
                        subtitle:
                            '${workout.category} - ${workout.duration} min'
                            '${workout.note != null && workout.note!.isNotEmpty ? ' - ${workout.note}' : ''}',
                        trailing:
                            '${workout.calories.toStringAsFixed(0)} kcal',
                      ),
                    for (final FitnessActivity activity in _recentActivities)
                      ActivityCard(
                        icon: Icons.directions_walk_rounded,
                        color: theme.colorScheme.primary,
                        title: activity.activityType,
                        subtitle:
                            '${activity.steps} steps - ${activity.duration} min'
                            '${activity.note != null && activity.note!.isNotEmpty ? ' - ${activity.note}' : ''}',
                        trailing:
                            '${activity.calories.toStringAsFixed(0)} kcal',
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Cardio':
        return Icons.favorite_rounded;
      case 'Strength':
        return Icons.fitness_center_rounded;
      case 'Yoga':
        return Icons.self_improvement_rounded;
      case 'Sports':
        return Icons.sports_tennis_rounded;
    }
    return Icons.task_alt_rounded;
  }

  String _compact(int value) {
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    return value.toString();
  }
}
