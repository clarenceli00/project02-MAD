import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'photo_picker.dart';
import 'workout_photo.dart';
import 'workout_photo_preview.dart';

typedef PhotoSelection = ({WorkoutPhoto? photo});

enum PhotoDestination { workout, post, profile }

class PhotosScreen extends StatefulWidget {
  const PhotosScreen({
    super.key,
    this.initialPhoto,
    this.destination = PhotoDestination.workout,
    this.workoutPhotos = const [],
  });

  final WorkoutPhoto? initialPhoto;
  final PhotoDestination destination;

  final List<({String exercise, WorkoutPhoto photo})> workoutPhotos;

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  late WorkoutPhoto? _photo = widget.initialPhoto;

  bool _loading = false;
  bool _lastUsedCamera = false;
  String? _error;

  Future<void> _pick({required bool useCamera}) async {
    setState(() {
      _loading = true;
      _lastUsedCamera = useCamera;
      _error = null;
    });

    try {
      final photo = await PhotoPicker.pick(useCamera: useCamera);

      if (mounted && photo != null) {
        _select(photo);
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message ?? 'Could not open that photo.';
        });
      }
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _error = 'Could not load the photo. Try another image.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _select(WorkoutPhoto? photo) {
    setState(() {
      _photo = photo;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photo = _photo;

    final canPick = PhotoPicker.isAvailable && !_loading;

    final canUseCamera = PhotoPicker.canUseCamera && !_loading;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.destination == PhotoDestination.profile
              ? 'Profile Photo'
              : 'Photos',
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(switch (widget.destination) {
                  PhotoDestination.workout =>
                    'Photos are private in your workout log.',
                  PhotoDestination.post =>
                    'Use Photo adds this image to your post draft.',
                  PhotoDestination.profile => 'Select a profile photo.',
                }),
                const SizedBox(height: 16),
                if (photo == null)
                  const Text('No photo selected.')
                else ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: WorkoutPhotoPreview(
                      photo: photo,
                      label: 'Selected photo',
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _loading ? null : () => _select(null),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove Photo'),
                  ),
                ],
                const SizedBox(height: 16),
                if (_loading) ...[
                  const Text('Loading photo...'),
                  const SizedBox(height: 6),
                  const LinearProgressIndicator(
                    semanticsLabel: 'Loading photo',
                  ),
                  const SizedBox(height: 12),
                ],
                if (_error case final String error) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: canPick
                          ? () => _pick(
                              useCamera:
                                  _lastUsedCamera && PhotoPicker.canUseCamera,
                            )
                          : null,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: canPick ? () => _pick(useCamera: false) : null,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Choose Photo'),
                    ),
                    OutlinedButton.icon(
                      onPressed: canUseCamera
                          ? () => _pick(useCamera: true)
                          : null,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Take Photo'),
                    ),
                  ],
                ),
                if (!PhotoPicker.isAvailable) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Photo selection is not available '
                    'on this platform.',
                  ),
                ],
                if (widget.workoutPhotos.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('From this workout', style: theme.textTheme.titleMedium),
                  for (final candidate in widget.workoutPhotos)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Image.memory(
                        candidate.photo.bytes,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                      title: Text(candidate.exercise),
                      trailing: identical(candidate.photo, photo)
                          ? const Icon(Icons.check)
                          : null,
                      onTap: _loading ? null : () => _select(candidate.photo),
                    ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loading
                      ? null
                      : () =>
                            Navigator.of(context)
                                .pop<PhotoSelection>((photo: photo)),
                  child: Text(
                    widget.destination == PhotoDestination.post
                        ? 'Use Photo'
                        : 'Save Photo',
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
