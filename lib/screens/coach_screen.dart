import 'package:flutter/material.dart';

import '../services/analytics_service.dart';
import '../services/app_state.dart';
import '../services/recommendation_service.dart';
import '../utils/app_theme.dart';

/// Smart Fitness Coach screen: headline recommendation, personalised
/// insights, weekly progress analysis and workout consistency.
class CoachScreen extends StatelessWidget {
  const CoachScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Fitness Coach')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: AppState.instance,
          builder: (BuildContext context, Widget? child) {
            final AppState app = AppState.instance;
            final CoachInsight headline = app.headlineInsight;
            final double change = AnalyticsService.instance
                .weeklyStepsChangePercent(app.previousWeek, app.currentWeek);

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      colors: <Color>[AppTheme.seedColor, Color(0xFF00795A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.psychology_alt_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Today\'s coaching',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Icon(headline.icon, color: Colors.white, size: 36),
                      const SizedBox(height: 8),
                      Text(
                        headline.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        headline.message,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.92),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Personalised insights',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                for (final CoachInsight insight in app.insights)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _levelColor(theme, insight.level)
                                  .withValues(alpha: 0.15),
                            ),
                            child: Icon(
                              insight.icon,
                              size: 20,
                              color: _levelColor(theme, insight.level),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  insight.title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  insight.message,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color:
                                        theme.colorScheme.onSurfaceVariant,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Progress insight',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          app.currentWeek.totalSteps == 0
                              ? 'Record activities this week to unlock '
                                  'progress comparisons.'
                              : app.previousWeek.totalSteps == 0
                                  ? 'Average daily steps so far this week: '
                                      '${app.currentWeek.averageSteps}. Data '
                                      'from next week will enable trend '
                                      'analysis.'
                                  : change >= 0
                                      ? 'Great progress! Your average daily '
                                          'steps increased by '
                                          '${change.toStringAsFixed(1)}% '
                                          'compared with last week '
                                          '(${app.previousWeek.averageSteps} '
                                          'to ${app.currentWeek.averageSteps} '
                                          'steps per day).'
                                      : 'Average daily steps decreased by '
                                          '${change.abs().toStringAsFixed(1)}% '
                                          'compared with last week. Small '
                                          'daily walks can rebuild momentum.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Workout consistency',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            for (int index = 0;
                                index < app.currentWeek.days.length;
                                index++)
                              Column(
                                children: <Widget>[
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: app.currentWeek.days[index]
                                              .workouts >
                                          0
                                          ? theme.colorScheme.primaryContainer
                                          : theme.colorScheme
                                              .surfaceContainerHighest,
                                    ),
                                    child: Icon(
                                      app.currentWeek.days[index].workouts > 0
                                          ? Icons.check_rounded
                                          : Icons.remove_rounded,
                                      size: 16,
                                      color: app.currentWeek
                                                  .days[index].workouts >
                                              0
                                          ? theme
                                              .colorScheme.onPrimaryContainer
                                          : theme
                                              .colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    AnalyticsService.weekdayNames[index],
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Workouts completed on '
                          '${app.currentWeek.workoutDays} of 7 days this week.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  color: theme.colorScheme.tertiaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Goal recommendation',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onTertiaryContainer,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Average daily steps: '
                          '${app.goalSuggestion.currentAverage}. A realistic '
                          'next target could be '
                          '${app.goalSuggestion.suggestedTarget} steps. '
                          'Optional suggestion only - choose targets that '
                          'feel right for you.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onTertiaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'FitTrack AI uses an intelligent rule-based engine, not a '
                  'trained machine-learning model. Suggestions are general '
                  'motivation, not medical advice.',
                  textAlign: TextAlign.center,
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

  Color _levelColor(ThemeData theme, CoachInsightLevel level) {
    switch (level) {
      case CoachInsightLevel.positive:
        return theme.colorScheme.primary;
      case CoachInsightLevel.encouragement:
        return theme.colorScheme.tertiary;
      case CoachInsightLevel.neutral:
        return theme.colorScheme.secondary;
    }
  }
}
