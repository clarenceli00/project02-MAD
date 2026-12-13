import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'workout_photo.dart';

class PhotoPicker {
  static final ImagePicker _picker = ImagePicker();

  static bool get isAvailable =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  static bool get canUseCamera =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<WorkoutPhoto?> pick({required bool useCamera}) async {
    if (!isAvailable) return null;

    if (useCamera && !canUseCamera) {
      throw const FormatException(
        'Camera access is not available on this platform.',
      );
    }

    final selected = await _picker.pickImage(
      source: useCamera ? ImageSource.camera : ImageSource.gallery,
    );

    if (selected == null) return null;

    final bytes = await selected.readAsBytes();

    if (bytes.isEmpty || bytes.lengthInBytes > 20 * 1024 * 1024) {
      throw const FormatException('Choose an image smaller than 20 MB.');
    }

    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);

    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);

      try {
        if (descriptor.width * descriptor.height > 50000000) {
          throw const FormatException('Choose a smaller image.');
        }

        final scale = math.min(
          1.0,
          1280 / math.max(descriptor.width, descriptor.height),
        );

        final codec = await descriptor.instantiateCodec(
          targetWidth: math.max(1, (descriptor.width * scale).round()),
          targetHeight: math.max(1, (descriptor.height * scale).round()),
        );

        try {
          final frame = await codec.getNextFrame();

          try {
            final image = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );

            if (image == null) {
              throw const FormatException(
                'Could not decode the selected image.',
              );
            }

            final result = image.buffer.asUint8List(
              image.offsetInBytes,
              image.lengthInBytes,
            );

            if (result.lengthInBytes > 5 * 1024 * 1024) {
              throw const FormatException('Processed image exceeds 5 MB.');
            }

            return WorkoutPhoto(result);
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }
}
