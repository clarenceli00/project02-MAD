import 'dart:async';

import 'package:flutter/material.dart';

import '../workouts/workout.dart';
import 'challenge_repository.dart';
import 'create_challenge_screen.dart';
import 'workout_challenge.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key, required this.workouts});

  final List<Workout> workouts;

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  final _repository = ChallengeRepository();

  List<WorkoutChallenge> _challenges = [];
  StreamSubscription<List<WorkoutChallenge>>? _subscription;

  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    _subscription = _repository.watchChallenges().listen(
      (items) {
        if (!mounted) return;

        setState(() {
          _challenges = items;
          _loading = false;
          _error = null;
        });
      },
      onError: (Object error) {
        if (!mounted) return;

        setState(() {
          _loading = false;
          _error = 'Could not load challenges.';
        });
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createChallenge() async {
    if (_busy) return;

    final challenge = await Navigator.of(context).push<WorkoutChallenge>(
      MaterialPageRoute(builder: (_) => const CreateChallengeScreen()),
    );

    if (!mounted || challenge == null) return;

    setState(() => _busy = true);

    try {
      await _repository.create(challenge);
      _message('Challenge created.');
    } catch (e) {
      debugPrint('Challenge creation failed: $e');
      _message('Could not create challenge.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _joinChallenge(WorkoutChallenge challenge) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await _repository.join(challenge);

      if (mounted) {
        setState(() => challenge.join(DateTime.now()));
      }

      _message('Joined challenge.');
    } catch (e) {
      debugPrint('Challenge join failed: $e');
      _message('Could not join challenge.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _submitWorkout(WorkoutChallenge challenge) async {
    if (_busy) return;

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
                  '${workout.durationMinutes} min · '
                  '${workout.exercises.first.name}',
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

    if (!mounted || selected == null || _busy) return;

    setState(() => _busy = true);

    try {
      await _repository.submit(challenge, selected);

      if (mounted) {
        setState(() {
          challenge.submit(selected, DateTime.now());
        });
      }

      _message('Workout submitted.');
    } catch (e) {
      debugPrint('Challenge submission failed: $e');
      _message('Could not submit workout. Check eligibility.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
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
                onPressed: _busy ? null : _createChallenge,
                icon: const Icon(Icons.add),
                label: const Text('Create Challenge'),
              ),
              const SizedBox(height: 16),
              if (_loading) const Center(child: CircularProgressIndicator()),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (!_loading && _error == null && _challenges.isEmpty)
                const Text('No challenges yet. Create one to get started.'),
              for (final challenge in _challenges)
                _ChallengeCard(
                  challenge: challenge,
                  isOpen: challenge.isOpenOn(today),
                  hasEligibleWorkout: widget.workouts.any(
                    (workout) => challenge.accepts(workout, today),
                  ),
                  onJoin: _busy ? () {} : () => _joinChallenge(challenge),
                  onSubmit: _busy ? () {} : () => _submitWorkout(challenge),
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
        '${challenge.progress} / ${challenge.target} '
        '${challenge.metric.unit}';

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
            Text(
              'Goal · ${challenge.target} '
              '${challenge.metric.unit}',
            ),
            const Text(
              'Workouts must be dated within the challenge. '
              'Each counts once.',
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
