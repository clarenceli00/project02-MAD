import 'package:flutter/material.dart';

import 'workout.dart';
import 'workout_edit_screen.dart';
import 'workout_history.dart';
import 'workout_history_screen.dart';

class LogScreen extends StatefulWidget {
  const LogScreen({
    super.key,
    required this.history,
    required this.onWorkoutSaved,
    required this.onWorkoutDeleted,
    required this.onWorkoutRestored,
    required this.onNextWorkout,
    this.preferredWeightUnit = WeightUnit.lb,
  });

  final WorkoutHistory history;
  final ValueChanged<Workout> onWorkoutSaved;
  final Future<bool> Function(int) onWorkoutDeleted;
  final Future<bool> Function(int) onWorkoutRestored;
  final VoidCallback onNextWorkout;
  final WeightUnit preferredWeightUnit;

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  Future<void> _openEditor([Workout? initialWorkout]) async {
    final workout = await Navigator.of(context).push<Workout>(
      MaterialPageRoute<Workout>(
        builder: (_) => WorkoutEditScreen(
          workout: initialWorkout,
          preferredWeightUnit: widget.preferredWeightUnit,
        ),
      ),
    );
    if (!mounted || workout == null) return;
    widget.onWorkoutSaved(workout);
  }

  void _openHistory(Workout workout) {
    final revisions = widget.history.revisionsFor(workout.id);
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => WorkoutHistoryScreen(revisions: revisions),
      ),
    );
  }

  Future<void> _delete(Workout workout) async {
    final success = await widget.onWorkoutDeleted(workout.id);

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete workout.')),
      );
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Workout moved to Deleted Workouts.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => _restore(workout.id),
          ),
        ),
      );
  }

  Future<void> _restore(int id) async {
    final success = await widget.onWorkoutRestored(id);

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Workout restored successfully!'
                : 'Could not restore workout.',
          ),
        ),
      );
  }

  Widget _workoutTile(Workout workout, {required bool deleted}) {
    final localizations = MaterialLocalizations.of(context);
    return ListTile(
      title: Text(localizations.formatFullDate(workout.performedAt)),
      subtitle: Text('${workout.durationMinutes} min'),
      onTap: deleted ? () => _openHistory(workout) : () => _openEditor(workout),
      trailing: PopupMenuButton<VoidCallback>(
        tooltip: 'Workout options',
        onSelected: (action) => action(),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: () => _openHistory(workout),
            child: const Text('View History'),
          ),
          if (deleted)
            PopupMenuItem(
              value: () => widget.onWorkoutRestored(workout.id),
              child: const Text('Restore Workout'),
            )
          else
            PopupMenuItem(
              value: () => _delete(workout),
              child: const Text('Delete Workout'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeWorkouts = widget.history.activeWorkouts;
    final deletedWorkouts = widget.history.deletedWorkouts;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          FilledButton.icon(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add),
            label: const Text('New Workout'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: widget.onNextWorkout,
            child: const Text('Next Workout'),
          ),
          const SizedBox(height: 16),
          if (activeWorkouts.isEmpty)
            const Center(child: Text('No workouts logged yet.')),
          for (final workout in activeWorkouts)
            _workoutTile(workout, deleted: false),
          if (deletedWorkouts.isNotEmpty)
            ExpansionTile(
              title: const Text('Deleted Workouts'),
              children: [
                for (final workout in deletedWorkouts)
                  _workoutTile(workout, deleted: true),
              ],
            ),
        ],
      ),
    );
  }
}
