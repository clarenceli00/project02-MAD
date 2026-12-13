import 'package:flutter/material.dart';

import '../photos/photos_screen.dart';
import '../photos/workout_photo.dart';
import '../workouts/workout.dart';
import 'workout_post.dart';
import 'workout_post_card.dart';

class ShareWorkoutScreen extends StatefulWidget {
  const ShareWorkoutScreen({
    super.key,
    required this.workouts,
    required this.author,
  });

  final List<Workout> workouts;
  final String author;

  @override
  State<ShareWorkoutScreen> createState() => _ShareWorkoutScreenState();
}

class _ShareWorkoutScreenState extends State<ShareWorkoutScreen> {
  Workout? _workout;
  String _caption = '';

  bool _includeDuration = false;
  bool _includeExercises = false;
  bool _includeSets = false;
  bool _includeWeights = false;

  WorkoutPhoto? _photo;
  PostAudience _audience = PostAudience.onlyMe;

  void _selectWorkout(Workout? workout) {
    setState(() {
      _workout = workout;
      _includeDuration = false;
      _includeExercises = false;
      _includeSets = false;
      _includeWeights = false;
      _photo = null;
    });
  }

  Future<void> _openPhotos() async {
    final selection = await Navigator.of(context).push<PhotoSelection>(
      MaterialPageRoute(
        builder: (_) => PhotosScreen(
          initialPhoto: _photo,
          destination: PhotoDestination.post,
          workoutPhotos: [
            for (final exercise
                in _workout?.exercises ?? const <WorkoutExercise>[])
              if (exercise.photo case final WorkoutPhoto photo)
                (exercise: exercise.name, photo: photo),
          ],
        ),
      ),
    );

    if (!mounted || selection == null) return;

    setState(() {
      _photo = selection.photo;
    });
  }

  String _setDetails(WorkoutExercise exercise) {
    final details = [
      for (final set in exercise.sets)
        _includeWeights
            ? '${set.reps} reps × ${set.weight} ${set.unit.name}'
            : '${set.reps} reps',
    ];

    return details.join(' · ');
  }

  WorkoutPost _buildPost() {
    final workout = _workout;

    return WorkoutPost(
      author: widget.author,
      caption: _caption.trim(),
      audience: _audience,
      createdAt: DateTime.now(),
      photo: _photo,
      exercises: [
        if (workout != null && _includeExercises)
          for (final exercise in workout.exercises)
            (
              name: exercise.name,
              details: _includeSets ? _setDetails(exercise) : null,
            ),
      ],
      workoutSummary: workout != null && _includeDuration
          ? '${workout.durationMinutes} min'
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);

    final workout = _workout;
    final post = _buildPost();

    return Scaffold(
      appBar: AppBar(title: const Text('New Post')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.workouts.isEmpty)
                    const Text('Save a workout in Log to include it in a post.')
                  else
                    DropdownButtonFormField<Workout>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Workout',
                        border: OutlineInputBorder(),
                      ),
                      hint: const Text('Select a saved workout'),
                      items: [
                        const DropdownMenuItem<Workout>(
                          child: Text('No workout'),
                        ),
                        for (final saved in widget.workouts)
                          DropdownMenuItem(
                            value: saved,
                            child: Text(
                              '${localizations.formatMediumDate(saved.performedAt)}'
                              ' · ${saved.durationMinutes} min'
                              '${saved.exercises.isEmpty ? '' : ' · ${saved.exercises.first.name}'}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _selectWorkout,
                    ),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Caption',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 280,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (value) {
                      setState(() => _caption = value);
                    },
                  ),
                  if (workout != null) ...[
                    const SizedBox(height: 8),
                    Text('Include in post', style: theme.textTheme.titleMedium),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Workout duration'),
                      value: _includeDuration,
                      onChanged: (value) {
                        setState(() {
                          _includeDuration = value ?? false;
                        });
                      },
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Exercise names'),
                      value: _includeExercises,
                      onChanged: (value) {
                        setState(() {
                          _includeExercises = value ?? false;

                          if (!_includeExercises) {
                            _includeSets = false;
                            _includeWeights = false;
                          }
                        });
                      },
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Sets and reps'),
                      value: _includeSets,
                      onChanged: _includeExercises
                          ? (value) {
                              setState(() {
                                _includeSets = value ?? false;

                                if (!_includeSets) {
                                  _includeWeights = false;
                                }
                              });
                            }
                          : null,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Weights'),
                      value: _includeWeights,
                      onChanged: _includeSets
                          ? (value) {
                              setState(() {
                                _includeWeights = value ?? false;
                              });
                            }
                          : null,
                    ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _openPhotos,
                    icon: const Icon(Icons.photo_outlined),
                    label: Text(_photo == null ? 'Add Photo' : 'Manage Photo'),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<PostAudience>(
                    initialValue: _audience,
                    decoration: const InputDecoration(
                      labelText: 'Audience',
                      border: OutlineInputBorder(),
                      helperText: 'Only me posts are visible only to you.',
                    ),
                    items: [
                      for (final audience in PostAudience.values)
                        DropdownMenuItem(
                          value: audience,
                          child: Text(audience.label),
                        ),
                    ],
                    onChanged: (audience) {
                      if (audience != null) {
                        setState(() => _audience = audience);
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  Text('Feed preview', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  WorkoutPostCard(
                    author: post.author,
                    subtitle: 'Preview · ${post.audience.label}',
                    caption: post.caption,
                    exercises: post.exercises,
                    workoutSummary: post.workoutSummary,
                    photo: post.photo,
                  ),
                  const SizedBox(height: 16),
                  if (!post.hasContent) ...[
                    const Text('Add a caption or include a workout detail.'),
                    const SizedBox(height: 8),
                  ],
                  if (_photo != null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Photo uploads are not available yet. Remove the photo to share.',
                      ),
                    ),
                  FilledButton(
                    onPressed: post.hasTextContent && _photo == null
                        ? () => Navigator.of(context).pop(_buildPost())
                        : null,
                    child: const Text('Share Post'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
