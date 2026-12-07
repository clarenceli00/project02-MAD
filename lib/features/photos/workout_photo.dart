import 'dart:typed_data';

class WorkoutPhoto {
  WorkoutPhoto(Uint8List bytes)
    : bytes = Uint8List.fromList(bytes).asUnmodifiableView();

  final Uint8List bytes;
}
