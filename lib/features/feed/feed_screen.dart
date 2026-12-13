import 'package:flutter/material.dart';

import 'post_comments_screen.dart';
import 'workout_post.dart';
import 'workout_post_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    required this.posts,
    required this.displayName,
    required this.onDeletePost,
    required this.onRemovePhoto,
  });

  final List<WorkoutPost> posts;
  final String displayName;
  final ValueChanged<WorkoutPost> onDeletePost;
  final ValueChanged<WorkoutPost> onRemovePhoto;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  static const _sampleAuthor = 'Beast 4721';
  bool _sampleAuthorBlocked = false;

  final _sampleEngagement = WorkoutPostEngagement(
    initialLikes: 4,
    comments: const [
      PostComment(
        author: 'Beast 6380',
        body: 'Nice work getting all three sets in!',
      ),
      PostComment(
        author: 'Beast 2045',
        body: 'That last set is always the toughest.',
      ),
    ],
  );

  Future<void> _openComments(WorkoutPostEngagement engagement) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PostCommentsScreen(
          engagement: engagement,
          displayName: widget.displayName,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _blockSampleAuthor() {
    setState(() => _sampleAuthorBlocked = true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('$_sampleAuthor blocked.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              if (mounted) setState(() => _sampleAuthorBlocked = false);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // TODO: Load a paginated feed with server-enforced audience permissions.
    final localizations = MaterialLocalizations.of(context);
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.posts.isEmpty && _sampleAuthorBlocked)
                const Center(child: Text('No posts to show.')),
              if (widget.posts.isEmpty && !_sampleAuthorBlocked)
                WorkoutPostCard(
                  author: _sampleAuthor,
                  subtitle: 'Today · Sample post',
                  caption: 'Finally got all three sets at 135 lb.',
                  exercises: const [
                    (name: 'Bench Press', details: '3 sets · 8 reps each'),
                  ],
                  workoutSummary: '25 min · 1 exercise',
                  engagement: _sampleEngagement,
                  onToggleLike: () => setState(_sampleEngagement.toggleLike),
                  onOpenComments: () => _openComments(_sampleEngagement),
                  actions: PopupMenuButton<VoidCallback>(
                    tooltip: 'Post options',
                    onSelected: (action) => action(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: _blockSampleAuthor,
                        child: const Text('Block User'),
                      ),
                    ],
                  ),
                ),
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
                    onToggleLike: () => setState(post.engagement.toggleLike),
                    onOpenComments: () => _openComments(post.engagement),
                    actions: PopupMenuButton<VoidCallback>(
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
