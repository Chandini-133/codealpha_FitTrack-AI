import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import '../models/activity_model.dart';
import '../models/goal_model.dart';
import '../models/user_model.dart';
import '../models/workout_model.dart';
import '../utils/constants.dart';
import 'database_service.dart';

/// Business-logic layer for activities, workouts, profile and goals.
class ActivityService {
  ActivityService._();

  static final ActivityService instance = ActivityService._();

  Future<Database> get _db async => DatabaseService.instance.database;

  String formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  DateTime parseDate(String value) => DateTime.tryParse(value) ?? DateTime.now();

  // ---------------------------------------------------------------- profile

  Future<UserProfile?> getUserProfile() async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows =
        await db.query('user_profile', orderBy: 'user_id DESC', limit: 1);
    if (rows.isEmpty) {
      return null;
    }
    return UserProfile.fromMap(rows.first);
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    final Database db = await _db;
    final Map<String, Object?> values = profile.toMap()
      ..remove('user_id');
    final int count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM user_profile'),
        ) ??
        0;
    if (count == 0) {
      await db.insert('user_profile', values);
    } else {
      await db.update('user_profile', values);
    }
    // Keep the goal table aligned with the profile defaults.
    await setGoal(AppConstants.goalTypeSteps, profile.dailyStepGoal.toDouble());
    await setGoal(AppConstants.goalTypeCalories, profile.dailyCalorieGoal);
    await setGoal(AppConstants.goalTypeDuration, profile.dailyDurationGoal.toDouble());
  }

  // ------------------------------------------------------------------ goals

  Future<List<FitnessGoal>> getAllGoals() async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query('fitness_goals');
    return rows.map(FitnessGoal.fromMap).toList();
  }

  Future<FitnessGoal?> getGoal(String goalType) async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query(
      'fitness_goals',
      where: 'goal_type = ?',
      whereArgs: <Object>[goalType],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return FitnessGoal.fromMap(rows.first);
  }

  /// Inserts or updates the target of a goal and stores the current day's
  /// progress as `current_value`.
  Future<void> setGoal(
    String goalType,
    double targetValue, {
    double currentValue = 0,
  }) async {
    final Database db = await _db;
    final Map<String, Object?> values = <String, Object?>{
      'goal_type': goalType,
      'target_value': targetValue,
      'current_value': currentValue,
      'created_date': formatDate(DateTime.now()),
    };
    await db.insert(
      'fitness_goals',
      values,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _syncProfileGoal(goalType, targetValue);
  }

  Future<void> _syncProfileGoal(String goalType, double targetValue) async {
    final UserProfile? profile = await getUserProfile();
    if (profile == null) {
      return;
    }
    UserProfile updated = profile;
    switch (goalType) {
      case AppConstants.goalTypeSteps:
        updated = profile.copyWith(dailyStepGoal: targetValue.round());
      case AppConstants.goalTypeCalories:
        updated = profile.copyWith(dailyCalorieGoal: targetValue);
      case AppConstants.goalTypeDuration:
        updated = profile.copyWith(dailyDurationGoal: targetValue.round());
    }
    if (updated != profile) {
      final Database db = await _db;
      final Map<String, Object?> values = updated.toMap()
        ..remove('user_id')
        ..remove('name')
        ..remove('age');
      await db.update('user_profile', values);
    }
  }

  // ------------------------------------------------------------- activities

  Future<int> insertActivity(FitnessActivity activity) async {
    final Database db = await _db;
    final Map<String, Object?> values = activity.toMap()
      ..remove('activity_id');
    return db.insert('fitness_activities', values);
  }

  Future<void> updateActivity(FitnessActivity activity) async {
    final Database db = await _db;
    final Map<String, Object?> values = activity.toMap()
      ..remove('activity_id');
    await db.update(
      'fitness_activities',
      values,
      where: 'activity_id = ?',
      whereArgs: <Object?>[activity.activityId],
    );
  }

  Future<void> deleteActivity(int activityId) async {
    final Database db = await _db;
    await db.delete(
      'fitness_activities',
      where: 'activity_id = ?',
      whereArgs: <Object>[activityId],
    );
  }

  Future<List<FitnessActivity>> getActivitiesBetween(
    DateTime start,
    DateTime end,
  ) async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query(
      'fitness_activities',
      where: 'activity_date >= ? AND activity_date <= ?',
      whereArgs: <Object>[formatDate(start), formatDate(end)],
      orderBy: 'activity_date DESC, activity_id DESC',
    );
    return rows.map(FitnessActivity.fromMap).toList();
  }

  Future<List<FitnessActivity>> getActivitiesForDate(DateTime date) =>
      getActivitiesBetween(date, date);

  // --------------------------------------------------------------- workouts

  Future<int> insertWorkout(WorkoutRecord workout) async {
    final Database db = await _db;
    final Map<String, Object?> values = workout.toMap()
      ..remove('workout_id');
    return db.insert('workout_records', values);
  }

  Future<void> updateWorkout(WorkoutRecord workout) async {
    final Database db = await _db;
    final Map<String, Object?> values = workout.toMap()
      ..remove('workout_id');
    await db.update(
      'workout_records',
      values,
      where: 'workout_id = ?',
      whereArgs: <Object?>[workout.workoutId],
    );
  }

  Future<void> deleteWorkout(int workoutId) async {
    final Database db = await _db;
    await db.delete(
      'workout_records',
      where: 'workout_id = ?',
      whereArgs: <Object>[workoutId],
    );
  }

  Future<List<WorkoutRecord>> getWorkoutsBetween(
    DateTime start,
    DateTime end,
  ) async {
    final Database db = await _db;
    final List<Map<String, Object?>> rows = await db.query(
      'workout_records',
      where: 'workout_date >= ? AND workout_date <= ?',
      whereArgs: <Object>[formatDate(start), formatDate(end)],
      orderBy: 'workout_date DESC, workout_id DESC',
    );
    return rows.map(WorkoutRecord.fromMap).toList();
  }

  Future<List<WorkoutRecord>> getWorkoutsForDate(DateTime date) =>
      getWorkoutsBetween(date, date);

  // ------------------------------------------------------------- summaries

  /// Aggregated totals for a single day. Calories and duration combine the
  /// activity and workout tables; both are counted at most once per record so
  /// daily totals never double count.
  Future<DaySummary> getDaySummary(DateTime date) async {
    final Database db = await _db;
    final String day = formatDate(date);

    final List<Map<String, Object?>> activityTotals = await db.rawQuery('''
      SELECT
        COALESCE(SUM(steps), 0) AS steps,
        COALESCE(SUM(calories), 0) AS calories,
        COALESCE(SUM(duration), 0) AS duration
      FROM fitness_activities
      WHERE activity_date = ?
    ''', <Object>[day]);

    final List<Map<String, Object?>> workoutTotals = await db.rawQuery('''
      SELECT
        COALESCE(SUM(calories), 0) AS calories,
        COALESCE(SUM(duration), 0) AS duration,
        COUNT(*) AS workouts
      FROM workout_records
      WHERE workout_date = ?
    ''', <Object>[day]);

    final Map<String, Object?> a = activityTotals.first;
    final Map<String, Object?> w = workoutTotals.first;

    return DaySummary(
      date: DateTime(date.year, date.month, date.day),
      steps: ((a['steps'] as num?) ?? 0).toInt(),
      calories: ((a['calories'] as num?) ?? 0).toDouble() +
          ((w['calories'] as num?) ?? 0).toDouble(),
      durationMinutes: ((a['duration'] as num?) ?? 0).toInt() +
          ((w['duration'] as num?) ?? 0).toInt(),
      workoutCount: ((w['workouts'] as num?) ?? 0).toInt(),
    );
  }

  /// Returns the distinct dates (within the last [days] days, including
  /// today) on which at least one workout or activity was recorded.
  Future<Set<String>> getActiveDates({int days = 7}) async {
    final Database db = await _db;
    final DateTime today = DateTime.now();
    final DateTime start = today.subtract(Duration(days: days - 1));
    final String from = formatDate(DateTime(start.year, start.month, start.day));
    final String to = formatDate(DateTime(today.year, today.month, today.day));

    final Set<String> dates = <String>{};
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT day FROM ('
      'SELECT activity_date AS day FROM fitness_activities '
      'UNION ALL SELECT workout_date AS day FROM workout_records) '
      'WHERE day BETWEEN ? AND ?',
      <Object>[from, to],
    );
    dates.addAll(rows.map((Map<String, Object?> row) => row['day'] as String));
    return dates;
  }

  /// Number of distinct days with a workout record within a date range.
  Future<int> getWorkoutDayCount(DateTime start, DateTime end) async {
    final Database db = await _db;
    final int? count = Sqflite.firstIntValue(await db.rawQuery('''
      SELECT COUNT(DISTINCT workout_date) FROM workout_records
      WHERE workout_date BETWEEN ? AND ?
    ''', <Object>[
      formatDate(DateTime(start.year, start.month, start.day)),
      formatDate(DateTime(end.year, end.month, end.day)),
    ]));
    return count ?? 0;
  }

  /// Average daily steps over the last [days] days (days with no data count
  /// as zero), used for realistic goal suggestions.
  Future<int> averageDailySteps({int days = 7}) async {
    final DateTime end = DateTime.now();
    final DateTime start = end.subtract(Duration(days: days - 1));
    final List<FitnessActivity> activities =
        await getActivitiesBetween(DateTime(start.year, start.month, start.day), end);
    final Map<String, int> perDay = <String, int>{};
    for (final FitnessActivity activity in activities) {
      perDay[activity.activityDate] =
          (perDay[activity.activityDate] ?? 0) + activity.steps;
    }
    final int totalSteps = perDay.values.fold<int>(0, (int sum, int value) => sum + value);
    return totalSteps == 0 ? 0 : (totalSteps / math.max(1, days)).round();
  }
}
