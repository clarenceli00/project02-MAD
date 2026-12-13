import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../photos/photo_storage_repository.dart';
import 'workout_post.dart';

typedef HiddenFeedAuthor = ({String uid, String name});

class FeedRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final PhotoStorageRepository _photos = PhotoStorageRepository();

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      throw StateError('Sign in to use the feed.');
    }

    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');

  CollectionReference<Map<String, dynamic>> get _hiddenAuthors =>
      _db.collection('users').doc(_uid).collection('hiddenFeedAuthors');

  Future<void> hideAuthor(WorkoutPost post) async {
    if (post.authorUid == _uid) {
      throw StateError('You cannot hide your own posts.');
    }

    await _hiddenAuthors.doc(post.authorUid).set({
      'authorName': post.author,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unhideAuthor(String authorUid) async {
    await _hiddenAuthors.doc(authorUid).delete();
  }

  Future<List<HiddenFeedAuthor>> getHiddenAuthors() async {
    final snapshot = await _hiddenAuthors.get();

    return [
      for (final doc in snapshot.docs)
        (
          uid: doc.id,
          name: (doc.data()['authorName'] as String?) ?? 'Unknown user',
        ),
    ];
  }

  Stream<List<WorkoutPost>> watchPosts() {
    final uid = _uid;

    late StreamController<List<WorkoutPost>> controller;

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? publicSub;

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? ownSub;

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? hiddenSub;

    QuerySnapshot<Map<String, dynamic>>? publicSnapshot;

    QuerySnapshot<Map<String, dynamic>>? ownSnapshot;

    Set<String>? hiddenUids;

    int version = 0;

    Future<void> update() async {
      if (publicSnapshot == null || ownSnapshot == null || hiddenUids == null) {
        return;
      }

      final currentVersion = ++version;

      final docs = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};

      for (final doc in publicSnapshot!.docs) {
        docs[doc.id] = doc;
      }

      for (final doc in ownSnapshot!.docs) {
        docs[doc.id] = doc;
      }

      try {
        final records = docs.values.toList()
          ..sort((a, b) {
            final at =
                (a.data()['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.now();

            final bt =
                (b.data()['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.now();

            return bt.compareTo(at);
          });

        final visibleRecords = records.where(
          (doc) => !hiddenUids!.contains(doc.data()['authorUid']),
        );

        final posts = await Future.wait(
          visibleRecords.take(50).map((doc) => _fromDocument(doc, uid)),
        );

        if (!controller.isClosed && version == currentVersion) {
          controller.add(posts);
        }
      } catch (error, stack) {
        if (!controller.isClosed) {
          controller.addError(error, stack);
        }
      }
    }

    controller = StreamController<List<WorkoutPost>>(
      onListen: () {
        publicSub = _posts
            .where('audience', isEqualTo: 'everyone')
            .limit(50)
            .snapshots()
            .listen((value) {
              publicSnapshot = value;
              update();
            }, onError: controller.addError);

        hiddenSub = _hiddenAuthors.snapshots().listen((value) {
          hiddenUids = value.docs.map((doc) => doc.id).toSet();
          update();
        }, onError: controller.addError);

        ownSub = _posts
            .where('authorUid', isEqualTo: uid)
            .limit(50)
            .snapshots()
            .listen((value) {
              ownSnapshot = value;
              update();
            }, onError: controller.addError);
      },
      onCancel: () async {
        await publicSub?.cancel();
        await ownSub?.cancel();
        await hiddenSub?.cancel();
      },
    );

    return controller.stream;
  }

  Future<WorkoutPost> _fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    String uid,
  ) async {
    final data = doc.data();

    final likes = await doc.reference.collection('likes').get();

    final comments = await doc.reference
        .collection('comments')
        .orderBy('createdAt')
        .get();

    final liked = likes.docs.any((entry) => entry.id == uid);

    final photoPath = data['photoPath'] as String?;

    final photo = photoPath == null ? null : await _photos.load(photoPath);

    return WorkoutPost(
      id: doc.id,
      authorUid: data['authorUid'] as String,
      author: data['author'] as String,
      caption: data['caption'] as String,
      audience: PostAudience.values.byName(data['audience'] as String),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      photo: photo,
      exercises: [
        for (final raw in data['exercises'] as List<dynamic>)
          (
            name: (raw as Map)['name'] as String,
            details: raw['details'] as String?,
          ),
      ],
      workoutSummary: data['workoutSummary'] as String?,
      engagement: WorkoutPostEngagement(
        initialLikes: likes.docs.length - (liked ? 1 : 0),
        initiallyLiked: liked,
        comments: [
          for (final comment in comments.docs)
            PostComment(
              author: comment.data()['author'] as String,
              body: comment.data()['body'] as String,
            ),
        ],
      ),
    );
  }

  Future<void> create(WorkoutPost post) async {
    if (!post.hasContent) {
      throw StateError('Add a photo, caption, or workout details.');
    }

    final uid = _uid;
    final postRef = _posts.doc();

    String? photoPath;

    try {
      if (post.photo != null) {
        photoPath = await _photos.uploadPostPhoto(
          uid: uid,
          postId: postRef.id,
          photo: post.photo!,
        );
      }

      await postRef.set({
        'authorUid': uid,
        'author': post.author,
        'caption': post.caption,
        'audience': post.audience.name,
        'createdAt': FieldValue.serverTimestamp(),
        'exercises': [
          for (final exercise in post.exercises)
            {'name': exercise.name, 'details': exercise.details},
        ],
        'workoutSummary': post.workoutSummary,
        'photoPath': photoPath,
      });
    } catch (error) {
      if (photoPath != null) {
        try {
          await _photos.delete(photoPath);
        } catch (cleanupError) {
          debugPrint('Photo cleanup failed: $cleanupError');
        }
      }

      rethrow;
    }
  }

  Future<void> delete(WorkoutPost post) async {
    final uid = _uid;

    if (post.id == null || post.authorUid != uid) {
      throw StateError('Cannot delete this post.');
    }

    await _posts.doc(post.id).delete();

    try {
      await _photos.delete('post_photos/$uid/${post.id}/image.png');
    } catch (error) {
      debugPrint('Post photo cleanup failed: $error');
    }
  }

  Future<void> toggleLike(WorkoutPost post) async {
    if (post.id == null) {
      throw StateError('Post is not saved.');
    }

    final like = _posts.doc(post.id).collection('likes').doc(_uid);

    final existing = await like.get();

    if (existing.exists) {
      await like.delete();
    } else {
      await like.set({'createdAt': FieldValue.serverTimestamp()});
    }
  }

  Future<void> addComment(WorkoutPost post, String body, String author) async {
    if (post.id == null || body.trim().isEmpty) {
      throw StateError('A valid post and comment are required.');
    }

    await _posts.doc(post.id).collection('comments').add({
      'authorUid': _uid,
      'author': author,
      'body': body.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
