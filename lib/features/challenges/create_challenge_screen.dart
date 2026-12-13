import 'package:flutter/material.dart';

import 'workout_challenge.dart';

class CreateChallengeScreen extends StatefulWidget {
  const CreateChallengeScreen({super.key});

  @override
  State<CreateChallengeScreen> createState() => _CreateChallengeScreenState();
}

class _CreateChallengeScreenState extends State<CreateChallengeScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _target = TextEditingController();
  ChallengeMetric _metric = ChallengeMetric.workouts;
  late DateTime _deadline;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _deadline = DateTime(today.year, today.month, today.day + 6);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: _deadline.isBefore(today) ? today : _deadline,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
      helpText: 'Select deadline',
    );
    if (!mounted || selected == null) return;
    setState(() => _deadline = selected);
  }

  void _create() {
    if (!_form.currentState!.validate()) return;
    final today = DateUtils.dateOnly(DateTime.now());
    if (_deadline.isBefore(today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a deadline on or after today.')),
      );
      return;
    }

    Navigator.of(context).pop(
      WorkoutChallenge(
        title: _title.text.trim(),
        description: _description.text.trim(),
        startsOn: today,
        endsOn: _deadline,
        metric: _metric,
        target: int.parse(_target.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('New Challenge')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _title,
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: 'Challenge name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a challenge name.'
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _description,
                  maxLength: 240,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<ChallengeMetric>(
                  initialValue: _metric,
                  decoration: const InputDecoration(
                    labelText: 'Goal type',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final metric in ChallengeMetric.values)
                      DropdownMenuItem(
                        value: metric,
                        child: Text(metric.label),
                      ),
                  ],
                  onChanged: (metric) {
                    if (metric != null) setState(() => _metric = metric);
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _target,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Target',
                    suffixText: _metric.unit,
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final target = int.tryParse(value?.trim() ?? '');
                    return target == null || target <= 0
                        ? 'Enter a positive whole number.'
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _pickDeadline,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    'Deadline · ${dates.formatMediumDate(_deadline)}',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'The challenge starts today. Its goal and dates are fixed after creation.',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _create,
                  child: const Text('Create Challenge'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
