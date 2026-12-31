/// Row of the `workout_records` table.
class WorkoutRecord {
  const WorkoutRecord({
    this.workoutId,
    required this.workoutName,
    required this.category,
    required this.duration,
    this.calories = 0,
    required this.workoutDate,
    this.note,
  });

  final int? workoutId;
  final String workoutName;
  final String category;

  /// Duration in minutes.
  final int duration;

  /// Calories burned (user-provided estimate).
  final double calories;

  /// Storage format: yyyy-MM-dd.
  final String workoutDate;

  final String? note;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'workout_id': workoutId,
      'workout_name': workoutName,
      'category': category,
      'duration': duration,
      'calories': calories,
      'workout_date': workoutDate,
      'note': note,
    };
  }

  factory WorkoutRecord.fromMap(Map<String, Object?> map) {
    return WorkoutRecord(
      workoutId: map['workout_id'] as int?,
      workoutName: (map['workout_name'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'Other',
      duration: (map['duration'] as num?)?.toInt() ?? 0,
      calories: (map['calories'] as num?)?.toDouble() ?? 0,
      workoutDate: (map['workout_date'] as String?) ?? '',
      note: map['note'] as String?,
    );
  }

  WorkoutRecord copyWith({
    int? workoutId,
    String? workoutName,
    String? category,
    int? duration,
    double? calories,
    String? workoutDate,
    String? note,
  }) {
    return WorkoutRecord(
      workoutId: workoutId ?? this.workoutId,
      workoutName: workoutName ?? this.workoutName,
      category: category ?? this.category,
      duration: duration ?? this.duration,
      calories: calories ?? this.calories,
      workoutDate: workoutDate ?? this.workoutDate,
      note: note ?? this.note,
    );
  }
}
