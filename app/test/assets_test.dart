// The bundled assets: every card at both sizes, and a font that draws every character the
// engine names, in its traditional form.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot_ching/engine/engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every card and the back are bundled at 4x and at 2x', () async {
    for (final stem in [...deck.map((c) => c.artStem), 'cardback']) {
      for (final dir in ['assets/cards', 'assets/cards/half']) {
        final data = await rootBundle.load('$dir/$stem.webp');
        // RIFF....WEBP
        expect(String.fromCharCodes(data.buffer.asUint8List(data.offsetInBytes + 8, 4)), 'WEBP',
            reason: '$dir/$stem');
      }
    }
    expect(await rootBundle.loadString('assets/cards/LICENSE.txt'), contains('NonCommercial'));
    expect(await rootBundle.loadString('assets/fonts/OFL.txt'), contains('Open Font License'));
  });

  test('the font subset has every character the engine names', () {
    final subset = File('assets/fonts/chars.txt').readAsStringSync().trim().runes.toSet();
    final used = <int>{
      for (final name in hexagramNames.values) ...name.$1.runes,
      for (final t in trigrams.values) ...t.character.runes,
      ...'動雙'.runes,
    };
    expect(used.difference(subset), isEmpty);
    expect(subset.difference(used), isEmpty, reason: 'chars.txt has characters nothing uses');
  });
}
