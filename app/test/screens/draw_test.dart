// The draw: the picker leaves out the left card, a card is confirmed before it is taken, and a
// simulated draw comes from the 77 left.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:tarot_ching/engine/engine.dart';
import 'package:tarot_ching/flow.dart';
import 'package:tarot_ching/screens/draw_screen.dart';
import 'package:tarot_ching/text.dart' as text;
import 'package:tarot_ching/ui/look.dart';

import '../harness.dart';

CastDone castOf(int h, {List<int> steering = const []}) {
  final cast = Cast.fromValue(h);
  return CastDone(
    question: '',
    cast: cast,
    castSource: Source.physical,
    steering: steering,
    left: deriveLeft(h, steering),
  );
}

void main() {
  setUp(useAPhone);

  test('the picker has the 77 cards, in five tabs, without the left card', () {
    for (var l = 0; l < 22; l++) {
      final groups = pickerGroups(major(l));
      expect(groups.map((g) => g.length), [21, 14, 14, 14, 14]);
      final all = groups.expand((g) => g).toSet();
      expect(all, remainingDeck(l).toSet());
      // The tabs' suits: Bâtons, Coupes, Deniers, Épées.
      expect([for (final g in groups.skip(1)) suitNames[g.first.suit]],
          ['Bâtons', 'Coupes', 'Deniers', 'Épées']);
    }
  });

  testWidgets('a card drawn by hand is confirmed, then taken', (tester) async {
    final cast = castOf(123456);
    Reading? reading;
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: DrawScreen(cast: cast, rng: Random(1), onDone: (r) => reading = r),
    ));
    expect(find.text(text.drawText(cast.leftCard.label)), findsOneWidget);
    await tester.tap(find.text(text.drewACard));
    await tester.pumpAndSettle();
    // The left card is not among the majors.
    final other = major((cast.left.left + 1) % 22);
    expect(find.text(other.label), findsOneWidget);
    expect(find.text(cast.leftCard.label), findsNothing);
    await tester.tap(find.text(text.pickerTabs[3]));
    await tester.pumpAndSettle();
    final middle = minor(3 * 14 + 2); // TROIS DE DENIERS
    await tester.tap(find.text(middle.label));
    await tester.pumpAndSettle();
    expect(find.text(text.confirmDrawTitle), findsOneWidget);
    await tester.tap(find.text(text.confirmDrawNo));
    await tester.pumpAndSettle();
    expect(reading, isNull);
    expect(find.text(text.pickTitle), findsOneWidget);
    await tester.tap(find.text(middle.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.confirmDrawYes));
    await tester.pumpAndSettle();
    expect(reading!.middle, middle);
    expect(reading!.middleSource, Source.physical);
    expect(reading!.toJson(), makeReading(cast.cast, middle).toJson());
  });

  testWidgets('a simulated draw, from the 77 left, keeps the cast’s steering', (tester) async {
    final cast = castOf(accept + 3, steering: steer(accept + 3, Random(9)));
    Reading? reading;
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: DrawScreen(cast: cast, rng: Random(5), onDone: (r) => reading = r),
    ));
    await tester.tap(find.text(text.simulateDraw));
    final pool = remainingDeck(cast.left.left);
    expect(reading!.middle, pool[Random(5).nextInt(pool.length)]);
    expect(reading!.middleSource, Source.simulated);
    expect(reading!.steering, cast.steering);
    expect(reading!.left, cast.leftCard);
  });
}
