import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/activity_service.dart';
import '../services/app_state.dart';
import '../utils/app_theme.dart';
import '../utils/constants.dart';
import 'goals_screen.dart';
import 'profile_setup_screen.dart';

/// Profile and settings: user details, goal management entry point, theme
/// preference, app information and data reset.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editProfile(BuildContext context) async {
    final AppState app = AppState.instance;
    final UserProfile? profile = app.profile;
    if (profile == null) {
      return;
    }

    final TextEditingController name =
        TextEditingController(text: profile.name);
    final TextEditingController age =
        TextEditingController(text: profile.age.toString());
    final TextEditingController steps =
        TextEditingController(text: profile.dailyStepGoal.toString());
    final TextEditingController calories = TextEditingController(
      text: profile.dailyCalorieGoal.toStringAsFixed(0),
    );
    final TextEditingController minutes = TextEditingController(
      text: profile.dailyDurationGoal.toString(),
    );

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: age,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Age'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: steps,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily step goal',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: calories,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Daily calorie goal (kcal)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: minutes,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily workout duration goal (min)',
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final UserProfile updated = profile.copyWith(
        name: name.text.trim().isEmpty ? profile.name : name.text.trim(),
        age: int.tryParse(age.text.trim()) ?? profile.age,
        dailyStepGoal:
            int.tryParse(steps.text.trim()) ?? profile.dailyStepGoal,
        dailyCalorieGoal:
            double.tryParse(calories.text.trim()) ?? profile.dailyCalorieGoal,
        dailyDurationGoal:
            int.tryParse(minutes.text.trim()) ?? profile.dailyDurationGoal,
      );
      await ActivityService.instance.saveUserProfile(updated);
      await AppState.instance.refresh();
    }

    name.dispose();
    age.dispose();
    steps.dispose();
    calories.dispose();
    minutes.dispose();
  }

  Future<void> _confirmReset(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Reset all data?'),
        content: const Text(
          'This permanently deletes your profile, activities, workouts and '
          'goals from the local database. You will complete profile setup '
          'again afterwards.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.prefProfileCreated, false);
      await AppState.instance.resetAllData();
      if (context.mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => const ProfileSetupScreen(),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: AppState.instance,
          builder: (BuildContext context, Widget? child) {
            final AppState app = AppState.instance;
            final UserProfile? profile = app.profile;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: <Widget>[
                Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: <Color>[AppTheme.seedColor, Color(0xFF00795A)],
                      ),
                    ),
                    child: Center(
                      child: Text(
                        (profile?.name.isEmpty ?? true)
                            ? '?'
                            : (profile!.name.substring(0, 1)).toUpperCase(),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    profile?.name ?? 'Athlete',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    profile == null
                        ? 'Complete setup to personalise your coaching'
                        : '${profile.age} years old - goals: '
                            '${profile.dailyStepGoal} steps, '
                            '${profile.dailyCalorieGoal.round()} kcal, '
                            '${profile.dailyDurationGoal} min',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Column(
                    children: <Widget>[
                      ListTile(
                        leading: const Icon(Icons.edit_rounded),
                        title: const Text('Edit profile'),
                        subtitle: const Text('Name, age and default goals'),
                        onTap: () => _editProfile(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.flag_rounded),
                        title: const Text('Fitness goals'),
                        subtitle: const Text(
                          'Manage daily step, calorie and duration targets',
                        ),
                        onTap: () => Navigator.of(context)
                            .push(MaterialPageRoute<void>(
                          builder: (_) => const GoalsScreen(),
                        )),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Settings',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Column(
                      children: <Widget>[
                        SegmentedButton<ThemeMode>(
                          segments: const <ButtonSegment<ThemeMode>>[
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_outlined),
                              label: Text('Light'),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_outlined),
                              label: Text('Auto'),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_outlined),
                              label: Text('Dark'),
                            ),
                          ],
                          selected: <ThemeMode>{app.themeMode},
                          onSelectionChanged: (Set<ThemeMode> selection) =>
                              app.setThemeMode(selection.first),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: <Widget>[
                      ListTile(
                        leading: const Icon(Icons.restart_alt_rounded),
                        title: const Text('Reset all data'),
                        subtitle: const Text(
                          'Delete every record stored on this device',
                        ),
                        onTap: () => _confirmReset(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'About',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${AppConstants.appName} - ${AppConstants.appTagline}',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Version 1.0.0 - Internship project for CodeAlpha '
                          '(App Development, Task 3). Built with Flutter, '
                          'Dart, SQLite (sqflite), fl_chart and '
                          'SharedPreferences.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppConstants.disclaimer,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
