import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'feed_repository.dart';
import 'post_comments_screen.dart';
import 'workout_post.dart';
import 'workout_post_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    required this.posts,
    required this.displayName,
    required this.repository,
    required this.onDeletePost,
    required this.onRemovePhoto,
  });

  final List<WorkoutPost> posts;
  final String displayName;
  final FeedRepository repository;
  final ValueChanged<WorkoutPost> onDeletePost;
  final ValueChanged<WorkoutPost> onRemovePhoto;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  Future<void> _toggleLike(WorkoutPost post) async {
    try {
      await widget.repository.toggleLike(post);

      if (mounted) {
        setState(post.engagement.toggleLike);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not update like.')));
    }
  }

  Future<void> _openComments(WorkoutPost post) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PostCommentsScreen(
          engagement: post.engagement,
          displayName: widget.displayName,
          onSubmit: (body) async {
            try {
              await widget.repository.addComment(
                post,
                body,
                widget.displayName,
              );

              return true;
            } catch (e) {
              return false;
            }
          },
        ),
      ),
    );

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);

    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.posts.isEmpty)
                const Center(child: Text('No posts yet. Share a workout!')),
              for (final post in widget.posts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: WorkoutPostCard(
                    author: post.author,
                    subtitle:
                        '${localizations.formatMediumDate(post.createdAt)}'
                        ' · ${post.audience.label}',
                    caption: post.caption,
                    exercises: post.exercises,
                    workoutSummary: post.workoutSummary,
                    photo: post.photo,
                    engagement: post.engagement,
                    onToggleLike: () => _toggleLike(post),
                    onOpenComments: () => _openComments(post),
                    actions: post.authorUid != currentUid
                        ? null
                        : PopupMenuButton<VoidCallback>(
                            tooltip: 'Post options',
                            onSelected: (action) => action(),
                            itemBuilder: (_) => [
                              if (post.photo != null && post.hasTextContent)
                                PopupMenuItem(
                                  value: () => widget.onRemovePhoto(post),
                                  child: const Text('Remove Photo'),
                                ),
                              PopupMenuItem(
                                value: () => widget.onDeletePost(post),
                                child: const Text('Delete Post'),
                              ),
                            ],
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
