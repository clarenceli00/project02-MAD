import 'package:flutter/material.dart';

import '../workouts/workout.dart';
import '../workouts/workout_edit_screen.dart';
import 'workout_recommender.dart';

class NextWorkoutScreen extends StatefulWidget {
  const NextWorkoutScreen({
    super.key,
    required this.workouts,
    required this.preferredWeightUnit,
  });

  final List<Workout> workouts;
  final WeightUnit preferredWeightUnit;

  @override
  State<NextWorkoutScreen> createState() => _NextWorkoutScreenState();
}

class _NextWorkoutScreenState extends State<NextWorkoutScreen> {
  WorkoutGoal _goal = WorkoutGoal.consistency;

  Future<void> _openDraft(Workout? draft) async {
    final workout = await Navigator.of(context).push<Workout>(
      MaterialPageRoute<Workout>(
        builder: (_) => draft == null
            ? WorkoutEditScreen(preferredWeightUnit: widget.preferredWeightUnit)
            : WorkoutEditScreen.fromDraft(
                draft: draft,
                preferredWeightUnit: widget.preferredWeightUnit,
              ),
      ),
    );
    if (!mounted || workout == null) return;
    Navigator.of(context).pop(workout);
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = recommendWorkout(
      widget.workouts,
      goal: _goal,
      today: DateTime.now(),
    );
    final draft = suggestion.draft;
    final baseline = suggestion.baseline;
    final localizations = MaterialLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Next Workout')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                DropdownButtonFormField<WorkoutGoal>(
                  initialValue: _goal,
                  decoration: const InputDecoration(
                    labelText: 'Goal',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final goal in WorkoutGoal.values)
                      DropdownMenuItem(value: goal, child: Text(goal.label)),
                  ],
                  onChanged: (goal) {
                    if (goal != null) setState(() => _goal = goal);
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  suggestion.insufficientHistory
                      ? 'Insufficient history'
                      : 'Rules-based suggestion',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(suggestion.reason),
                if (draft != null) ...[
                  const SizedBox(height: 16),
                  _WorkoutPreview(workout: draft),
                ],
                if (baseline != null)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Baseline · Repeat last workout'),
                    subtitle: Text(
                      localizations.formatMediumDate(baseline.performedAt),
                    ),
                    children: [_WorkoutPreview(workout: baseline)],
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => _openDraft(draft),
                  child: Text(
                    draft == null ? 'Start Blank Workout' : 'Use Draft',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkoutPreview extends StatelessWidget {
  const _WorkoutPreview({required this.workout});

  final Workout workout;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${workout.durationMinutes} min'),
        for (final exercise in workout.exercises)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(exercise.name),
            subtitle: Text(
              exercise.sets
                  .map(
                    (set) =>
                        '${set.reps} reps × ${set.weight} ${set.unit.name}',
                  )
                  .join(' · '),
            ),
          ),
      ],
    );
  }
}
