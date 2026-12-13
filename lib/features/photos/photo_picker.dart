import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'workout_photo.dart';

class PhotoPicker {
  static final ImagePicker _picker = ImagePicker();

  // Allow choosing photos on Chrome and Android.
  static bool get isAvailable =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  // Enable the camera button on Android only for now.
  static bool get canUseCamera =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<WorkoutPhoto?> pick({required bool useCamera}) async {
    if (!isAvailable) return null;

    // Step 1: Open the camera or photo gallery.
    final XFile? selectedFile = await _picker.pickImage(
      source: useCamera ? ImageSource.camera : ImageSource.gallery,
    );

    // User canceled photo selection.
    if (selectedFile == null) return null;

    // Step 2: Read the selected image.
    final bytes = await selectedFile.readAsBytes();

    // Step 3: Decode the image to check its dimensions.
    // This works on Flutter Web without ImageDescriptor.width.
    final originalCodec = await ui.instantiateImageCodec(bytes);

    late final int width;
    late final int height;

    try {
      final frame = await originalCodec.getNextFrame();
      final image = frame.image;

      try {
        width = image.width;
        height = image.height;
      } finally {
        image.dispose();
      }
    } finally {
      originalCodec.dispose();
    }

    // Step 4: Reject extremely large images.
    if (width * height > 50000000) {
      throw const FormatException('Choose a smaller image.');
    }

    // Step 5: Resize the image if needed.
    // The longest side will be at most 1280 pixels.
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: width >= height && width > 1280 ? 1280 : null,
      targetHeight: height > width && height > 1280 ? 1280 : null,
      allowUpscaling: false,
    );

    try {
      final frame = await codec.getNextFrame();
      final image = frame.image;

      try {
        // Step 6: Convert the image into PNG format.
        final data = await image.toByteData(format: ui.ImageByteFormat.png);

        if (data == null) {
          throw const FormatException('Could not read that image.');
        }

        // Step 7: Return the photo to the app.
        return WorkoutPhoto(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
