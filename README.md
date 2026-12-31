# FitTrack AI

**Smart Fitness Tracking and Personalised Activity Recommendation Application**

- Internship: CodeAlpha - App Development, Task 3 (Fitness Tracker App)
- Platform: Android
- Framework: Flutter (Dart)
- Database: SQLite via `sqflite`
- Charts: `fl_chart`
- Preferences: `shared_preferences`
- UI: Material 3, adaptive light/dark theme

## Overview

FitTrack AI records, monitors and analyses daily physical activity, then uses
an intelligent **rule-based recommendation engine** (the Smart Fitness Coach)
to help users improve their consistency.

The app tracks:

- Daily steps (manual entry with progress ring and 7-day history)
- Calories burned (user-provided estimates, combined across activities and
  workouts without double counting)
- Workout duration and categories (Cardio, Strength, Yoga, Sports, Other)
- Daily goal completion and weekly analytics

> FitTrack AI ships general fitness tracking and motivational suggestions.
> Calorie and activity entries are user-provided estimates and are not
> medical advice.

## Feature modules

| Module | What it does |
| --- | --- |
| User Dashboard | Real-time daily overview: steps, calories, workout minutes, goal completion and the headline coach recommendation, all computed from SQLite |
| Steps Tracker | Manual step entry, editable daily target, circular progress indicator, 7-day step history with per-day goal completion |
| Calories Tracker | Calories recorded per activity and per workout, daily totals and weekly calorie trend chart |
| Workout Logger | Add / edit / delete workouts with name, category, duration, optional calories, date and notes |
| Activity History | Filterable history (7 / 30 / all days), grouped per day with daily totals, with edit and delete on every record |
| Weekly Analytics | fl_chart bar charts for steps and calories, weekly totals, most active day, comparison with the previous week and workout consistency ring |
| Fitness Goals | Configurable daily step, calorie and workout duration targets with live progress and achievement messages |
| Smart Fitness Coach | See below |
| Profile & Settings | Profile setup and editing, theme selection (light / dark / system) and full local data reset |

### Smart Fitness Coach (special feature)

The coach is an intelligent rule-based engine, not a trained ML model. It
analyses the daily summary, current goals, this week's stats, last week's
stats and workout consistency, then produces personalised insights such as:

- Steps below 3,000 - suggests a short walk
- Steps close to target - encourages completing the remaining steps
- Goal achieved - congratulates the user
- No workout today - suggests a suitable light activity
- Weekly activity decreasing - encourages regular exercise
- Consistent workout records - highlights the streak
- Progress insight - reports the percentage change in average daily steps
  versus last week
- Goal recommendation - suggests a realistic next step target (about 10%
  above the weekly average), presented as an optional suggestion

## Architecture

The app follows a layered structure:

```
Presentation (screens + widgets)
        |
Business logic (ActivityService, AnalyticsService, RecommendationService, AppState)
        |
Data layer (DatabaseService -> SQLite)
```

`AppState` (a ChangeNotifier) recomputes every derived value from SQLite after
each data mutation, so dashboards, analytics and coach screens always show
real data. Screens listen to it with `ListenableBuilder`.

## Database schema

Four tables are created on first launch (version 1):

- `user_profile(user_id, name, age, daily_step_goal, daily_calorie_goal, daily_duration_goal)`
- `fitness_activities(activity_id, activity_type, steps, calories, duration, activity_date, note)`
- `workout_records(workout_id, workout_name, category, duration, calories, workout_date, note)`
- `fitness_goals(goal_id UNIQUE goal_type, target_value, current_value, created_date)`

Dates are stored as `yyyy-MM-dd` strings and indexed for fast weekly queries.
Daily totals aggregate each table separately in SQL, so activity and workout
records are never counted twice.

## Project structure

```
lib/
├── main.dart
├── models/        user_model.dart, activity_model.dart, workout_model.dart, goal_model.dart
├── screens/       splash, onboarding, profile_setup, dashboard, activity,
│                  workout, history, analytics, goals, coach, profile, home_shell
├── services/      database_service.dart, activity_service.dart,
│                  analytics_service.dart, recommendation_service.dart, app_state.dart
├── widgets/       activity_card.dart, progress_card.dart, goal_progress.dart, weekly_chart.dart
└── utils/         app_theme.dart, constants.dart
test/
└── fittrack_logic_test.dart   unit tests for goals, analytics and coach rules
```

## Getting started

```bash
flutter pub get
flutter run                 # on a connected Android device or emulator
flutter analyze
flutter test
flutter build apk --release
```

Requires Flutter 3.x with the Android toolchain installed.

## Testing checklist used during development

| Scenario | Expected result |
| --- | --- |
| Add workout | Saved and listed under the workout logger |
| Edit workout / activity | Updated values appear in the history list |
| Delete workout / activity | Record removed and totals update |
| Add steps | Dashboard and steps tracker update immediately |
| Set daily goal | Progress percentages recalculate |
| View analytics | Weekly step and calorie bar charts render |
| No activity recorded | Coach suggests a light activity |
| Complete daily goal | Achievement message shown on dashboard and goals |
| Restart application | Records retained (SQLite persistence) |

Unit tests under `test/` cover goal completion maths, weekly trend
calculation (including the 37.5% improvement example) and every coach rule.

## Future enhancements

- Automatic step counting with the phone's step sensor
- Google Fit / Health Connect integration
- Wearable device support
- ML-based activity prediction
- Cloud backup (Firebase) and notification reminders

These are intentionally out of scope until the core app is stable.
