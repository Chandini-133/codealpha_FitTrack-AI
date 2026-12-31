import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/activity_model.dart';
import '../services/activity_service.dart';
import '../services/analytics_service.dart';
import '../services/app_state.dart';
import '../utils/constants.dart';
import '../widgets/activity_card.dart';
import 'history_screen.dart';
import 'workout_screen.dart';

/// Activity tab: combines the steps tracker, the workout logger and the
/// activity history behind a three page tab bar.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 3,
    vsync: this,
  );

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const <Widget>[
            Tab(icon: Icon(Icons.directions_walk_rounded), text: 'Steps'),
            Tab(icon: Icon(Icons.fitness_center_rounded), text: 'Workouts'),
            Tab(icon: Icon(Icons.history_rounded), text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const <Widget>[
          StepsTrackerView(),
          WorkoutLoggerView(),
          HistoryView(),
        ],
      ),
    );
  }
}

/// Steps tracker with manual entry, target editing, progress ring and the
/// recent step history of the last seven days.
class StepsTrackerView extends StatefulWidget {
  const StepsTrackerView({super.key});

  @override
  State<StepsTrackerView> createState() => _StepsTrackerViewState();
}

class _StepsTrackerViewState extends State<StepsTrackerView> {
  List<FitnessActivity> _activities = <FitnessActivity>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final DateTime now = DateTime.now();
    final DateTime start =
        AnalyticsService.instance.weekStartOf(now);
    final List<FitnessActivity> list =
        await ActivityService.instance.getActivitiesBetween(start, now);
    if (!mounted) {
      return;
    }
    setState(() => _activities = list);
  }

  Future<void> _refreshAll() async {
    await AppState.instance.refresh();
    await _load();
  }

  Future<void> _openActivitySheet({FitnessActivity? existing}) async {
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: ActivitySheet(existing: existing),
      ),
    );
    if (saved == true) {
      await _refreshAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(existing == null
              ? 'Activity recorded successfully.'
              : 'Activity updated successfully.'),
        ));
      }
    }
  }

  Future<void> _confirmDelete(FitnessActivity activity) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delete activity?'),
        content: Text(
          'Delete the "${activity.activityType}" record from '
          '${DateFormat('d MMM yyyy').format(DateTime.parse(activity.activityDate))}?',
        ),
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
      await ActivityService.instance.deleteActivity(activity.activityId!);
      await _refreshAll();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Activity deleted.')));
      }
    }
  }

  Future<void> _editStepTarget(double currentTarget) async {
    final TextEditingController controller = TextEditingController(
      text: currentTarget.round().toString(),
    );
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Daily step target'),
        content: TextFormField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration:
              const InputDecoration(labelText: 'Target steps per day'),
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
    final int? target = int.tryParse(controller.text.trim());
    controller.dispose();
    if (saved == true && target != null && target >= 500 && target <= 50000) {
      await ActivityService.instance.setGoal(
        AppConstants.goalTypeSteps,
        target.toDouble(),
      );
      await _refreshAll();
    } else if (saved == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Enter a target between 500 and 50,000 steps.'),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Map<String, int> perDay = <String, int>{};
    for (final FitnessActivity activity in _activities) {
      perDay[activity.activityDate] =
          (perDay[activity.activityDate] ?? 0) + activity.steps;
    }
    final String today = ActivityService.instance.formatDate(DateTime.now());

    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (BuildContext context, Widget? child) {
        final AppState app = AppState.instance;
        final double target = app.goals.stepGoal;
        final double percent = AnalyticsService.goalCompletionPercent(
          app.today.steps.toDouble(),
          target,
        );

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Steps tracker',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _editStepTarget(target),
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: const Text('Set target'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Daily target: ${target.round()} steps',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 210,
              child: Card(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          SizedBox(
                            width: 140,
                            height: 140,
                            child: CircularProgressIndicator(
                              value: percent / 100,
                              strokeWidth: 12,
                              strokeCap: StrokeCap.round,
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerHighest,
                            ),
                          ),
                          Column(
                            children: <Widget>[
                              Text(
                                '${app.today.steps}',
                                style: theme.textTheme.headlineMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              Text(
                                '${percent.round()}% of goal',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color:
                                      theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${app.today.steps} / ${target.round()} steps today',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _openActivitySheet(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Record activity'),
            ),
            const SizedBox(height: 20),
            Text(
              'Step history (last 7 days)',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (_activities.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No activities recorded this week yet. Use "Record '
                    'activity" to log your steps.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              for (final MapEntry<String, int> entry in perDay.entries)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: entry.key == today
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surfaceContainerHighest,
                      child: Icon(
                        Icons.directions_walk_rounded,
                        size: 20,
                        color: entry.key == today
                            ? theme.colorScheme.onPrimaryContainer
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    title: Text(
                      DateFormat('EEEE, d MMM').format(
                        DateTime.tryParse(entry.key) ?? DateTime.now(),
                      ),
                    ),
                    subtitle: Text(
                      '${AnalyticsService.goalCompletionPercent(
                        entry.value.toDouble(),
                        target,
                      ).round()}% of daily target',
                    ),
                    trailing: Text(
                      '${entry.value} steps',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
            const SizedBox(height: 20),
            Text(
              'Individual records',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (final FitnessActivity activity in _activities)
              ActivityCard(
                icon: Icons.directions_walk_rounded,
                color: theme.colorScheme.primary,
                title: activity.activityType,
                subtitle:
                    '${activity.steps} steps - ${activity.duration} min'
                    '${activity.note != null && activity.note!.isNotEmpty ? ' - ${activity.note}' : ''}',
                trailing: '${activity.calories.toStringAsFixed(0)} kcal',
                onEdit: () => _openActivitySheet(existing: activity),
                onDelete: () => _confirmDelete(activity),
              ),
          ],
        );
      },
    );
  }
}

/// Bottom sheet form used for creating and editing activity records.
class ActivitySheet extends StatefulWidget {
  const ActivitySheet({super.key, this.existing});

  final FitnessActivity? existing;

  @override
  State<ActivitySheet> createState() => _ActivitySheetState();
}

class _ActivitySheetState extends State<ActivitySheet> {
  late final TextEditingController _steps = TextEditingController(
    text: widget.existing == null ? '' : widget.existing!.steps.toString(),
  );
  late final TextEditingController _calories = TextEditingController(
    text: widget.existing == null ? '' : widget.existing!.calories.toStringAsFixed(0),
  );
  late final TextEditingController _duration = TextEditingController(
    text: widget.existing == null ? '' : widget.existing!.duration.toString(),
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.existing?.note ?? '',
  );

  late String _type =
      widget.existing?.activityType ?? AppConstants.activityTypes.first;
  late DateTime _date = widget.existing == null
      ? DateTime.now()
      : DateTime.tryParse(widget.existing!.activityDate) ?? DateTime.now();

  bool _saving = false;

  @override
  void dispose() {
    _steps.dispose();
    _calories.dispose();
    _duration.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final int? steps = int.tryParse(_steps.text.trim());
    final double? calories =
        double.tryParse(_calories.text.trim().isEmpty ? '0' : _calories.text.trim());
    final int? duration =
        int.tryParse(_duration.text.trim().isEmpty ? '0' : _duration.text.trim());

    final String? error = _validate(steps, calories, duration);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    setState(() => _saving = true);

    final FitnessActivity record = FitnessActivity(
      activityId: widget.existing?.activityId,
      activityType: _type,
      steps: steps!,
      calories: calories ?? 0,
      duration: duration ?? 0,
      activityDate: ActivityService.instance.formatDate(_date),
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );

    if (widget.existing == null) {
      await ActivityService.instance.insertActivity(record);
    } else {
      await ActivityService.instance.updateActivity(record);
    }

    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
  }

  String? _validate(int? steps, double? calories, int? duration) {
    if (steps == null || steps < 0 || steps > 100000) {
      return 'Enter a step count between 0 and 100,000.';
    }
    if (calories != null && (calories < 0 || calories > 10000)) {
      return 'Calories must be between 0 and 10,000 kcal.';
    }
    if (duration != null && (duration < 0 || duration > 600)) {
      return 'Duration must be between 0 and 600 minutes.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            widget.existing == null ? 'Record activity' : 'Edit activity',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Activity type'),
            items: <DropdownMenuItem<String>>[
              for (final String type in AppConstants.activityTypes)
                DropdownMenuItem<String>(value: type, child: Text(type)),
            ],
            onChanged: (String? value) {
              if (value != null) {
                setState(() => _type = value);
              }
            },
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  controller: _steps,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Steps'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _calories,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Calories (kcal)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Date'),
                  child: InkWell(
                    onTap: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365),
                        ),
                      );
                      if (picked != null) {
                        setState(() => _date = picked);
                      }
                    },
                    child: Text(
                      DateFormat('d MMM yyyy').format(_date),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _note,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 6),
          Text(
            'Calories are user-provided estimates.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save activity'),
          ),
        ],
      ),
    );
  }
}
