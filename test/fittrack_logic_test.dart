import 'package:flutter_test/flutter_test.dart';

import 'package:fittrack_ai/models/activity_model.dart';
import 'package:fittrack_ai/models/goal_model.dart';
import 'package:fittrack_ai/models/workout_model.dart';
import 'package:fittrack_ai/services/analytics_service.dart';
import 'package:fittrack_ai/services/recommendation_service.dart';
import 'package:fittrack_ai/utils/constants.dart';

void main() {
  group('Goal progress', () {
    test('computes completion percentage of a step goal', () {
      const FitnessGoal goal = FitnessGoal(
        goalType: AppConstants.goalTypeSteps,
        targetValue: 8000,
        currentValue: 6000,
        createdDate: '2026-01-01',
      );
      expect(goal.progress, closeTo(0.75, 0.0001));
    });

    test('clamps progress above 100 percent', () {
      const FitnessGoal goal = FitnessGoal(
        goalType: AppConstants.goalTypeCalories,
        targetValue: 300,
        currentValue: 900,
        createdDate: '2026-01-01',
      );
      expect(goal.progress, 1.0);
    });

    test('handles a zero target', () {
      const FitnessGoal goal = FitnessGoal(
        goalType: AppConstants.goalTypeDuration,
        targetValue: 0,
        currentValue: 40,
        createdDate: '2026-01-01',
      );
      expect(goal.progress, 0.0);
    });
  });

  group('Goal completion percent helper', () {
    test('matches the specification example', () {
      expect(
        AnalyticsService.goalCompletionPercent(6000, 8000),
        closeTo(75, 0.0001),
      );
    });

    test('caps at 100 percent', () {
      expect(
        AnalyticsService.goalCompletionPercent(9000, 8000),
        100,
      );
    });
  });

  group('Weekly stats', () {
    final DateTime monday = DateTime(2026, 11, 30); // a Monday

    test('week start is the Monday of the given week', () {
      final DateTime result = AnalyticsService.instance.weekStartOf(
        monday.add(const Duration(days: 3)),
      );
      expect(result.weekday, DateTime.monday);
      expect(result.day, 30);
    });

    test('computes the weekly steps change percent', () {
      WeeklyStats build(int averageSteps) {
        return WeeklyStats(
          weekStart: monday,
          days: List<DailyStat>.generate(
            7,
            (int index) => DailyStat(
              date: monday.add(Duration(days: index)),
              steps: averageSteps,
            ),
          ),
          totalSteps: averageSteps * 7,
          totalCalories: 0,
          totalMinutes: 0,
          workoutDays: 0,
          mostActiveDay: null,
        );
      }

      final WeeklyStats previous = build(4000);
      final WeeklyStats current = build(5500);

      expect(
        AnalyticsService.instance
            .weeklyStepsChangePercent(previous, current),
        closeTo(37.5, 0.0001),
      );
    });

    test('returns zero change when previous week had no steps', () {
      final WeeklyStats empty = WeeklyStats(
        weekStart: monday,
        days: List<DailyStat>.generate(
          7,
          (int index) =>
              DailyStat(date: monday.add(Duration(days: index))),
        ),
        totalSteps: 0,
        totalCalories: 0,
        totalMinutes: 0,
        workoutDays: 0,
        mostActiveDay: null,
      );
      final WeeklyStats filled = WeeklyStats(
        weekStart: monday,
        days: List<DailyStat>.generate(
          7,
          (int index) => DailyStat(
            date: monday.add(Duration(days: index)),
            steps: 3000,
          ),
        ),
        totalSteps: 21000,
        totalCalories: 0,
        totalMinutes: 0,
        workoutDays: 0,
        mostActiveDay: null,
      );

      expect(
        AnalyticsService.instance.weeklyStepsChangePercent(empty, filled),
        0,
      );
    });
  });

  group('Smart Fitness Coach rules', () {
    final RecommendationService coach = RecommendationService.instance;

    const GoalsSnapshot goals = GoalsSnapshot(
      stepGoal: 8000,
      calorieGoal: 300,
      durationGoal: 45,
    );

    DaySummary summary({
      int steps = 0,
      double calories = 0,
      int minutes = 0,
      int workouts = 0,
    }) {
      return DaySummary(
        date: DateTime(2026, 12, 31),
        steps: steps,
        calories: calories,
        durationMinutes: minutes,
        workoutCount: workouts,
      );
    }

    WeeklyStats weekStats({
      int stepsPerDay = 0,
      int workoutDays = 0,
    }) {
      final DateTime monday = DateTime(2026, 12, 28);
      return WeeklyStats(
        weekStart: monday,
        days: List<DailyStat>.generate(
          7,
          (int index) => DailyStat(
            date: monday.add(Duration(days: index)),
            steps: stepsPerDay,
            workouts: workoutDays > index ? 1 : 0,
          ),
        ),
        totalSteps: stepsPerDay * 7,
        totalCalories: 0,
        totalMinutes: 0,
        workoutDays: workoutDays,
        mostActiveDay: stepsPerDay > 0 ? 'Mon' : null,
      );
    }

    test('suggests a short walk when steps are very low', () {
      final CoachInsight insight =
          coach.headline(summary(steps: 1200), goals);
      expect(insight.title, 'Time to get moving');
    });

    test('encourages finishing the remaining steps near the target', () {
      final CoachInsight insight =
          coach.headline(summary(steps: 6800), goals);
      expect(insight.title, 'You are almost there');
      expect(insight.message, contains('1200 steps left'));
    });

    test('celebrates achieving the daily goal', () {
      final CoachInsight insight =
          coach.headline(summary(steps: 8200), goals);
      expect(insight.title, 'Daily step goal achieved!');
    });

    test('recommends a light activity when no workout exists', () async {
      final List<CoachInsight> insights = await coach.generateInsights(
        today: summary(steps: 5000),
        goals: goals,
        currentWeek: weekStats(stepsPerDay: 5000, workoutDays: 0),
        previousWeek: weekStats(stepsPerDay: 2000, workoutDays: 0),
      );
      expect(
        insights.any(
          (CoachInsight insight) =>
              insight.title == 'No workout logged today',
        ),
        isTrue,
      );
    });

    test('highlights weekly improvement', () async {
      final List<CoachInsight> insights = await coach.generateInsights(
        today: summary(steps: 5000),
        goals: goals,
        currentWeek: weekStats(stepsPerDay: 5500, workoutDays: 1),
        previousWeek: weekStats(stepsPerDay: 4000, workoutDays: 1),
      );
      expect(
        insights.any(
          (CoachInsight insight) => insight.title == 'Great progress',
        ),
        isTrue,
      );
    });

    test('encourages regular exercise when weekly activity decreases',
        () async {
      final List<CoachInsight> insights = await coach.generateInsights(
        today: summary(steps: 5000),
        goals: goals,
        currentWeek: weekStats(stepsPerDay: 3000, workoutDays: 1),
        previousWeek: weekStats(stepsPerDay: 5000, workoutDays: 1),
      );
      expect(
        insights.any(
          (CoachInsight insight) =>
              insight.title == 'Weekly activity decreasing',
        ),
        isTrue,
      );
    });

    test('praises consistent workout records', () async {
      final List<CoachInsight> insights = await coach.generateInsights(
        today: summary(steps: 9000, workouts: 1, minutes: 50),
        goals: goals,
        currentWeek: weekStats(stepsPerDay: 6000, workoutDays: 5),
        previousWeek: weekStats(stepsPerDay: 6000, workoutDays: 5),
      );
      expect(
        insights.any(
          (CoachInsight insight) =>
              insight.title == 'Consistency champion',
        ),
        isTrue,
      );
    });

    test('suggests a realistic next step goal', () {
      final GoalSuggestion suggestion =
          coach.suggestStepGoal(4000, 4000);
      expect(suggestion.currentAverage, 4000);
      expect(suggestion.suggestedTarget, 4400);
    });

    test('keeps the suggestion within sensible bounds', () {
      expect(
        coach.suggestStepGoal(0, 8000).suggestedTarget >= 1000,
        isTrue,
      );
    });
  });

  group('Models map to and from database rows', () {
    test('activity round trip keeps every column', () {
      const FitnessActivity original = FitnessActivity(
        activityId: 7,
        activityType: 'Walking',
        steps: 4200,
        calories: 180.5,
        duration: 40,
        activityDate: '2026-12-31',
        note: 'morning walk',
      );
      final FitnessActivity restored =
          FitnessActivity.fromMap(original.toMap());
      expect(restored.activityId, 7);
      expect(restored.steps, 4200);
      expect(restored.calories, 180.5);
      expect(restored.note, 'morning walk');
    });

    test('workout round trip keeps every column', () {
      const WorkoutRecord original = WorkoutRecord(
        workoutId: 3,
        workoutName: 'Push-ups',
        category: 'Strength',
        duration: 25,
        calories: 120,
        workoutDate: '2026-12-30',
      );
      final WorkoutRecord restored =
          WorkoutRecord.fromMap(original.toMap());
      expect(restored.workoutId, 3);
      expect(restored.category, 'Strength');
      expect(restored.duration, 25);
    });
  });
}
