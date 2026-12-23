// The card browser: all 78 cards in the picker's five tabs, opened from Home; a card full size,
// and from it the next and the previous in its tab, by the arrows or a swipe, but not while it is
// zoomed in.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:tarot_ching/engine/engine.dart';
import 'package:tarot_ching/journal.dart';
import 'package:tarot_ching/store/store_io.dart';
import 'package:tarot_ching/main.dart';
import 'package:tarot_ching/screens/cards_screen.dart';
import 'package:tarot_ching/settings.dart';
import 'package:tarot_ching/text.dart' as text;
import 'package:tarot_ching/ui/card_view.dart';
import 'package:tarot_ching/ui/look.dart';

import '../harness.dart';

/// The card the full-size view shows: the one whose 4x art is on screen.
Finder fullSize(Card card) => find.byWidgetPredicate(
    (w) => w is CardImage && w.asset == cardAsset(card, full: true));

Future<void> showFull(WidgetTester tester, List<Card> cards, int index) async {
  await tester.pumpWidget(MaterialApp(
    theme: looks[0].theme(),
    home: FullCardScreen(cards: cards, index: index),
  ));
}

void main() {
  test('the browser has the whole deck, in the picker\'s tabs', () {
    final groups = deckGroups();
    expect(groups.map((g) => g.length), [22, 14, 14, 14, 14]);
    expect(groups.expand((g) => g).toSet(), deck.toSet());
    expect([for (final g in groups.skip(1)) suitNames[g.first.suit]],
        ['Bâtons', 'Coupes', 'Deniers', 'Épées']);
    // Each tab in the deck's own order.
    for (final g in groups) {
      expect(g, [...g]..sort());
    }
  });

  testWidgets('Home opens the cards; a card opens full size, and goes back', (tester) async {
    useAPhone();
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('cards');
    addTearDown(() => dir.deleteSync(recursive: true));
    final settings = Settings(FileStore(File('${dir.path}/settings.json')))..byHandSeen = true;
    await tester.pumpWidget(TarotChingApp(
        rng: Random(1), journal: Journal(FileStore(File('${dir.path}/journal.json'))), settings: settings));
    await tester.tap(find.text(text.cards));
    await tester.pumpAndSettle();
    expect(find.text(text.cardsTitle), findsOneWidget);
    await tester.tap(find.text(text.pickerTabs[2])); // Coupes
    await tester.pumpAndSettle();
    final card = minor(1 * 14 + 2); // TROIS DE COUPE
    await tester.tap(find.text(card.label));
    await tester.pumpAndSettle();
    expect(find.byType(FullCardScreen), findsOneWidget);
    expect(fullSize(card), findsOneWidget);
    await tester.tap(find.byTooltip(text.closeFullSize));
    await tester.pumpAndSettle();
    expect(find.text(text.cardsTitle), findsOneWidget);
  });

  testWidgets('the arrows go through the tab, and stop at its ends', (tester) async {
    useAPhone();
    addTearDown(tester.view.reset);
    final majors = deckGroups()[0];
    await showFull(tester, majors, 0);
    expect(fullSize(majors[0]), findsOneWidget);
    expect(find.byTooltip(text.previousCard), findsNothing);
    await tester.tap(find.byTooltip(text.nextCard));
    await tester.pumpAndSettle();
    expect(fullSize(majors[1]), findsOneWidget);
    await tester.tap(find.byTooltip(text.previousCard));
    await tester.pumpAndSettle();
    expect(fullSize(majors[0]), findsOneWidget);

    await tester.pumpWidget(const SizedBox()); // a fresh screen, not this one reused
    await showFull(tester, majors, 21);
    expect(fullSize(majors[21]), findsOneWidget);
    expect(find.byTooltip(text.nextCard), findsNothing);
  });

  testWidgets('a swipe goes to the next card, but pans a card zoomed in', (tester) async {
    useAPhone();
    addTearDown(tester.view.reset);
    final majors = deckGroups()[0];
    await showFull(tester, majors, 3);
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1500);
    await tester.pumpAndSettle();
    expect(fullSize(majors[4]), findsOneWidget);

    // Zoom in with two fingers, then the same swipe stays on the card.
    final centre = tester.getCenter(fullSize(majors[4]));
    final a = await tester.startGesture(centre - const Offset(20, 0));
    final b = await tester.startGesture(centre + const Offset(20, 0), pointer: 7);
    for (var i = 1; i <= 10; i++) {
      await a.moveTo(centre - Offset(20.0 + 10 * i, 0));
      await b.moveTo(centre + Offset(20.0 + 10 * i, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1500);
    await tester.pumpAndSettle();
    expect(fullSize(majors[4]), findsOneWidget);
    expect(fullSize(majors[5]), findsNothing);
  });

  testWidgets('one card alone has no arrows', (tester) async {
    useAPhone();
    addTearDown(tester.view.reset);
    await showFull(tester, [major(13)], 0);
    expect(find.byTooltip(text.previousCard), findsNothing);
    expect(find.byTooltip(text.nextCard), findsNothing);
  });
}
