import 'workout.dart';

enum WorkoutChange {
  created('Created'),
  edited('Edited'),
  deleted('Deleted'),
  restored('Restored');

  const WorkoutChange(this.label);

  final String label;
}

class WorkoutRevision {
  const WorkoutRevision({
    required this.workout,
    required this.change,
    required this.recordedAt,
  });

  final Workout workout;
  final WorkoutChange change;
  final DateTime recordedAt;

  WorkoutRevision withoutPhotos() {
    if (!workout.exercises.any((exercise) => exercise.photo != null)) {
      return this;
    }
    return WorkoutRevision(
      workout: Workout(
        id: workout.id,
        performedAt: workout.performedAt,
        durationMinutes: workout.durationMinutes,
        exercises: [
          for (final exercise in workout.exercises)
            WorkoutExercise(name: exercise.name, sets: exercise.sets),
        ],
      ),
      change: change,
      recordedAt: recordedAt,
    );
  }
}

class WorkoutHistory {
  final _revisionsById = <int, List<WorkoutRevision>>{};

  void loadRevisions(List<WorkoutRevision> revisions) {
    // Clear the current workout history.
    _revisionsById.clear();

    // Restore revisions in chronological order.
    final sortedRevisions = List<WorkoutRevision>.from(revisions)
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    for (final revision in sortedRevisions) {
      final history = _revisionsById.putIfAbsent(revision.workout.id, () => []);

      _record(history, revision.workout, revision.change, revision.recordedAt);
    }
  }

  List<Workout> get activeWorkouts => _workouts(deleted: false);
  List<Workout> get deletedWorkouts => _workouts(deleted: true);

  List<Workout> _workouts({required bool deleted}) => [
    for (final revisions in _revisionsById.values.toList().reversed)
      if ((revisions.last.change == WorkoutChange.deleted) == deleted)
        revisions.last.workout,
  ];

  List<WorkoutRevision> revisionsFor(int id) =>
      List.unmodifiable(_revisionsById[id] ?? const <WorkoutRevision>[]);

  void save(Workout workout, DateTime now) {
    final revisions = _revisionsById.putIfAbsent(workout.id, () => []);
    final latest = revisions.lastOrNull;
    if (latest != null &&
        (latest.change == WorkoutChange.deleted ||
            _sameWorkout(latest.workout, workout))) {
      return;
    }
    _record(
      revisions,
      workout,
      revisions.isEmpty ? WorkoutChange.created : WorkoutChange.edited,
      now,
    );
  }

  void delete(int id, DateTime now) {
    final revisions = _revisionsById[id];
    if (revisions == null || revisions.last.change == WorkoutChange.deleted) {
      return;
    }
    _record(revisions, revisions.last.workout, WorkoutChange.deleted, now);
  }

  void restore(int id, DateTime now) {
    final revisions = _revisionsById[id];
    if (revisions == null || revisions.last.change != WorkoutChange.deleted) {
      return;
    }
    _record(revisions, revisions.last.workout, WorkoutChange.restored, now);
  }

  void _record(
    List<WorkoutRevision> revisions,
    Workout workout,
    WorkoutChange change,
    DateTime now,
  ) {
    // Past revisions keep workout details. Attachments follow the latest record.
    if (revisions.isNotEmpty) {
      revisions[revisions.length - 1] = revisions.last.withoutPhotos();
    }
    revisions.add(
      WorkoutRevision(workout: workout, change: change, recordedAt: now),
    );
  }

  bool _sameWorkout(Workout earlier, Workout updated) {
    if (earlier.performedAt != updated.performedAt ||
        earlier.durationMinutes != updated.durationMinutes ||
        earlier.exercises.length != updated.exercises.length) {
      return false;
    }
    for (final (index, exercise) in earlier.exercises.indexed) {
      final other = updated.exercises[index];
      if (exercise.name != other.name ||
          !identical(exercise.photo, other.photo) ||
          exercise.sets.length != other.sets.length) {
        return false;
      }
      for (final (setIndex, set) in exercise.sets.indexed) {
        final otherSet = other.sets[setIndex];
        if (set.reps != otherSet.reps ||
            set.weight != otherSet.weight ||
            set.unit != otherSet.unit) {
          return false;
        }
      }
    }
    return true;
  }
}
