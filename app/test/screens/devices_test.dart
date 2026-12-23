// Every screen on small and large phones and tablets, at the system's text sizes up to twice the
// default, in both looks, with no overflow; and Android's accessibility guidelines (tap targets of
// 48 dp, labelled controls, text contrast) on each.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:tarot_ching/engine/engine.dart';
import 'package:tarot_ching/flow.dart';
import 'package:tarot_ching/journal.dart';
import 'package:tarot_ching/store/store_io.dart';
import 'package:tarot_ching/main.dart';
import 'package:tarot_ching/screens/about_screen.dart';
import 'package:tarot_ching/screens/cast_screen.dart';
import 'package:tarot_ching/screens/draw_screen.dart';
import 'package:tarot_ching/screens/journal_screen.dart';
import 'package:tarot_ching/screens/cards_screen.dart';
import 'package:tarot_ching/screens/spread_screen.dart';
import 'package:tarot_ching/text.dart' as text;
import 'package:tarot_ching/ui/look.dart';

class Device {
  final String name;
  final Size dp;
  final double dpr;
  const Device(this.name, this.dp, this.dpr);
}

/// Landscape, in dp.
const devices = [
  Device('small phone', Size(640, 360), 2), // 1280 × 720 at 2: a small, older phone
  Device('phone', Size(914, 411), 2.625), // 2400 × 1080: the mockups' phone
  Device('large phone', Size(997, 448), 3.5), // 3488 × 1568 at 3.5
  Device('small tablet', Size(1024, 600), 2), // the narrowest the wide layout takes
  Device('tablet', Size(1280, 800), 2),
];

const scales = [1.0, 1.3, 2.0];

late Journal journal;
late Reading steered;
late Entry entry;

Reading sample() {
  for (var h = 150000; h < accept; h++) {
    final cast = Cast.fromValue(h);
    final m = motionOf(cast);
    if (m[0] == Motion.shuangdong && m[1] == Motion.still && m[2] == Motion.dong) {
      return makeReading(cast, Card.fromId('minor:53'));
    }
  }
  throw StateError('no sample');
}

CastDone castOf(Reading r) => CastDone(
  question: '',
  cast: r.cast,
  castSource: Source.physical,
  steering: r.steering,
  left: r.derived,
);

/// The screens, each from where a reader would meet it, with what it takes to get there.
final screens = <String, (Widget Function(), Future<void> Function(WidgetTester)?)>{
  'home': (() => HomeScreen(rng: Random(1)), null),
  'cast': (() => CastScreen(rng: Random(1), onDone: (_) {}), null),
  'cast, line 1': (
    () => CastScreen(rng: Random(1), onDone: (_) {}),
    (t) async {
      await t.tap(find.text(text.tossOwnCoins));
      await t.pump();
    },
  ),
  'cast, line 4': (
    () => CastScreen(
      rng: Random(1),
      onDone: (_) {},
      initialLines: [for (final l in sample().cast.lines.take(3)) l.coins],
      initialCoins: const [true, false, true],
    ),
    null,
  ),
  'left card': (
    () => CastScreen(
      rng: Random(1),
      onDone: (_) {},
      initialLines: [for (final l in sample().cast.lines.take(5)) l.coins],
      initialCoins: sample().cast.lines[5].coins,
    ),
    (t) async {
      await t.tap(find.text(text.confirmLine(6)));
      await t.pump(const Duration(seconds: 2));
    },
  ),
  'draw': (() => DrawScreen(cast: castOf(sample()), rng: Random(1), onDone: (_) {}), null),
  'picker': (() => PickerScreen(left: sample().left), null),
  'spread': (() => SpreadScreen(reading: sample()), null),
  'spread from the journal': (
    () => SpreadScreen(reading: entry.reading, entryId: entry.id, onDelete: () {}),
    null,
  ),
  // On a phone this opens the math's own screen.
  'spread, the math open': (
    () => SpreadScreen(reading: entry.reading, entryId: entry.id),
    (t) async {
      await t.ensureVisible(find.text(text.showMath));
      await t.tap(find.text(text.showMath));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
    },
  ),
  'math, steered': (() => MathScreen(reading: steered), null),
  'full size': (() => FullCardScreen.one(sample().right), null),
  'full size, in its tab': (() => FullCardScreen(cards: deckGroups()[0], index: 5), null),
  'cards': (() => const CardsScreen(), null),
  'notes': (() => NotesScreen(entryId: entry.id), null),
  'journal': (() => const JournalScreen(), null),
  'by hand': (() => ByHandScreen(onContinue: () {}), null),
  'about': (() => const AboutScreen(), null),
};

Future<void> show(WidgetTester tester, Widget screen, Device d, double scale, Look look) async {
  final view = tester.view;
  view.physicalSize = d.dp * d.dpr;
  view.devicePixelRatio = d.dpr;
  addTearDown(view.reset);
  await tester.pumpWidget(
    JournalScope(
      journal: journal,
      child: MaterialApp(
        theme: looks[0].theme(),
        darkTheme: looks[1].theme(),
        themeMode: look.brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('devices');
    journal = Journal(FileStore(File('${dir.path}/journal.json')));
    entry = Entry.of(
      sample(),
      question:
          'A question long enough to wrap onto a second line and then a third one, '
          'to see that it is cut short rather than pushing the cards aside',
      at: DateTime(2026, 12, 13, 21, 40),
    );
    await journal.add(entry);
    await journal.setNotes(entry.id, 'Notes, several lines.\n' * 6);
    final rng = Random(8);
    for (var i = 0; i < 5; i++) {
      await journal.add(
        Entry.of(
          newReading(rng: rng),
          question: '',
          at: DateTime(2026, 12, i + 1),
        ),
      );
    }
    entry = journal.byId(entry.id)!;
    final h = accept + 57;
    final tosses = steer(h, Random(11));
    steered = makeReading(
      Cast.fromValue(h),
      major((deriveLeft(h, tosses).left + 3) % 22),
      steering: tosses,
    );
  });

  for (final MapEntry(key: name, value: (build, drive)) in screens.entries) {
    group(name, () {
      for (final d in devices) {
        for (final scale in scales) {
          for (final look in looks) {
            // Every size at every scale in the light look; the dark look at the default scale.
            if (look.id == 'dark' && scale != 1.0) continue;
            testWidgets('${d.name}, text ×$scale, ${look.id}: no overflow', (tester) async {
              await show(tester, build(), d, scale, look);
              if (drive != null) await drive(tester);
              await tester.pump(const Duration(seconds: 1));
            });
          }
        }
      }
      testWidgets('phone: Android’s accessibility guidelines', (tester) async {
        final semantics = tester.ensureSemantics();
        await show(tester, build(), devices[1], 1.0, looks[0]);
        if (drive != null) await drive(tester);
        await tester.pump(const Duration(seconds: 1));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    });
  }
}
