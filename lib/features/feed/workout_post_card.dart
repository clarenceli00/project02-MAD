import 'package:flutter/material.dart';

import '../photos/workout_photo.dart';
import 'workout_post.dart';

class WorkoutPostCard extends StatelessWidget {
  const WorkoutPostCard({
    super.key,
    required this.author,
    required this.subtitle,
    required this.caption,
    this.exercises = const [],
    this.workoutSummary,
    this.photo,
    this.engagement,
    this.onToggleLike,
    this.onOpenComments,
    this.actions,
  });

  final String author;
  final String subtitle;
  final String caption;
  final List<SharedExercise> exercises;
  final String? workoutSummary;
  final WorkoutPhoto? photo;
  final WorkoutPostEngagement? engagement;
  final VoidCallback? onToggleLike;
  final VoidCallback? onOpenComments;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final summary = workoutSummary;
    final counts = engagement;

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
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                ?actions,
              ],
            ),
            if (caption.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(caption, style: theme.textTheme.bodyMedium),
            ],
            if (photo case final WorkoutPhoto image) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: Image.memory(
                    image.bytes,
                    fit: BoxFit.contain,
                    semanticLabel: 'Workout post photo',
                  ),
                ),
              ),
            ],
            if (exercises.isNotEmpty || summary != null) ...[
              const SizedBox(height: 12),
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
                      for (final (index, exercise) in exercises.indexed) ...[
                        if (index > 0) const SizedBox(height: 8),
                        Text(exercise.name, style: theme.textTheme.titleSmall),
                        if (exercise.details case final String details)
                          Text(details),
                      ],
                      if (summary != null) ...[
                        if (exercises.isNotEmpty) const SizedBox(height: 8),
                        Text(
                          summary,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            if (counts != null) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  Semantics(
                    toggled: counts.isLiked,
                    child: Tooltip(
                      message: counts.isLiked ? 'Unlike post' : 'Like post',
                      child: TextButton.icon(
                        onPressed: onToggleLike,
                        icon: Icon(
                          counts.isLiked
                              ? Icons.favorite
                              : Icons.favorite_border,
                        ),
                        label: Text(
                          counts.likes == 1
                              ? '1 like'
                              : '${counts.likes} likes',
                        ),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onOpenComments,
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(
                      counts.comments.length == 1
                          ? '1 comment'
                          : '${counts.comments.length} comments',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
