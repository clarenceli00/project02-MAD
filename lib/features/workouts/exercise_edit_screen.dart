import 'package:flutter/material.dart';

import 'workout.dart';

class ExerciseEditScreen extends StatelessWidget {
  const ExerciseEditScreen({super.key, this.exercise});

  final WorkoutExercise? exercise;

  @override
  Widget build(BuildContext context) {
    // TODO: Edit and validate the exercise name, sets, reps, weight, and units.
    // TODO: Add a Photos entry point and return a WorkoutExercise on Done.
    return Scaffold(
      appBar: AppBar(
        title: Text(exercise == null ? 'Add Exercise' : 'Edit Exercise'),
      ),
      body: const Center(child: Text('Exercise editing is coming soon.')),
    );
  }
}
