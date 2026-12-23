/// The stores on the web: the browser's local storage for this site, on the reader's own device.
/// Nothing is sent anywhere; clearing the browser's data for the site clears them.
library;

import 'dart:js_interop';

import 'package:flutter/foundation.dart';

import 'store.dart';

extension type _Storage(JSObject _) implements JSObject {
  external JSString? getItem(JSString key);
  external void setItem(JSString key, JSString value);
  external void removeItem(JSString key);
}

@JS('localStorage')
external _Storage get _localStorage;

class LocalStore implements Store {
  /// Prefixed with the app's name: the site's other pages share the storage.
  final String key;

  LocalStore(this.key);

  @override
  Future<String?> read() async => _localStorage.getItem(key.toJS)?.toDart;

  @override
  Future<bool> write(String text) async {
    try {
      _localStorage.setItem(key.toJS, text.toJS); // one call: it is stored whole or not at all
      return true;
    } on Object catch (e) {
      debugPrint('$key could not be saved: $e'); // the storage full, or turned off
      return false;
    }
  }

  @override
  Future<void> setAside() async {
    final old = _localStorage.getItem(key.toJS);
    if (old == null) return;
    try {
      _localStorage.setItem('$key.unreadable-${DateTime.now().millisecondsSinceEpoch}'.toJS, old);
      _localStorage.removeItem(key.toJS);
    } on Object catch (e) {
      debugPrint('$key could not be set aside: $e'); // left where it is, and not written over
      rethrow;
    }
  }
}

Future<(Store, Store)> openStores() async =>
    (LocalStore('tarot-ching/journal'), LocalStore('tarot-ching/settings'));
