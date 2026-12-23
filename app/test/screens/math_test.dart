// Show the math: every number it shows is the engine's, and the steering tosses show only when a
// cast used them.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:tarot_ching/engine/engine.dart';
import 'package:tarot_ching/text.dart' as text;
import 'package:tarot_ching/ui/look.dart';
import 'package:tarot_ching/ui/math_panel.dart';

import '../harness.dart';

Future<void> pumpMath(WidgetTester tester, Reading r) => tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: Scaffold(body: MathPanel(reading: r, look: looks[0])),
    ));

/// Every line of text the panel shows, rich text included.
String shown(WidgetTester tester) => [
      for (final t in tester.widgetList<RichText>(find.byType(RichText)))
        t.text.toPlainText(includeSemanticsLabels: false)
    ].join('\n');

void main() {
  setUp(() {
    // Tall enough for the whole list to be built.
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1200, 4000);
    view.devicePixelRatio = 1;
  });
  tearDown(useAPhone);

  test('the steering steps retrace deriveLeft for every cast that needs them', () {
    final rng = Random(4);
    for (var h = accept; h < space; h++) {
      for (var k = 0; k < 20; k++) {
        final tosses = steer(h, rng);
        final steps = steeringSteps(h, tosses);
        expect(steps.length, tosses.length);
        expect(steps.first.before, h);
        final last = steps.last.after;
        final derived = deriveLeft(h, tosses);
        expect((last % 22, (last ~/ 22) % 3), (derived.left, derived.trit));
      }
    }
  });

  testWidgets('a reading with a minor in the middle', (tester) async {
    final r = makeReading(Cast.fromValue(229953), Card.fromId('minor:53'),
        middleSource: Source.simulated);
    await pumpMath(tester, r);
    final s = shown(tester);
    expect(s, contains('H = 229,953'));
    expect(s, contains('L = H mod 22 = ${r.derived.left}: ${r.left.label}'));
    expect(s, contains('t = (H ÷ 22, rounded down) mod 3 = ${r.derived.trit}'));
    expect(s, contains('= ${offset(r.middle, r.derived.left, r.derived.trit)}'));
    expect(s, contains('R = (L + Δ) mod 22 = (${r.derived.left} + '));
    expect(s, contains('t = ${r.derived.trit}: ${r.right.label}, ${text.mathPicked}'));
    expect(s, contains('${text.mathMiddleBy}: ${text.simulated}'));
    expect(s, isNot(contains(text.mathToss(1))));
    expect(s, contains('Lines 1 and 2, ${r.left.label}: 雙動 shuāngdòng (lines 1 and 2 move)'));
  });

  testWidgets('a major in the middle, and a cast that needed steering', (tester) async {
    final h = accept + 40;
    final tosses = steer(h, Random(2));
    final cast = Cast.fromValue(h);
    final left = deriveLeft(h, tosses).left;
    final r = makeReading(cast, major((left + 5) % 22), steering: tosses);
    await pumpMath(tester, r);
    final s = shown(tester);
    expect(s, contains(text.mathSteeringHead));
    expect(s, contains('H − 262,086 = 40;'));
    expect(s, contains('L = H${tosses.length + 1} mod 22 = $left'));
    expect(s, contains('d = (M − L) mod 22 = (${(left + 5) % 22} − $left) mod 22 = 5'));
    expect(s, contains(text.steering));
  });
}
