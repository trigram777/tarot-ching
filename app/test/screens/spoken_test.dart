// A major's numeral reaches a screen reader in Arabic figures: TalkBack spelled I, V, VI, VIIII,
// X, XVIIII and XX out letter by letter (heard on a device).
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:tarot_ching/engine/engine.dart';
import 'package:tarot_ching/screens/cards_screen.dart';
import 'package:tarot_ching/ui/look.dart';
import 'package:tarot_ching/ui/math_panel.dart';

import '../harness.dart';

/// A Roman numeral standing as a word of its own, as the majors print theirs.
final roman = RegExp(r'(?<![A-Za-zÀ-ÿ])[IVX]+(?![A-Za-zÀ-ÿ])');

/// Every label in the semantics tree under [root].
List<String> labels(SemanticsNode root) {
  final out = <String>[];
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) out.add(node.label);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(root);
  return out;
}

SemanticsNode rootNode(WidgetTester tester) =>
    tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode ??
    tester.getSemantics(find.byType(MaterialApp));

void main() {
  test('spokenLabel: the number in figures, the name as printed', () {
    expect(major(18).spokenLabel, '18 LA·LUNE');
    expect(major(9).spokenLabel, '9 L’HERMITE');
    expect(major(13).spokenLabel, '13');
    expect(major(0).spokenLabel, 'LE·MAT');
    for (final card in deck) {
      expect(roman.hasMatch(card.spokenLabel), isFalse, reason: card.spokenLabel);
      if (!card.isMajor) expect(card.spokenLabel, card.label);
    }
    // The pattern does catch the deck's numerals.
    for (final card in deck.where((c) => c.numeral != null)) {
      expect(roman.hasMatch(card.label), isTrue, reason: card.label);
    }
  });

  testWidgets('the math panel speaks no Roman numeral', (tester) async {
    final view = tester.view;
    view.physicalSize = const Size(1200, 4000);
    view.devicePixelRatio = 1;
    addTearDown(useAPhone);
    final semantics = tester.ensureSemantics();
    final r = makeReading(Cast.fromValue(229953), major(5), middleSource: Source.physical);
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: Scaffold(body: MathPanel(reading: r, look: looks[0])),
    ));
    final all = labels(rootNode(tester));
    expect(all.join('\n'), contains(r.left.spokenLabel));
    expect(all.join('\n'), contains(r.right.spokenLabel));
    expect(all.join('\n'), contains('5 LE·PAPE'));
    for (final label in all) {
      expect(roman.hasMatch(label), isFalse, reason: label);
    }
    semantics.dispose();
  });

  testWidgets('the card browser speaks no Roman numeral', (tester) async {
    final semantics = tester.ensureSemantics();
    final majors = deckGroups().first;
    await tester.pumpWidget(MaterialApp(
      theme: looks[0].theme(),
      home: FullCardScreen(cards: majors, index: 19),
    ));
    await tester.pumpAndSettle();
    final all = labels(rootNode(tester));
    expect(all.join('\n'), contains('19 LE·SOLEIL'));
    for (final label in all) {
      expect(roman.hasMatch(label), isFalse, reason: label);
    }
    semantics.dispose();
  });
}
