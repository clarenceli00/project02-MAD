import '../workouts/workout.dart';

enum ChallengeMetric {
  workouts('Workouts', 'workouts'),
  minutes('Workout minutes', 'min');

  const ChallengeMetric(this.label, this.unit);

  final String label;
  final String unit;

  int creditFor(Workout workout) => switch (this) {
    ChallengeMetric.workouts => 1,
    ChallengeMetric.minutes => workout.durationMinutes,
  };
}

class WorkoutChallenge {
  WorkoutChallenge({
    this.id,
    bool joined = false,
    Map<int, int> initialCredits = const {},
    required this.title,
    required this.description,
    required this.startsOn,
    required this.endsOn,
    required this.metric,
    required this.target,
  }) : _isJoined = joined,
       _creditsByWorkout = Map<int, int>.from(initialCredits);

  final String? id;
  final String title;
  final String description;
  final DateTime startsOn;
  final DateTime endsOn;
  final ChallengeMetric metric;
  final int target;

  bool _isJoined;
  final Map<int, int> _creditsByWorkout;

  bool get isJoined => _isJoined;

  int get progress =>
      _creditsByWorkout.values.fold(0, (total, credit) => total + credit);

  bool isOpenOn(DateTime date) {
    final day = _day(date);

    return !day.isBefore(_day(startsOn)) && !day.isAfter(_day(endsOn));
  }

  bool join(DateTime today) {
    if (_isJoined || !isOpenOn(today)) return false;

    _isJoined = true;
    return true;
  }

  bool accepts(Workout workout, DateTime today) =>
      _isJoined &&
      isOpenOn(today) &&
      isOpenOn(workout.performedAt) &&
      !_day(workout.performedAt).isAfter(_day(today)) &&
      workout.durationMinutes > 0 &&
      workout.exercises.isNotEmpty &&
      !_creditsByWorkout.containsKey(workout.id);

  int? submit(Workout workout, DateTime today) {
    if (!accepts(workout, today)) return null;

    final credit = metric.creditFor(workout);
    _creditsByWorkout[workout.id] = credit;

    return credit;
  }

  static DateTime _day(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);
}
