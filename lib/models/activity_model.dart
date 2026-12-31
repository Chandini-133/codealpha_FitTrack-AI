/// Row of the `fitness_activities` table: a manually logged step /
/// calorie activity such as walking or cycling.
class FitnessActivity {
  const FitnessActivity({
    this.activityId,
    required this.activityType,
    this.steps = 0,
    this.calories = 0,
    this.duration = 0,
    required this.activityDate,
    this.note,
  });

  final int? activityId;
  final String activityType;

  /// Steps recorded for this activity.
  final int steps;

  /// Calories burned (user-provided estimate).
  final double calories;

  /// Duration in minutes.
  final int duration;

  /// Storage format: yyyy-MM-dd.
  final String activityDate;

  final String? note;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'activity_id': activityId,
      'activity_type': activityType,
      'steps': steps,
      'calories': calories,
      'duration': duration,
      'activity_date': activityDate,
      'note': note,
    };
  }

  factory FitnessActivity.fromMap(Map<String, Object?> map) {
    return FitnessActivity(
      activityId: map['activity_id'] as int?,
      activityType: (map['activity_type'] as String?) ?? 'Other',
      steps: (map['steps'] as num?)?.toInt() ?? 0,
      calories: (map['calories'] as num?)?.toDouble() ?? 0,
      duration: (map['duration'] as num?)?.toInt() ?? 0,
      activityDate: (map['activity_date'] as String?) ?? '',
      note: map['note'] as String?,
    );
  }

  FitnessActivity copyWith({
    int? activityId,
    String? activityType,
    int? steps,
    double? calories,
    int? duration,
    String? activityDate,
    String? note,
  }) {
    return FitnessActivity(
      activityId: activityId ?? this.activityId,
      activityType: activityType ?? this.activityType,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      duration: duration ?? this.duration,
      activityDate: activityDate ?? this.activityDate,
      note: note ?? this.note,
    );
  }
}

/// Aggregated totals for a single day. Calories combine activity and workout
/// estimates without double counting, because each record is stored only once
/// in its own table.
class DaySummary {
  const DaySummary({
    required this.date,
    this.steps = 0,
    this.calories = 0,
    this.durationMinutes = 0,
    this.workoutCount = 0,
  });

  final DateTime date;
  final int steps;
  final double calories;
  final int durationMinutes;
  final int workoutCount;
}
