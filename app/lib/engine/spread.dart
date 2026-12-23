/// The spread: left card from the cast, middle card drawn, right card derived (PROOF.md §3), and
/// the cards the moving lines put in motion.
///
/// A port of `engine/src/tarot_ching/spread.py`, which is the spec. The cast and the middle card
/// are the user's own when they can be ([Source.physical]); whatever they don't do is simulated
/// ([Source.simulated]). Steering tosses are never the user's: the calculator always makes them.
///
/// Once the left and middle cards are seen, the right card is one of exactly three, and the hidden
/// trit picks which ([rightOptions]). A moving line marks the card its set of lines maps to
/// (lines 1-2 the left, 3-4 the middle, 5-6 the right) as 動 dòng, or 雙動 shuāngdòng when both
/// lines of the set move.
library;

import 'dart:math';

import 'cards.dart';
import 'cast.dart';
import 'hexagram.dart';

/// The version of the Python engine this port follows (`engine/pyproject.toml`); the journal
/// stores it with each reading.
const String specVersion = '0.1.0';

const List<String> positions = ['left', 'middle', 'right'];
const List<String> powers = ['earth', 'human', 'heaven']; // line sets 1-2, 3-4, 5-6

enum Source { physical, simulated }

enum Motion {
  still,

  /// 動 dòng: one line of the card's set moves.
  dong,

  /// 雙動 shuāngdòng: both lines of the set move.
  shuangdong,
}

/// Δ in 1..21: the right card is (L + Δ) mod 22.
int offset(Card middle, int left, int trit) {
  if (!middle.isMajor) return (middle.index + 7 * trit) % 21 + 1;
  if (middle.index == left) throw ArgumentError("the middle card can't be the left card");
  final d = (middle.index - left) % 22;
  return (4 * d - 3 + 3 * trit) % 21 + 1;
}

int rightCard(int left, int trit, Card middle) => (left + offset(middle, left, trit)) % 22;

/// The three right cards the left and middle cards allow, for trit 0, 1 and 2.
List<int> rightOptions(int left, Card middle) =>
    [for (var t = 0; t < 3; t++) rightCard(left, t, middle)];

/// Each card's motion, left to right: how many lines of its set move.
List<Motion> motionOf(Cast cast) {
  final lines = cast.lines;
  return [
    for (var p = 0; p < 3; p++)
      Motion.values[(lines[2 * p].moving ? 1 : 0) + (lines[2 * p + 1].moving ? 1 : 0)],
  ];
}

/// The 77 cards the middle card is drawn from.
List<Card> remainingDeck(int left) => [for (final c in deck) if (c != major(left)) c];

class Reading {
  final Cast cast;
  final List<int> steering;
  final Left derived;
  final Card middle;
  final Card right;
  final Source castSource;
  final Source middleSource;
  final List<Motion> motion;

  Reading(this.cast, List<int> steering, this.derived, this.middle, this.right,
      {this.castSource = Source.physical, this.middleSource = Source.physical})
      : steering = List.unmodifiable(steering),
        motion = List.unmodifiable(motionOf(cast));

  Card get left => major(derived.left);
  Hexagram get primary => cast.primary;
  Hexagram? get outcome => cast.outcome;
  List<int> get rightOptionsSeen => rightOptions(derived.left, middle);

  /// The same dictionary as the Python `Reading.to_dict`.
  Map<String, Object?> toJson() {
    Map<String, Object?>? hexagram(Hexagram? h) => h == null
        ? null
        : {
            'number': h.number,
            'character': h.character,
            'pinyin': h.pinyin,
            'upper': h.upper.pinyin,
            'lower': h.lower.pinyin,
          };
    Map<String, Object?> card(Card c) => {'id': c.id, 'label': c.label};
    return {
      'sources': {'cast': castSource.name, 'middle': middleSource.name},
      'coins': cast.coins.map((c) => c ? 'H' : 'T').join(),
      'h': cast.h,
      'steering': steering,
      'lines': [for (final line in cast.lines) line.value],
      'primary': hexagram(primary),
      'outcome': hexagram(outcome),
      'trit': derived.trit,
      'cards': {'left': card(left), 'middle': card(middle), 'right': card(right)},
      'right_options': [for (final r in rightOptionsSeen) major(r).id],
      'motion': {for (var i = 0; i < 3; i++) positions[i]: motion[i].name},
    };
  }
}

/// A reading from a given cast, middle card and steering tosses. Throws [NeedsSteering] if the
/// cast needs a steering toss that wasn't given; [newReading] makes them itself.
Reading makeReading(Cast cast, Card middle,
    {List<int> steering = const [],
    Source castSource = Source.physical,
    Source middleSource = Source.physical}) {
  final derived = deriveLeft(cast.h, steering);
  if (middle == major(derived.left)) {
    throw ArgumentError("the middle card can't be the left card, ${middle.label}: "
        'take the left card out of the deck before drawing');
  }
  final right = major(rightCard(derived.left, derived.trit, middle));
  return Reading(cast, steering, derived, middle, right,
      castSource: castSource, middleSource: middleSource);
}

List<bool> tossCoins(int n, Random rng) => [for (var i = 0; i < n; i++) rng.nextBool()];

/// The steering tosses a cast needs, made by the calculator: none for almost every cast.
List<int> steer(int h, Random rng) {
  final tosses = <int>[];
  while (true) {
    try {
      deriveLeft(h, tosses);
      return tosses;
    } on NeedsSteering {
      tosses.add(rng.nextInt(8));
    }
  }
}

/// The left card and trit of a cast, with the steering tosses it took. Pass those tosses on to
/// [newReading] so the reading keeps this left card.
(Left, List<int>) leftOf(Cast cast, [Random? rng]) {
  final tosses = steer(cast.h, rng ?? Random.secure());
  return (deriveLeft(cast.h, tosses), tosses);
}

/// A reading from the user's own cast and middle card, simulating whichever isn't given.
///
/// The steering tosses are always the calculator's: pass [steering] only to reuse the ones
/// [leftOf] already made for this cast. [castSource] marks a given cast that was simulated
/// earlier.
Reading newReading(
    {Cast? cast, Card? middle, Random? rng, List<int>? steering, Source? castSource}) {
  rng ??= Random.secure();
  castSource ??= cast != null ? Source.physical : Source.simulated;
  final middleSource = middle != null ? Source.physical : Source.simulated;
  cast ??= Cast(tossCoins(nCoins, rng));
  final tosses = steering ?? steer(cast.h, rng);
  final derived = deriveLeft(cast.h, tosses);
  if (middle == null) {
    final pool = remainingDeck(derived.left);
    middle = pool[rng.nextInt(pool.length)];
  }
  return makeReading(cast, middle,
      steering: tosses, castSource: castSource, middleSource: middleSource);
}
