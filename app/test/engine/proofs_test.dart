// The port's evenness, counted over every case as engine/tests/ count it, not only through the
// vectors' sample. Counts are exact integers: a steering path of k tosses out of `depth` weighs
// 8^(depth - k), so equal weights are equal probabilities.
import 'package:flutter_test/flutter_test.dart';
import 'package:tarot_ching/engine/engine.dart';

void main() {
  test('the rejection tail', () {
    expect(space, 262144);
    expect(accept, 262086);
    expect(accept, 66 * 3971);
  });

  test('all 262,144 values of H: accepted casts give (L, t) exactly uniform (PROOF.md §1)', () {
    final counts = List.filled(66, 0);
    for (var h = 0; h < accept; h++) {
      final d = deriveLeft(h);
      expect(d.steeringUsed, 0);
      if (d.left != h % 22 || d.trit != (h ~/ 22) % 3) fail('H = $h');
      counts[d.left * 3 + d.trit]++;
    }
    expect(counts.toSet(), {3971});
    for (var h = accept; h < space; h++) {
      final cast = Cast.fromValue(h);
      expect(cast.h, h);
      expect(cast.needsSteering, isTrue);
      expect([for (final l in cast.lines.take(4)) l.value], [9, 9, 9, 9]);
      expect(() => deriveLeft(h), throwsA(isA<NeedsSteering>()));
    }
  });

  for (final depth in [1, 2, 3, 4]) {
    test('steering keeps (L, t) exactly uniform, $depth tosses deep', () {
      final weight = List.filled(66, 0);
      var unresolved = 0;
      void walk(int h, List<int> prefix) {
        try {
          final d = deriveLeft(h, prefix);
          weight[d.left * 3 + d.trit] += 1 << (3 * (depth - prefix.length));
        } on NeedsSteering {
          if (prefix.length == depth) {
            unresolved += 1;
          } else {
            for (var toss = 0; toss < 8; toss++) {
              walk(h, [...prefix, toss]);
            }
          }
        }
      }

      for (var h = accept; h < space; h++) {
        walk(h, []);
      }
      expect(weight.toSet().length, 1);
      expect(weight.fold(0, (a, b) => a + b) + unresolved, 58 << (3 * depth));
    });
  }

  test('the right card: exactly 1 in 21 given L, and no major repeats (PROOF.md §3)', () {
    for (var left = 0; left < 22; left++) {
      final counts = List.filled(22, 0);
      for (var t = 0; t < 3; t++) {
        for (final middle in remainingDeck(left)) {
          final r = rightCard(left, t, middle);
          expect(r, isNot(left));
          if (middle.isMajor) expect(r, isNot(middle.index));
          counts[r]++;
        }
      }
      expect(counts[left], 0);
      expect({for (var r = 0; r < 22; r++) if (r != left) counts[r]}, {11}); // 3 · 77 / 21
    }
  });

  test('the left and middle cards allow exactly three right cards', () {
    for (var left = 0; left < 22; left++) {
      for (final middle in remainingDeck(left)) {
        expect(rightOptions(left, middle).toSet().length, 3);
      }
    }
  });

  test('a still spread has no outcome hexagram, and a moving one has', () {
    for (var h = 0; h < space; h += 37) {
      final cast = Cast.fromValue(h);
      expect(cast.outcome != null, motionOf(cast).any((m) => m != Motion.still));
    }
  });

  test('newReading simulates what is not given, and keeps what is', () {
    final cast = Cast.fromValue(211521);
    final r = newReading(cast: cast, middle: Card.fromId('minor:40'));
    expect((r.castSource, r.middleSource), (Source.physical, Source.physical));
    expect(r.right, major(4));
    final s = newReading();
    expect((s.castSource, s.middleSource), (Source.simulated, Source.simulated));
    expect(s.middle, isNot(s.left));
    expect(s.cast.needsSteering ? s.steering.isNotEmpty : s.steering.isEmpty, isTrue);
  });

  test('a steering cast gets its tosses from the calculator', () {
    final (left, tosses) = leftOf(Cast.fromValue(space - 1));
    expect(tosses, isNotEmpty);
    expect(deriveLeft(space - 1, tosses), left);
  });
}
