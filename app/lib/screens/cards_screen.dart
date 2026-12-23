/// The cards: the deck in five tabs (the browser from Home, and the draw's picker), and a card full
/// size, the 4x art, with zoom.
library;

import 'package:material_ui/material_ui.dart' hide Card;

import '../engine/engine.dart';
import '../text.dart' as text;
import '../ui/card_view.dart';
import '../ui/look.dart';

/// The tabs' cards, in the deck's own order: the majors, Bâtons, Coupes, Deniers, Épées
/// (the canonical suit order puts Épées before Deniers); `without` is left out (the picker's left
/// card).
List<List<Card>> deckGroups({Card? without}) {
  List<Card> keep(Iterable<Card> cards) => [for (final c in cards) if (c != without) c];
  List<Card> suit(int s) => keep([for (var r = 0; r < 14; r++) minor(s * 14 + r)]);
  return [
    keep([for (var i = 0; i < nMajors; i++) major(i)]),
    suit(0),
    suit(1),
    suit(3),
    suit(2),
  ];
}

/// Five tabs, each a grid of cards with their printed labels; a tap calls [onTap] with the card,
/// its tab's cards and where it is among them.
class CardTabs extends StatelessWidget {
  final String title;
  final List<List<Card>> groups;
  final void Function(BuildContext context, Card card, List<Card> group, int index) onTap;

  /// What TalkBack says a tap does, after the card's name.
  final String? tapHint;

  const CardTabs(
      {super.key, required this.title, required this.groups, required this.onTap, this.tapHint});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final wide = isWide(MediaQuery.sizeOf(context));
    final label = TextStyle(fontSize: wide ? 12 : 10.5, color: look.faint, height: 1.2);
    return DefaultTabController(
      length: groups.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          toolbarHeight: wide ? 56 : 44,
          bottom: TabBar(
            isScrollable: !wide,
            tabAlignment: wide ? TabAlignment.fill : TabAlignment.start,
            labelColor: look.ink,
            unselectedLabelColor: look.faint,
            indicatorColor: look.ink,
            tabs: [for (final t in text.pickerTabs) Tab(text: t, height: wide ? 46 : 38)],
          ),
        ),
        body: SafeArea(
          top: false,
          child: TabBarView(
            children: [
              for (final cards in groups)
                LayoutBuilder(builder: (context, box) {
                  final columns = (box.maxWidth / (wide ? 130 : 104)).floor().clamp(4, 12);
                  final cell = (box.maxWidth - 16) / columns;
                  final cardHeight = (cell - 8) / cardAspect;
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 10, 8, 16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      // Room for two lines of label at the system's text size.
                      mainAxisExtent: cardHeight +
                          16 +
                          2 * 1.2 * MediaQuery.textScalerOf(context).scale(label.fontSize!),
                    ),
                    itemCount: cards.length,
                    itemBuilder: (context, i) {
                      final card = cards[i];
                      void tap() => onTap(context, card, cards, i);
                      return Semantics(
                        button: true,
                        label: card.spokenLabel,
                        onTapHint: tapHint,
                        onTap: tap,
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: tap,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Column(children: [
                              CardImage(asset: cardAsset(card), height: cardHeight - 4),
                              const SizedBox(height: 4),
                              Text(card.label,
                                  style: label,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                            ]),
                          ),
                        ),
                      );
                    },
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card browser, from Home: all 78, and a tap opens one full size, where a swipe goes on
/// through its tab.
class CardsScreen extends StatelessWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context) => CardTabs(
        title: text.cardsTitle,
        groups: deckGroups(),
        tapHint: text.seeFullSize,
        onTap: (context, card, group, i) => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => FullCardScreen(cards: group, index: i),
        )),
      );
}

/// A card full size, the 4x art, with zoom. Given several cards, a swipe (or the arrows at the
/// sides) goes from one to the next; while a card is zoomed in, a drag pans it instead.
class FullCardScreen extends StatefulWidget {
  final List<Card> cards;
  final int index;

  const FullCardScreen({super.key, required this.cards, this.index = 0});

  FullCardScreen.one(Card card, {super.key})
      : cards = [card],
        index = 0;

  @override
  State<FullCardScreen> createState() => _FullCardScreenState();
}

class _FullCardScreenState extends State<FullCardScreen> {
  late final PageController _pages = PageController(initialPage: widget.index);
  late int _at = widget.index;
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int to) => _pages.animateToPage(to,
      duration: MediaQuery.disableAnimationsOf(context)
          ? const Duration(milliseconds: 1)
          : const Duration(milliseconds: 280),
      curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final cards = widget.cards;
    final several = cards.length > 1;
    return Scaffold(
      body: SafeArea(
        child: Stack(children: [
          LayoutBuilder(
            builder: (context, box) => PageView.builder(
              controller: _pages,
              physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
              itemCount: cards.length,
              onPageChanged: (i) => setState(() {
                _at = i;
                _zoomed = false;
              }),
              itemBuilder: (context, i) => _ZoomableCard(
                key: ValueKey(cards[i]),
                card: cards[i],
                height: box.maxHeight * 0.96,
                onZoom: (z) {
                  if (z != _zoomed) setState(() => _zoomed = z);
                },
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 8,
            child: IconButton(
              icon: const Icon(Icons.close),
              tooltip: text.closeFullSize,
              color: look.ink,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          if (several && _at > 0)
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: IconButton(
                  icon: const Icon(Icons.chevron_left),
                  iconSize: 32,
                  tooltip: text.previousCard,
                  color: look.ink,
                  onPressed: () => _go(_at - 1),
                ),
              ),
            ),
          if (several && _at < cards.length - 1)
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: IconButton(
                  icon: const Icon(Icons.chevron_right),
                  iconSize: 32,
                  tooltip: text.nextCard,
                  color: look.ink,
                  onPressed: () => _go(_at + 1),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// One card at full size in its own zoom; it tells the page whether it is zoomed in.
class _ZoomableCard extends StatefulWidget {
  final Card card;
  final double height;
  final ValueChanged<bool> onZoom;

  const _ZoomableCard(
      {super.key, required this.card, required this.height, required this.onZoom});

  @override
  State<_ZoomableCard> createState() => _ZoomableCardState();
}

class _ZoomableCardState extends State<_ZoomableCard> {
  final _zoom = TransformationController();

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() => widget.onZoom(_zoom.value.getMaxScaleOnAxis() > 1.01));
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InteractiveViewer(
        transformationController: _zoom,
        maxScale: 5,
        child: Center(
          child: Semantics(
            label: widget.card.spokenLabel,
            child: CardImage(
              asset: cardAsset(widget.card, full: true),
              height: widget.height,
              decodeAtSize: false,
            ),
          ),
        ),
      );
}
