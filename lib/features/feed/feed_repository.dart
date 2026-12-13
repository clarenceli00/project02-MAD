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

  static const int _pageSize = 20;

  Future<void> Function()? _loadNextPage;
  bool _hasMorePosts = false;

  bool get hasMorePosts => _hasMorePosts;

  Future<void> loadMorePosts() async {
    await _loadNextPage?.call();
  }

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

    late final StreamController<List<WorkoutPost>> controller;

    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? publicSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? ownSub;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? hiddenSub;

    QuerySnapshot<Map<String, dynamic>>? publicSnapshot;
    QuerySnapshot<Map<String, dynamic>>? ownSnapshot;

    final publicOlder = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    final ownOlder = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};

    QueryDocumentSnapshot<Map<String, dynamic>>? publicCursor;
    QueryDocumentSnapshot<Map<String, dynamic>>? ownCursor;

    Set<String>? hiddenUids;

    bool publicHasMore = false;
    bool ownHasMore = false;
    bool loadingPage = false;

    int version = 0;

    Future<void> update() async {
      if (controller.isClosed ||
          publicSnapshot == null ||
          ownSnapshot == null ||
          hiddenUids == null) {
        return;
      }

      final currentVersion = ++version;

      final docs = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};

      // Keep previously fetched pages.
      docs.addAll(publicOlder);
      docs.addAll(ownOlder);

      // Live documents take priority over older cached copies.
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
                DateTime.fromMillisecondsSinceEpoch(0);

            final bt =
                (b.data()['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0);

            return bt.compareTo(at);
          });

        // Exclude posts from hidden authors.
        final visibleRecords = records.where(
          (doc) => !hiddenUids!.contains(doc.data()['authorUid']),
        );

        final posts = await Future.wait(
          visibleRecords.map((doc) => _fromDocument(doc, uid)),
        );

        if (!controller.isClosed && version == currentVersion) {
          controller.add(posts);
        }
      } catch (error, stack) {
        if (!controller.isClosed && version == currentVersion) {
          controller.addError(error, stack);
        }
      }
    }

    // Fetch additional pages using Firestore cursors.
    Future<void> loadNextPage() async {
      if (loadingPage ||
          !_hasMorePosts ||
          publicSnapshot == null ||
          ownSnapshot == null) {
        return;
      }

      loadingPage = true;

      try {
        // Load more public posts.
        if (publicHasMore && publicCursor != null) {
          final page = await _posts
              .where('audience', isEqualTo: 'everyone')
              .startAfterDocument(publicCursor!)
              .limit(_pageSize)
              .get();

          for (final doc in page.docs) {
            publicOlder[doc.id] = doc;
          }

          if (page.docs.isNotEmpty) {
            publicCursor = page.docs.last;
          }

          publicHasMore = page.docs.length == _pageSize;
        }

        // Load more of the current user's posts.
        if (ownHasMore && ownCursor != null) {
          final page = await _posts
              .where('authorUid', isEqualTo: uid)
              .startAfterDocument(ownCursor!)
              .limit(_pageSize)
              .get();

          for (final doc in page.docs) {
            ownOlder[doc.id] = doc;
          }

          if (page.docs.isNotEmpty) {
            ownCursor = page.docs.last;
          }

          ownHasMore = page.docs.length == _pageSize;
        }

        _hasMorePosts = publicHasMore || ownHasMore;

        await update();
      } finally {
        loadingPage = false;
      }
    }

    controller = StreamController<List<WorkoutPost>>(
      onListen: () {
        _hasMorePosts = false;
        _loadNextPage = loadNextPage;

        // Listen to the initial public page.
        publicSub = _posts
            .where('audience', isEqualTo: 'everyone')
            .limit(_pageSize)
            .snapshots()
            .listen((snapshot) {
              publicSnapshot = snapshot;

              if (publicOlder.isEmpty) {
                publicCursor = snapshot.docs.isEmpty
                    ? null
                    : snapshot.docs.last;

                publicHasMore = snapshot.docs.length == _pageSize;
              }

              _hasMorePosts = publicHasMore || ownHasMore;
              unawaited(update());
            }, onError: controller.addError);

        // Listen to the initial personal page.
        ownSub = _posts
            .where('authorUid', isEqualTo: uid)
            .limit(_pageSize)
            .snapshots()
            .listen((snapshot) {
              ownSnapshot = snapshot;

              if (ownOlder.isEmpty) {
                ownCursor = snapshot.docs.isEmpty ? null : snapshot.docs.last;

                ownHasMore = snapshot.docs.length == _pageSize;
              }

              _hasMorePosts = publicHasMore || ownHasMore;
              unawaited(update());
            }, onError: controller.addError);

        // Update the feed when hidden authors change.
        hiddenSub = _hiddenAuthors.snapshots().listen((snapshot) {
          hiddenUids = snapshot.docs.map((doc) => doc.id).toSet();
          unawaited(update());
        }, onError: controller.addError);
      },
      onCancel: () async {
        version++;
        _loadNextPage = null;
        _hasMorePosts = false;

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
