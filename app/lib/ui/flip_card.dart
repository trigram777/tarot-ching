/// A card that turns over: its back first, then, after a moment, its
/// face.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../engine/engine.dart';
import 'card_view.dart';
import 'look.dart';

class FlipCard extends StatefulWidget {
  final Card card;
  final double height;
  final Look look;

  /// The face, once turned: by default the card alone, at [height].
  final Widget? face;

  /// How long the back shows before the card turns.
  final Duration wait;

  const FlipCard({
    super.key,
    required this.card,
    required this.height,
    required this.look,
    this.face,
    this.wait = const Duration(milliseconds: 450),
  });

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard> with SingleTickerProviderStateMixin {
  static const _turning = Duration(milliseconds: 700);

  // The wait and the turn as one animation, so no timer is left behind.
  late final AnimationController _turn =
      AnimationController(vsync: this, duration: widget.wait + _turning)..forward();
  late final double _start = widget.wait.inMicroseconds / (widget.wait + _turning).inMicroseconds;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // With the system's "remove animations" on, the card is face up at once.
    if (MediaQuery.disableAnimationsOf(context)) _turn.value = 1;
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _turn,
      builder: (context, _) {
        final t = Interval(_start, 1, curve: Curves.easeInOut).transform(_turn.value);
        final face = t >= 0.5;
        final angle = face ? (1 - t) * math.pi : t * math.pi;
        final turned = Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: face
                ? widget.face ??
                    CardView(card: widget.card, look: widget.look, height: widget.height)
                : CardBack(look: widget.look, height: widget.height),
        );
        // Face up, the face speaks for itself.
        return face ? turned : Semantics(label: 'A card, face down', child: turned);
      },
    );
  }
}
