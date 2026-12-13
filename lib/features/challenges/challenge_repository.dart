import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../workouts/workout.dart';
import 'workout_challenge.dart';

class ChallengeRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      throw StateError('Sign in to use challenges.');
    }

    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _challenges =>
      _db.collection('challenges');

  Stream<List<WorkoutChallenge>> watchChallenges() {
    final uid = _uid;

    return _challenges
        .orderBy('createdAt', descending: true)
        .limit(30)
        .snapshots()
        .asyncMap((snapshot) async {
          final results = await Future.wait(
            snapshot.docs.map((doc) async {
              final data = doc.data();

              final member = doc.reference.collection('members').doc(uid);

              final membership = await member.get();
              final credits = <int, int>{};

              if (membership.exists) {
                final submitted = await member.collection('submissions').get();

                for (final item in submitted.docs) {
                  final id = int.tryParse(item.id);
                  final credit = item.data()['credit'];

                  if (id != null && credit is int) {
                    credits[id] = credit;
                  }
                }
              }

              return WorkoutChallenge(
                id: doc.id,
                title: data['title'] as String,
                description: data['description'] as String,
                startsOn: (data['startsOn'] as Timestamp).toDate(),
                endsOn: (data['endsOn'] as Timestamp).toDate(),
                metric: ChallengeMetric.values.byName(data['metric'] as String),
                target: (data['target'] as num).toInt(),
                joined: membership.exists,
                initialCredits: credits,
              );
            }),
          );

          return results;
        });
  }

  Future<void> create(WorkoutChallenge challenge) async {
    await _challenges.add({
      'ownerUid': _uid,
      'title': challenge.title,
      'description': challenge.description,
      'startsOn': Timestamp.fromDate(challenge.startsOn),
      'endsOn': Timestamp.fromDate(challenge.endsOn),
      'metric': challenge.metric.name,
      'target': challenge.target,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> join(WorkoutChallenge challenge) async {
    if (challenge.id == null || !challenge.isOpenOn(DateTime.now())) {
      throw StateError('This challenge cannot be joined.');
    }

    final member = _challenges
        .doc(challenge.id)
        .collection('members')
        .doc(_uid);

    await member.set({'joinedAt': FieldValue.serverTimestamp()});
  }

  Future<void> submit(WorkoutChallenge challenge, Workout workout) async {
    if (challenge.id == null || !challenge.accepts(workout, DateTime.now())) {
      throw StateError('This workout is not eligible.');
    }

    final submission = _challenges
        .doc(challenge.id)
        .collection('members')
        .doc(_uid)
        .collection('submissions')
        .doc(workout.id.toString());

    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(submission);

      if (existing.exists) {
        throw StateError('Workout already submitted.');
      }

      transaction.set(submission, {
        'workoutId': workout.id.toString(),
        'credit': challenge.metric.creditFor(workout),
        'submittedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
