/// The spread: the three cards, the primary hexagram and the
/// outcome beside it when lines move, the highlights of the cards in motion, and the link between
/// a card and its set of lines: tapping one pulses the other. A selected card opens full size.
library;

import 'package:material_ui/material_ui.dart' hide Card;

import '../engine/engine.dart';
import '../journal.dart';
import '../text.dart' as text;
import '../ui/card_view.dart';
import '../ui/flip_card.dart';
import '../ui/hexagram_view.dart';
import '../ui/look.dart';
import '../ui/math_panel.dart';
import 'cards_screen.dart';
import 'common.dart';

class SpreadScreen extends StatefulWidget {
  final Reading reading;

  /// Just drawn: the right card turns over, after the middle one if its draw was simulated.
  final bool reveal;

  /// The journal's entry for this reading, whose question and notes it shows.
  final String? entryId;

  /// Opened from the journal: it can be deleted there.
  final VoidCallback? onDelete;

  /// Beside the journal's list on a tablet: no way out of its own, and the math on its own
  /// screen.
  final bool embedded;

  const SpreadScreen({
    super.key,
    required this.reading,
    this.reveal = false,
    this.entryId,
    this.onDelete,
    this.embedded = false,
  });

  @override
  State<SpreadScreen> createState() => _SpreadScreenState();
}

class _SpreadScreenState extends State<SpreadScreen> with SingleTickerProviderStateMixin {
  int? _selected;

  /// On a tablet, the math open beside the spread: closed until asked for.
  bool _mathOpen = false;

  /// One swell of the pulse; a tap plays three.
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  Reading get r => widget.reading;

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _select(int i) {
    setState(() => _selected = i);
    _pulse
        .repeat(reverse: true, count: 6)
        .orCancel
        .then((_) => mounted ? _pulse.value = 0 : null, onError: (_) {});
  }

  void _tapCard(int i) {
    if (_selected == i) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => FullCardScreen.one([r.left, r.middle, r.right][i]),
      ));
    } else {
      _select(i);
    }
  }

  /// How far the pulse has swelled; with the system's "remove animations" on, a steady
  /// thickening while a card is selected.
  double get _swell => MediaQuery.disableAnimationsOf(context)
      ? 1
      : Curves.easeInOut.transform(_pulse.value);

  Widget _hexagrams(Look look, double width) {
    final values = [for (final l in r.cast.lines) l.value];
    // Shrunk to fit its column when large text leaves it less room.
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HexagramView(
            values: values,
            look: look,
            width: width,
            pulseSet: _selected,
            pulse: _selected == null ? 0 : _swell,
            onTapSet: _select,
          ),
          if (r.outcome != null) ...[
            Padding(
              padding: EdgeInsets.only(top: width * 0.42, left: 2, right: width * 0.14),
              child: CustomPaint(
                  size: Size(width * 0.34, width * 0.2), painter: ArrowPainter(look.faint)),
            ),
            HexagramView(
              values: HexagramView.outcomeValues(values),
              static: true,
              look: look,
              width: width,
              pulseSet: _selected,
              pulse: _selected == null ? 0 : _swell,
              onTapSet: _select,
            ),
          ],
        ],
      ),
      ),
    );
  }

  Widget _card(int i, double height, Look look) {
    final card = [r.left, r.middle, r.right][i];
    final face = AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) => CardView(
        card: card,
        motion: r.motion[i],
        height: height,
        look: look,
        selected: _selected == i,
        pulse: _selected == i ? _swell : 0,
      ),
    );
    final simulatedMiddle = r.middleSource == Source.simulated;
    final turns = widget.reveal && (i == 2 || (i == 1 && simulatedMiddle));
    return Semantics(
      button: true,
      onTapHint: _selected == i ? text.seeFullSize : 'show its lines',
      child: GestureDetector(
        onTap: () => _tapCard(i),
        child: turns
            ? FlipCard(
                card: card,
                height: height,
                look: look,
                face: face,
                wait: Duration(milliseconds: i == 1 ? 300 : (simulatedMiddle ? 1100 : 400)),
              )
            : face,
      ),
    );
  }

  Widget _cards(Look look) => LayoutBuilder(builder: (context, box) {
        // Three cards with their highlight room, as tall as fits.
        final byHeight = box.maxHeight / (1 + 2 * 0.045);
        final byWidth = (box.maxWidth / 3 - 8) / (cardAspect + 2 * 0.045);
        final height = byHeight < byWidth ? byHeight : byWidth;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [for (var i = 0; i < 3; i++) _card(i, height, look)],
        );
      });

  void _home() => Navigator.of(context).popUntil((route) => route.isFirst);

  void _showMath() => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => MathScreen(reading: r),
      ));

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final wide = isWide(MediaQuery.sizeOf(context));
    final hint = Text(text.spreadHint,
        style: TextStyle(color: look.faint, fontSize: wide ? 14 : 12.5, height: 1.35));
    final close = IconButton(
      icon: const Icon(Icons.close),
      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
      color: look.ink,
      onPressed: widget.onDelete != null ? () => Navigator.of(context).pop() : _home,
    );
    final delete = widget.onDelete == null
        ? null
        : IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: text.deleteReading,
            color: look.ink,
            onPressed: widget.onDelete,
          );
    final notes = widget.entryId == null ? null : NotesBlock(entryId: widget.entryId!);
    // Beside the spread on a tablet, else on its own screen.
    final mathBeside = wide && !widget.embedded;
    final mathButton = TextButton(
      onPressed: mathBeside ? () => setState(() => _mathOpen = !_mathOpen) : _showMath,
      style: TextButton.styleFrom(foregroundColor: look.ink),
      child: Text(mathBeside && _mathOpen ? text.hideMath : text.showMath),
    );

    if (widget.embedded) {
      // Beside the journal's list: the hexagrams above the cards, the notes and the math to
      // their right.
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _hexagrams(look, 72),
              const SizedBox(width: 32),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [?notes, mathButton],
                ),
              ),
              ?delete,
            ],
          ),
          const SizedBox(height: 8),
          Expanded(child: _cards(look)),
          const SizedBox(height: 6),
          hint,
        ]),
      );
    }

    if (wide) {
      // A tablet: the hexagrams above the cards, the notes and the math's button to their right.
      // The math opens beside it all, and until then the cards have the whole width.
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Equal sides, so the hexagrams stay centred over the cards.
                        Expanded(
                          flex: 3,
                          child: Align(alignment: Alignment.topLeft, child: close),
                        ),
                        Flexible(flex: 4, child: _hexagrams(look, 84)),
                        Expanded(
                          flex: 3,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [?notes, mathButton],
                                  ),
                                ),
                              ),
                              ?delete,
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(child: _cards(look)),
                    const SizedBox(height: 8),
                    hint,
                  ]),
                ),
                if (_mathOpen) ...[
                  const SizedBox(width: 20),
                  SizedBox(width: 340, child: MathPanel(reading: r, look: look)),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final side = LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [close, const Spacer(), ?delete]),
                const Spacer(),
                Padding(padding: const EdgeInsets.only(left: 8), child: _hexagrams(look, 62)),
                const Spacer(),
                if (notes != null)
                  Padding(padding: const EdgeInsets.only(left: 8), child: notes),
                mathButton,
                // Last, so that with large text it is the hint that runs off, never a control.
                Padding(padding: const EdgeInsets.fromLTRB(8, 4, 0, 0), child: hint),
              ],
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 228, child: side),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: _cards(look),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A reading's question, if it has one, and its notes, which open to be written.
class NotesBlock extends StatelessWidget {
  final String entryId;

