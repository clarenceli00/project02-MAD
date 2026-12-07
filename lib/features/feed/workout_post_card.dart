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
    this.actions,
  });

  final String author;
  final String subtitle;
  final String caption;
  final List<SharedExercise> exercises;
  final String? workoutSummary;
  final WorkoutPhoto? photo;
  final ({int likes, int comments})? engagement;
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
              const SizedBox(height: 12),
              // TODO: Connect likes and comments to the post.
              Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  _PostCount(
                    icon: Icons.favorite_border,
                    label: counts.likes == 1
                        ? '1 like'
                        : '${counts.likes} likes',
                  ),
                  _PostCount(
                    icon: Icons.chat_bubble_outline,
                    label: counts.comments == 1
                        ? '1 comment'
                        : '${counts.comments} comments',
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
