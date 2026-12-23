# Tarot-Ching app

The Flutter app, for Android (`com.hepteract.tarotching`) and the web. Its engine, `lib/engine/`,
is a port of the Python one in `../engine/`, which is the spec, and its tests check it against
`../vectors/`.

## Building it

The release is built with Flutter 3.50.3, a JDK 21 and the Android SDK (platform 36). That Flutter
is pinned as the submodule `.flutter`; any other copy of the same version does as well. It must be
on a branch named `stable`: on any other, Flutter turns on features that change the APK.

```bash
git clone https://github.com/trigram777/tarot-ching
cd tarot-ching
git submodule update --init .flutter      # or use your own Flutter 3.50.3, from its stable channel
git -C .flutter checkout -B stable        # Flutter reads its channel from the branch's name
cd app
../.flutter/bin/flutter test              # the tests, the engine's included
../.flutter/bin/flutter build apk --release
```

The APK is `build/app/outputs/flutter-apk/app-release.apk`. Without a key of your own in
`android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) it is signed with
the debug key.

**The build is reproducible.** The app has no plugins and no native code of its own, so a release's
tag builds to the same bytes as the published APK, wherever it is built. To compare the two, leaving
out the signature:

```bash
python3 tool/compare_apks.py build/app/outputs/flutter-apk/app-release.apk tarot-ching-universal.apk
```

Published APKs are signed by CN=Hepteract; the certificate's SHA-256 (`apksigner verify
--print-certs`) is

```
8C:2A:A9:81:C4:D5:60:67:FD:F7:66:03:2D:46:83:4F:B5:C8:14:3D:1B:88:DD:C2:8C:A6:86:60:FE:83:39:79
```

For the web: `../.flutter/bin/flutter build web --release --no-web-resources-cdn`. It fetches nothing
from anyone else.

## The engine

`lib/engine/` is the Python engine in Dart, one module for each (`cards`, `hexagram`, `cast`,
`spread`, and `engine.dart` exporting them), plain Dart with no Flutter in it. It leaves out the
Python parser of free-text card names (the app picks cards by id) and the CLI. It adds
`Card.artStem`, the card's file in `art/cbd/`, and `specVersion`, the Python package's version,
which the journal stores. Randomness is `Random.secure()` unless a test passes its own.

- `test/engine/vectors_test.dart` reads `../vectors/` and matches every row: the 78 cards, the 64
  hexagrams and all 4,096 line sequences, every steering path four tosses deep, all 5,082 right
  cards, and whole readings field for field.
- `test/engine/proofs_test.dart` counts every case, as `../engine/tests/` do: all 262,144 values of
  H, the steering tosses' exact evenness to four tosses, and the right card's 1 in 21 given L.

A change to the engine starts in Python: change it there, rewrite `../vectors/`, and port it here in
the same commit.

## The screens

`lib/main.dart` is the app and its home; `lib/screens/` the screens; `lib/ui/` the widgets they
share; `lib/text.dart` every piece of text. `lib/flow.dart` carries a reading from one screen to the
next, `lib/journal.dart` keeps the readings, and `lib/settings.dart` remembers that the first launch's
page was shown. Both keep their text in a `Store` (`lib/store/`): a file in the app's folder on
Android, the browser's local storage on the web. The journal's export and import go through `Files`
(`lib/files/`): Android's file picker, or the browser's.

`test/screens/devices_test.dart` shows every screen on five sizes from a small phone to a tablet, at
text ×1, ×1.3 and ×2, light and dark, and fails on any overflow; on the phone it also runs Flutter's
checks of Android's accessibility guidelines. A new screen goes into its list.

## The assets

- `assets/cards` is a link to `../art/cbd`: the 4x cards for the full-size view and `half/`, the 2x
  cards, for the rest ([how they were made](../art/cbd/README.md)).
- `assets/fonts/` has the Noto Serif TC subset (`tool/subset_font.py`) and, for the web version, four
  weights of Noto Serif cut to Latin, Greek and Cyrillic (`tool/subset_latin.py`), with their licenses.
