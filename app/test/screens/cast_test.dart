// The cast screen: coins entered by hand line by line, undo, a simulated cast, and the left card
// with any steering tosses, checked against the engine.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:tarot_ching/engine/engine.dart';
import 'package:tarot_ching/flow.dart';
import 'package:tarot_ching/screens/cast_screen.dart';
import 'package:tarot_ching/text.dart' as text;
import 'package:tarot_ching/ui/look.dart';

import '../harness.dart';

/// Tap a coin until it shows [heads].
Future<void> setCoin(WidgetTester tester, int i, bool heads) async {
  final coin = find.byType(CoinButton).at(i);
  for (var n = 0; n < 2; n++) {
    if (tester.widget<CoinButton>(coin).value == heads) return;
    await tester.tap(coin);
    await tester.pump();
  }
  expect(tester.widget<CoinButton>(coin).value, heads);
}

Future<void> enterLine(WidgetTester tester, List<bool> coins) async {
  for (var i = 0; i < 3; i++) {
    await setCoin(tester, i, coins[i]);
  }
  await tester.tap(find.textContaining('Confirm line'));
  await tester.pump();
}

void main() {
  setUp(useAPhone);

  testWidgets('a cast by hand, line by line, with an undo', (tester) async {
    CastDone? done;
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: CastScreen(rng: Random(1), onDone: (d) => done = d),
    ));
    await tester.tap(find.text(text.tossOwnCoins));
    await tester.pump();
    expect(find.text(text.castHowTo), findsOneWidget);
    expect(find.text(text.confirmLine(1)), findsOneWidget);
    // Confirm needs all three coins set.
    await setCoin(tester, 0, true);
    await tester.tap(find.text(text.confirmLine(1)));
    await tester.pump();
    expect(find.text(text.confirmLine(1)), findsOneWidget);

    final cast = Cast.fromValue(123456);
    final lines = [for (final l in cast.lines) l.coins];
    await enterLine(tester, lines[0]);
    // The long instruction is said once, for the first line.
    expect(find.text(text.castHowTo), findsNothing);
    // A wrong second line, undone: its coins come back to be changed.
    await enterLine(tester, [for (final c in lines[1]) !c]);
    expect(find.text(text.undoLine(2)), findsOneWidget);
    await tester.tap(find.text(text.undoLine(2)));
    await tester.pump();
    expect(find.text(text.confirmLine(2)), findsOneWidget);
    expect(tester.widget<CoinButton>(find.byType(CoinButton).first).value, !lines[1][0]);
    for (final line in lines.skip(1)) {
      await enterLine(tester, line);
    }
    // The sixth line fixes the cast: no undo, and the left card turns over.
    expect(find.textContaining('Undo'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    final left = deriveLeft(cast.h);
    expect(find.text(major(left.left).label), findsOneWidget);
    expect(find.text(cast.primary.pinyin), findsOneWidget);
    await tester.tap(find.text(text.drawMiddle));
    expect(done!.cast.h, cast.h);
    expect(done!.castSource, Source.physical);
    expect(done!.steering, isEmpty);
    expect(done!.left, left);
  });

  testWidgets('a simulated cast builds line by line', (tester) async {
    CastDone? done;
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: CastScreen(rng: Random(7), onDone: (d) => done = d),
    ));
    await tester.enterText(find.byType(TextField), '  A question  ');
    await tester.tap(find.text(text.simulateCast));
    await tester.pump();
    expect(find.text(text.simulating), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(text.linesSoFar(1)), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text(text.drawMiddle));
    final rng = Random(7);
    final cast = Cast(tossCoins(nCoins, rng));
    expect(done!.cast.h, cast.h);
    expect(done!.castSource, Source.simulated);
    expect(done!.question, 'A question');
    expect(done!.left, leftOf(cast, rng).$1);
  });

  testWidgets('a cast that needs steering tosses gets them silently', (tester) async {
    CastDone? done;
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: CastScreen(rng: Random(3), onDone: (d) => done = d),
    ));
    await tester.tap(find.text(text.tossOwnCoins));
    await tester.pump();
    final cast = Cast.fromValue(accept + 20);
    for (final line in cast.lines) {
      await enterLine(tester, line.coins);
    }
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(text.drawMiddle));
    expect(done!.steering, isNotEmpty);
    expect(done!.left, deriveLeft(cast.h, done!.steering));
    expect(find.textContaining('steering'), findsNothing);
  });

  testWidgets('leaving a cast in progress asks first', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: const Scaffold(body: Text('home')),
    ));
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute(builder: (_) => CastScreen(rng: Random(1), onDone: (_) {})));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.tossOwnCoins));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text(text.abandonTitle), findsOneWidget);
    await tester.tap(find.text(text.abandonNo));
    await tester.pumpAndSettle();
    expect(find.byType(CastScreen), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.abandonYes));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
  testWidgets('a screen reader can set the coins', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: CastScreen(rng: Random(1), onDone: (_) {}),
    ));
    await tester.tap(find.text(text.tossOwnCoins));
    await tester.pump();
    final coin = find.byType(CoinButton).first;
    expect(tester.getSemantics(coin),
        matchesSemantics(label: 'Coin 1, not set', isButton: true, hasTapAction: true));
    tester.semantics.tap(find.semantics.byLabel('Coin 1, not set'));
    await tester.pump();
    expect(tester.widget<CoinButton>(coin).value, isTrue);
    semantics.dispose();
  });
}
