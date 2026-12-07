import 'package:flutter/material.dart';

import 'workout.dart';
import 'workout_edit_screen.dart';

class LogScreen extends StatefulWidget {
  const LogScreen({
    super.key,
    required this.workouts,
    required this.onWorkoutSaved,
    required this.onNextWorkout,
    this.preferredWeightUnit = WeightUnit.lb,
  });

  final List<Workout> workouts;
  final void Function(Workout workout, int? index) onWorkoutSaved;
  final VoidCallback onNextWorkout;
  final WeightUnit preferredWeightUnit;

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  Future<void> _openEditor([int? index]) async {
    final workout = await Navigator.of(context).push<Workout>(
      MaterialPageRoute<Workout>(
        builder: (_) => WorkoutEditScreen(
          workout: index == null ? null : widget.workouts[index],
          preferredWeightUnit: widget.preferredWeightUnit,
        ),
      ),
    );
    if (!mounted || workout == null) return;
    widget.onWorkoutSaved(workout, index);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);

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
          if (widget.workouts.isEmpty)
            const Center(child: Text('No workouts logged yet.')),
          for (final (index, workout) in widget.workouts.indexed)
            ListTile(
              title: Text(localizations.formatFullDate(workout.performedAt)),
              subtitle: Text('${workout.durationMinutes} min'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openEditor(index),
            ),
        ],
      ),
    );
  }
}
