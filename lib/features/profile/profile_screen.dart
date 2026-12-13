import 'package:flutter/material.dart';

import '../photos/photos_screen.dart';
import '../photos/workout_photo.dart';
import '../workouts/workout.dart';
import 'profile_repository.dart';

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

  // Firebase Firestore service.
  final _profileRepository = ProfileRepository();

  // Saved profile information.
  String _bio = '';
  String _goals = '';
  WeightUnit _weightUnit = WeightUnit.lb;
  bool _isPrivate = true;
  WorkoutPhoto? _photo;

  // Editing states.
  bool _isEditing = false;
  bool _isLoadingProfile = true;
  bool _isSavingProfile = false;
  String? _errorMessage;

  // Temporary values while editing.
  late String _draftDisplayName;
  late String _draftBio;
  late String _draftGoals;
  late WeightUnit _draftWeightUnit;
  late bool _draftIsPrivate;

  @override
  void initState() {
    super.initState();

    // Load the saved profile when the screen opens.
    _loadProfile();
  }

  // Load profile information from Firestore.
  Future<void> _loadProfile() async {
    try {
      await _profileRepository.createProfileIfMissing();

      final profile = await _profileRepository.loadProfile();

      if (!mounted) return;

      if (profile != null) {
        setState(() {
          _bio = profile['bio'] as String? ?? '';

          // Convert the saved list of goals into text.
          final savedGoals = profile['goalTags'] as List<dynamic>? ?? [];

          _goals = savedGoals.whereType<String>().join(', ');

          _weightUnit = profile['preferredUnits'] == 'kg'
              ? WeightUnit.kg
              : WeightUnit.lb;

          _isPrivate = profile['profileVisibility'] != 'public';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not load your profile.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  // Open Clarence's existing profile editor.
  void _editProfile() {
    setState(() {
      _draftDisplayName = widget.displayName;
      _draftBio = _bio;
      _draftGoals = _goals;
      _draftWeightUnit = _weightUnit;
      _draftIsPrivate = _isPrivate;

      _errorMessage = null;
      _isEditing = true;
    });
  }

  // Save the profile to Firebase Firestore.
  Future<void> _saveProfile() async {
    if (_isSavingProfile) return;

    final form = _formKey.currentState!;

    if (!form.validate()) return;

    // Save the form fields into temporary variables.
    form.save();

    setState(() {
      _isSavingProfile = true;
      _errorMessage = null;
    });

    try {
      // Save the profile in Firestore.
      await _profileRepository.saveProfile(
        displayName: _draftDisplayName,
        bio: _draftBio,
        goals: _draftGoals,
        preferredUnits: _draftWeightUnit.name,
        isPrivate: _draftIsPrivate,
      );

      if (!mounted) return;

      // Update the UI only after Firestore saves successfully.
      setState(() {
        _bio = _draftBio;
        _goals = _draftGoals;
        _weightUnit = _draftWeightUnit;
        _isPrivate = _draftIsPrivate;
        _isEditing = false;
      });

      // Update the display name and unit in AppShell.
      widget.onProfileSaved(_draftDisplayName, _weightUnit);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully!')),
      );
    } catch (e) {
      if (!mounted) return;

      // Keep the editor open if Firestore fails.
      setState(() {
        _errorMessage = 'Could not save your profile. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSavingProfile = false;
        });
      }
    }
  }

  // Keep Clarence's existing photo functionality.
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

    // Photo storage will be implemented separately.
    setState(() => _photo = selection.photo);
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Your saved profile will remain in Firebase.'),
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

    // AuthGate handles the session after sign-out.
    widget.onSignOut?.call();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: _isLoadingProfile
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _isEditing ? _buildEditor() : _buildProfile(),
                ),
        ),
      ),
    );
  }

  // Display the profile.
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
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
        ],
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
            onSaved: (value) {
              _draftDisplayName = value!.trim();
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _draftBio,
            maxLines: 2,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Bio',
              border: OutlineInputBorder(),
            ),
            onSaved: (value) {
              _draftBio = value?.trim() ?? '';
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: _draftGoals,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Goals',
              hintText: 'Strength, Consistency, Endurance',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              final goals = (value ?? '')
                  .split(',')
                  .map((goal) => goal.trim())
                  .where((goal) => goal.isNotEmpty)
                  .toList();

              if (goals.length > 20) {
                return 'Use 20 goals or fewer.';
              }

              return null;
            },
            onSaved: (value) {
              _draftGoals = value?.trim() ?? '';
            },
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
              if (unit != null) {
                _draftWeightUnit = unit;
              }
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Private profile'),
            value: _draftIsPrivate,
            onChanged: (value) {
              setState(() => _draftIsPrivate = value);
            },
          ),
          const SizedBox(height: 16),
          if (_errorMessage != null) ...[
            Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
          ],
          FilledButton(
            onPressed: _isSavingProfile ? null : _saveProfile,
            child: Text(_isSavingProfile ? 'Saving...' : 'Save Profile'),
          ),
          TextButton(
            onPressed: _isSavingProfile
                ? null
                : () {
                    setState(() => _isEditing = false);
                  },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
