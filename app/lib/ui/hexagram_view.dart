/// A hexagram drawn as its six lines, bottom up, with its number, character and pinyin.
///
/// Moving lines carry the hexagram's own notation: ○ beside an old yang line (9), × beside an
/// old yin line (6), and the moving lines and their marks drawn in gold. The outcome is drawn in
/// the ink, unmarked.
library;

import 'package:flutter/widgets.dart';

import '../engine/engine.dart';
import 'look.dart';

class HexagramView extends StatelessWidget {
  /// The line values bottom up, 6..9; fewer than six while a cast is being entered.
  final List<int> values;

  /// For an outcome hexagram: draw the polarities only, with no marks.
  final bool static;

  /// The width of a line; everything else scales from it.
  final double width;

  /// Show the number, character and pinyin under the lines (only once all six are cast).
  final bool caption;

  final Look look;

  /// While a cast is entered: the line the coins set now make, drawn faint until confirmed.
  final int? pending;

  /// The set of lines that pulses (0 lines 1-2, 1 lines 3-4, 2 lines 5-6), and how far the pulse
  /// has swelled, 0..1.
  final int? pulseSet;
  final double pulse;

  /// A tap on a set's lines, with the set (the spread: it selects the set's card).
  final void Function(int set)? onTapSet;

  const HexagramView({
    super.key,
    required this.values,
    required this.look,
    this.pending,
    this.static = false,
    this.width = 72,
    this.caption = true,
    this.pulseSet,
    this.pulse = 0,
    this.onTapSet,
  });

  /// The outcome hexagram of these line values: moving lines changed, nothing marked.
  static List<int> outcomeValues(List<int> values) =>
      [for (final v in values) v == 6 ? 7 : (v == 9 ? 8 : v)];

  Hexagram? get hexagram => values.length == 6
      ? Hexagram([for (final v in values) v.isOdd ? yang : yin])
      : null;

  @override
  Widget build(BuildContext context) {
    final h = hexagram;
    final markRoom = width * 0.32;
    return Semantics(
      label: h == null ? 'The hexagram so far, ${values.length} lines' : 'Hexagram ${h.number}, ${h.pinyin}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(children: [
            ExcludeSemantics(
              child: CustomPaint(
                size: Size(width + markRoom, width * 1.05),
                painter: _LinesPainter([...values, ?pending], pending != null, static, look,
                    width, markRoom, pulseSet, pulse),
              ),
            ),
            if (onTapSet != null)
              Positioned.fill(
                child: Column(children: [
                  // The sets from the top: lines 5-6, 3-4, 1-2.
                  for (final set in [2, 1, 0])
                    // A set is a third of the hexagram, under the 48 dp a control needs, so it is
                    // a shortcut for touch only: to a screen reader the cards are the buttons.
                    Expanded(
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onTapSet!(set),
                        ),
                      ),
                    ),
                ]),
              ),
          ]),
          if (caption && h != null) ...[
            SizedBox(height: width * 0.14),
            ExcludeSemantics(
              child: Padding(
                padding: EdgeInsets.only(right: markRoom),
                child: Column(children: [
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text: '${h.number} ',
                          style: TextStyle(fontSize: width * 0.2, color: look.ink)),
                      TextSpan(text: h.character, style: look.han(width * 0.24)),
                    ]),
                  ),
                  Text(h.pinyin,
                      style: TextStyle(fontSize: width * 0.18, color: look.faint, height: 1.3)),
                ]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  final List<int> values;
  final bool lastPending;
  final bool static;
  final Look look;
  final double width, markRoom;

  final int? pulseSet;
  final double pulse;

  _LinesPainter(this.values, this.lastPending, this.static, this.look, this.width,
      this.markRoom, this.pulseSet, this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final pitch = size.height / 6;
    final gap = width * 0.18;
    for (var i = 0; i < 6; i++) {
      final y = size.height - pitch * (i + 0.5);
      // A pulse swells the weight of its set's lines.
      final swell = pulseSet == i ~/ 2 ? 1 + 0.4 * pulse : 1.0;
      final weight = pitch * 0.52;
      final thick = weight * swell;
      if (i >= values.length) {
        // A line still to cast: a faint rule where it will go.
        canvas.drawLine(Offset(0, y), Offset(width, y),
            Paint()
              ..color = look.faint.withValues(alpha: 0.35)
              ..strokeWidth = 1);
        continue;
      }
      final v = values[i];
      final moving = !static && (v == 6 || v == 9);
      final base = moving ? look.gold : look.ink;
      final color = lastPending && i == values.length - 1 ? base.withValues(alpha: 0.3) : base;
      final paint = Paint()..color = color;
      final r = Rect.fromLTWH(0, y - thick / 2, width, thick);
      if (v.isOdd) {
        canvas.drawRect(r, paint);
      } else {
        canvas.drawRect(Rect.fromLTRB(r.left, r.top, (width - gap) / 2, r.bottom), paint);
        canvas.drawRect(Rect.fromLTRB((width + gap) / 2, r.top, r.right, r.bottom), paint);
      }
      if (moving) {
        final c = Offset(width + markRoom * 0.55, y);
        final m = weight * 0.62; // the mark keeps its size; its stroke swells
        final stroke = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = thick * 0.26
          ..strokeCap = StrokeCap.round;
        if (v == 9) {
          canvas.drawCircle(c, m, stroke);
        } else {
          canvas.drawLine(c + Offset(-m, -m), c + Offset(m, m), stroke);
          canvas.drawLine(c + Offset(-m, m), c + Offset(m, -m), stroke);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) =>
      old.values != values ||
      old.look != look ||
      old.pulseSet != pulseSet ||
      old.pulse != pulse ||
      old.width != width;
}
