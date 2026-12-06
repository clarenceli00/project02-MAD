import 'dart:math';

import 'package:flutter/material.dart';

import '../workouts/workout.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.onWeightUnitChanged});

  final ValueChanged<WeightUnit> onWeightUnitChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  // TODO: Assign this once per account and load the saved profile from Firestore.
  String _displayName = 'Beast ${1000 + Random().nextInt(9000)}';
  String _bio = '';
  String _goals = '';
  WeightUnit _weightUnit = WeightUnit.lb;
  bool _isPrivate = true;
  bool _isEditing = false;
  late WeightUnit _draftWeightUnit;
  late bool _draftIsPrivate;

  void _editProfile() {
    setState(() {
      _draftWeightUnit = _weightUnit;
      _draftIsPrivate = _isPrivate;
      _isEditing = true;
    });
  }

  void _saveProfile() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;

    setState(() {
      form.save();
      _weightUnit = _draftWeightUnit;
      _isPrivate = _draftIsPrivate;
      _isEditing = false;
    });
    widget.onWeightUnitChanged(_weightUnit);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _isEditing ? _buildEditor() : _buildProfile(),
          ),
        ),
      ),
    );
  }

  Widget _buildProfile() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // TODO: Load the account's profile image and add Firebase sign-out.
        const CircleAvatar(radius: 32, child: Icon(Icons.person_outline)),
        const SizedBox(height: 12),
        Text(
          _displayName,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        if (_bio.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_bio, textAlign: TextAlign.center),
        ],
        const SizedBox(height: 24),
        ListTile(
          leading: const Icon(Icons.flag_outlined),
          title: const Text('Goals'),
          subtitle: Text(_goals.isEmpty ? 'No goals set' : _goals),
        ),
        ListTile(
          leading: const Icon(Icons.fitness_center),
          title: const Text('Preferred weight unit'),
          subtitle: Text(_weightUnit.name),
        ),
        ListTile(
          leading: const Icon(Icons.visibility_outlined),
          title: const Text('Profile visibility'),
          subtitle: Text(_isPrivate ? 'Private' : 'Public'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _editProfile,
          child: const Text('Edit Profile'),
        ),
      ],
    );
  }

  Widget _buildEditor() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            initialValue: _displayName,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Display name',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Enter a display name.';
              }
              return null;
            },
            onSaved: (value) => _displayName = value!.trim(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _bio,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Bio',
              border: OutlineInputBorder(),
            ),
            onSaved: (value) => _bio = value?.trim() ?? '',
          ),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: _goals,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Goals',
              border: OutlineInputBorder(),
            ),
            onSaved: (value) => _goals = value?.trim() ?? '',
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<WeightUnit>(
            initialValue: _draftWeightUnit,
            decoration: const InputDecoration(
              labelText: 'Preferred weight unit',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: WeightUnit.lb,
                child: Text('Pounds (lb)'),
              ),
              DropdownMenuItem(
                value: WeightUnit.kg,
                child: Text('Kilograms (kg)'),
              ),
            ],
            onChanged: (unit) {
              if (unit != null) _draftWeightUnit = unit;
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Private profile'),
            value: _draftIsPrivate,
            onChanged: (value) => setState(() => _draftIsPrivate = value),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saveProfile,
            child: const Text('Save Profile'),
          ),
          TextButton(
            onPressed: () => setState(() => _isEditing = false),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
