import 'package:flutter/material.dart';

import '../models/activity_model.dart';
import '../utils/constants.dart';
import 'analytics_service.dart';

/// Severity of a coach insight, used for styling.
enum CoachInsightLevel { positive, neutral, encouragement }

/// One recommendation produced by the Smart Fitness Coach.
class CoachInsight {
  const CoachInsight({
    required this.icon,
    required this.title,
    required this.message,
    this.level = CoachInsightLevel.neutral,
  });

  final IconData icon;
  final String title;
  final String message;
  final CoachInsightLevel level;
}

/// A suggested next target produced by the goal recommendation rules.
class GoalSuggestion {
  const GoalSuggestion({
    required this.currentAverage,
    required this.suggestedTarget,
  });

  final int currentAverage;
  final int suggestedTarget;
}

/// Smart Fitness Coach: a rule-based recommendation engine that analyses
/// recorded activities, goals and weekly trends and generates personalised,
/// motivational suggestions.
///
/// This is an intelligent rules engine, not a trained machine-learning model.
class RecommendationService {
  RecommendationService._();

  static final RecommendationService instance = RecommendationService._();

  /// The headline recommendation shown on the dashboard.
  CoachInsight headline(
    DaySummary today,
    GoalsSnapshot goals,
  ) {
    final double stepGoal = goals.stepGoal;
    final double stepPercent =
        AnalyticsService.goalCompletionPercent(today.steps.toDouble(), stepGoal);

    if (stepGoal > 0 && today.steps >= stepGoal) {
      return CoachInsight(
        icon: Icons.emoji_events_rounded,
        title: 'Daily step goal achieved!',
        message:
            'You walked ${today.steps} steps today and completed your goal of '
            '${stepGoal.round()} steps. Keep the streak alive tomorrow.',
        level: CoachInsightLevel.positive,
      );
    }

    if (today.steps < 3000) {
      return CoachInsight(
        icon: Icons.directions_walk_rounded,
        title: 'Time to get moving',
        message:
            'You have recorded ${today.steps} steps so far today. A short 20-25 '
            'minute walk could add roughly 2,000 steps and lift your energy.',
        level: CoachInsightLevel.encouragement,
      );
    }

    if (stepPercent >= 60) {
      final int remaining = (stepGoal - today.steps).round();
      return CoachInsight(
        icon: Icons.flag_rounded,
        title: 'You are almost there',
        message:
            'You have completed ${stepPercent.round()}% of your step goal. Only '
            '$remaining steps left - a brisk evening walk should close the gap.',
        level: CoachInsightLevel.encouragement,
      );
    }

    return CoachInsight(
      icon: Icons.insights_rounded,
      title: 'Stay consistent',
      message:
          'You are at ${stepPercent.round()}% of today\'s step goal. Log your '
          'activities regularly so your coach can guide you better.',
      level: CoachInsightLevel.neutral,
    );
  }

