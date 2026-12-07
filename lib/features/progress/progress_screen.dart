import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../workouts/workout.dart';
import 'workout_progress.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({
    super.key,
    required this.workouts,
    required this.weightUnit,
    required this.onNextWorkout,
  });

  final List<Workout> workouts;
  final WeightUnit weightUnit;
  final VoidCallback onNextWorkout;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _weekCount = 4;
  ProgressMetric _metric = ProgressMetric.workouts;
  String? _exerciseName;

  String _formatValue(double value, MaterialLocalizations localizations) {
    return switch (_metric) {
      ProgressMetric.workouts => localizations.formatDecimal(value.toInt()),
      ProgressMetric.minutes =>
        '${localizations.formatDecimal(value.toInt())} min',
      ProgressMetric.sets =>
        '${localizations.formatDecimal(value.toInt())} sets',
      ProgressMetric.volume =>
        '${value.toStringAsFixed(1)} ${widget.weightUnit.name} × reps',
    };
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final progress = WorkoutProgress(
      widget.workouts,
      today: DateTime.now(),
      weekCount: _weekCount,
    );
    final exercises = progress.exerciseNames;
    final selectedExercise = exercises.contains(_exerciseName)
        ? _exerciseName
        : exercises.firstOrNull;
    final values = [
      for (final week in progress.weeks)
        week.valueFor(
          _metric,
          weightUnit: widget.weightUnit,
          exerciseName: selectedExercise,
        ),
    ];
    final measuredValues = values.nonNulls;
    final total = measuredValues.fold<double>(0, (sum, value) => sum + value);
    final maxValue = measuredValues.fold<double>(0, math.max);

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              OutlinedButton(
                onPressed: widget.onNextWorkout,
                child: const Text('Next Workout'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _weekCount,
                decoration: const InputDecoration(
                  labelText: 'Date range',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final count in [4, 8, 12])
                    DropdownMenuItem(
                      value: count,
                      child: Text('Last $count weeks'),
                    ),
                ],
                onChanged: (count) {
                  if (count != null) setState(() => _weekCount = count);
                },
              ),
              const SizedBox(height: 8),
              Text(
                '${localizations.formatShortDate(progress.start)} – '
                '${localizations.formatShortDate(progress.end)}',
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ProgressMetric>(
                initialValue: _metric,
                decoration: const InputDecoration(
                  labelText: 'Metric',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final metric in ProgressMetric.values)
                    DropdownMenuItem(value: metric, child: Text(metric.label)),
                ],
                onChanged: (metric) {
                  if (metric != null) setState(() => _metric = metric);
                },
              ),
              if (_metric == ProgressMetric.volume &&
                  selectedExercise != null) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: ValueKey(selectedExercise),
                  initialValue: selectedExercise,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Exercise',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final name in exercises)
                      DropdownMenuItem(
                        value: name,
                        child: Text(name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (name) => setState(() => _exerciseName = name),
                ),
              ],
              const SizedBox(height: 24),
              if (progress.workoutCount == 0)
                const Text('No workouts logged in this date range.')
              else if (measuredValues.isEmpty)
                const Text('No weighted sets logged for this exercise.')
              else ...[
                Text(
                  'Total · ${_formatValue(total, localizations)}',
                  style: theme.textTheme.titleLarge,
                ),
                if (progress.workoutCount == 1)
                  const Text('Only one workout logged in this range.'),
                const SizedBox(height: 24),
                Text('By week', style: theme.textTheme.titleMedium),
                for (var index = progress.weeks.length - 1; index >= 0; index--)
                  _WeekBar(
                    label:
                        'Week of ${localizations.formatShortMonthDay(progress.weeks[index].start)}',
                    description: switch (values[index]) {
                      final double value => _formatValue(value, localizations),
                      null when progress.weeks[index].workoutCount == 0 =>
                        'No workouts logged',
                      null => 'No weighted sets logged',
                    },
                    fraction: maxValue == 0 || values[index] == null
                        ? 0
                        : values[index]! / maxValue,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekBar extends StatelessWidget {
  const _WeekBar({
    required this.label,
    required this.description,
    required this.fraction,
  });

  final String label;
  final String description;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [Text(label), Text(description)],
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: LinearProgressIndicator(value: fraction, minHeight: 8),
          ),
        ],
      ),
    );
  }
}
