import 'package:flutter/material.dart';

import '../photos/workout_photo.dart';
import '../photos/workout_photo_preview.dart';
import 'workout_history.dart';

class WorkoutHistoryScreen extends StatelessWidget {
  const WorkoutHistoryScreen({super.key, required this.revisions});

  final List<WorkoutRevision> revisions;

  void _openPhoto(BuildContext context, String exercise, WorkoutPhoto photo) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(exercise)),
          body: SafeArea(
            child: Center(
              child: InteractiveViewer(
                child: WorkoutPhotoPreview(
                  photo: photo,
                  label: '$exercise photo',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Workout History')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final (index, revision)
                    in revisions.indexed.toList().reversed)
                  Card.outlined(
                    child: ExpansionTile(
                      key: ValueKey(index),
                      initiallyExpanded: index == revisions.length - 1,
                      title: Text(
                        'Revision ${index + 1} · ${revision.change.label}',
                      ),
                      subtitle: Text(
                        '${dates.formatMediumDate(revision.recordedAt)} · '
                        '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(revision.recordedAt))}',
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${dates.formatMediumDate(revision.workout.performedAt)}'
                          ' · ${revision.workout.durationMinutes} min',
                        ),
                        for (final exercise in revision.workout.exercises) ...[
                          const SizedBox(height: 12),
                          Text(
                            exercise.name,
                            style: theme.textTheme.titleSmall,
                          ),
                          for (final (setIndex, set) in exercise.sets.indexed)
                            Text(
                              'Set ${setIndex + 1} · ${set.reps} reps × '
                              '${set.weight} ${set.unit.name}',
                            ),
                          if (exercise.photo case final WorkoutPhoto photo)
                            TextButton.icon(
                              onPressed: () =>
                                  _openPhoto(context, exercise.name, photo),
                              icon: const Icon(Icons.photo_outlined),
                              label: Text('View ${exercise.name} Photo'),
                            ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
