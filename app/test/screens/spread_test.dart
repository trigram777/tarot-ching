// The spread: the three cards and their motion, the link between a card and its set of lines,
// the full-size view, and the outcome hexagram.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:tarot_ching/engine/engine.dart';
import 'package:tarot_ching/screens/cards_screen.dart';
import 'package:tarot_ching/screens/spread_screen.dart';
import 'package:tarot_ching/text.dart' as text;
import 'package:tarot_ching/ui/card_view.dart';
import 'package:tarot_ching/ui/hexagram_view.dart';
import 'package:tarot_ching/ui/look.dart';
import 'package:tarot_ching/ui/math_panel.dart';

import '../harness.dart';

/// The mockups' reading: the left card 雙動, the middle still, the right 動.
Reading sample() {
  for (var h = 150000; h < accept; h++) {
    final cast = Cast.fromValue(h);
    final m = motionOf(cast);
    final l = deriveLeft(h).left;
    if (m[0] == Motion.shuangdong && m[1] == Motion.still && m[2] == Motion.dong && l != 0) {
      return makeReading(cast, Card.fromId('minor:53'));
    }
  }
  throw StateError('no sample');
}

Future<void> pumpSpread(WidgetTester tester, Reading r, {bool reveal = false}) async {
  await tester.pumpWidget(MaterialApp(
    theme: looks[0].theme(),
    home: SpreadScreen(reading: r, reveal: reveal),
  ));
  await tester.pump(const Duration(seconds: 3));
}

List<CardView> cardViews(WidgetTester tester) =>
    tester.widgetList<CardView>(find.byType(CardView)).toList();

void main() {
  setUp(useAPhone);
  final r = sample();

  testWidgets('the three cards, with their motion, and both hexagrams', (tester) async {
    await pumpSpread(tester, r);
    final views = cardViews(tester);
    expect(views.map((v) => v.card), [r.left, r.middle, r.right]);
    expect(views.map((v) => v.motion), [Motion.shuangdong, Motion.still, Motion.dong]);
    expect(find.byType(HexagramView), findsNWidgets(2));
    expect(find.text(r.primary.pinyin), findsOneWidget);
    expect(find.text(r.outcome!.pinyin), findsOneWidget);
  });

  testWidgets('a still cast shows one hexagram', (tester) async {
    var h = 0;
    while (Cast.fromValue(h).outcome != null) {
      h++;
    }
    final still = Cast.fromValue(h);
    await pumpSpread(tester, makeReading(still, minor(0)));
    expect(find.byType(HexagramView), findsOneWidget);
    expect(cardViews(tester).every((v) => v.motion == Motion.still), isTrue);
  });

  testWidgets('a card’s tap pulses its set, a set’s tap its card, and a second tap opens it',
      (tester) async {
    await pumpSpread(tester, r);
    await tester.tap(find.byType(CardView).at(0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 380));
    var views = cardViews(tester);
    expect(views[0].selected, isTrue);
    expect(views[0].pulse, greaterThan(0.5));
    final hexagrams = tester.widgetList<HexagramView>(find.byType(HexagramView));
    expect(hexagrams.map((h) => h.pulseSet), [0, 0]);
    expect(hexagrams.first.pulse, greaterThan(0.5));
    // The pulse is brief: it settles.
    await tester.pump(const Duration(seconds: 3));
    expect(cardViews(tester)[0].pulse, 0);

    // The lines of the top set, 5-6, select the right card.
    final top = find.descendant(
        of: find.byType(HexagramView).first, matching: find.byType(GestureDetector));
    await tester.tap(top.first);
    await tester.pump(const Duration(milliseconds: 200));
    views = cardViews(tester);
    expect(views[2].selected, isTrue);
    expect(views[0].selected, isFalse);
    await tester.pump(const Duration(seconds: 3));

    await tester.tap(find.byType(CardView).at(2));
    await tester.pumpAndSettle();
    expect(find.byType(FullCardScreen), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('with animations removed, the pulse is a steady thickening', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
      home: SpreadScreen(reading: r),
    ));
    await tester.tap(find.byType(CardView).at(1));
    await tester.pump(const Duration(seconds: 3));
    expect(cardViews(tester)[1].pulse, 1);
  });

  testWidgets('on a tablet the math is closed until opened, and closes again', (tester) async {
    useATablet();
    addTearDown(useAPhone);
    await pumpSpread(tester, r);
    expect(find.byType(MathPanel), findsNothing);
    final alone = tester.getSize(find.byType(CardView).first);

    await tester.tap(find.text(text.showMath));
    await tester.pump();
    expect(find.byType(MathPanel), findsOneWidget);
    expect(find.byType(MathScreen), findsNothing);
    expect(find.byType(CardView), findsNWidgets(3));

    await tester.tap(find.text(text.hideMath));
    await tester.pump();
    expect(find.byType(MathPanel), findsNothing);
    expect(tester.getSize(find.byType(CardView).first), alone);
  });

  testWidgets('a reading just drawn turns its right card over', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: SpreadScreen(reading: r, reveal: true),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CardBack), findsOneWidget);
    expect(cardViews(tester).map((v) => v.card), [r.left, r.middle]);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(CardBack), findsNothing);
    expect(cardViews(tester).length, 3);
  });
}
