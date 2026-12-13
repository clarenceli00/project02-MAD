import 'package:flutter/material.dart';

import '../photos/photos_screen.dart';
import '../photos/workout_photo.dart';
import 'workout.dart';

class ExerciseEditScreen extends StatefulWidget {
  const ExerciseEditScreen({
    super.key,
    this.exercise,
    this.preferredWeightUnit = WeightUnit.lb,
  });

  final WorkoutExercise? exercise;
  final WeightUnit preferredWeightUnit;

  @override
  State<ExerciseEditScreen> createState() => _ExerciseEditScreenState();
}

class _ExerciseEditScreenState extends State<ExerciseEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final List<_SetDraft> _sets;
  late String _name;
  WorkoutPhoto? _photo;

  @override
  void initState() {
    super.initState();
    _name = widget.exercise?.name ?? '';
    _photo = widget.exercise?.photo;
    _sets = [
      for (final set in widget.exercise?.sets ?? const <WorkoutSet>[])
        _SetDraft(
          reps: set.reps.toString(),
          weight: set.weight.toString(),
          unit: set.unit,
        ),
    ];
    if (_sets.isEmpty) _sets.add(_SetDraft(unit: widget.preferredWeightUnit));
  }

  Future<void> _openPhotos() async {
    final selection = await Navigator.of(context).push<PhotoSelection>(
      MaterialPageRoute(builder: (_) => PhotosScreen(initialPhoto: _photo)),
    );
    if (!mounted || selection == null) return;
    setState(() => _photo = selection.photo);
  }

  void _finish() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop(
      WorkoutExercise(
        name: _name.trim(),
        photo: _photo,
        sets: [
          for (final set in _sets)
            WorkoutSet(
              reps: int.parse(set.reps),
              weight: double.parse(set.weight),
              unit: set.unit,
            ),
        ],
      ),
    );
  }

  Widget _setFields(int index, _SetDraft set) {
    return Padding(
      key: ObjectKey(set),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Set ${index + 1}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              if (_sets.length > 1)
                IconButton(
                  tooltip: 'Remove set ${index + 1}',
                  onPressed: () => setState(() => _sets.removeAt(index)),
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: set.reps,
                  decoration: const InputDecoration(
                    labelText: 'Reps',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) => set.reps = value,
                  validator: (value) {
                    final reps = int.tryParse(value ?? '');
                    if (reps == null || reps <= 0) return 'Use 1 or more.';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: set.weight,
                  decoration: const InputDecoration(
                    labelText: 'Weight',
                    hintText: '0',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (value) => set.weight = value,
                  validator: (value) {
                    final weight = double.tryParse(value ?? '');
                    if (weight == null || !weight.isFinite || weight < 0) {
                      return 'Use 0 or more.';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<WeightUnit>(
                  initialValue: set.unit,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Unit',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final unit in WeightUnit.values)
                      DropdownMenuItem(value: unit, child: Text(unit.name)),
                  ],
                  onChanged: (unit) {
                    if (unit != null) set.unit = unit;
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.exercise == null ? 'Add Exercise' : 'Edit Exercise'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  initialValue: _name,
                  decoration: const InputDecoration(
                    labelText: 'Exercise name',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                  onChanged: (value) => _name = value,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter an exercise name.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                for (final (index, set) in _sets.indexed)
                  _setFields(index, set),
                OutlinedButton.icon(
                  onPressed: () => setState(
                    () => _sets.add(_SetDraft(unit: _sets.last.unit)),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Set'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _openPhotos,
                  icon: const Icon(Icons.photo_outlined),
                  label: Text(_photo == null ? 'Add Photo' : 'Manage Photo'),
                ),
                const SizedBox(height: 12),
                FilledButton(onPressed: _finish, child: const Text('Done')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SetDraft {
  _SetDraft({this.reps = '', this.weight = '', required this.unit});

  String reps;
  String weight;
  WeightUnit unit;
}
