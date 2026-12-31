/// Row of the `user_profile` table.
class UserProfile {
  const UserProfile({
    this.userId,
    required this.name,
    required this.age,
    required this.dailyStepGoal,
    required this.dailyCalorieGoal,
    required this.dailyDurationGoal,
  });

  final int? userId;
  final String name;
  final int age;
  final int dailyStepGoal;
  final double dailyCalorieGoal;
  final int dailyDurationGoal;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'user_id': userId,
      'name': name,
      'age': age,
      'daily_step_goal': dailyStepGoal,
      'daily_calorie_goal': dailyCalorieGoal,
      'daily_duration_goal': dailyDurationGoal,
    };
  }

  factory UserProfile.fromMap(Map<String, Object?> map) {
    return UserProfile(
      userId: map['user_id'] as int?,
      name: (map['name'] as String?) ?? '',
      age: (map['age'] as int?) ?? 0,
      dailyStepGoal: (map['daily_step_goal'] as int?) ?? 0,
      dailyCalorieGoal: (map['daily_calorie_goal'] as num?)?.toDouble() ?? 0,
      dailyDurationGoal: (map['daily_duration_goal'] as int?) ?? 0,
    );
  }

  UserProfile copyWith({
    int? userId,
    String? name,
    int? age,
    int? dailyStepGoal,
    double? dailyCalorieGoal,
    int? dailyDurationGoal,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      age: age ?? this.age,
      dailyStepGoal: dailyStepGoal ?? this.dailyStepGoal,
      dailyCalorieGoal: dailyCalorieGoal ?? this.dailyCalorieGoal,
      dailyDurationGoal: dailyDurationGoal ?? this.dailyDurationGoal,
    );
  }
}
