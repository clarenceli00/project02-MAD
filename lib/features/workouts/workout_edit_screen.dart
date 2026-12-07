import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'exercise_edit_screen.dart';
import 'workout.dart';

class WorkoutEditScreen extends StatefulWidget {
  const WorkoutEditScreen({
    super.key,
    this.workout,
    this.preferredWeightUnit = WeightUnit.lb,
  }) : draft = null;

  const WorkoutEditScreen.fromDraft({
    super.key,
    required Workout this.draft,
    this.preferredWeightUnit = WeightUnit.lb,
  }) : workout = null;

  final Workout? workout;
  final Workout? draft;
  final WeightUnit preferredWeightUnit;

  @override
  State<WorkoutEditScreen> createState() => _WorkoutEditScreenState();
}

class _WorkoutEditScreenState extends State<WorkoutEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  late final TextEditingController _durationController;
  late final List<WorkoutExercise> _exercises;
  bool _showExerciseError = false;

  @override
  void initState() {
    super.initState();
    final workout = widget.workout ?? widget.draft;
    _date = workout?.performedAt ?? DateUtils.dateOnly(DateTime.now());
    _durationController = TextEditingController(
      text: workout?.durationMinutes.toString(),
    );
    _exercises = [
      for (final exercise in workout?.exercises ?? const <WorkoutExercise>[])
        widget.draft == null
            ? exercise
            : WorkoutExercise(name: exercise.name, sets: exercise.sets),
    ];
  }

  @override
  void dispose() {
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );
    if (!mounted || date == null) return;
    setState(() => _date = date);
  }

  Future<void> _editExercise([int? index]) async {
    final exercise = await Navigator.of(context).push<WorkoutExercise>(
      MaterialPageRoute<WorkoutExercise>(
        builder: (_) => ExerciseEditScreen(
          exercise: index == null ? null : _exercises[index],
          preferredWeightUnit: widget.preferredWeightUnit,
        ),
      ),
    );
    if (!mounted || exercise == null) return;
    setState(() {
      if (index == null) {
        _exercises.add(exercise);
      } else {
        _exercises[index] = exercise;
      }
    });
  }

  void _saveWorkout() {
    if (!_formKey.currentState!.validate()) return;
    if (_exercises.isEmpty) {
      setState(() => _showExerciseError = true);
      return;
    }

    Navigator.of(context).pop(
      Workout(
        id: widget.workout?.id,
        performedAt: _date,
        durationMinutes: int.parse(_durationController.text),
        exercises: _exercises,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = MaterialLocalizations.of(context).formatFullDate(_date);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.workout == null ? 'New Workout' : 'Edit Workout'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(dateLabel),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _durationController,
                  decoration: const InputDecoration(
                    labelText: 'Duration (minutes)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    final duration = int.tryParse(value ?? '');
                    if (duration == null || duration <= 0) {
                      return 'Enter a duration greater than zero.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Exercises',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (_exercises.isEmpty)
                  Text(
                    _showExerciseError
                        ? 'Add at least one exercise to save the workout.'
                        : 'No exercises added yet.',
                    style: _showExerciseError
                        ? TextStyle(color: Theme.of(context).colorScheme.error)
                        : null,
                  ),
                for (final (index, exercise) in _exercises.indexed)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(exercise.name),
                    subtitle: Text(
                      exercise.sets.length == 1
                          ? '1 set'
                          : '${exercise.sets.length} sets',
                    ),
                    onTap: () => _editExercise(index),
                    trailing: IconButton(
                      tooltip: 'Remove ${exercise.name}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () =>
                          setState(() => _exercises.removeAt(index)),
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _editExercise(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Exercise'),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saveWorkout,
                  child: const Text('Save Workout'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
