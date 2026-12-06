import 'package:flutter/material.dart';

import 'workout.dart';
import 'workout_edit_screen.dart';

class LogScreen extends StatefulWidget {
  const LogScreen({super.key, this.preferredWeightUnit = WeightUnit.lb});

  final WeightUnit preferredWeightUnit;

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  final _workouts = <Workout>[];

  Future<void> _openEditor([int? index]) async {
    final workout = await Navigator.of(context).push<Workout>(
      MaterialPageRoute<Workout>(
        builder: (_) => WorkoutEditScreen(
          workout: index == null ? null : _workouts[index],
          preferredWeightUnit: widget.preferredWeightUnit,
        ),
      ),
    );
    if (!mounted || workout == null) return;
    // TODO: Load and save workout history through WorkoutRepository.
    setState(() {
      if (index == null) {
        _workouts.insert(0, workout);
      } else {
        _workouts[index] = workout;
      }
    });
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
          const SizedBox(height: 16),
          if (_workouts.isEmpty)
            const Center(child: Text('No workouts logged yet.')),
          for (final (index, workout) in _workouts.indexed)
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
