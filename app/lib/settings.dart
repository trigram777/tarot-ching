/// What the app remembers besides the journal: only whether "Doing it by hand" has been shown,
/// as `{"byHandSeen": true}`, in `settings.json` beside the journal or in the browser's storage.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'store/store.dart';

class Settings {
  final Store store;
  bool byHandSeen = false;

  Settings(this.store);

  Future<void> load() async {
    try {
      final text = await store.read();
      if (text == null) return;
      final j = jsonDecode(text) as Map<String, Object?>;
      byHandSeen = j['byHandSeen'] == true;
    } on Object catch (e) {
      debugPrint('the settings could not be read ($e)');
    }
  }

  Future<void> setByHandSeen() async {
    byHandSeen = true;
    await store.write(jsonEncode({'byHandSeen': true}));
  }
}
