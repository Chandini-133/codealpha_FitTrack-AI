/// Application-wide constants for FitTrack AI.
class AppConstants {
  static const String appName = 'FitTrack AI';
  static const String appTagline = 'Smart Fitness Tracking & Coaching';

  // Preference keys.
  static const String prefOnboardingDone = 'onboarding_done';
  static const String prefProfileCreated = 'profile_created';
  static const String prefThemeMode = 'theme_mode';

  // Activity types for manual step / calorie logging.
  static const List<String> activityTypes = <String>[
    'Walking',
    'Running',
    'Jogging',
    'Cycling',
    'Hiking',
    'Other',
  ];

  // Workout categories.
  static const List<String> workoutCategories = <String>[
    'Cardio',
    'Strength',
    'Yoga',
    'Sports',
    'Other',
  ];

  // Workout examples shown as quick chips in the workout logger.
  static const Map<String, List<String>> categoryExamples = <String, List<String>>{
    'Cardio': ['Running', 'Cycling', 'Brisk walk'],
    'Strength': ['Weightlifting', 'Push-ups', 'Squats'],
    'Yoga': ['Meditation', 'Stretching', 'Yoga flow'],
    'Sports': ['Badminton', 'Cricket', 'Football'],
    'Other': ['Custom exercise'],
  };

  // Goal type keys stored in the fitness_goals table.
  static const String goalTypeSteps = 'steps';
  static const String goalTypeCalories = 'calories';
  static const String goalTypeDuration = 'duration';

  // Default goals applied during profile setup.
  static const int defaultStepGoal = 8000;
  static const double defaultCalorieGoal = 300;
  static const int defaultDurationGoal = 45;

  static const String disclaimer =
      'FitTrack AI provides general fitness tracking and motivational suggestions only. '
      'Activity and calorie entries are user-provided estimates and are not medical advice.';
}
