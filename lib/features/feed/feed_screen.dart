import 'package:flutter/material.dart';

import 'workout_post_card.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: Replace the preview with a paginated feed of visible posts.
    // Show an empty state when the feed has no posts.
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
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
            ],
          ),
        ),
      ),
    );
  }
}
