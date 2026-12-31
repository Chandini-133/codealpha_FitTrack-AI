import '../utils/constants.dart';

/// Row of the `fitness_goals` table. `currentValue` is a cached snapshot of
/// today's progress; live progress is always recalculated from activity data.
class FitnessGoal {
  const FitnessGoal({
    this.goalId,
    required this.goalType,
    required this.targetValue,
    this.currentValue = 0,
    required this.createdDate,
  });

  final int? goalId;

  /// One of [AppConstants.goalTypeSteps], [AppConstants.goalTypeCalories],
  /// [AppConstants.goalTypeDuration].
  final String goalType;
  final double targetValue;
  final double currentValue;

  /// Storage format: yyyy-MM-dd.
  final String createdDate;

  String get unit {
    switch (goalType) {
      case AppConstants.goalTypeSteps:
        return 'steps';
      case AppConstants.goalTypeCalories:
        return 'kcal';
      case AppConstants.goalTypeDuration:
        return 'min';
    }
    return '';
  }

  String get label {
    switch (goalType) {
      case AppConstants.goalTypeSteps:
        return 'Daily steps';
      case AppConstants.goalTypeCalories:
        return 'Daily calories';
      case AppConstants.goalTypeDuration:
        return 'Daily workout duration';
    }
    return goalType;
  }

  /// Progress towards the target, clamped to 0..1.
  double get progress {
    if (targetValue <= 0) {
      return 0;
    }
    final double value = currentValue / targetValue;
    if (value.isNaN) {
      return 0;
    }
    return value.clamp(0.0, 1.0).toDouble();
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'goal_id': goalId,
      'goal_type': goalType,
      'target_value': targetValue,
      'current_value': currentValue,
      'created_date': createdDate,
    };
  }

  factory FitnessGoal.fromMap(Map<String, Object?> map) {
    return FitnessGoal(
      goalId: map['goal_id'] as int?,
      goalType: (map['goal_type'] as String?) ?? '',
      targetValue: (map['target_value'] as num?)?.toDouble() ?? 0,
      currentValue: (map['current_value'] as num?)?.toDouble() ?? 0,
      createdDate: (map['created_date'] as String?) ?? '',
    );
  }
}
