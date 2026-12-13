import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../photos/photo_storage_repository.dart';
import '../photos/workout_photo.dart';
import 'workout.dart';
import 'workout_history.dart';

class WorkoutRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final PhotoStorageRepository _photos = PhotoStorageRepository();

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('No user is signed in.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _workouts {
    return _firestore.collection('users').doc(_uid).collection('workouts');
  }

  Future<void> saveRevision(WorkoutRevision revision) async {
    final workout = revision.workout;

    final workoutRef = _workouts.doc(workout.id.toString());

    final revisionRef = workoutRef.collection('revisions').doc();

    final workoutData = await _workoutToMap(workout);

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

        final workout = await _workoutFromMap(workoutData);

        allRevisions.add(
          WorkoutRevision(
            workout: workout,
            change: WorkoutChange.values.byName(data['change'] as String),
            recordedAt: (data['recordedAt'] as Timestamp).toDate(),
          ),
        );
      }
    }

    allRevisions.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    return allRevisions;
  }

  Stream<List<WorkoutRevision>> watchRevisions() {
    return _workouts.snapshots().asyncMap(
      (snapshot) => loadRevisions(snapshot: snapshot),
    );
  }

  Future<Map<String, dynamic>> _workoutToMap(Workout workout) async {
    final uid = _uid;

    final exercises = await Future.wait(
      workout.exercises.map((exercise) async {
        String? photoPath = exercise.photo?.storagePath;

        if (exercise.photo != null && photoPath == null) {
          photoPath = await _photos.uploadWorkoutPhoto(
            uid: uid,
            workoutId: workout.id.toString(),
            photo: exercise.photo!,
          );
        }

        return <String, dynamic>{
          'name': exercise.name,
          'sets': [
            for (final set in exercise.sets)
              {'reps': set.reps, 'weight': set.weight, 'unit': set.unit.name},
          ],
          'photoPath': ?photoPath,
        };
      }),
    );

    return {
      'id': workout.id,
      'performedAt': Timestamp.fromDate(workout.performedAt),
      'durationMinutes': workout.durationMinutes,
      'exercises': exercises,
    };
  }

  Future<Workout> _workoutFromMap(Map<String, dynamic> data) async {
    final exercises = <WorkoutExercise>[];

    for (final rawExercise in data['exercises'] as List<dynamic>) {
      final exercise = Map<String, dynamic>.from(rawExercise as Map);

      final sets = <WorkoutSet>[];

      for (final rawSet in exercise['sets'] as List<dynamic>) {
        final set = Map<String, dynamic>.from(rawSet as Map);

        sets.add(
          WorkoutSet(
            reps: (set['reps'] as num).toInt(),
            weight: (set['weight'] as num).toDouble(),
            unit: WeightUnit.values.byName(set['unit'] as String),
          ),
        );
      }

      WorkoutPhoto? photo;

      final photoPath = exercise['photoPath'] as String?;

      if (photoPath != null) {
        try {
          photo = await _photos.load(photoPath);
        } catch (error) {
          debugPrint('Photo download failed: $error');
        }
      }

      exercises.add(
        WorkoutExercise(
          name: exercise['name'] as String,
          sets: sets,
          photo: photo,
        ),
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
