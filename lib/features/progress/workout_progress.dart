import '../workouts/workout.dart';

enum ProgressMetric {
  workouts('Workouts per week'),
  minutes('Logged minutes'),
  sets('Completed sets'),
  volume('Exercise volume');

  const ProgressMetric(this.label);

  final String label;
}

class WorkoutProgress {
  WorkoutProgress(
    Iterable<Workout> workouts, {
    required DateTime today,
    required int weekCount,
  }) {
    end = _calendarDate(today);
    final currentMonday = end.subtract(Duration(days: end.weekday - 1));
    start = currentMonday.subtract(Duration(days: (weekCount - 1) * 7));
    weeks = List.generate(
      weekCount,
      (index) => ProgressWeek(start.add(Duration(days: index * 7))),
    );

    final names = <String, String>{};
    for (final workout in workouts) {
      final date = _calendarDate(workout.performedAt);
      if (date.isBefore(start) || date.isAfter(end)) continue;

      final index = date.difference(start).inDays ~/ 7;
      weeks[index]._workouts.add(workout);
      for (final exercise in workout.exercises) {
        final name = exercise.name.trim();
        if (name.isNotEmpty) names.putIfAbsent(name.toLowerCase(), () => name);
      }
    }
    exerciseNames = names.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  late final DateTime start;
  late final DateTime end;
  late final List<ProgressWeek> weeks;
  late final List<String> exerciseNames;

  int get workoutCount =>
      weeks.fold(0, (count, week) => count + week.workoutCount);

  static DateTime _calendarDate(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);
}

class ProgressWeek {
  ProgressWeek(this.start);

  static const _kgPerPound = 0.45359237;

  final DateTime start;
  final _workouts = <Workout>[];

  int get workoutCount => _workouts.length;

  Iterable<WorkoutExercise> get _exercises =>
      _workouts.expand((workout) => workout.exercises);

  double? valueFor(
    ProgressMetric metric, {
    required WeightUnit weightUnit,
    required String? exerciseName,
  }) {
    if (_workouts.isEmpty) return null;

    return switch (metric) {
      ProgressMetric.workouts => workoutCount.toDouble(),
      ProgressMetric.minutes => _workouts.fold<double>(
        0,
        (total, workout) => total + workout.durationMinutes,
      ),
      ProgressMetric.sets => _exercises.fold<double>(
        0,
        (total, exercise) => total + exercise.sets.length,
      ),
      ProgressMetric.volume => _volume(exerciseName, weightUnit),
    };
  }

  double? _volume(String? exerciseName, WeightUnit weightUnit) {
    final match = exerciseName?.trim().toLowerCase();
    double? total;
    for (final exercise in _exercises) {
      if (exercise.name.trim().toLowerCase() != match) continue;
      for (final set in exercise.sets) {
        if (set.reps <= 0 || !set.weight.isFinite || set.weight <= 0) continue;

        final weight = switch ((set.unit, weightUnit)) {
          (WeightUnit.lb, WeightUnit.kg) => set.weight * _kgPerPound,
          (WeightUnit.kg, WeightUnit.lb) => set.weight / _kgPerPound,
          _ => set.weight,
        };
        final volume = weight * set.reps;
        if (!volume.isFinite) continue;
        total = (total ?? 0) + volume;
      }
    }
    return total;
  }
}
