/// A card, with the highlight of its motion: one line around a card that is 動, two around one
/// that is 雙動, nothing around a still card, all in the
/// ink.
library;

import 'package:flutter/widgets.dart';

import '../engine/engine.dart';
import 'look.dart';

/// The cards' aspect ratio, width over height (the scans are 293 × 567).
const double cardAspect = 293 / 567;

String cardAsset(Card card, {bool full = false}) =>
    full ? 'assets/cards/${card.artStem}.webp' : 'assets/cards/half/${card.artStem}.webp';

class CardView extends StatelessWidget {
  final Card card;
  final Motion motion;
  final double height;
  final Look look;

  /// Selected by a tap, which pulses its set's lines in the hexagram.
  final bool selected;

  /// How far the pulse has swelled, 0..1: the highlight's lines thicken, and a still card, which
  /// has none, lifts a little (a tap pulses rather than recolours).
  final double pulse;

  /// Draw the 4x card rather than the 2x one.
  final bool full;

  const CardView({
    super.key,
    required this.card,
    required this.look,
    required this.height,
    this.motion = Motion.still,
    this.selected = false,
    this.pulse = 0,
    this.full = false,
  });

  /// The room the highlight takes on each side, kept even for a still card so the three line up.
  static double margin(double height) => height * 0.045;

  static String motionWords(Motion motion) => switch (motion) {
        Motion.still => '',
        Motion.dong => ', 動 dòng',
        Motion.shuangdong => ', 雙動 shuāngdòng',
      };

  @override
  Widget build(BuildContext context) {
    final m = margin(height);
    final lift = motion == Motion.still ? 1 + 0.025 * pulse : 1.0;
    return Semantics(
      label: '${card.spokenLabel}${motionWords(motion)}',
      selected: selected,
      child: CustomPaint(
        foregroundPainter: _MotionPainter(motion, look, m, pulse),
        child: Padding(
          padding: EdgeInsets.all(m),
          child: Transform.scale(
            scale: lift,
            child: CardImage(asset: cardAsset(card, full: full), height: height),
          ),
        ),
      ),
    );
  }
}

/// A card's image at a height, with its rounded corners and shadow, and no highlight room.
class CardImage extends StatelessWidget {
  final String asset;
  final double height;

  /// Decode the image at the size it is drawn, not at its own (false for the zoomable view).
  final bool decodeAtSize;

  const CardImage({super.key, required this.asset, required this.height, this.decodeAtSize = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: height * cardAspect,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height * 0.012),
        boxShadow: [
          BoxShadow(
            color: const Color(0x33000000),
            blurRadius: height * 0.012,
            offset: Offset(0, height * 0.004),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        asset,
        // Decoded at the size it is shown: a 2x card decodes to 2.6 MB, a 4x one to 10.6 MB.
        cacheHeight: decodeAtSize
            ? (height * MediaQuery.devicePixelRatioOf(context)).ceil()
            : null,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
  }
}

/// The back of a card, in the same room as a [CardView] of the same height.
class CardBack extends StatelessWidget {
  final double height;
  final Look look;

  const CardBack({super.key, required this.height, required this.look});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.all(CardView.margin(height)),
        child: CardImage(asset: 'assets/cards/half/cardback.webp', height: height),
      );
}

class _MotionPainter extends CustomPainter {
  final Motion motion;
  final Look look;
  final double margin;
  final double pulse;

  _MotionPainter(this.motion, this.look, this.margin, this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    if (motion == Motion.still) return;
    final stroke = margin * 0.2 * (1 + 0.6 * pulse);
    final paint = Paint()
      ..color = look.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final card = Offset.zero & size;
    // The inner line sits just off the card; the second, for 雙動, outside it.
    final rings = motion == Motion.dong ? [0.45] : [0.45, 0.85];
    for (final at in rings) {
      final inset = margin * (1 - at);
      final r = card.deflate(inset);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(margin * at * 0.8)), paint);
    }
  }

  @override
  bool shouldRepaint(_MotionPainter old) =>
      old.motion != motion || old.look != look || old.pulse != pulse;
}
