import 'package:flutter/material.dart';

import 'workout_photo.dart';

class WorkoutPhotoPreview extends StatelessWidget {
  const WorkoutPhotoPreview({
    super.key,
    required this.photo,
    required this.label,
  });

  final WorkoutPhoto photo;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Image.memory(
      photo.bytes,
      fit: BoxFit.contain,
      semanticLabel: label,
      errorBuilder: (_, _, _) =>
          const Center(child: Text('Photo unavailable.')),
    );
  }
}
