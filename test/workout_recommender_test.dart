import 'package:flutter_test/flutter_test.dart';
import 'package:project02/features/next_workout/workout_recommender.dart';
import 'package:project02/features/workouts/workout.dart';

Workout makeWorkout(
  DateTime date, {
  int reps = 10,
  double weight = 100,
  int minutes = 30,
}) {
  return Workout(
    performedAt: date,
    durationMinutes: minutes,
    exercises: [
      WorkoutExercise(
        name: 'Squat',
        sets: [WorkoutSet(reps: reps, weight: weight, unit: WeightUnit.lb)],
      ),
    ],
  );
}

void main() {
  final today = DateTime(2026, 12, 13);

  test('No history returns insufficient history', () {
    final result = recommendWorkout(
      [],
      goal: WorkoutGoal.strength,
      today: today,
    );

    expect(result.insufficientHistory, isTrue);
    expect(result.baseline, isNull);
    expect(result.draft, isNull);
  });

  test('One workout repeats the baseline', () {
    final latest = makeWorkout(DateTime(2026, 12, 9));

    final result = recommendWorkout(
      [latest],
      goal: WorkoutGoal.strength,
      today: today,
    );

    expect(result.insufficientHistory, isTrue);
    expect(result.baseline, same(latest));
    expect(result.draft, isNotNull);
    expect(result.draft!.exercises.first.sets.first.reps, 10);
  });

  test('Strength increases reps by at most 10 percent', () {
    final earlier = makeWorkout(DateTime(2026, 12, 3));
    final latest = makeWorkout(DateTime(2026, 12, 9));

    final result = recommendWorkout(
      [earlier, latest],
      goal: WorkoutGoal.strength,
      today: today,
    );

    final baselineSet = result.baseline!.exercises.first.sets.first;
    final suggestedSet = result.draft!.exercises.first.sets.first;

    expect(result.insufficientHistory, isFalse);
    expect(baselineSet.reps, 10);
    expect(suggestedSet.reps, 11);
    expect(suggestedSet.weight, baselineSet.weight);
    expect(
      suggestedSet.reps,
      lessThanOrEqualTo((baselineSet.reps * 1.10).floor()),
    );
  });

  test('Recent workout prevents increased reps', () {
    final earlier = makeWorkout(DateTime(2026, 12, 5));
    final latest = makeWorkout(DateTime(2026, 12, 12));

    final result = recommendWorkout(
      [earlier, latest],
      goal: WorkoutGoal.strength,
      today: today,
    );

    expect(result.draft!.exercises.first.sets.first.reps, 10);
    expect(result.reason, contains('48-hour gap'));
  });

  test('Small sets do not exceed the progression limit', () {
    final earlier = makeWorkout(DateTime(2026, 12, 3), reps: 8);

    final latest = makeWorkout(DateTime(2026, 12, 9), reps: 8);

    final result = recommendWorkout(
      [earlier, latest],
      goal: WorkoutGoal.strength,
      today: today,
    );

    expect(result.draft!.exercises.first.sets.first.reps, 8);
  });

  test('Consistency repeats the last complete workout', () {
    final earlier = makeWorkout(DateTime(2026, 12, 3));
    final latest = makeWorkout(DateTime(2026, 12, 9));

    final result = recommendWorkout(
      [earlier, latest],
      goal: WorkoutGoal.consistency,
      today: today,
    );

    expect(result.draft!.durationMinutes, latest.durationMinutes);
    expect(result.draft!.exercises.first.sets.first.reps, 10);
  });
}
