import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';
import 'activity_service.dart';
import 'analytics_service.dart';
import 'database_service.dart';
import 'recommendation_service.dart';

/// Single source of truth for data shown on the dashboard, analytics and
/// coach screens. Screens call [refresh] after any data mutation so every
/// view always reads real database values.
class AppState extends ChangeNotifier {
  AppState._();

  static final AppState instance = AppState._();

  UserProfile? profile;
  GoalsSnapshot goals = const GoalsSnapshot();
  DaySummary today = DaySummary(date: DateTime.now());
  WeeklyStats currentWeek = WeeklyStats(
    weekStart: AnalyticsService.instance.weekStartOf(DateTime.now()),
    days: const <DailyStat>[],
    totalSteps: 0,
    totalCalories: 0,
    totalMinutes: 0,
    workoutDays: 0,
    mostActiveDay: null,
  );
  WeeklyStats previousWeek = WeeklyStats(
    weekStart: AnalyticsService.instance
        .weekStartOf(DateTime.now().subtract(const Duration(days: 7))),
    days: const <DailyStat>[],
    totalSteps: 0,
    totalCalories: 0,
    totalMinutes: 0,
    workoutDays: 0,
    mostActiveDay: null,
  );
  CoachInsight headlineInsight = const CoachInsight(
    icon: Icons.insights_rounded,
    title: 'Welcome to FitTrack AI',
    message: 'Record your first activity to unlock personalised coaching.',
    level: CoachInsightLevel.neutral,
  );
  List<CoachInsight> insights = const <CoachInsight>[];
  GoalSuggestion goalSuggestion = const GoalSuggestion(
    currentAverage: 0,
    suggestedTarget: AppConstants.defaultStepGoal,
  );

  ThemeMode themeMode = ThemeMode.system;
  bool loaded = false;

  /// Recomputes every derived value from the SQLite database.
  Future<void> refresh() async {
    final ActivityService activities = ActivityService.instance;
    final AnalyticsService analytics = AnalyticsService.instance;
    final RecommendationService coach = RecommendationService.instance;

    final DateTime now = DateTime.now();

    profile = await activities.getUserProfile();

    final GoalsSnapshot snapshot = await _loadGoals();
    goals = snapshot;

    final DaySummary summary = await activities.getDaySummary(now);
    today = summary;

    // Refresh cached goal progress values.
    await activities.setGoal(
      AppConstants.goalTypeSteps,
      snapshot.stepGoal,
      currentValue: summary.steps.toDouble(),
    );
    await activities.setGoal(
      AppConstants.goalTypeCalories,
      snapshot.calorieGoal,
      currentValue: summary.calories,
    );
    await activities.setGoal(
      AppConstants.goalTypeDuration,
      snapshot.durationGoal,
      currentValue: summary.durationMinutes.toDouble(),
    );

    currentWeek = await analytics.getWeekStats(now);
    previousWeek = await analytics.getWeekStats(
      now.subtract(const Duration(days: 7)),
    );

    headlineInsight = coach.headline(summary, snapshot);
    insights = await coach.generateInsights(
      today: summary,
      goals: snapshot,
      currentWeek: currentWeek,
      previousWeek: previousWeek,
    );

    final int averageSteps = await activities.averageDailySteps();
    goalSuggestion = coach.suggestStepGoal(averageSteps, snapshot.stepGoal);

    loaded = true;
    notifyListeners();
  }

  Future<GoalsSnapshot> _loadGoals() async {
    final GoalsSnapshot defaults = GoalsSnapshot(
      stepGoal: profile?.dailyStepGoal.toDouble() ??
          AppConstants.defaultStepGoal.toDouble(),
      calorieGoal: profile?.dailyCalorieGoal ?? AppConstants.defaultCalorieGoal,
      durationGoal: profile?.dailyDurationGoal.toDouble() ??
          AppConstants.defaultDurationGoal.toDouble(),
    );

    final double steps = await _goalTarget(
      AppConstants.goalTypeSteps,
      defaults.stepGoal,
    );
    final double calories = await _goalTarget(
      AppConstants.goalTypeCalories,
      defaults.calorieGoal,
    );
    final double duration = await _goalTarget(
      AppConstants.goalTypeDuration,
      defaults.durationGoal,
    );

    return GoalsSnapshot(
      stepGoal: steps,
      calorieGoal: calories,
      durationGoal: duration,
    );
  }

  Future<double> _goalTarget(String goalType, double fallback) async {
    final goal = await ActivityService.instance.getGoal(goalType);
    if (goal == null || goal.targetValue <= 0) {
      return fallback;
    }
    return goal.targetValue;
  }

  /// Loads theme preference and initial data at startup.
  Future<void> bootstrap() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String stored = prefs.getString(AppConstants.prefThemeMode) ?? 'system';
    themeMode = switch (stored) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    await refresh();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.prefThemeMode,
      switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );
  }

  /// Clears all fitness records (keeps onboarding/profile flags intact).
  Future<void> resetAllData() async {
    await DatabaseService.instance.resetDatabase();
    await refresh();
  }
}
