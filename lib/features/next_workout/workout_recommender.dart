import '../workouts/workout.dart';

enum WorkoutGoal {
  consistency('Consistency'),
  strength('Strength'),
  endurance('Endurance');

  const WorkoutGoal(this.label);

  final String label;
}

class WorkoutSuggestion {
  const WorkoutSuggestion({
    required this.reason,
    this.baseline,
    this.draft,
    this.insufficientHistory = false,
  });

  final String reason;
  final Workout? baseline;
  final Workout? draft;
  final bool insufficientHistory;
}

WorkoutSuggestion recommendWorkout(
  Iterable<Workout> history, {
  required WorkoutGoal goal,
  required DateTime today,
}) {
  final draftDate = DateTime(today.year, today.month, today.day);
  final ordered =
      history.indexed
          .where((entry) => _daysSince(entry.$2.performedAt, today) >= 0)
          .toList()
        ..sort((a, b) {
          final byDate = b.$2.performedAt.compareTo(a.$2.performedAt);
          return byDate == 0 ? a.$1.compareTo(b.$1) : byDate;
        });
  final workouts = ordered.map((entry) => entry.$2);
  final baseline = workouts.where(_isComplete).firstOrNull;

  if (baseline == null) {
    return const WorkoutSuggestion(
      reason: 'No complete workouts logged yet. Add a workout to start building your history.',
      insufficientHistory: true,
    );
  }

  final repeat = Workout(
    performedAt: draftDate,
    durationMinutes: baseline.durationMinutes,
    exercises: baseline.exercises,
  );
  WorkoutSuggestion hold(String reason, {bool insufficientHistory = false}) =>
      WorkoutSuggestion(
        reason: reason,
        baseline: baseline,
        draft: repeat,
        insufficientHistory: insufficientHistory,
      );

  if (!identical(baseline, workouts.first)) {
    return hold(
      'The most recent workout has incomplete data. The draft repeats your last complete workout.',
      insufficientHistory: true,
    );
  }

  final daysSinceBaseline = _daysSince(baseline.performedAt, today);
  if (daysSinceBaseline >= 14) {
    return hold(
      'Your latest workout was at least two weeks ago. Review the repeated draft before using it.',
      insufficientHistory: true,
    );
  }

  final earlier = workouts
      .where((workout) {
        final age = _daysSince(workout.performedAt, today);
        return age > daysSinceBaseline && age <= 28 && _isComplete(workout);
      })
      .expand((workout) => workout.exercises)
      .toList();
  final comparableExercises = baseline.exercises
      .where(
        (exercise) =>
            earlier.any((previous) => _isComparable(previous, exercise)),
      )
      .toSet();
  if (comparableExercises.isEmpty) {
    return hold(
      'There aren’t two comparable sessions in the last 28 days. The draft repeats your latest workout.',
      insufficientHistory: true,
    );
  }

  if (goal == WorkoutGoal.consistency) {
    return hold(
      'The draft repeats your last complete workout to give you a familiar session.',
    );
  }
  if (goal == WorkoutGoal.endurance) {
    return hold(
      'Logged duration covers the whole workout, so the draft keeps your last session duration.',
    );
  }
  // Workout dates have no time of day. Three calendar days gives a conservative
  // buffer for the proposal's 48-hour minimum.
  if (daysSinceBaseline < 3) {
    return hold(
      'The last session is too recent to confirm a 48-hour gap from the logged dates. Reps and weights stay the same.',
    );
  }

  var increasedReps = false;
  final exercises = <WorkoutExercise>[];
  for (final exercise in baseline.exercises) {
    if (!comparableExercises.contains(exercise)) {
      exercises.add(exercise);
      continue;
    }
    final sets = <WorkoutSet>[];
    for (final set in exercise.sets) {
      // Each set gains at most 10% rounded down, so total load and reps
      // also stay within the cap without changing weight or set count.
      final reps = set.reps + set.reps ~/ 10;
      if (reps > set.reps) {
        increasedReps = true;
        sets.add(WorkoutSet(reps: reps, weight: set.weight, unit: set.unit));
      } else {
        sets.add(set);
      }
    }
    exercises.add(WorkoutExercise(name: exercise.name, sets: sets));
  }
  if (!increasedReps) {
    return hold(
      'An extra rep would exceed the 10% limit for these sets, so the draft repeats them.',
    );
  }

  return WorkoutSuggestion(
    reason: 'The draft adds up to 10% more reps to sets with a comparable earlier session. Weights and set counts stay the same.',
    baseline: baseline,
    draft: Workout(
      performedAt: draftDate,
      durationMinutes: baseline.durationMinutes,
      exercises: exercises,
    ),
  );
}

int _daysSince(DateTime date, DateTime today) => DateTime.utc(
  today.year,
  today.month,
  today.day,
).difference(DateTime.utc(date.year, date.month, date.day)).inDays;

bool _isComplete(Workout workout) =>
    workout.durationMinutes > 0 &&
    workout.exercises.isNotEmpty &&
    workout.exercises.every(
      (exercise) =>
          exercise.name.trim().isNotEmpty &&
          exercise.sets.isNotEmpty &&
          exercise.sets.every(
            (set) => set.reps > 0 && set.weight.isFinite && set.weight >= 0,
          ),
    );

bool _isComparable(WorkoutExercise earlier, WorkoutExercise latest) {
  if (earlier.name.trim().toLowerCase() != latest.name.trim().toLowerCase() ||
      earlier.sets.length != latest.sets.length) {
    return false;
  }
  for (final (index, set) in latest.sets.indexed) {
    final previous = earlier.sets[index];
    if (previous.reps < set.reps ||
        (previous.weight == 0) != (set.weight == 0) ||
        (_kg(previous) - _kg(set)).abs() > 0.05) {
      return false;
    }
  }
  return true;
}

double _kg(WorkoutSet set) =>
    set.unit == WeightUnit.kg ? set.weight : set.weight * 0.45359237;
