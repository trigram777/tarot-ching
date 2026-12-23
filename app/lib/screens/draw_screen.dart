/// The draw: the user takes the left card out of their deck, draws
/// one, and picks it from the 77 left, confirming it before the right card is shown; or the draw
/// is simulated from the same 77.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart' hide Card;

import '../engine/engine.dart';
import '../flow.dart';
import '../text.dart' as text;
import '../ui/card_view.dart';
import '../ui/hexagram_view.dart';
import '../ui/look.dart';
import 'cards_screen.dart';
import 'common.dart';

class DrawScreen extends StatelessWidget {
  final CastDone cast;
  final Random rng;

  /// The reading, once the middle card is drawn; its right card is shown next.
  final void Function(Reading) onDone;

  const DrawScreen({super.key, required this.cast, required this.rng, required this.onDone});

  void _finish(Card middle, Source source) {
    onDone(makeReading(cast.cast, middle,
        steering: cast.steering, castSource: cast.castSource, middleSource: source));
  }

  Future<void> _pick(BuildContext context) async {
    final card = await Navigator.of(context).push<Card>(MaterialPageRoute(
      builder: (_) => PickerScreen(left: cast.leftCard),
    ));
    if (card != null) _finish(card, Source.physical);
  }

  void _simulate() {
    final pool = remainingDeck(cast.left.left);
    _finish(pool[rng.nextInt(pool.length)], Source.simulated);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final wide = isWide(MediaQuery.sizeOf(context));
    final values = [for (final l in cast.cast.lines) l.value];
    return LeaveGuard(
      guard: true,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(wide ? 32 : 12, wide ? 24 : 8, wide ? 40 : 20, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CloseReadingButton(),
                    Expanded(
                      child: SizedBox(
                        width: wide ? 240 : 170,
                        child: Center(
                          child: HexagramView(values: values, look: look, width: wide ? 120 : 84),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(width: wide ? 32 : 16),
                LayoutBuilder(builder: (context, box) {
                  final height =
                      (box.maxHeight / (1 + 2 * 0.045)).clamp(0.0, wide ? 520.0 : 360.0);
                  return Center(
                      child: CardView(card: cast.leftCard, look: look, height: height));
                }),
                SizedBox(width: wide ? 32 : 16),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(text.drawTitle, style: titleStyle(look, wide)),
                          const SizedBox(height: 8),
                          Text(text.drawText(cast.leftCard.label),
                              semanticsLabel: text.drawText(cast.leftCard.spokenLabel),
                              style: bodyStyle(look, wide)),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 16,
                            runSpacing: 12,
                            children: [
                              FilledButton(
                                onPressed: () => _pick(context),
                                style: inkButton(look),
                                child: const Text(text.drewACard),
                              ),
                              OutlinedButton(
                                onPressed: _simulate,
                                style: outlineButton(look),
                                child: const Text(text.simulateDraw),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The picker's cards: the deck's five tabs without the left card.
List<List<Card>> pickerGroups(Card left) => deckGroups(without: left);

/// The picker: five tabs, each a grid of cards with their labels, and the left card not in it.
/// A card is confirmed before it is taken.
class PickerScreen extends StatelessWidget {
  final Card left;

  const PickerScreen({super.key, required this.left});

  Future<void> _confirm(BuildContext context, Card card) async {
    final look = Look.of(context);
    final screen = MediaQuery.sizeOf(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(text.confirmDrawTitle),
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CardView(card: card, look: look, height: (screen.height * 0.42).clamp(120, 420)),
            const SizedBox(width: 16),
            Flexible(
                child: Text(card.label,
                    semanticsLabel: card.spokenLabel, style: bodyStyle(look, isWide(screen)))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: look.ink),
            child: const Text(text.confirmDrawNo),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: inkButton(look),
            child: const Text(text.confirmDrawYes),
          ),
        ],
      ),
    );
    if ((yes ?? false) && context.mounted) Navigator.pop(context, card);
  }

  @override
  Widget build(BuildContext context) => CardTabs(
        title: text.pickTitle,
        groups: pickerGroups(left),
        onTap: (context, card, _, _) => _confirm(context, card),
      );
}
