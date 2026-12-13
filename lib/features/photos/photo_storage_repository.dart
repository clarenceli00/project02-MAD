import 'dart:math';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import 'workout_photo.dart';

class PhotoStorageRepository {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Used by main.dart to connect to the Storage emulator.
  static FirebaseStorage get storage => FirebaseStorage.instance;

  static const int _maxPhotoBytes = 5 * 1024 * 1024;

  final Map<String, WorkoutPhoto> _cache = {};

  // Upload a photo attached to a workout exercise.
  Future<String> uploadWorkoutPhoto({
    required String uid,
    required String workoutId,
    required WorkoutPhoto photo,
    void Function(double)? onProgress,
  }) async {
    final photoId =
        '${DateTime.now().microsecondsSinceEpoch}_'
        '${Random().nextInt(1000000000)}';

    final path = 'workout_photos/$uid/$workoutId/$photoId.png';

    await _upload(path, photo, onProgress: onProgress);

    return path;
  }

  // Upload a photo attached to a Feed post.
  Future<String> uploadPostPhoto({
    required String uid,
    required String postId,
    required WorkoutPhoto photo,
    void Function(double)? onProgress,
  }) async {
    final path = 'post_photos/$uid/$postId/image.png';

    await _upload(path, photo, onProgress: onProgress);

    return path;
  }

  // Upload or replace the current user's profile photo.
  Future<String> uploadProfilePhoto({
    required String uid,
    required WorkoutPhoto photo,
  }) async {
    final path = 'profile_photos/$uid/avatar.png';

    await _upload(path, photo);

    return path;
  }

  // Load the current user's saved profile photo.
  Future<WorkoutPhoto?> loadProfilePhoto(String uid) async {
    final path = 'profile_photos/$uid/avatar.png';

    return load(path);
  }

  // Delete the current user's profile photo.
  Future<void> deleteProfilePhoto(String uid) async {
    final path = 'profile_photos/$uid/avatar.png';

    await delete(path);
  }

  // Upload image bytes to Firebase Storage.
  Future<void> _upload(
    String path,
    WorkoutPhoto photo, {
    void Function(double)? onProgress,
  }) async {
    final Uint8List bytes = Uint8List.fromList(photo.bytes);

    if (bytes.isEmpty || bytes.length > _maxPhotoBytes) {
      throw const FormatException('Photo must be smaller than 5 MB.');
    }

    final reference = _storage.ref().child(path);

    final task = reference.putData(
      bytes,
      SettableMetadata(contentType: 'image/png'),
    );

    final subscription = onProgress == null
        ? null
        : task.snapshotEvents.listen((snapshot) {
            if (snapshot.totalBytes > 0) {
              onProgress(snapshot.bytesTransferred / snapshot.totalBytes);
            }
          });

    try {
      await task;

      _cache[path] = WorkoutPhoto(bytes, storagePath: path);
    } finally {
      await subscription?.cancel();
    }
  }

  // Download a saved photo from Firebase Storage.
  Future<WorkoutPhoto?> load(String path) async {
    if (_cache.containsKey(path)) {
      return _cache[path];
    }

    try {
      final bytes = await _storage.ref().child(path).getData(_maxPhotoBytes);

      if (bytes == null) {
        return null;
      }

      final photo = WorkoutPhoto(bytes, storagePath: path);

      _cache[path] = photo;

      return photo;
    } on FirebaseException catch (error) {
      if (error.code == 'object-not-found') {
        return null;
      }

      rethrow;
    }
  }

  // Delete a photo from Firebase Storage.
  Future<void> delete(String path) async {
    try {
      await _storage.ref().child(path).delete();
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') {
        rethrow;
      }
    }

    _cache.remove(path);
  }
}
