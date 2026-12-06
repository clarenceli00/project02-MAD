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
  const WorkoutExercise({required this.name});

  final String name;

  // TODO: Add set data with reps, weight, and explicit units.
}
