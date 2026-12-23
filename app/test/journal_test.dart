// The journal: its file (atomic saves, an unreadable file kept aside), and its record, whose stored
// inputs and outputs must agree with the engine.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tarot_ching/engine/engine.dart';
import 'package:tarot_ching/journal.dart';
import 'package:tarot_ching/store/store.dart';
import 'package:tarot_ching/store/store_io.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('journal'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('the stored inputs and outputs agree, for every kind of reading', () {
    final rng = Random(12);
    final readings = <Reading>[
      for (var i = 0; i < 300; i++) newReading(rng: rng),
      // Casts that need steering, by hand and simulated, majors and minors drawn.
      for (var h = accept; h < space; h += 3)
        newReading(cast: Cast.fromValue(h), rng: rng),
    ];
    final vectors = jsonDecode(File('../vectors/readings.json').readAsStringSync());
    for (final v in (vectors is Map ? vectors['readings'] : vectors) as List) {
      final m = (v as Map).cast<String, Object?>();
      final coins = [for (final c in (m['coins'] as String).split('')) c == 'H'];
      final cards = m['cards'] as Map;
      readings.add(makeReading(Cast(coins), Card.fromId((cards['middle'] as Map)['id'] as String),
          steering: [for (final s in m['steering'] as List) s as int]));
    }
    for (final r in readings) {
      final stored = Entry.fromJson(
          jsonDecode(jsonEncode(Entry.of(r, question: 'q').toJson())) as Map<String, Object?>);
      expect(stored.reading.toJson(), r.toJson());
      expect(stored.rebuilt.toJson(), stored.record);
      expect(stored.spec, specVersion);
    }
  });

  test('an old entry shows what it stored, not what the engine would say now', () {
    final r = newReading(rng: Random(1));
    final j = Entry.of(r, question: '').toJson();
    final record = (j['reading'] as Map).cast<String, Object?>();
    final cards = (record['cards'] as Map).cast<String, Object?>();
    // As if an older engine had shown another right card.
    final other = major((r.right.index + 1) % 22);
    cards['right'] = {'id': other.id, 'label': other.label};
    final old = Entry.fromJson({...j, 'reading': {...record, 'cards': cards}});
    expect(old.reading.right, other);
    expect(old.rebuilt.right, r.right);
  });

  test('saves, loads, notes and deletes, newest first, with no file left half written', () async {
    final file = File('${dir.path}/journal.json');
    final journal = Journal(FileStore(file));
    await journal.load();
    expect(journal.entries, isEmpty);
    final rng = Random(3);
    final t0 = DateTime(2026, 12, 13, 20, 15);
    final a = Entry.of(newReading(rng: rng), question: 'first', at: t0);
    final b = Entry.of(newReading(rng: rng), question: '', at: t0.add(const Duration(hours: 1)));
    await journal.add(a);
    await journal.add(b);
    await journal.setNotes(a.id, 'Some notes.\nTwo lines.');
    expect(File('${file.path}.new').existsSync(), isFalse);

    final again = Journal(FileStore(file));
    await again.load();
    expect(again.entries.map((e) => e.id), [b.id, a.id]);
    expect(again.byId(a.id)!.notes, 'Some notes.\nTwo lines.');
    expect(again.byId(a.id)!.question, 'first');
    expect(again.byId(a.id)!.saved, t0);
    expect(again.byId(b.id)!.record, b.record);

    await again.delete(a.id);
    final third = Journal(FileStore(file));
    await third.load();
    expect(third.entries.map((e) => e.id), [b.id]);
  });

  test('an unreadable journal is kept aside, not written over', () async {
    final file = File('${dir.path}/journal.json')..writeAsStringSync('{"readings": [ broken');
    final journal = Journal(FileStore(file));
    await journal.load();
    expect(journal.entries, isEmpty);
    final aside = dir.listSync().whereType<File>().where((f) => f.path.contains('unreadable'));
    expect(aside, hasLength(1));
    expect(aside.first.readAsStringSync(), '{"readings": [ broken');
  });

  test('an unreadable journal that cannot be moved aside is never written over', () async {
    final store = _Stuck('{"readings": [ broken');
    final journal = Journal(store);
    await journal.load();
    expect(journal.entries, isEmpty);
    await journal.add(Entry.of(newReading(rng: Random(4)), question: ''));
    expect(store.text, '{"readings": [ broken');
    expect(store.writes, 0);
  });

  group('export and import', () {
    Journal empty(String name) => Journal(FileStore(File('${dir.path}/$name.json')));
    Future<Journal> filled(String name, int n, {int seed = 5, int day = 1}) async {
      final journal = empty(name);
      final rng = Random(seed);
      for (var i = 0; i < n; i++) {
        await journal.add(Entry.of(newReading(rng: rng),
            question: 'q$i 離 é', at: DateTime(2026, 11, day + i, 9)));
      }
      return journal;
    }

    List<Object?> texts(Journal j) => [for (final e in j.entries) jsonEncode(e.toJson())];
    Uint8List bytes(Object? json) => utf8.encode(jsonEncode(json));
    Map<String, Object?> decoded(Journal j) =>
        jsonDecode(utf8.decode(j.export())) as Map<String, Object?>;

    test('a journal comes back whole, and stays after a restart', () async {
      final a = await filled('a', 6);
      await a.setNotes(a.entries[2].id, 'Notes “with” everything:\n雙動');
      final b = empty('b');
      expect(await b.import(a.export()), (added: 6, already: 0));
      expect(texts(b), texts(a));
      final again = empty('b');
      await again.load();
      expect(texts(again), texts(a));
      // The exported file is the journal's own.
      expect(utf8.decode(a.export()), File('${dir.path}/a.json').readAsStringSync());
    });

    test('it only adds: a reading already here keeps its own notes, and the order holds', () async {
      final a = await filled('a', 4);
      final file = a.export();
      final kept = a.entries[1].id, gone = a.entries[2].id;
      await a.setNotes(kept, 'written since');
      await a.delete(gone);
      final newer = Entry.of(newReading(rng: Random(9)), question: '', at: DateTime(2026, 11, 2, 12));
      await a.add(newer);
      expect(await a.import(file), (added: 1, already: 3));
      expect(a.byId(kept)!.notes, 'written since');
      expect(a.byId(gone), isNotNull);
      expect(a.byId(newer.id), isNotNull);
      final times = [for (final e in a.entries) e.saved];
      expect(times, [...times]..sort((x, y) => y.compareTo(x)));
      expect(await a.import(file), (added: 0, already: 4));
      expect(a.entries, hasLength(5));
    });

    test('a file that is not a journal, or has one damaged reading, adds nothing', () async {
      final a = await filled('a', 2);
      final before = texts(a);
      final other = await filled('other', 3, seed: 6, day: 10);

      Map<String, Object?> damaged(void Function(Map<String, Object?> reading) harm) {
        final j = decoded(other);
        harm(((j['readings'] as List)[1] as Map)['reading'] as Map<String, Object?>);
        return j;
      }

      void card(Map<String, Object?> r, String at, String id) =>
          ((r['cards'] as Map)[at] as Map)['id'] = id;
      final bad = <String, Uint8List>{
        'empty': Uint8List(0),
        'not text': Uint8List.fromList([0xff, 0xd8, 0xff, 0x00]),
        'cut short': other.export().sublist(0, other.export().length - 40),
        'a list': bytes([1, 2]),
        'no readings': bytes({'format': 1}),
        'another format': bytes({...decoded(other), 'format': 2}),
        'too few coins': bytes(damaged((r) => r['coins'] = 'HTH')),
        'odd coins': bytes(damaged((r) => r['coins'] = 'X' * 18)),
        'no such card': bytes(damaged((r) => card(r, 'middle', 'major:99'))),
        'a minor at the left': bytes(damaged((r) => card(r, 'left', 'minor:3'))),
        'a minor at the right': bytes(damaged((r) => card(r, 'right', 'minor:3'))),
        'the left card drawn again': bytes(damaged(
            (r) => card(r, 'middle', ((r['cards'] as Map)['left'] as Map)['id'] as String))),
        'the trit': bytes(damaged((r) => r['trit'] = 3)),
        'the steering': bytes(damaged((r) => r['steering'] = [8])),
        'the sources': bytes(damaged((r) => r['sources'] = {'cast': 'dice', 'middle': 'physical'})),
      };
      for (final MapEntry(:key, :value) in bad.entries) {
        await expectLater(a.import(value), throwsFormatException, reason: key);
        expect(texts(a), before, reason: key);
      }
      expect(await a.import(other.export()), (added: 3, already: 0));
    });

    test('readings of every kind are sound', () async {
      final rng = Random(12);
      for (var i = 0; i < 300; i++) {
        expect(Entry.of(newReading(rng: rng), question: '').sound, isTrue);
      }
      for (var h = accept; h < space; h++) {
        expect(Entry.of(newReading(cast: Cast.fromValue(h), rng: rng), question: '').sound, isTrue);
      }
    });

    test('when the journal cannot be saved, the import is undone and says so', () async {
      final other = await filled('other', 3);
      final store = _Stuck('{"format": 1, "readings": []}');
      final journal = Journal(store);
      await journal.load();
      store.full = true;
      await expectLater(journal.import(other.export()), throwsStateError);
      expect(journal.entries, isEmpty);
    });
  });
}

/// A store, like a full browser storage, that can be read but not set aside.
class _Stuck implements Store {
  String text;
  int writes = 0;
  bool full = false;

  _Stuck(this.text);

  @override
  Future<String?> read() async => text;

  @override
  Future<bool> write(String t) async {
    writes++;
    if (full) return false;
    text = t;
    return true;
  }

  @override
  Future<void> setAside() async => throw StateError('full');
}