  const NotesBlock({super.key, required this.entryId});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final entry = JournalScope.of(context).byId(entryId);
    if (entry == null) return const SizedBox();
    final small = TextStyle(color: look.faint, fontSize: 13, height: 1.35);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (entry.question.isNotEmpty)
          Text('“${entry.question}”',
              style: small.copyWith(fontStyle: FontStyle.italic),
              maxLines: 3,
              overflow: TextOverflow.ellipsis),
        if (entry.notes.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(entry.notes, style: small, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
        TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => NotesScreen(entryId: entryId),
          )),
          style: TextButton.styleFrom(foregroundColor: look.ink),
          child: Text(entry.notes.isEmpty ? text.addNotes : text.editNotes),
        ),
      ],
    );
  }
}

/// The notes of a reading, in the user's own words: the app suggests nothing. They are kept
/// when the screen is left.
class NotesScreen extends StatefulWidget {
  final String entryId;

  const NotesScreen({super.key, required this.entryId});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  late final Journal _journal = JournalScope.read(context);
  late final Entry? _entry = _journal.byId(widget.entryId);
  late final _notes = TextEditingController(text: _entry?.notes ?? '');

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _keep() {
    final notes = _notes.text.trimRight();
    if (_entry != null && notes != _entry.notes) _journal.setNotes(widget.entryId, notes);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final question = _entry?.question ?? '';
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _keep();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(text.notes),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(foregroundColor: look.ink),
              child: const Text(text.done),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (question.isNotEmpty) ...[
                  ConstrainedBox(
                    constraints:
                        BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.22),
                    child: SingleChildScrollView(
                      child: Text('“$question”',
                          style: TextStyle(color: look.faint, fontStyle: FontStyle.italic)),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Expanded(
                  child: TextField(
                    controller: _notes,
                    autofocus: _notes.text.isEmpty,
                    expands: true,
                    maxLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(border: OutlineInputBorder()),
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

/// "Show the math" on a phone, on its own screen.
class MathScreen extends StatelessWidget {
  final Reading reading;

  const MathScreen({super.key, required this.reading});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Scaffold(
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(padding: EdgeInsets.all(8), child: BackArrow()),
            // A measure that reads easily, not the phone's whole width.
            Expanded(
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: MathPanel(reading: reading, look: look, rule: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The primary → outcome arrow, drawn: the Latin serif has no arrow glyph.
class ArrowPainter extends CustomPainter {
  final Color color;
  ArrowPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height * 0.12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final y = size.height / 2;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    canvas.drawPath(
        Path()
          ..moveTo(size.width - size.height * 0.45, y - size.height * 0.4)
          ..lineTo(size.width, y)
          ..lineTo(size.width - size.height * 0.45, y + size.height * 0.4),
        paint);
  }

  @override
  bool shouldRepaint(ArrowPainter old) => old.color != color;
}
