import '../photos/workout_photo.dart';

class Workout {
  Workout({
    int? id,
    required this.performedAt,
    required this.durationMinutes,
    required Iterable<WorkoutExercise> exercises,
  }) : id = id ?? _nextId++,
       exercises = List.unmodifiable(exercises);

  static int _nextId = 1;

  final int id;
  final DateTime performedAt;
  final int durationMinutes;
  final List<WorkoutExercise> exercises;

  // TODO: Replace the session-only identifier and add revision metadata for Firestore.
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
