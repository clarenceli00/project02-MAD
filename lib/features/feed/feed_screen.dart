import 'package:flutter/material.dart';

import 'post_comments_screen.dart';
import 'workout_post.dart';
import 'workout_post_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    required this.posts,
    required this.displayName,
    required this.onRemovePhoto,
  });

  final List<WorkoutPost> posts;
  final String displayName;
  final ValueChanged<WorkoutPost> onRemovePhoto;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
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
              if (widget.posts.isEmpty)
                WorkoutPostCard(
                  author: 'Beast 4721',
                  subtitle: 'Today · Sample post',
                  caption: 'Finally got all three sets at 135 lb.',
                  exercises: const [
                    (name: 'Bench Press', details: '3 sets · 8 reps each'),
                  ],
                  workoutSummary: '25 min · 1 exercise',
                  engagement: _sampleEngagement,
                  onToggleLike: () => setState(_sampleEngagement.toggleLike),
                  onOpenComments: () => _openComments(_sampleEngagement),
                  // TODO: Show the post actions available to the current user.
                  actions: PopupMenuButton<String>(
                    tooltip: 'Post options',
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'block',
                        enabled: false,
                        child: Text('Block user'),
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
                    actions: post.photo == null
                        ? null
                        : PopupMenuButton<String>(
                            tooltip: 'Post options',
                            onSelected: (_) => widget.onRemovePhoto(post),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'remove-photo',
                                child: Text(
                                  post.withoutPhoto().hasContent
                                      ? 'Remove Photo'
                                      : 'Remove Photo Post',
                                ),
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
