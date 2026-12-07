import 'package:flutter/material.dart';

import '../workouts/workout.dart';
import 'create_challenge_screen.dart';
import 'workout_challenge.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key, required this.workouts});

  final List<Workout> workouts;

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  late final List<WorkoutChallenge> _challenges;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    final monday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );
    _challenges = [
      WorkoutChallenge(
        title: 'Weekly Consistency',
        description: 'Log and submit three workouts this week.',
        startsOn: monday,
        endsOn: DateTime(monday.year, monday.month, monday.day + 6),
        metric: ChallengeMetric.workouts,
        target: 3,
      ),
    ];
  }

  Future<void> _createChallenge() async {
    final challenge = await Navigator.of(context).push<WorkoutChallenge>(
      MaterialPageRoute(builder: (_) => const CreateChallengeScreen()),
    );
    if (!mounted || challenge == null) return;
    setState(() => _challenges.insert(0, challenge));
  }

  Future<void> _submitWorkout(WorkoutChallenge challenge) async {
    final today = DateTime.now();
    final eligible = widget.workouts.where(
      (workout) => challenge.accepts(workout, today),
    );
    final dates = MaterialLocalizations.of(context);
    final selected = await showDialog<Workout>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Select a workout'),
        children: [
          for (final workout in eligible)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(workout),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(dates.formatMediumDate(workout.performedAt)),
                subtitle: Text(
                  '${workout.durationMinutes} min · ${workout.exercises.first.name}',
                ),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || selected == null) return;

    final credit = challenge.submit(selected, DateTime.now());
    if (credit != null) setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          credit == null
              ? 'This workout is no longer eligible.'
              : 'Workout submitted.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              FilledButton.icon(
                onPressed: _createChallenge,
                icon: const Icon(Icons.add),
                label: const Text('Create Challenge'),
              ),
              const SizedBox(height: 16),
              for (final challenge in _challenges)
                _ChallengeCard(
                  challenge: challenge,
                  isOpen: challenge.isOpenOn(today),
                  hasEligibleWorkout: widget.workouts.any(
                    (workout) => challenge.accepts(workout, today),
                  ),
                  onJoin: () => setState(() => challenge.join(DateTime.now())),
                  onSubmit: () => _submitWorkout(challenge),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    required this.challenge,
    required this.isOpen,
    required this.hasEligibleWorkout,
    required this.onJoin,
    required this.onSubmit,
  });

  final WorkoutChallenge challenge;
  final bool isOpen;
  final bool hasEligibleWorkout;
  final VoidCallback onJoin;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dates = MaterialLocalizations.of(context);
    final progress =
        '${challenge.progress} / ${challenge.target} ${challenge.metric.unit}';

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(challenge.title, style: theme.textTheme.titleMedium),
            if (challenge.description.isNotEmpty) Text(challenge.description),
            const SizedBox(height: 8),
            Text(
              '${dates.formatShortDate(challenge.startsOn)} – '
              '${dates.formatShortDate(challenge.endsOn)}',
            ),
            const SizedBox(height: 8),
            Text('Goal · ${challenge.target} ${challenge.metric.unit}'),
            const Text(
              'Workouts must be dated within the challenge. Each counts once.',
            ),
            if (challenge.isJoined) ...[
              const SizedBox(height: 16),
              Text(progress),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: (challenge.progress / challenge.target).clamp(0.0, 1.0),
                semanticsLabel: 'Challenge progress',
                semanticsValue: progress,
              ),
              if (challenge.progress >= challenge.target) ...[
                const SizedBox(height: 8),
                const Text('Goal reached'),
              ],
            ],
            const SizedBox(height: 12),
            if (!isOpen)
              const Text('Challenge closed')
            else if (!challenge.isJoined)
              OutlinedButton(
                onPressed: onJoin,
                child: const Text('Join Challenge'),
              )
            else ...[
              FilledButton.tonal(
                onPressed: hasEligibleWorkout ? onSubmit : null,
                child: const Text('Submit Workout'),
              ),
              if (!hasEligibleWorkout)
                const Text('No eligible unsubmitted workouts in Log.'),
            ],
          ],
        ),
      ),
    );
  }
}
