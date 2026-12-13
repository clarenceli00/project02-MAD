import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'workout.dart';
import 'workout_history.dart';

class WorkoutRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _workouts {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('No user is signed in.');
    }

    return _firestore.collection('users').doc(user.uid).collection('workouts');
  }

  // Save the workout and its revision history.
  Future<void> saveRevision(WorkoutRevision revision) async {
    final workout = revision.workout;

    final workoutRef = _workouts.doc(workout.id.toString());
    final revisionRef = workoutRef.collection('revisions').doc();

    final workoutData = _workoutToMap(workout);

    final batch = _firestore.batch();

    batch.set(workoutRef, {
      ...workoutData,
      'deleted': revision.change == WorkoutChange.deleted,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(revisionRef, {
      'change': revision.change.name,
      'recordedAt': Timestamp.fromDate(revision.recordedAt),
      'workoutSnapshot': workoutData,
    });

    await batch.commit();
  }

  // Load workout revisions from Firestore.
  Future<List<WorkoutRevision>> loadRevisions({
    QuerySnapshot<Map<String, dynamic>>? snapshot,
  }) async {
    final workoutSnapshot = snapshot ?? await _workouts.get();

    final allRevisions = <WorkoutRevision>[];

    for (final workoutDoc in workoutSnapshot.docs) {
      final revisionSnapshot = await workoutDoc.reference
          .collection('revisions')
          .orderBy('recordedAt')
          .get();

      for (final revisionDoc in revisionSnapshot.docs) {
        final data = revisionDoc.data();

        final workoutData = Map<String, dynamic>.from(
          data['workoutSnapshot'] as Map,
        );

        allRevisions.add(
          WorkoutRevision(
            workout: _workoutFromMap(workoutData),
            change: WorkoutChange.values.byName(data['change'] as String),
            recordedAt: (data['recordedAt'] as Timestamp).toDate(),
          ),
        );
      }
    }

    allRevisions.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    return allRevisions;
  }

  // Listen for real-time workout changes.
  Stream<List<WorkoutRevision>> watchRevisions() {
    return _workouts.snapshots().asyncMap(
      (snapshot) => loadRevisions(snapshot: snapshot),
    );
  }

  // Convert a Workout object into Firestore data.
  Map<String, dynamic> _workoutToMap(Workout workout) {
    return {
      'id': workout.id,
      'performedAt': Timestamp.fromDate(workout.performedAt),
      'durationMinutes': workout.durationMinutes,
      'exercises': [
        for (final exercise in workout.exercises)
          {
            'name': exercise.name,
            'sets': [
              for (final set in exercise.sets)
                {'reps': set.reps, 'weight': set.weight, 'unit': set.unit.name},
            ],
          },
      ],
    };
  }

  // Convert Firestore data into a Workout object.
  Workout _workoutFromMap(Map<String, dynamic> data) {
    final exercises = <WorkoutExercise>[];

    for (final exerciseData in data['exercises'] as List<dynamic>) {
      final exercise = Map<String, dynamic>.from(exerciseData as Map);

      final sets = <WorkoutSet>[];

      for (final setData in exercise['sets'] as List<dynamic>) {
        final set = Map<String, dynamic>.from(setData as Map);

        sets.add(
          WorkoutSet(
            reps: (set['reps'] as num).toInt(),
            weight: (set['weight'] as num).toDouble(),
            unit: WeightUnit.values.byName(set['unit'] as String),
          ),
        );
      }

      exercises.add(
        WorkoutExercise(name: exercise['name'] as String, sets: sets),
      );
    }

    return Workout(
      id: (data['id'] as num).toInt(),
      performedAt: (data['performedAt'] as Timestamp).toDate(),
      durationMinutes: (data['durationMinutes'] as num).toInt(),
      exercises: exercises,
    );
  }
}
