import '../models/activity_model.dart';
import 'activity_service.dart';

/// Totals for one day inside a weekly report.
class DailyStat {
  const DailyStat({
    required this.date,
    this.steps = 0,
    this.calories = 0,
    this.minutes = 0,
    this.workouts = 0,
  });

  final DateTime date;
  final int steps;
  final double calories;
  final int minutes;
  final int workouts;
}

/// Aggregate figures for one calendar week (Monday to Sunday).
class WeeklyStats {
  const WeeklyStats({
    required this.weekStart,
    required this.days,
    required this.totalSteps,
    required this.totalCalories,
    required this.totalMinutes,
    required this.workoutDays,
    required this.mostActiveDay,
  });

  final DateTime weekStart;

  /// Always seven entries, Monday first, one per day of the week.
  final List<DailyStat> days;

  final int totalSteps;
  final double totalCalories;
  final int totalMinutes;

  /// Number of days with at least one workout recorded.
  final int workoutDays;

  /// Weekday name of the day with the highest step count; null if all days
  /// recorded zero steps.
  final String? mostActiveDay;

  int get averageSteps => days.isEmpty ? 0 : (totalSteps / days.length).round();

  bool containsDate(DateTime date) {
    final DateTime day = DateTime(date.year, date.month, date.day);
    final DateTime start = DateTime(weekStart.year, weekStart.month, weekStart.day);
    final DateTime end = start.add(const Duration(days: 6));
    return !day.isBefore(start) && !day.isAfter(end);
  }
}

class AnalyticsService {
  AnalyticsService._();

  static final AnalyticsService instance = AnalyticsService._();

  ActivityService get _activityService => ActivityService.instance;

  static const List<String> _weekdayNames = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static List<String> get weekdayNames => _weekdayNames;

  /// Monday 00:00 of the week containing [date].
  DateTime weekStartOf(DateTime date) {
    final DateTime day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  /// Builds the weekly report for the week containing [anchorDate].
  Future<WeeklyStats> getWeekStats(DateTime anchorDate) async {
    final DateTime weekStart = weekStartOf(anchorDate);
    final List<DailyStat> days = <DailyStat>[];

    int totalSteps = 0;
    double totalCalories = 0;
    int totalMinutes = 0;
    int workoutDays = 0;
    int bestSteps = 0;
    String? mostActiveDay;

    final List<Future<void>> dayLoads = <Future<void>>[];
    for (int offset = 0; offset < 7; offset++) {
      final DateTime date = weekStart.add(Duration(days: offset));
      dayLoads.add(() async {
        final DaySummary summary = await _activityService.getDaySummary(date);
        final DailyStat stat = DailyStat(
          date: date,
          steps: summary.steps,
          calories: summary.calories,
          minutes: summary.durationMinutes,
          workouts: summary.workoutCount,
        );
        days.add(stat);
        totalSteps += stat.steps;
        totalCalories += stat.calories;
        totalMinutes += stat.minutes;
        if (stat.workouts > 0) {
          workoutDays += 1;
        }
      }());
    }
    await Future.wait(dayLoads);

    for (final DailyStat stat in days) {
      if (stat.steps > bestSteps) {
        bestSteps = stat.steps;
        mostActiveDay = _weekdayNames[stat.date.weekday - 1];
      }
    }

    days.sort((DailyStat a, DailyStat b) => a.date.compareTo(b.date));

    return WeeklyStats(
      weekStart: weekStart,
      days: days,
      totalSteps: totalSteps,
      totalCalories: totalCalories,
      totalMinutes: totalMinutes,
      workoutDays: workoutDays,
      mostActiveDay: bestSteps > 0 ? mostActiveDay : null,
    );
  }

  /// Percentage change of average daily steps between two weeks. Returns 0
  /// when the previous week had no steps recorded.
  double weeklyStepsChangePercent(WeeklyStats previous, WeeklyStats current) {
    final double prevAvg = previous.averageSteps.toDouble();
    final double currAvg = current.averageSteps.toDouble();
    if (prevAvg <= 0) {
      return 0;
    }
    return ((currAvg - prevAvg) / prevAvg) * 100;
  }

  /// Percentage of goal completion for a value against its target.
  static double goalCompletionPercent(double value, double target) {
    if (target <= 0) {
      return 0;
    }
    final double percent = (value / target) * 100;
    if (percent.isNaN) {
      return 0;
    }
    return percent.clamp(0, 100).toDouble();
  }
}

/// Convenience holder for the live targets used across screens.
class GoalsSnapshot {
  const GoalsSnapshot({
    this.stepGoal = 8000,
    this.calorieGoal = 300,
    this.durationGoal = 45,
  });

  final double stepGoal;
  final double calorieGoal;
  final double durationGoal;
}
