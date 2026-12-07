import 'package:flutter/material.dart';

import 'workout_post.dart';
import 'workout_post_card.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({
    super.key,
    required this.posts,
    required this.onRemovePhoto,
  });

  final List<WorkoutPost> posts;
  final ValueChanged<WorkoutPost> onRemovePhoto;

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
              if (posts.isEmpty)
                WorkoutPostCard(
                  author: 'Beast 4721',
                  subtitle: 'Today · Sample post',
                  caption: 'Finally got all three sets at 135 lb.',
                  exercises: const [
                    (name: 'Bench Press', details: '3 sets · 8 reps each'),
                  ],
                  workoutSummary: '25 min · 1 exercise',
                  engagement: (likes: 4, comments: 2),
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
              for (final post in posts)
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
                    engagement: (likes: 0, comments: 0),
                    actions: post.photo == null
                        ? null
                        : PopupMenuButton<String>(
                            tooltip: 'Post options',
                            onSelected: (_) => onRemovePhoto(post),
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
