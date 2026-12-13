import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileRepository {
  // Connect to Firestore.
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get the current user's profile document.
  DocumentReference<Map<String, dynamic>> get _profileRef {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('No user is signed in.');
    }

    return _firestore.collection('users').doc(user.uid);
  }

  // Create a private profile if the user doesn't have one.
  Future<void> createProfileIfMissing() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('No user is signed in.');
    }

    final name = user.displayName?.trim();

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(_profileRef);

      // Do not overwrite an existing profile.
      if (snapshot.exists) return;

      transaction.set(_profileRef, {
        'displayName': name == null || name.isEmpty ? 'Beast Mode User' : name,
        'bio': '',
        'goalTags': <String>[],
        'preferredUnits': 'lb',
        'profileVisibility': 'private',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Read the current user's saved profile.
  Future<Map<String, dynamic>?> loadProfile() async {
    final snapshot = await _profileRef.get();
    return snapshot.data();
  }

  // Update the current user's profile.
  Future<void> saveProfile({
    required String displayName,
    required String bio,
    required String goals,
    required String preferredUnits,
    required bool isPrivate,
  }) async {
    // Make sure the profile exists first.
    await createProfileIfMissing();

    // Convert comma-separated goals into a list.
    final goalTags = goals
        .split(',')
        .map((goal) => goal.trim())
        .where((goal) => goal.isNotEmpty)
        .toList();

    // Save the updated profile.
    await _profileRef.update({
      'displayName': displayName.trim(),
      'bio': bio.trim(),
      'goalTags': goalTags,
      'preferredUnits': preferredUnits,
      'profileVisibility': isPrivate ? 'private' : 'public',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
