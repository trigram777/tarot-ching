/// "Show the math": how the cast became the three cards, a step at a time, each with a sentence
/// in plain words.
library;

import 'package:material_ui/material_ui.dart' hide Card;

import '../engine/engine.dart';
import '../text.dart' as text;
import 'look.dart';

/// One steering toss as the math view shows it: the value carried in, the toss, the value out.
class SteeringStep {
  /// The values at or above this one couldn't be shared evenly, so they carried on.
  final int whole;
  final int before;
  final int toss;
  final int after;

  const SteeringStep(this.whole, this.before, this.toss, this.after);
}

/// The steering tosses of a reading, step by step, as `deriveLeft` makes them (`cast.dart`).
List<SteeringStep> steeringSteps(int h, List<int> steering) {
  final steps = <SteeringStep>[];
  var value = h, size = space;
  for (final toss in steering) {
    final whole = size - size % cells;
    final after = (value - whole) * 8 + toss;
    steps.add(SteeringStep(whole, value, toss, after));
    value = after;
    size = (size - whole) * 8;
  }
  return steps;
}

String thousands(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

String _bits(int value, int n) => value.toRadixString(2).padLeft(n, '0');

class MathPanel extends StatelessWidget {
  final Reading reading;
  final Look look;

  /// A rule down the left, where the panel sits beside the spread.
  final bool rule;

  const MathPanel({super.key, required this.reading, required this.look, this.rule = true});

  @override
  Widget build(BuildContext context) {
    final r = reading;
    final h = r.cast.h;
    final bits = r.cast.coins.map((c) => c ? '1' : '0').join();
    final groups = [for (var i = 0; i < 18; i += 3) bits.substring(i, i + 3)].join(' ');
    final l = r.derived.left, t = r.derived.trit;
    final m = r.middle;
    final delta = offset(m, l, t);
    final steps = steeringSteps(h, r.steering);
    final hName = steps.isEmpty ? 'H' : 'H${steps.length + 1}';

    final body = TextStyle(fontSize: 13.5, color: look.ink, height: 1.45);
    final math = body.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final note = TextStyle(fontSize: 12.5, color: look.faint, height: 1.4);

    Widget step(String head, List<InlineSpan> lines, String words, [String? spokenWords]) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(head, style: body.copyWith(fontWeight: FontWeight.w600)),
            for (final line in lines) Text.rich(line, style: math),
            const SizedBox(height: 2),
            Text(words, semanticsLabel: spokenWords, style: note),
          ]),
        );
    // A line with a card's label in it gives a screen reader the label's spoken form as well.
    InlineSpan plain(String s, [String? spoken]) => TextSpan(text: s, semanticsLabel: spoken);

    String motionOf(int i) => switch (r.motion[i]) {
          Motion.still => text.still,
          Motion.dong => text.dongLabel,
          Motion.shuangdong => text.shuangdongLabel,
        };
    InlineSpan motionLine(int i) {
      final card = [r.left, r.middle, r.right][i];
      final moving = [
        for (final n in [2 * i, 2 * i + 1])
          if (r.cast.lines[n].moving) '${n + 1}'
      ];
      return TextSpan(children: [
        TextSpan(
            text: '${text.mathLines(2 * i + 1)}, ${card.label}: ',
            semanticsLabel: '${text.mathLines(2 * i + 1)}, ${card.spokenLabel}: '),
        TextSpan(
            text: motionOf(i),
            style: r.motion[i] == Motion.still ? null : look.han(13.5).copyWith(height: 1.45)),
        if (moving.isNotEmpty) TextSpan(text: ' (${text.mathMoving(moving)})'),
      ]);
    }

    final values = [for (final line in r.cast.lines) line.value];
    final options = r.rightOptionsSeen;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
      decoration: rule
          ? BoxDecoration(
              border: Border(left: BorderSide(color: look.faint.withValues(alpha: 0.4))))
          : null,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Text(text.mathTitle, style: TextStyle(fontSize: 18, color: look.ink)),
          const SizedBox(height: 10),
          step(text.mathCastHead, [plain(groups), plain('H = ${thousands(h)}')], text.mathCast),
          step(text.mathLinesHead, [plain(values.join(' '))], text.mathLinesWords),
          if (steps.isNotEmpty)
            step(
              text.mathSteeringHead,
              [
                for (final (i, s) in steps.indexed)
                  plain('${i == 0 ? 'H' : 'H${i + 1}'} − ${thousands(s.whole)} = '
                      '${thousands(s.before - s.whole)}; '
                      '${text.mathToss(i + 1)} ${_bits(s.toss, 3)} = ${s.toss}; '
                      'H${i + 2} = ${thousands(s.before - s.whole)}·8 + ${s.toss} = '
                      '${thousands(s.after)}'),
              ],
              '${text.mathSteering(steps.length)} ${text.steering}',
            ),
          step(
              text.mathLeftHead,
              [
                plain('L = $hName mod 22 = $l: ${r.left.label}',
                    'L = $hName mod 22 = $l: ${r.left.spokenLabel}')
              ],
              text.mathLeft),
          step(text.mathTritHead, [plain('t = ($hName ÷ 22, rounded down) mod 3 = $t')],
              text.mathTrit),
          step(
            text.mathRightHead,
            [
              if (m.isMajor) ...[
                plain('d = (M − L) mod 22 = (${m.index} − $l) mod 22 = ${(m.index - l) % 22}'),
                plain('Δ = (4·d − 3 + 3·t) mod 21 + 1 = $delta'),
              ] else
                plain('Δ = (m + 7·t) mod 21 + 1 = (${m.index} + 7·$t) mod 21 + 1 = $delta'),
              plain(
                  'R = (L + Δ) mod 22 = ($l + $delta) mod 22 = ${r.right.index}: '
                      '${r.right.label}',
                  'R = (L + Δ) mod 22 = ($l + $delta) mod 22 = ${r.right.index}: '
                      '${r.right.spokenLabel}'),
            ],
            m.isMajor ? text.mathRightMajor(m.label) : text.mathRightMinor(m.label, m.index),
            m.isMajor ? text.mathRightMajor(m.spokenLabel) : null,
          ),
          step(
            text.mathThreeHead,
            [
              for (var k = 0; k < 3; k++)
                plain('t = $k: ${major(options[k]).label}${k == t ? ', ${text.mathPicked}' : ''}',
                    't = $k: ${major(options[k]).spokenLabel}${k == t ? ', ${text.mathPicked}' : ''}'),
            ],
            text.mathThree,
          ),
          step(text.mathMotionHead, [for (var i = 0; i < 3; i++) motionLine(i)], text.mathMotion),
          step(
            text.mathSourcesHead,
            [
              plain('${text.mathCastBy}: '
                  '${r.castSource == Source.physical ? text.physical : text.simulated}'),
              plain('${text.mathMiddleBy}: '
                  '${r.middleSource == Source.physical ? text.physical : text.simulated}'),
            ],
            text.mathSources,
          ),
        ],
      ),
    );
  }
}
