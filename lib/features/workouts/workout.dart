import 'dart:math';

import '../photos/workout_photo.dart';

class Workout {
  Workout({
    int? id,
    required this.performedAt,
    required this.durationMinutes,
    required Iterable<WorkoutExercise> exercises,
  }) : id = id ?? _generateId(),
       exercises = List.unmodifiable(exercises);

  static final Random _random = Random.secure();

  static int _generateId() {
    int id = 0;

    while (id == 0) {
      id = _random.nextInt(1 << 26) * (1 << 26) + _random.nextInt(1 << 26);
    }

    return id;
  }

  final int id;
  final DateTime performedAt;
  final int durationMinutes;
  final List<WorkoutExercise> exercises;
}

class WorkoutExercise {
  WorkoutExercise({
    required this.name,
    required Iterable<WorkoutSet> sets,
    this.photo,
  }) : sets = List.unmodifiable(sets);

  final String name;
  final List<WorkoutSet> sets;
  final WorkoutPhoto? photo;
}

enum WeightUnit { lb, kg }

class WorkoutSet {
  const WorkoutSet({
    required this.reps,
    required this.weight,
    required this.unit,
  });

  final int reps;
  final double weight;
  final WeightUnit unit;
}
