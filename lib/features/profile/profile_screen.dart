import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../photos/photo_storage_repository.dart';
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

  final _profileRepository = ProfileRepository();
  final _photoStorageRepository = PhotoStorageRepository();

  String _bio = '';
  String _goals = '';
  WeightUnit _weightUnit = WeightUnit.lb;
  bool _isPrivate = true;
  WorkoutPhoto? _photo;

  bool _isEditing = false;
  bool _isLoadingProfile = true;
  bool _isSavingProfile = false;
  bool _isSavingPhoto = false;
  String? _errorMessage;

  late String _draftDisplayName;
  late String _draftBio;
  late String _draftGoals;
  late WeightUnit _draftWeightUnit;
  late bool _draftIsPrivate;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // Load profile details and saved photo.
  Future<void> _loadProfile() async {
    try {
      await _profileRepository.createProfileIfMissing();
      final profile = await _profileRepository.loadProfile();

      WorkoutPhoto? savedPhoto;

      final uid = FirebaseAuth.instance.currentUser?.uid;

      if (uid != null) {
        try {
          savedPhoto = await _photoStorageRepository.loadProfilePhoto(uid);
        } catch (error) {
          // Profile details can still load if the photo fails.
          debugPrint('Could not load profile photo: $error');
        }
      }

      if (!mounted) return;

      setState(() {
        _photo = savedPhoto;

        if (profile != null) {
          _bio = profile['bio'] as String? ?? '';

          final savedGoals = profile['goalTags'] as List<dynamic>? ?? [];

          _goals = savedGoals.whereType<String>().join(', ');

          _weightUnit = profile['preferredUnits'] == 'kg'
              ? WeightUnit.kg
              : WeightUnit.lb;

          _isPrivate = profile['profileVisibility'] != 'public';
        }
      });
    } catch (error) {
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

  // Open the profile editor.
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

  // Save profile details to Firestore.
  Future<void> _saveProfile() async {
    if (_isSavingProfile) return;

    final form = _formKey.currentState!;

    if (!form.validate()) return;

    form.save();

    setState(() {
      _isSavingProfile = true;
      _errorMessage = null;
    });

    try {
      await _profileRepository.saveProfile(
        displayName: _draftDisplayName,
        bio: _draftBio,
        goals: _draftGoals,
        preferredUnits: _draftWeightUnit.name,
        isPrivate: _draftIsPrivate,
      );

      if (!mounted) return;

      setState(() {
        _bio = _draftBio;
        _goals = _draftGoals;
        _weightUnit = _draftWeightUnit;
        _isPrivate = _draftIsPrivate;
        _isEditing = false;
      });

      widget.onProfileSaved(_draftDisplayName, _weightUnit);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully!')),
      );
    } catch (error) {
      if (!mounted) return;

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

  // Upload, replace, or delete the saved profile photo.
  Future<void> _editPhoto() async {
    if (_isSavingPhoto) return;

    final selection = await Navigator.of(context).push<PhotoSelection>(
      MaterialPageRoute(
        builder: (_) => PhotosScreen(
          initialPhoto: _photo,
          destination: PhotoDestination.profile,
        ),
      ),
    );

    if (!mounted || selection == null) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      setState(() {
        _errorMessage = 'Sign in to update your profile photo.';
      });
      return;
    }

    setState(() {
      _isSavingPhoto = true;
      _errorMessage = null;
    });

    try {
      if (selection.photo == null) {
        // Remove the saved profile photo.
        await _photoStorageRepository.deleteProfilePhoto(uid);
      } else {
        // Upload or replace the saved profile photo.
        await _photoStorageRepository.uploadProfilePhoto(
          uid: uid,
          photo: selection.photo!,
        );
      }

      if (!mounted) return;

      setState(() {
        _photo = selection.photo;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            selection.photo == null
                ? 'Profile photo removed.'
                : 'Profile photo saved!',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not save your profile photo. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSavingPhoto = false;
        });
      }
    }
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
          onPressed: _isSavingPhoto ? null : _editPhoto,
          child: Text(
            _isSavingPhoto
                ? 'Saving photo...'
                : photo == null
                ? 'Add Profile Photo'
                : 'Change Profile Photo',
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
              setState(() {
                _draftIsPrivate = value;
              });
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
                    setState(() {
                      _isEditing = false;
                    });
                  },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
