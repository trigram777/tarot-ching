// The port against the spec: every row of ../vectors/ (written by the Python engine,
// `uv run python -m tarot_ching.vectors`) must come out the same here.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tarot_ching/engine/engine.dart';

Object? vectors(String name) => jsonDecode(File('../vectors/$name').readAsStringSync());

/// A cast whose lines have these values, heads first in each line, as vectors.py makes it.
Cast castOfValues(List<int> values) =>
    Cast([for (final v in values) for (var i = 0; i < 3; i++) i < v - 6]);

void main() {
  test('cards.json: the 78 cards in canonical order', () {
    final rows = vectors('cards.json') as List;
    expect(rows.length, deck.length);
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i] as Map, card = deck[i];
      expect(card.id, row['id']);
      expect(card.numeral, row['numeral'], reason: card.id);
      expect(card.name, row['name'], reason: card.id);
      expect(card.nameIsPrinted, row['name_is_printed'], reason: card.id);
      expect(card.label, row['label'], reason: card.id);
      expect(Card.fromId(card.id), card);
    }
  });

  test('hexagrams.json: the 64 hexagrams', () {
    final data = vectors('hexagrams.json') as Map;
    expect(data['line_sets'], {'left': '1-2', 'middle': '3-4', 'right': '5-6'});
    final statics = data['static'] as List;
    expect(statics.length, 64);
    for (final row in statics.cast<Map>()) {
      final h = Hexagram([for (final c in (row['polarities'] as String).split('')) int.parse(c)]);
      expect(h.number, row['number'], reason: row['polarities']);
      expect(h.character, row['character']);
      expect(h.pinyin, row['pinyin']);
      expect(h.upper.pinyin, row['upper']);
      expect(h.lower.pinyin, row['lower']);
    }
  });

  test('hexagrams.json: all 4,096 line-value sequences, with outcome and motion', () {
    final casts = (vectors('hexagrams.json') as Map)['casts'] as List;
    expect(casts.length, 4096);
    for (final row in casts.cast<Map>()) {
      final values = [for (final c in (row['lines'] as String).split('')) int.parse(c)];
      final cast = castOfValues(values);
      expect([for (final l in cast.lines) l.value], values);
      expect(cast.primary.number, row['primary'], reason: row['lines']);
      expect(cast.outcome?.number, row['outcome'], reason: row['lines']);
      expect([for (final m in motionOf(cast)) m.index], row['motion'], reason: row['lines']);
    }
  });

  test('left.json: H to (L, t), every steering path four tosses deep', () {
    final rows = vectors('left.json') as List;
    for (final row in rows.cast<Map>()) {
      final h = row['h'] as int, steering = (row['steering'] as List).cast<int>();
      if (row['left'] == null) {
        expect(() => deriveLeft(h, steering), throwsA(isA<NeedsSteering>()), reason: '$h');
      } else {
        final d = deriveLeft(h, steering);
        expect((d.left, d.trit, d.steeringUsed), (row['left'], row['trit'], steering.length),
            reason: '$h $steering');
      }
    }
  });

  test('right.json: every (L, t, middle), 5,082 cases', () {
    final rows = vectors('right.json') as List;
    expect(rows.length, 66 * 77);
    for (final row in rows.cast<Map>()) {
      final middle = Card.fromId(row['middle'] as String);
      expect(rightCard(row['left'] as int, row['trit'] as int, middle), row['right'],
          reason: '$row');
    }
  });

  test('readings.json: whole readings, field for field', () {
    final rows = vectors('readings.json') as List;
    expect(rows.length, greaterThan(200));
    for (final row in rows.cast<Map>()) {
      final sources = row['sources'] as Map;
      final reading = makeReading(Cast.fromValue(row['h'] as int),
          Card.fromId(((row['cards'] as Map)['middle'] as Map)['id'] as String),
          steering: (row['steering'] as List).cast<int>(),
          castSource: Source.values.byName(sources['cast'] as String),
          middleSource: Source.values.byName(sources['middle'] as String));
      // Through JSON text, as the journal will store it.
      expect(jsonDecode(jsonEncode(reading.toJson())), row);
    }
  });

  test('the spec version is the Python package version', () {
    final pyproject = File('../engine/pyproject.toml').readAsStringSync();
    expect(RegExp(r'^version = "(.+)"$', multiLine: true).firstMatch(pyproject)!.group(1),
        specVersion);
  });

  test('every card has its image in art/cbd/, showing that card', () {
    final manifest = jsonDecode(File('../art/cbd/manifest.json').readAsStringSync()) as Map;
    final depicts = {
      for (final e in (manifest['files'] as List).cast<Map>())
        (e['file'] as String).replaceAll('.webp', ''): e['depicts'] as Map
    };
    const suits = ['Bâtons', 'Coupes', 'Épées', 'Deniers'];
    const ranks = ['As', 'Deux', 'Trois', 'Quatre', 'Cinq', 'Six', 'Sept', 'Huit', 'Neuf', 'Dix',
      'Valet', 'Cavalier', 'Reine', 'Roi'];
    final stems = <String>{};
    for (final card in deck) {
      final d = depicts[card.artStem]!;
      stems.add(card.artStem);
      if (card.isMajor) {
        expect((d['arcana'], d['numeral']), ('major', card.numeral), reason: card.id);
      } else {
        expect((d['arcana'], d['suit'], d['rank']), ('minor', suits[card.suit], ranks[card.rank]),
            reason: card.id);
      }
    }
    expect(stems.length, 78);
  });
}
