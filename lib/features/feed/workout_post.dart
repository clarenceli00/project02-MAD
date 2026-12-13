import '../photos/workout_photo.dart';

enum PostAudience {
  onlyMe('Only me'),
  everyone('Everyone');

  const PostAudience(this.label);

  final String label;
}

typedef SharedExercise = ({String name, String? details});

class PostComment {
  const PostComment({required this.author, required this.body});

  final String author;
  final String body;
}

class WorkoutPostEngagement {
  WorkoutPostEngagement({
    this.initialLikes = 0,
    Iterable<PostComment> comments = const [],
  }) : _comments = List.unmodifiable(comments);

  final int initialLikes;
  List<PostComment> _comments;
  bool _isLiked = false;

  bool get isLiked => _isLiked;
  int get likes => initialLikes + (_isLiked ? 1 : 0);
  List<PostComment> get comments => _comments;

  void toggleLike() => _isLiked = !_isLiked;

  bool addComment({required String author, required String body}) {
    final message = body.trim();
    if (message.isEmpty) return false;
    _comments = List.unmodifiable([
      ..._comments,
      PostComment(author: author, body: message),
    ]);
    return true;
  }
}

class WorkoutPost {
  WorkoutPost({
    required this.author,
    required this.caption,
    required this.audience,
    required this.createdAt,
    required Iterable<SharedExercise> exercises,
    this.workoutSummary,
    this.photo,
    WorkoutPostEngagement? engagement,
  }) : exercises = List.unmodifiable(exercises),
       engagement = engagement ?? WorkoutPostEngagement();

  final String author;
  final String caption;
  final PostAudience audience;
  final DateTime createdAt;
  final List<SharedExercise> exercises;
  final String? workoutSummary;
  final WorkoutPhoto? photo;
  final WorkoutPostEngagement engagement;

  bool get hasTextContent =>
      caption.isNotEmpty || exercises.isNotEmpty || workoutSummary != null;

  bool get hasContent => hasTextContent || photo != null;

  WorkoutPost withoutPhoto() => WorkoutPost(
    author: author,
    caption: caption,
    audience: audience,
    createdAt: createdAt,
    exercises: exercises,
    workoutSummary: workoutSummary,
    engagement: engagement,
  );
}
