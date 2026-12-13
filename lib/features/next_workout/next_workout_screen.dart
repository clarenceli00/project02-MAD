import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../workouts/workout.dart';
import '../workouts/workout_edit_screen.dart';
import 'workout_recommender.dart';

class NextWorkoutScreen extends StatefulWidget {
  const NextWorkoutScreen({
    super.key,
    required this.workouts,
    required this.preferredWeightUnit,
  });

  final List<Workout> workouts;
  final WeightUnit preferredWeightUnit;

  @override
  State<NextWorkoutScreen> createState() => _NextWorkoutScreenState();
}

class _NextWorkoutScreenState extends State<NextWorkoutScreen> {
  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;

  WorkoutGoal _goal = WorkoutGoal.consistency;

  bool _recommendationsEnabled = true;
  bool _isLoadingConfig = true;

  @override
  void initState() {
    super.initState();

    unawaited(_loadRemoteConfig());
    unawaited(_trackEvent('next_workout_viewed'));
  }

  Future<void> _trackEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (e) {
      debugPrint('Analytics event failed: $e');
    }
  }

  Future<void> _loadRemoteConfig() async {
    try {
      await _remoteConfig.setDefaults({
        'enable_next_workout_suggestions': true,
      });

      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? Duration.zero
              : const Duration(hours: 1),
        ),
      );

      await _remoteConfig.fetchAndActivate();

      if (!mounted) return;

      setState(() {
        _recommendationsEnabled = _remoteConfig.getBool(
          'enable_next_workout_suggestions',
        );
      });
    } catch (e) {
      debugPrint('Remote Config fetch failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingConfig = false;
        });
      }
    }
  }

  Future<void> _openDraft(Workout? draft) async {
    final workout = await Navigator.of(context).push<Workout>(
      MaterialPageRoute<Workout>(
        builder: (_) => draft == null
            ? WorkoutEditScreen(preferredWeightUnit: widget.preferredWeightUnit)
            : WorkoutEditScreen.fromDraft(
                draft: draft,
                preferredWeightUnit: widget.preferredWeightUnit,
              ),
      ),
    );

    if (!mounted || workout == null) return;

    unawaited(
      _trackEvent(
        'next_workout_selected',
        parameters: {
          'goal': _goal.name,
          'source': draft == null ? 'blank' : 'suggestion',
        },
      ),
    );

    Navigator.of(context).pop(workout);
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = _recommendationsEnabled
        ? recommendWorkout(widget.workouts, goal: _goal, today: DateTime.now())
        : null;

    final draft = suggestion?.draft;
    final baseline = suggestion?.baseline;
    final localizations = MaterialLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Next Workout')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                DropdownButtonFormField<WorkoutGoal>(
                  initialValue: _goal,
                  decoration: const InputDecoration(
                    labelText: 'Goal',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final goal in WorkoutGoal.values)
                      DropdownMenuItem(value: goal, child: Text(goal.label)),
                  ],
                  onChanged: (goal) {
                    if (goal == null) return;

                    setState(() {
                      _goal = goal;
                    });

                    unawaited(
                      _trackEvent(
                        'next_workout_goal_selected',
                        parameters: {'goal': goal.name},
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                if (_isLoadingConfig)
                  const Center(child: CircularProgressIndicator())
                else if (!_recommendationsEnabled) ...[
                  Text(
                    'Recommendations unavailable',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Workout suggestions are temporarily disabled. '
                    'You can still create a workout manually.',
                  ),
                ] else ...[
                  Text(
                    suggestion!.insufficientHistory
                        ? 'Insufficient history'
                        : 'Rules-based suggestion',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(suggestion.reason),
                  if (draft != null) ...[
                    const SizedBox(height: 16),
                    _WorkoutPreview(workout: draft),
                  ],
                  if (baseline != null)
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Baseline · Repeat last workout'),
                      subtitle: Text(
                        localizations.formatMediumDate(baseline.performedAt),
                      ),
                      children: [_WorkoutPreview(workout: baseline)],
                    ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isLoadingConfig ? null : () => _openDraft(draft),
                  child: Text(
                    draft == null ? 'Start Blank Workout' : 'Use Draft',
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

class _WorkoutPreview extends StatelessWidget {
  const _WorkoutPreview({required this.workout});

  final Workout workout;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${workout.durationMinutes} min'),
        for (final exercise in workout.exercises)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(exercise.name),
            subtitle: Text(
              exercise.sets
                  .map(
                    (set) =>
                        '${set.reps} reps × ${set.weight} ${set.unit.name}',
                  )
                  .join(' · '),
            ),
          ),
      ],
    );
  }
}
