import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'workout_photo.dart';

class PhotoPicker {
  static const _channel = MethodChannel('beast_mode/photos');

  static bool get isAvailable =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<WorkoutPhoto?> pick({required bool useCamera}) async {
    final bytes = await _channel.invokeMethod<Uint8List>(
      useCamera ? 'takePhoto' : 'choosePhoto',
    );
    if (bytes == null) return null;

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
            // Re-encode so local attachments do not carry the source EXIF data.
            final image = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (image == null) {
              throw const FormatException('Couldn’t read that image.');
            }
            return WorkoutPhoto(
              image.buffer.asUint8List(
                image.offsetInBytes,
                image.lengthInBytes,
              ),
            );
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
