import 'package:flutter/material.dart';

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
            children: const [
              _WorkoutPostCard(
                author: 'Beast 4721',
                timestamp: 'Today',
                caption: 'Finally got all three sets at 135 lb.',
                exercise: 'Bench Press',
                sets: '3 sets · 8 reps each',
                workoutSummary: '25 min · 1 exercise',
                likes: 4,
                comments: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkoutPostCard extends StatelessWidget {
  const _WorkoutPostCard({
    required this.author,
    required this.timestamp,
    required this.caption,
    required this.exercise,
    required this.sets,
    required this.workoutSummary,
    required this.likes,
    required this.comments,
  });

  final String author;
  final String timestamp;
  final String caption;
  final String exercise;
  final String sets;
  final String workoutSummary;
  final int likes;
  final int comments;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: const Icon(Icons.person_outline),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(author, style: theme.textTheme.titleSmall),
                      Text(
                        '$timestamp · Sample post',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                // TODO: Show the post actions available to the current user.
                PopupMenuButton<String>(
                  tooltip: 'Post options',
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'block',
                      enabled: false,
                      child: Text('Block user'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(caption, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            // TODO: Display the workout photo if the author shared one.
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exercise, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Text(sets),
                    const SizedBox(height: 8),
                    Text(
                      workoutSummary,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            // TODO: Connect likes and comments to the post.
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                _PostCount(
                  icon: Icons.favorite_border,
                  label: likes == 1 ? '1 like' : '$likes likes',
                ),
                _PostCount(
                  icon: Icons.chat_bubble_outline,
                  label: comments == 1 ? '1 comment' : '$comments comments',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PostCount extends StatelessWidget {
  const _PostCount({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.labelMedium?.copyWith(color: color)),
      ],
    );
  }
}
