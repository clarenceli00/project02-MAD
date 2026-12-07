import 'package:flutter/material.dart';

import '../photos/photos_screen.dart';
import '../photos/workout_photo.dart';
import '../workouts/workout.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.displayName,
    required this.onProfileSaved,
    this.onSignOut,
  });

  final String displayName;
  final void Function(String displayName, WeightUnit weightUnit) onProfileSaved;
  final VoidCallback? onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  String _bio = '';
  String _goals = '';
  WeightUnit _weightUnit = WeightUnit.lb;
  bool _isPrivate = true;
  bool _isEditing = false;
  WorkoutPhoto? _photo;
  late WeightUnit _draftWeightUnit;
  late bool _draftIsPrivate;
  late String _draftDisplayName;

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
    widget.onProfileSaved(_draftDisplayName, _weightUnit);
  }

  Future<void> _editPhoto() async {
    final selection = await Navigator.of(context).push<PhotoSelection>(
      MaterialPageRoute(
        builder: (_) => PhotosScreen(
          initialPhoto: _photo,
          destination: PhotoDestination.profile,
        ),
      ),
    );
    if (!mounted || selection == null) return;
    // TODO: Persist the profile photo through the account service.
    setState(() => _photo = selection.photo);
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Signing out clears workouts, posts, and profile changes from this preview session.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    // TODO: Sign out through AuthRepository so AuthGate handles the session.
    widget.onSignOut?.call();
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
    final photo = _photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: CircleAvatar(
            radius: 32,
            foregroundImage: photo == null ? null : MemoryImage(photo.bytes),
            child: photo == null ? const Icon(Icons.person_outline) : null,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          widget.displayName,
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
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _editPhoto,
          child: Text(
            photo == null ? 'Add Profile Photo' : 'Change Profile Photo',
          ),
        ),
        if (widget.onSignOut != null)
          TextButton(onPressed: _signOut, child: const Text('Sign Out')),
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
            initialValue: widget.displayName,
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
            onSaved: (value) => _draftDisplayName = value!.trim(),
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
