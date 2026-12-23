# Tarot-Ching

A meditation system devised by Chris Coleman: an I Ching coin cast that derives a three-card Tarot de
Marseille spread, in Alejandro Jodorowsky's manner. The left card comes from the cast, the middle
card is drawn, and the right card is derived from both, each exactly evenly. It is a free,
non-commercial tool for reflection, and makes no claim to divination. It gives no meanings for the
cards or the hexagrams: the reading is yours to make.

This repository holds the Android app, the reference engine in Python that specifies it, and the
proofs behind it.

## How a reading works

1. **The cast.** Toss three coins six times, bottom line first, and read them in a fixed order:
   18 coins. They give the hexagram, and, read as one binary number, the left card: each of the
   22 majors exactly as likely as any other.
2. **The draw.** The middle card is drawn from the 77 cards left, by hand from your own deck if
   you have one.
3. **The right card** is then one of three majors, and the cast picks which, again exactly evenly.

Moving lines put the card of their set in motion: lines 1 and 2 the left card, 3 and 4 the middle,
5 and 6 the right, marked 動 for one moving line and 雙動 for both. Nothing is added to the spread.

The coins and the deck are meant to be your own: the app can simulate either, and the reading works
the same way. 18 coins hold 262,144 casts, which 66 (22 cards times the three the right card can
be) does not divide. For the 58 casts left over, about one in 4,520, the app tosses a few coins of
its own to settle the left card, and keeps the hexagram as cast; the reading's arithmetic shows
when it did.

Every claim of evenness is a theorem in [`PROOF.md`](PROOF.md) (also
[on the site](https://hepteract.com/tarot-ching/proof/)) and a test that counts every case
with exact fractions (`engine/tests/`). Each reading in the app can show its own arithmetic.

## The app

Android 7 and later, landscape, offline: it has no internet access, no accounts, no analytics and
no ads, and nothing leaves the phone. A journal keeps each reading with its question and notes.

The same app runs in a browser, built from the same code, at
[hepteract.com/tarot-ching/app/](https://hepteract.com/tarot-ching/app/); there the
journal is kept in the browser's own storage, and nothing is sent anywhere either.

The signed APK is on [hepteract.com/tarot-ching](https://hepteract.com/tarot-ching/) and with each
[release](https://github.com/trigram777/tarot-ching/releases). The build is reproducible: the same
commit builds to the same bytes, apart from the signature. To build it yourself, see
[`app/README.md`](app/README.md).

## The reference engine

`engine/` is the specification, in Python with the standard library only. The app's Dart port
must reproduce its outputs, which are written out in `vectors/`.

```bash
cd engine
uv run tarot-ching                      # a reading: toss the cast, draw the middle card
uv run tarot-ching --coins "HHT THH HTH TTH TTT TTH" --middle "Reine d'Épées" --math
uv run pytest -q                        # the proofs, checked over every case
```

`hexagram_tarot_spread.py` is the original calculator the system grew from; the engine is tested
against it.

## What is where

| | |
|---|---|
| `PROOF.md` | the mathematics, theorem by theorem |
| `engine/` | the reference engine and its tests |
| `vectors/` | the engine's expected outputs, which the app's tests check |
| `app/` | the Flutter app (Android) |
| `art/` | the card images and the scripts that made them |
| `fastlane/` | the store listing: its text and screenshots |

## Licenses

- **The code** is free software under the GNU General Public License, version 3 or (at your
  option) any later version: [`LICENSE`](LICENSE).
- **The card images** are the CBD Tarot de Marseille by Dr. Yoav Ben-Dov, www.cbdtarot.com,
  licensed CC BY-NC-SA. They were upscaled for this app and are shared under the same license
  ([`art/cbd/README.md`](art/cbd/README.md)). The non-commercial license is why the app is free,
  with no ads and no paid features.
- **The Chinese characters** are set in Noto Serif TC, under the SIL Open Font License
  (`app/assets/fonts/OFL.txt`).
