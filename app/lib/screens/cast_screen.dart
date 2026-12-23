/// The cast: the user's own coins entered a line at a time,
/// or a simulated cast built line by line; then the hexagram complete, any steering tosses made
/// silently, and the left card turned over. From there the cast is fixed.
library;

import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart' hide Card;

import '../engine/engine.dart';
import '../flow.dart';
import '../text.dart' as text;
import '../ui/flip_card.dart';
import '../ui/hexagram_view.dart';
import '../ui/look.dart';
import 'common.dart';

class CastScreen extends StatefulWidget {
  final Random rng;

  /// What to do once the left card is shown and the user goes on to the draw.
  final void Function(CastDone) onDone;

  /// For the mockups: lines already confirmed and the coins already set.
  @visibleForTesting
  final List<List<bool>> initialLines;
  @visibleForTesting
  final List<bool?>? initialCoins;

  const CastScreen({
    super.key,
    required this.rng,
    required this.onDone,
    this.initialLines = const [],
    this.initialCoins,
  });

  @override
  State<CastScreen> createState() => _CastScreenState();
}

enum _Phase { choose, physical, simulating, left }

class _CastScreenState extends State<CastScreen> {
  late _Phase _phase = widget.initialLines.isEmpty && widget.initialCoins == null
      ? _Phase.choose
      : _Phase.physical;
  late final List<List<bool>> _lines = [...widget.initialLines];
  late List<bool?> _coins = [...(widget.initialCoins ?? [null, null, null])];
  final _question = TextEditingController();
  CastDone? _done;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _question.dispose();
    super.dispose();
  }

  List<int> get _values => [for (final l in _lines) Line(l).value];
  bool get _ready => _coins.every((c) => c != null);

  void _tapCoin(int i) {
    if (_phase != _Phase.physical) return;
    setState(() => _coins[i] = _coins[i] == null ? true : !_coins[i]!);
  }

  void _confirm() {
    if (!_ready) return;
    setState(() {
      _lines.add([for (final c in _coins) c!]);
      _coins = [null, null, null];
    });
    if (_lines.length == 6) _finish(Source.physical);
  }

  void _undo() {
    if (_lines.isEmpty || _lines.length == 6) return;
    setState(() {
      _coins = [..._lines.removeLast()];
    });
  }

  /// A simulated cast, built line by line as a physical one is, quickly: each coin set in turn,
  /// then the line drawn.
  void _simulate() {
    final coins = tossCoins(nCoins, widget.rng);
    setState(() => _phase = _Phase.simulating);
    var step = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 110), (timer) {
      if (!mounted) return timer.cancel();
      final line = step ~/ 4, k = step % 4;
      setState(() {
        if (k < 3) {
          _coins[k] = coins[3 * line + k];
        } else {
          _lines.add(coins.sublist(3 * line, 3 * line + 3));
          _coins = [null, null, null];
        }
      });
      step++;
      if (step == 24) {
        timer.cancel();
        _finish(Source.simulated);
      }
    });
  }

  void _finish(Source source) {
    final cast = Cast([for (final l in _lines) ...l]);
    final (left, steering) = leftOf(cast, widget.rng);
    setState(() {
      _phase = _Phase.left;
      _done = CastDone(
        question: _question.text.trim(),
        cast: cast,
        castSource: source,
        steering: steering,
        left: left,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final wide = isWide(MediaQuery.sizeOf(context));
    final values = _values;
    final preview = _ready ? 6 + _coins.where((c) => c == true).length : null;

    final hexagram = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        HexagramView(
          values: values,
          pending: values.length < 6 ? preview : null,
          look: look,
          width: wide ? 120 : 84,
          caption: values.length == 6,
        ),
        if (values.length < 6) ...[
          const SizedBox(height: 14),
          Text(text.linesSoFar(values.length), style: TextStyle(color: look.faint)),
        ],
      ],
    );

    return LeaveGuard(
      guard: _phase != _Phase.choose,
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
                      child: SizedBox(width: wide ? 240 : 170, child: hexagram),
                    ),
                  ],
                ),
                SizedBox(width: wide ? 32 : 16),
                Expanded(
                  child: switch (_phase) {
                    _Phase.choose => _choose(look, wide),
                    _Phase.physical || _Phase.simulating => _entry(look, wide),
                    _Phase.left => _left(look, wide),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _choose(Look look, bool wide) {
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(text.castTitle, style: titleStyle(look, wide)),
              const SizedBox(height: 16),
              TextField(
                controller: _question,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: text.question,
                  border: const OutlineInputBorder(),
                  labelStyle: TextStyle(color: look.faint),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [
                  FilledButton(
                    onPressed: () => setState(() => _phase = _Phase.physical),
                    style: inkButton(look),
                    child: const Text(text.tossOwnCoins),
                  ),
                  OutlinedButton(
                    onPressed: _simulate,
                    style: outlineButton(look),
                    child: const Text(text.simulateCast),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entry(Look look, bool wide) {
    final simulating = _phase == _Phase.simulating;
    final n = _lines.length + 1;
    final body = TextStyle(color: look.faint, height: 1.4, fontSize: wide ? 16 : 14);
    final coin = wide ? 96.0 : 68.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(simulating ? text.simulating : text.lineN(n.clamp(1, 6)),
                    style: titleStyle(look, wide)),
                const SizedBox(height: 4),
                if (!simulating && _lines.isEmpty) ...[
                  Text(text.castHowTo, style: body),
                  const SizedBox(height: 6),
                ],
                if (!simulating) Text(text.castEnter, style: body),
              ],
            ),
          ),
        ),
        // The coins keep their place from line to line, whatever the text above them.
        SizedBox(height: wide ? 24 : 10),
        Wrap(
          spacing: wide ? 36 : 24,
          runSpacing: 12,
          children: [
            for (var i = 0; i < 3; i++)
              CoinButton(
                number: i + 1,
                value: _coins[i],
                size: coin,
                look: look,
                onTap: simulating ? null : () => _tapCoin(i),
              ),
          ],
        ),
        SizedBox(height: wide ? 32 : 10),
        // Side by side, Undo at the left; stacked, Confirm on top, when large text leaves no room.
        if (!simulating)
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            overflowAlignment: OverflowBarAlignment.end,
            overflowDirection: VerticalDirection.up,
            children: [
              if (_lines.isEmpty)
                const SizedBox()
              else
                TextButton(
                  onPressed: _undo,
                  style: TextButton.styleFrom(foregroundColor: look.ink),
                  child: Text(text.undoLine(_lines.length)),
                ),
              FilledButton(
                onPressed: _ready ? _confirm : null,
                style: inkButton(look),
                child: Text(text.confirmLine(n)),
              ),
            ],
          ),
      ],
    );
  }

  Widget _left(Look look, bool wide) {
    final done = _done!;
    return LayoutBuilder(builder: (context, box) {
      final height = (box.maxHeight / (1 + 2 * 0.045)).clamp(0.0, wide ? 520.0 : 360.0);
      return Row(
        children: [
          FlipCard(card: done.leftCard, height: height, look: look),
          SizedBox(width: wide ? 32 : 16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text.leftCardIs, style: TextStyle(color: look.faint)),
                  const SizedBox(height: 4),
                  Text(done.leftCard.label,
                      semanticsLabel: done.leftCard.spokenLabel, style: titleStyle(look, wide)),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => widget.onDone(done),
                    style: inkButton(look),
                    child: const Text(text.drawMiddle),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// A coin of the line being entered, numbered for the coin order: heads filled, tails outlined,
/// and unset at first, so each coin is a deliberate entry.
class CoinButton extends StatelessWidget {
  final int number;
  final bool? value;
  final double size;
  final Look look;
  final VoidCallback? onTap;

  const CoinButton({
    super.key,
    required this.number,
    required this.value,
    required this.size,
    required this.look,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = value;
    final filled = c == true;
    return Semantics(
      button: true,
      label: text.coinLabel(number, c),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? look.ink : look.paper,
              border: Border.all(
                  color: c == null ? look.faint.withValues(alpha: 0.6) : look.ink,
                  width: c == null ? 1.2 : 2),
            ),
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Text(c == null ? '' : (c ? text.heads : text.tails),
                    style: TextStyle(
                        fontSize: size * 0.19, color: filled ? look.paper : look.ink)),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text('$number', style: TextStyle(fontSize: size * 0.22, color: look.faint)),
        ]),
      ),
    );
  }
}
