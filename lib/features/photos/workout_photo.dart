import 'dart:typed_data';

class WorkoutPhoto {
  WorkoutPhoto(Uint8List bytes, {this.storagePath})
    : bytes = Uint8List.fromList(bytes).asUnmodifiableView();

  final Uint8List bytes;
  final String? storagePath;

  WorkoutPhoto withStoragePath(String path) {
    return WorkoutPhoto(bytes, storagePath: path);
  }
}
