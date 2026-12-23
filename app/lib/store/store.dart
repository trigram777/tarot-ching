/// Where the journal and the settings are kept: a file in the app's private folder on Android, the
/// browser's own storage on the web. Each is one text, read whole
/// and written whole.
library;

export 'store_io.dart' if (dart.library.js_interop) 'store_web.dart' show openStores;

abstract class Store {
  /// The text as last written, or null if nothing has been.
  Future<String?> read();

  /// Replace the text. A failed write leaves the last one standing, and answers false, not thrown:
  /// the next write carries everything again.
  Future<bool> write(String text);

  /// Keep what is there out of the way, never written over, and start empty: for a text that
  /// can't be read.
  Future<void> setAside();
}
