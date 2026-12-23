/// The coin cast, and the left card and hidden trit it derives (PROOF.md §1).
///
/// A port of `engine/src/tarot_ching/cast.py`, which is the spec. A cast is 18 ordered coins:
/// line 1's three coins first, line 6's last. Read as an 18-bit number with heads = 1 and line 1's
/// first coin as the highest bit, it gives H in 0..262,143.
///
/// 262,144 = 66 · 3,971 + 58, so the first 262,086 values give (L, t) = (H mod 22, ⌊H/22⌋ mod 3),
/// exactly uniform over 22 × 3. The 58 values above that are not recast: the hexagram stands, and
/// steering tosses (three coins tossed once more, read the same way, 0..7) extend the leftover
/// until it lands in a whole number of 66-blocks. See the Python module for the full account.
library;

import 'hexagram.dart';

const int nCoins = 18;
const int space = 1 << nCoins; // 262,144
const int cells = 66; // 22 left cards × 3 trits
const int accept = space - space % cells; // 262,086

/// Read ordered coins as a binary number, the first coin highest, heads = 1.
int coinsValue(Iterable<bool> coins) => coins.fold(0, (v, c) => v * 2 + (c ? 1 : 0));

List<bool> valueCoins(int value, int n) =>
    [for (var i = 0; i < n; i++) (value >> (n - 1 - i)) & 1 == 1];

class Cast {
  /// 18 coins, line 1's three first.
  final List<bool> coins;

  Cast(List<bool> coins) : coins = List.unmodifiable(coins) {
    if (coins.length != nCoins) {
      throw ArgumentError('a cast is $nCoins coins, got ${coins.length}');
    }
  }

  factory Cast.fromValue(int h) {
    if (h < 0 || h >= space) throw ArgumentError('H must be in 0..${space - 1}, got $h');
    return Cast(valueCoins(h, nCoins));
  }

  int get h => coinsValue(coins);

  List<Line> get lines => [for (var i = 0; i < 6; i++) Line(coins.sublist(3 * i, 3 * i + 3))];

  Hexagram get primary => Hexagram([for (final line in lines) line.polarity]);

  /// The relating hexagram, or null when no line moves.
  Hexagram? get outcome {
    final ls = lines;
    if (!ls.any((line) => line.moving)) return null;
    return Hexagram([for (final line in ls) line.outcomePolarity]);
  }

  bool get needsSteering => h >= accept;
}

class Left {
  /// L, the left card's major index.
  final int left;

  /// t, hidden: picks the right card among the three the middle card allows.
  final int trit;

  /// How many steering tosses it took (0 for almost every cast).
  final int steeringUsed;

  const Left({required this.left, required this.trit, required this.steeringUsed});

  @override
  bool operator ==(Object other) =>
      other is Left &&
      other.left == left &&
      other.trit == trit &&
      other.steeringUsed == steeringUsed;

  @override
  int get hashCode => Object.hash(left, trit, steeringUsed);
}

/// The cast and the steering tosses given so far don't settle the left card yet.
class NeedsSteering implements Exception {
  final String message;
  const NeedsSteering(this.message);

  @override
  String toString() => 'NeedsSteering: $message';
}

/// Derive (L, t) from H, using steering tosses (each 0..7) only if H needs them.
///
/// Throws [NeedsSteering] if more tosses are needed, and [ArgumentError] if more were given than
/// used.
Left deriveLeft(int h, [List<int> steering = const []]) {
  var value = h, size = space, used = 0;
  while (true) {
    final whole = size - size % cells;
    if (value < whole) {
      if (used < steering.length) {
        throw ArgumentError('${steering.length} steering tosses given, only $used needed');
      }
      return Left(left: value % 22, trit: (value ~/ 22) % 3, steeringUsed: used);
    }
    if (used == steering.length) throw NeedsSteering('this cast needs steering toss ${used + 1}');
    final toss = steering[used];
    if (toss < 0 || toss >= 8) {
      throw ArgumentError('a steering toss is three coins, 0..7; got $toss');
    }
    value = (value - whole) * 8 + toss;
    size = (size - whole) * 8;
    used += 1;
  }
}