  /// Full list of insights shown on the Coach screen.
  Future<List<CoachInsight>> generateInsights({
    required DaySummary today,
    required GoalsSnapshot goals,
    required WeeklyStats currentWeek,
    required WeeklyStats previousWeek,
  }) async {
    final List<CoachInsight> insights = <CoachInsight>[];

    // --- Goal rules -----------------------------------------------------
    final double stepPercent = AnalyticsService.goalCompletionPercent(
      today.steps.toDouble(),
      goals.stepGoal,
    );
    final double caloriePercent = AnalyticsService.goalCompletionPercent(
      today.calories,
      goals.calorieGoal,
    );
    final double durationPercent = AnalyticsService.goalCompletionPercent(
      today.durationMinutes.toDouble(),
      goals.durationGoal,
    );

    if (goals.stepGoal > 0 && today.steps >= goals.stepGoal) {
      insights.add(CoachInsight(
        icon: Icons.emoji_events_rounded,
        title: 'Step goal achieved',
        message:
            'Congratulations! ${today.steps} of ${goals.stepGoal.round()} steps '
            'recorded today. Consider a gentle stretch to cool down.',
        level: CoachInsightLevel.positive,
      ));
    } else if (stepPercent >= 60) {
      insights.add(CoachInsight(
        icon: Icons.flag_rounded,
        title: 'Close to your step target',
        message:
            'You are ${stepPercent.round()}% towards ${goals.stepGoal.round()} '
            'steps. ${(goals.stepGoal - today.steps).round()} steps remain - try '
            'taking the stairs or parking farther away.',
        level: CoachInsightLevel.encouragement,
      ));
    } else if (today.steps < 3000) {
      insights.add(CoachInsight(
        icon: Icons.directions_walk_rounded,
        title: 'Low activity today',
        message:
            'Only ${today.steps} steps recorded so far. A short walk after your '
            'next meal is an easy way to add movement.',
        level: CoachInsightLevel.encouragement,
      ));
    }

    if (goals.calorieGoal > 0 && today.calories >= goals.calorieGoal) {
      insights.add(CoachInsight(
        icon: Icons.local_fire_department_rounded,
        title: 'Calorie goal achieved',
        message:
            'You burned ${today.calories.toStringAsFixed(0)} kcal today, '
            'meeting your ${goals.calorieGoal.round()} kcal target.',
        level: CoachInsightLevel.positive,
      ));
    } else if (caloriePercent >= 60) {
      insights.add(CoachInsight(
        icon: Icons.local_fire_department_rounded,
        title: 'Nearly at your calorie goal',
        message:
            'You have burned ${today.calories.toStringAsFixed(0)} kcal, which is '
            '${caloriePercent.round()}% of your target. A 15 minute cardio '
            'session can finish it.',
        level: CoachInsightLevel.encouragement,
      ));
    }

    if (goals.durationGoal > 0 && today.durationMinutes >= goals.durationGoal) {
      insights.add(CoachInsight(
        icon: Icons.timer_rounded,
        title: 'Workout duration goal achieved',
        message:
            'You were active for ${today.durationMinutes} minutes today, '
            'reaching your ${goals.durationGoal.round()} minute target.',
        level: CoachInsightLevel.positive,
      ));
    } else if (durationPercent >= 60) {
      insights.add(CoachInsight(
        icon: Icons.timer_rounded,
        title: 'Almost at your active minutes',
        message:
            '${today.durationMinutes} of ${goals.durationGoal.round()} active '
            'minutes logged today. A quick session can complete the goal.',
        level: CoachInsightLevel.encouragement,
      ));
    }

    // --- Workout rules --------------------------------------------------
    if (today.workoutCount == 0) {
      insights.add(CoachInsight(
        icon: Icons.fitness_center_rounded,
        title: 'No workout logged today',
        message:
            'Try a light activity that suits you: 15 minutes of yoga, a bodyweight '
            'circuit, or a relaxed cycle around your neighbourhood.',
        level: CoachInsightLevel.encouragement,
      ));
    } else {
      insights.add(CoachInsight(
        icon: Icons.check_circle_rounded,
        title: 'Workout recorded',
        message:
            'You logged ${today.workoutCount} workout(s) today totalling '
            '${today.durationMinutes} active minutes. Great discipline!',
        level: CoachInsightLevel.positive,
      ));
    }

    // --- Weekly trend rules ---------------------------------------------
    final double change = AnalyticsService.instance
        .weeklyStepsChangePercent(previousWeek, currentWeek);
    if (change > 0) {
      insights.add(CoachInsight(
        icon: Icons.trending_up_rounded,
        title: 'Great progress',
        message:
            'Your average daily steps increased by ${change.toStringAsFixed(1)}% '
            'compared with last week (${previousWeek.averageSteps} to '
            '${currentWeek.averageSteps} steps per day).',
        level: CoachInsightLevel.positive,
      ));
    } else if (change < 0) {
      insights.add(CoachInsight(
        icon: Icons.trending_down_rounded,
        title: 'Weekly activity decreasing',
        message:
            'Your average daily steps dropped by ${change.abs().toStringAsFixed(1)}% '
            'compared with last week. Plan three short workouts this week to '
            'get back on track.',
        level: CoachInsightLevel.encouragement,
      ));
    } else if (currentWeek.totalSteps == 0) {
      insights.add(CoachInsight(
        icon: Icons.auto_graph_rounded,
        title: 'Start building your history',
        message:
            'No activity recorded this week yet. Log today\'s steps or a workout '
            'and your coach will start tracking your trends.',
        level: CoachInsightLevel.neutral,
      ));
    }

    // --- Consistency rules ----------------------------------------------
    if (currentWeek.workoutDays >= 5) {
      insights.add(CoachInsight(
        icon: Icons.event_available_rounded,
        title: 'Consistency champion',
        message:
            'You worked out on ${currentWeek.workoutDays} of 7 days this week. '
            'This regularity is what drives long-term fitness gains.',
        level: CoachInsightLevel.positive,
      ));
    } else if (currentWeek.workoutDays >= 3) {
      insights.add(CoachInsight(
        icon: Icons.event_repeat_rounded,
        title: 'Good consistency',
        message:
            'You recorded workouts on ${currentWeek.workoutDays} days this week. '
            'Adding one more session would make it an excellent week.',
        level: CoachInsightLevel.positive,
      ));
    }

    if (insights.isEmpty) {
      insights.add(CoachInsight(
        icon: Icons.insights_rounded,
        title: 'Your coach is ready',
        message:
            'Record activities, workouts and goals, and personalised '
            'recommendations will appear here.',
        level: CoachInsightLevel.neutral,
      ));
    }

    return insights;
  }

  /// Suggests a realistic next step goal: roughly 10% above the current
  /// weekly average, bounded by sensible limits.
  GoalSuggestion suggestStepGoal(int averageDailySteps, double currentTarget) {
    final int average = averageDailySteps <= 0
        ? AppConstants.defaultStepGoal ~/ 2
        : averageDailySteps;
    int suggested = (average * 1.1).round();
    if (suggested < 1000) {
      suggested = 1000;
    }
    if (suggested > 30000) {
      suggested = 30000;
    }
    if ((suggested - currentTarget).abs() < 250) {
      suggested = currentTarget.round();
    }
    return GoalSuggestion(
      currentAverage: averageDailySteps,
      suggestedTarget: suggested,
    );
  }
}
