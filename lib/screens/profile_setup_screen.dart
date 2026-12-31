import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/activity_service.dart';
import '../services/app_state.dart';
import '../utils/constants.dart';
import 'home_shell.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _age = TextEditingController();
  final TextEditingController _steps = TextEditingController(
    text: AppConstants.defaultStepGoal.toString(),
  );
  final TextEditingController _calories = TextEditingController(
    text: AppConstants.defaultCalorieGoal.toStringAsFixed(0),
  );
  final TextEditingController _minutes = TextEditingController(
    text: AppConstants.defaultDurationGoal.toString(),
  );

  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _steps.dispose();
    _calories.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);

    final UserProfile profile = UserProfile(
      name: _name.text.trim(),
      age: int.tryParse(_age.text.trim()) ?? 0,
      dailyStepGoal: int.tryParse(_steps.text.trim()) ?? 0,
      dailyCalorieGoal:
          double.tryParse(_calories.text.trim())?.toDouble() ?? 0,
      dailyDurationGoal: int.tryParse(_minutes.text.trim()) ?? 0,
    );

    await ActivityService.instance.saveUserProfile(profile);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefProfileCreated, true);
    await AppState.instance.refresh();

    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => const HomeShell(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile setup')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              Text(
                'Let\'s personalise FitTrack AI',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Your data stays on this device in a local SQLite database.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                keyboardType: TextInputType.name,
                decoration: const InputDecoration(
                  labelText: 'Your name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _age,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Age',
                  prefixIcon: Icon(Icons.cake_outlined),
                ),
                validator: (String? value) {
                  final int? age = int.tryParse(value?.trim() ?? '');
                  if (age == null || age < 5 || age > 100) {
                    return 'Enter an age between 5 and 100';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),
              Text(
                'Daily fitness goals',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'You can change these later from the Goals screen.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _steps,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily step target',
                  prefixIcon: Icon(Icons.directions_walk_rounded),
                  helperText: 'Typical targets are 6,000 - 10,000 steps',
                ),
                validator: (String? value) {
                  final int? steps = int.tryParse(value?.trim() ?? '');
                  if (steps == null || steps < 500 || steps > 50000) {
                    return 'Enter a target between 500 and 50,000 steps';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _calories,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Daily calories burned target (kcal)',
                  prefixIcon: Icon(Icons.local_fire_department_outlined),
                  helperText: 'Estimates only, not medical guidance',
                ),
                validator: (String? value) {
                  final double? kcal =
                      double.tryParse(value?.trim() ?? '');
                  if (kcal == null || kcal < 50 || kcal > 5000) {
                    return 'Enter a target between 50 and 5,000 kcal';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _minutes,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily workout duration target (minutes)',
                  prefixIcon: Icon(Icons.timer_outlined),
                ),
                validator: (String? value) {
                  final int? minutes = int.tryParse(value?.trim() ?? '');
                  if (minutes == null || minutes < 5 || minutes > 600) {
                    return 'Enter a duration between 5 and 600 minutes';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Setting up...' : 'Start tracking'),
              ),
              const SizedBox(height: 16),
              Text(
                AppConstants.disclaimer,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
