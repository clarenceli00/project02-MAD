class Workout {
  Workout({
    required this.performedAt,
    required this.durationMinutes,
    required Iterable<WorkoutExercise> exercises,
  }) : exercises = List.unmodifiable(exercises);

  final DateTime performedAt;
  final int durationMinutes;
  final List<WorkoutExercise> exercises;

  // TODO: Add stable identifiers and revision metadata for Firestore.
}

class WorkoutExercise {
  WorkoutExercise({required this.name, required Iterable<WorkoutSet> sets})
    : sets = List.unmodifiable(sets);

  final String name;
  final List<WorkoutSet> sets;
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
