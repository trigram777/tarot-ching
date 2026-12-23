/// The stores on Android: files in the app's private folder (Android's filesDir, from
/// MainActivity.kt), which Android's own backup carries to a new phone. Each write goes to a new
/// file renamed over the old one, so a crash partway through can't lose what was there.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'store.dart';

class FileStore implements Store {
  final File file;

  FileStore(this.file);

  @override
  Future<String?> read() async => await file.exists() ? file.readAsString() : null;

  @override
  Future<bool> write(String text) async {
    try {
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.new');
      await tmp.writeAsString(text, flush: true);
      await tmp.rename(file.path);
      return true;
    } on FileSystemException catch (e) {
      debugPrint('${file.path} could not be saved: $e');
      return false;
    }
  }

  @override
  Future<void> setAside() async {
    if (await file.exists()) {
      await file.rename('${file.path}.unreadable-${DateTime.now().millisecondsSinceEpoch}');
    }
  }
}

/// The journal's store and the settings'.
Future<(Store, Store)> openStores() async {
  final folder = await const MethodChannel('tarot_ching/folder').invokeMethod<String>('filesDir');
  return (FileStore(File('$folder/journal.json')), FileStore(File('$folder/settings.json')));
}
