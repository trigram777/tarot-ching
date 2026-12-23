/// The journal as a file of the user's own: saved
/// where the user says, and read back from where they say. Android's own file picker, or the
/// browser's download and file input. The app has no permission to reach any other file.
library;

import 'dart:typed_data';

import 'files_io.dart' if (dart.library.js_interop) 'files_web.dart' as platform;

/// Larger than any journal: a few thousand readings are a few MB.
const int maxFile = 32 * 1024 * 1024;

abstract class Files {
  /// Save a file under [name], or as the user renames it. False if they chose not to; throws if
  /// it could not be written.
  Future<bool> save(String name, Uint8List bytes);

  /// The file the user picks, or null if they chose none; throws if it can't be read or is over
  /// [maxFile].
  Future<Uint8List?> open();
}

class DeviceFiles implements Files {
  const DeviceFiles();

  @override
  Future<bool> save(String name, Uint8List bytes) => platform.save(name, bytes);

  @override
  Future<Uint8List?> open() => platform.open();
}
