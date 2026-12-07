import '../photos/workout_photo.dart';

enum PostAudience {
  onlyMe('Only me'),
  everyone('Everyone');

  const PostAudience(this.label);

  final String label;
}

typedef SharedExercise = ({String name, String? details});

class WorkoutPost {
  WorkoutPost({
    required this.author,
    required this.caption,
    required this.audience,
    required this.createdAt,
    required Iterable<SharedExercise> exercises,
    this.workoutSummary,
    this.photo,
  }) : exercises = List.unmodifiable(exercises);

  final String author;
  final String caption;
  final PostAudience audience;
  final DateTime createdAt;
  final List<SharedExercise> exercises;
  final String? workoutSummary;
  final WorkoutPhoto? photo;

  bool get hasContent =>
      caption.isNotEmpty ||
      exercises.isNotEmpty ||
      workoutSummary != null ||
      photo != null;

  WorkoutPost withoutPhoto() => WorkoutPost(
    author: author,
    caption: caption,
    audience: audience,
    createdAt: createdAt,
    exercises: exercises,
    workoutSummary: workoutSummary,
  );
}
