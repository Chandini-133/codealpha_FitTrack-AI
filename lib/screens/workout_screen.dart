import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/workout_model.dart';
import '../services/activity_service.dart';
import '../services/app_state.dart';
import '../utils/constants.dart';
import '../widgets/activity_card.dart';

/// Workout logger view embedded in the Activity tab. Users can add, edit and
/// delete workout records across the last seven days.
class WorkoutLoggerView extends StatefulWidget {
  const WorkoutLoggerView({super.key});

  @override
  State<WorkoutLoggerView> createState() => _WorkoutLoggerViewState();
}

class _WorkoutLoggerViewState extends State<WorkoutLoggerView> {
  List<WorkoutRecord> _workouts = <WorkoutRecord>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant WorkoutLoggerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  Future<void> _load() async {
    final DateTime now = DateTime.now();
    final DateTime weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final List<WorkoutRecord> workouts =
        await ActivityService.instance.getWorkoutsBetween(weekStart, now);
    if (!mounted) {
      return;
    }
    setState(() => _workouts = workouts);
  }

  Future<void> _refreshAll() async {
    await AppState.instance.refresh();
    await _load();
  }

  Future<void> _openWorkoutSheet({WorkoutRecord? existing}) async {
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: WorkoutSheet(existing: existing),
      ),
    );
    if (saved == true) {
      await _refreshAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(existing == null
              ? 'Workout saved successfully.'
              : 'Workout updated successfully.'),
        ));
      }
    }
  }

  Future<void> _confirmDelete(WorkoutRecord workout) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delete workout?'),
        content:
            Text('Delete "${workout.workoutName}" from this week?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ActivityService.instance.deleteWorkout(workout.workoutId!);
      await _refreshAll();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Workout deleted.')));
      }
    }
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Cardio':
        return Icons.favorite_rounded;
      case 'Strength':
        return Icons.fitness_center_rounded;
      case 'Yoga':
        return Icons.self_improvement_rounded;
      case 'Sports':
        return Icons.sports_tennis_rounded;
    }
    return Icons.task_alt_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int weekMinutes = _workouts.fold<int>(
      0,
      (int sum, WorkoutRecord workout) => sum + workout.duration,
    );
    final double weekCalories = _workouts.fold<double>(
      0,
      (double sum, WorkoutRecord workout) => sum + workout.calories,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: <Widget>[
        Text(
          'Workout logger',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Record workouts by category: cardio, strength, yoga, sports or '
          'custom exercises.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(
              child: _SummaryTile(
                icon: Icons.timer_rounded,
                label: 'This week',
                value: '$weekMinutes min',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryTile(
                icon: Icons.local_fire_department_rounded,
                label: 'Burned',
                value: '${weekCalories.toStringAsFixed(0)} kcal',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () => _openWorkoutSheet(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add workout'),
        ),
        const SizedBox(height: 20),
        Text(
          'Workouts this week',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (_workouts.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'No workouts recorded this week. Tap "Add workout" to log your '
                'first session.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (final WorkoutRecord workout in _workouts)
            ActivityCard(
              icon: _categoryIcon(workout.category),
              color: theme.colorScheme.secondary,
              title: workout.workoutName,
              subtitle:
                  '${workout.category} - ${workout.duration} min - '
                  '${DateFormat('EEE, d MMM').format(
                    DateTime.tryParse(workout.workoutDate) ?? DateTime.now(),
                  )}'
                  '${workout.note != null && workout.note!.isNotEmpty ? ' - ${workout.note}' : ''}',
              trailing: '${workout.calories.toStringAsFixed(0)} kcal',
              onEdit: () => _openWorkoutSheet(existing: workout),
              onDelete: () => _confirmDelete(workout),
            ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: <Widget>[
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet form used for creating and editing workout records.
class WorkoutSheet extends StatefulWidget {
  const WorkoutSheet({super.key, this.existing});

  final WorkoutRecord? existing;

  @override
  State<WorkoutSheet> createState() => _WorkoutSheetState();
}

class _WorkoutSheetState extends State<WorkoutSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.workoutName ?? '',
  );
  late final TextEditingController _duration = TextEditingController(
    text: widget.existing == null ? '' : widget.existing!.duration.toString(),
  );
  late final TextEditingController _calories = TextEditingController(
    text: widget.existing == null
        ? ''
        : widget.existing!.calories.toStringAsFixed(0),
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.existing?.note ?? '',
  );

  late String _category =
      widget.existing?.category ?? AppConstants.workoutCategories.first;
  late DateTime _date = widget.existing == null
      ? DateTime.now()
      : DateTime.tryParse(widget.existing!.workoutDate) ?? DateTime.now();

  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _duration.dispose();
    _calories.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String name = _name.text.trim();
    final int? duration = int.tryParse(
      _duration.text.trim().isEmpty ? '0' : _duration.text.trim(),
    );
    final double? calories = double.tryParse(
      _calories.text.trim().isEmpty ? '0' : _calories.text.trim(),
    );

    if (name.isEmpty) {
      _toast('Please enter a workout name.');
      return;
    }
    if (duration == null || duration <= 0 || duration > 600) {
      _toast('Duration must be between 1 and 600 minutes.');
      return;
    }
    if (calories != null && (calories < 0 || calories > 10000)) {
      _toast('Calories must be between 0 and 10,000 kcal.');
      return;
    }

    setState(() => _saving = true);

    final WorkoutRecord record = WorkoutRecord(
      workoutId: widget.existing?.workoutId,
      workoutName: name,
      category: _category,
      duration: duration,
      calories: calories ?? 0,
      workoutDate: ActivityService.instance.formatDate(_date),
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );

    if (widget.existing == null) {
      await ActivityService.instance.insertWorkout(record);
    } else {
      await ActivityService.instance.updateWorkout(record);
    }

    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<String> examples =
        AppConstants.categoryExamples[_category] ?? const <String>[];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            widget.existing == null ? 'Add workout' : 'Edit workout',
            style:
                theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Workout name',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String category in AppConstants.workoutCategories)
                ChoiceChip(
                  label: Text(category),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
            ],
          ),
          if (examples.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String example in examples)
                  ActionChip(
                    label: Text(example),
                    onPressed: () => _name.text = example,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  controller: _duration,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Duration (min)'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _calories,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Calories (kcal, optional)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          InputDecorator(
            decoration: const InputDecoration(labelText: 'Date'),
            child: InkWell(
              onTap: () async {
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  setState(() => _date = picked);
                }
              },
              child: Text(DateFormat('d MMM yyyy').format(_date)),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _note,
            decoration: const InputDecoration(labelText: 'Notes (optional)'),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save workout'),
          ),
        ],
      ),
    );
  }
}
