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
  bool _loadingMore = false;

  Future<void> _loadMore() async {
    if (_loadingMore || !widget.repository.hasMorePosts) {
      return;
    }

    setState(() => _loadingMore = true);

    try {
      await widget.repository.loadMorePosts();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load more posts.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loadingMore = false);
      }
    }
  }

  Future<void> _toggleLike(WorkoutPost post) async {
    try {
      await widget.repository.toggleLike(post);

      if (mounted) {
        setState(post.engagement.toggleLike);
      }
    } catch (error) {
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
            } catch (error) {
              return false;
            }
          },
        ),
      ),
    );

    if (mounted) setState(() {});
  }

  Future<void> _hideAuthor(WorkoutPost post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hide posts from this user?'),
        content: Text(
          'Posts by ${post.author} will be hidden from your Feed. '
          'This does not stop them from viewing your public posts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hide posts'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await widget.repository.hideAuthor(post);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not hide this user.')),
        );
      }
    }
  }

  Future<void> _openHiddenAuthors() async {
    try {
      final authors = await widget.repository.getHiddenAuthors();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Hidden users'),
          content: SizedBox(
            width: 320,
            child: authors.isEmpty
                ? const Text('You have not hidden anyone.')
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final author in authors)
                        ListTile(
                          title: Text(author.name),
                          trailing: TextButton(
                            onPressed: () async {
                              try {
                                await widget.repository.unhideAuthor(
                                  author.uid,
                                );

                                if (dialogContext.mounted) {
                                  Navigator.of(dialogContext).pop();
                                }
                              } catch (error) {
                                if (dialogContext.mounted) {
                                  ScaffoldMessenger.of(
                                    dialogContext,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text('Could not unhide user.'),
                                    ),
                                  );
                                }
                              }
                            },
                            child: const Text('Unhide'),
                          ),
                        ),
                    ],
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load hidden users.')),
        );
      }
    }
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
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _openHiddenAuthors,
                  icon: const Icon(Icons.visibility_off_outlined),
                  label: const Text('Hidden users'),
                ),
              ),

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
                    actions: PopupMenuButton<VoidCallback>(
                      tooltip: 'Post options',
                      onSelected: (action) => action(),
                      itemBuilder: (_) => [
                        if (post.authorUid != currentUid)
                          PopupMenuItem(
                            value: () => _hideAuthor(post),
                            child: const Text('Hide posts from this user'),
                          )
                        else ...[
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
                      ],
                    ),
                  ),
                ),

              // Show pagination only when more records are available.
              if (widget.repository.hasMorePosts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: OutlinedButton.icon(
                    onPressed: _loadingMore ? null : _loadMore,
                    icon: _loadingMore
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.expand_more),
                    label: Text(
                      _loadingMore ? 'Loading...' : 'Load more posts',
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
