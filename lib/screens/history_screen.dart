import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/activity_model.dart';
import '../models/workout_model.dart';
import '../services/activity_service.dart';
import '../services/app_state.dart';
import '../widgets/activity_card.dart';
import 'activity_screen.dart' show ActivitySheet;
import 'workout_screen.dart' show WorkoutSheet;

/// Activity history view with date-range filters, grouped daily totals and
/// edit/delete support for every stored record.
class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

enum _HistoryRange { last7, last30, all }

class _HistoryViewState extends State<HistoryView> {
  _HistoryRange _range = _HistoryRange.last7;
  final Map<String, DaySummary> _summaries = <String, DaySummary>{};
  List<FitnessActivity> _activities = <FitnessActivity>[];
  List<WorkoutRecord> _workouts = <WorkoutRecord>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ActivityService service = ActivityService.instance;
    final DateTime now = DateTime.now();

    late DateTime start;
    switch (_range) {
      case _HistoryRange.last7:
        start = now.subtract(const Duration(days: 6));
      case _HistoryRange.last30:
        start = now.subtract(const Duration(days: 29));
      case _HistoryRange.all:
        start = DateTime(2020);
    }

    final List<FitnessActivity> activities =
        await service.getActivitiesBetween(start, now);
    final List<WorkoutRecord> workouts =
        await service.getWorkoutsBetween(start, now);

    final Set<String> dates = <String>{
      ...activities.map((FitnessActivity item) => item.activityDate),
      ...workouts.map((WorkoutRecord item) => item.workoutDate),
    };

    final Map<String, DaySummary> summaries = <String, DaySummary>{};
    for (final String date in dates) {
      final DateTime parsed = DateTime.tryParse(date) ?? now;
      summaries[date] = await service.getDaySummary(parsed);
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _activities = activities;
      _workouts = workouts;
      _summaries
        ..clear()
        ..addAll(summaries);
    });
  }

  Future<void> _refreshAll() async {
    await AppState.instance.refresh();
    await _load();
  }

  Future<void> _editActivity(FitnessActivity activity) async {
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: ActivitySheet(existing: activity),
      ),
    );
    if (saved == true) {
      await _refreshAll();
    }
  }

  Future<void> _editWorkout(WorkoutRecord workout) async {
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: WorkoutSheet(existing: workout),
      ),
    );
    if (saved == true) {
      await _refreshAll();
    }
  }

  Future<void> _delete(String kind, int id) async {
    final ActivityService service = ActivityService.instance;
    if (kind == 'activity') {
      await service.deleteActivity(id);
    } else {
      await service.deleteWorkout(id);
    }
    await _refreshAll();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Record removed.')));
    }
  }

  IconData _workoutIcon(String category) {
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
    final List<String> sortedDates = _summaries.keys.toList()
      ..sort((String a, String b) => b.compareTo(a));

    final int totalRecords = _activities.length + _workouts.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: <Widget>[
        Text(
          'Activity history',
          style:
              theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'All records are stored locally in SQLite and remain available '
          'without internet.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        SegmentedButton<_HistoryRange>(
          segments: const <ButtonSegment<_HistoryRange>>[
            ButtonSegment<_HistoryRange>(
              value: _HistoryRange.last7,
              label: Text('7 days'),
            ),
            ButtonSegment<_HistoryRange>(
              value: _HistoryRange.last30,
              label: Text('30 days'),
            ),
            ButtonSegment<_HistoryRange>(
              value: _HistoryRange.all,
              label: Text('All'),
            ),
          ],
          selected: <_HistoryRange>{_range},
          onSelectionChanged: (Set<_HistoryRange> selection) {
            setState(() => _range = selection.first);
            _load();
          },
        ),
        const SizedBox(height: 14),
        if (totalRecords == 0)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'No records found for the selected period.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (final String date in sortedDates) ...<Widget>[
            _DayHeader(summary: _summaries[date]!),
            const SizedBox(height: 8),
            for (final WorkoutRecord workout in _workouts
                .where((WorkoutRecord item) => item.workoutDate == date))
              ActivityCard(
                icon: _workoutIcon(workout.category),
                color: theme.colorScheme.secondary,
                title: workout.workoutName,
                subtitle: '${workout.category} - ${workout.duration} min'
                    '${workout.note != null && workout.note!.isNotEmpty ? ' - ${workout.note}' : ''}',
                trailing: '${workout.calories.toStringAsFixed(0)} kcal',
                onEdit: () => _editWorkout(workout),
                onDelete: () => _delete('workout', workout.workoutId!),
              ),
            for (final FitnessActivity activity in _activities
                .where((FitnessActivity item) => item.activityDate == date))
              ActivityCard(
                icon: Icons.directions_walk_rounded,
                color: theme.colorScheme.primary,
                title: activity.activityType,
                subtitle: '${activity.steps} steps - ${activity.duration} min'
                    '${activity.note != null && activity.note!.isNotEmpty ? ' - ${activity.note}' : ''}',
                trailing: '${activity.calories.toStringAsFixed(0)} kcal',
                onEdit: () => _editActivity(activity),
                onDelete: () => _delete('activity', activity.activityId!),
              ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.summary});

  final DaySummary summary;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final DateTime now = DateTime.now();
    final bool isToday = summary.date.year == now.year &&
        summary.date.month == now.month &&
        summary.date.day == now.day;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              isToday
                  ? 'Today'
                  : DateFormat('EEEE, d MMM yyyy').format(summary.date),
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            '${summary.steps} steps - ${summary.calories.toStringAsFixed(0)} kcal - '
            '${summary.durationMinutes} min',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
