import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'workout_photo.dart';

class PhotoStorageRepository {
  static const int maxPhotoBytes = 5 * 1024 * 1024;

  static FirebaseStorage get storage {
    final projectId = Firebase.app().options.projectId;

    return FirebaseStorage.instanceFor(
      bucket: 'gs://$projectId.firebasestorage.app',
    );
  }

  final Map<String, Future<WorkoutPhoto?>> _cache = {};

  Future<String> uploadPostPhoto({
    required String uid,
    required String postId,
    required WorkoutPhoto photo,
    void Function(double progress)? onProgress,
  }) async {
    final path = 'post_photos/$uid/$postId/image.png';

    await _upload(path, photo, onProgress: onProgress);

    return path;
  }

  Future<String> uploadWorkoutPhoto({
    required String uid,
    required String workoutId,
    required WorkoutPhoto photo,
    void Function(double progress)? onProgress,
  }) async {
    final photoId = FirebaseFirestore.instance
        .collection('photo_identifiers')
        .doc()
        .id;

    final path = 'workout_photos/$uid/$workoutId/$photoId.png';

    await _upload(path, photo, onProgress: onProgress);

    return path;
  }

  Future<void> _upload(
    String path,
    WorkoutPhoto photo, {
    void Function(double progress)? onProgress,
  }) async {
    if (photo.bytes.isEmpty || photo.bytes.lengthInBytes > maxPhotoBytes) {
      throw StateError('Photo must be smaller than 5 MB.');
    }

    final reference = storage.ref(path);

    final upload = reference.putData(
      photo.bytes,
      SettableMetadata(contentType: 'image/png'),
    );

    final subscription = upload.snapshotEvents.listen((snapshot) {
      if (snapshot.totalBytes > 0) {
        onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
      }
    });

    try {
      await upload;
      _cache.remove(path);
    } finally {
      await subscription.cancel();
    }
  }

  Future<WorkoutPhoto?> load(String path) {
    return _cache.putIfAbsent(path, () => _download(path));
  }

  Future<WorkoutPhoto?> _download(String path) async {
    try {
      final bytes = await storage.ref(path).getData(maxPhotoBytes);

      if (bytes == null) return null;

      return WorkoutPhoto(bytes, storagePath: path);
    } on FirebaseException catch (error) {
      if (error.code == 'object-not-found') {
        return null;
      }

      rethrow;
    }
  }

  Future<void> delete(String path) async {
    try {
      await storage.ref(path).delete();
      _cache.remove(path);
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') {
        rethrow;
      }
    }
  }
}
