/// The journal: every reading kept once its right card is
/// shown, with what the user did and what the app showed, in one JSON text: a file in the app's
/// private folder on Android, the browser's storage on the web (`store/store.dart`). Each save
/// writes the whole journal, and replaces the old one only once it is written.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'engine/engine.dart';
import 'store/store.dart';

class Entry {
  /// Unique within the journal: the moment it was saved, in microseconds.
  final String id;

  /// When the right card was shown, in the phone's time zone at that moment.
  final DateTime saved;

  final String question;
  final String notes;

  /// The engine's version when the reading was made.
  final String spec;

  /// The reading as `Reading.toJson` gives it: the inputs (the coins, the steering tosses, the
  /// middle card, by hand or simulated) and everything the app showed from them.
  final Map<String, Object?> record;

  const Entry({
    required this.id,
    required this.saved,
    required this.question,
    required this.notes,
    required this.spec,
    required this.record,
  });

  factory Entry.of(Reading reading, {required String question, DateTime? at}) {
    final saved = at ?? DateTime.now();
    return Entry(
      id: '${saved.microsecondsSinceEpoch}',
      saved: saved,
      question: question,
      notes: '',
      spec: specVersion,
      record: reading.toJson(),
    );
  }

  Entry withNotes(String notes) => Entry(
      id: id, saved: saved, question: question, notes: notes, spec: spec, record: record);

  /// The reading as it was shown, from what was stored: the cards, the trit and the motion are
  /// the stored ones, not worked out again, so an old entry never changes if the engine does.
  Reading get reading {
    final r = record;
    final coins = [for (final c in (r['coins'] as String).split('')) c == 'H'];
    final cards = r['cards'] as Map<String, Object?>;
    Card card(String at) => Card.fromId((cards[at] as Map<String, Object?>)['id'] as String);
    final sources = r['sources'] as Map<String, Object?>;
    final steering = [for (final s in r['steering'] as List) s as int];
    return Reading(
      Cast(coins),
      steering,
      Left(left: card('left').index, trit: r['trit'] as int, steeringUsed: steering.length),
      card('middle'),
      card('right'),
      castSource: Source.values.byName(sources['cast'] as String),
      middleSource: Source.values.byName(sources['middle'] as String),
    );
  }

  /// The reading worked out again from its inputs alone, by today's engine.
  Reading get rebuilt {
    final r = reading;
    return makeReading(r.cast, r.middle,
        steering: r.steering, castSource: r.castSource, middleSource: r.middleSource);
  }

  /// Whether everything a screen shows of it can be made from what it stored: asked of an entry
  /// from a file, which could hold anything. The cards needn't be the ones today's engine gives.
  bool get sound {
    try {
      final r = reading;
      if (r.cast.coins.length != 18 || !RegExp(r'^[HT]*$').hasMatch(record['coins'] as String)) {
        return false;
      }
      if (r.derived.trit < 0 || r.derived.trit > 2) return false;
      if (r.steering.any((s) => s < 0 || s > 7)) return false;
      final cards = record['cards'] as Map<String, Object?>;
      if (!Card.fromId((cards['left'] as Map<String, Object?>)['id'] as String).isMajor) {
        return false;
      }
      if (!r.right.isMajor || r.middle == r.left) return false;
      r.toJson();
      return true;
    } on Object {
      return false;
    }
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'saved': _isoWithOffset(saved),
        'question': question,
        'notes': notes,
        'spec': spec,
        'reading': record,
      };

  factory Entry.fromJson(Map<String, Object?> j) => Entry(
        id: j['id'] as String,
        saved: DateTime.parse(j['saved'] as String).toLocal(),
        question: j['question'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        spec: j['spec'] as String,
        record: (j['reading'] as Map).cast<String, Object?>(),
      );
}

/// A local time with its offset from UTC, as the reader saw the clock: 2026-12-13T20:15:04+01:00.
String _isoWithOffset(DateTime t) {
  final local = t.toLocal();
  final o = local.timeZoneOffset;
  String two(int n) => n.toString().padLeft(2, '0');
  final sign = o.isNegative ? '-' : '+';
  final base = local.toIso8601String().split('.').first;
  return '$base$sign${two(o.inHours.abs())}:${two(o.inMinutes.abs() % 60)}';
}

/// What an import did: the readings it added, and those the journal had already.
typedef Imported = ({int added, int already});

class Journal extends ChangeNotifier {
  /// Where it is kept: `journal.json` in the app's private folder, or the browser's storage.
  final Store store;

  List<Entry> _entries = [];

  /// Set when an unreadable journal could not be moved aside: nothing is saved over it.
  bool _readOnly = false;

  Journal(this.store);

  /// Newest first.
  List<Entry> get entries => List.unmodifiable(_entries);

  Entry? byId(String id) {
    for (final e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Read the journal. One that can't be read is moved aside, never written over, and the journal
  /// starts empty.
  Future<void> load() async {
    final text = await store.read();
    if (text == null) return;
    try {
      _entries = _parse(text)..sort(_newestFirst);
    } on Object catch (e) {
      debugPrint('the journal could not be read ($e); moving it aside');
      _entries = [];
      try {
        await store.setAside();
      } on Object {
        _readOnly = true;
      }
    }
    notifyListeners();
  }

  static List<Entry> _parse(String text) => [
        for (final e in (jsonDecode(text) as Map<String, Object?>)['readings'] as List)
          Entry.fromJson((e as Map).cast<String, Object?>()),
      ];

  static int _newestFirst(Entry a, Entry b) => b.saved.compareTo(a.saved);

  /// The whole journal as a file: the same text it is kept in.
  Uint8List export() => utf8.encode(_json());

  /// Add the readings of an exported file. It only adds: a reading the journal has already stays as
  /// it is, notes and all. Throws a [FormatException], with nothing added, if any of the file can't
  /// be read, and a [StateError] if the journal could not be saved with them.
  Future<Imported> import(Uint8List bytes) async {
    final List<Entry> found;
    try {
      final text = utf8.decode(bytes);
      if ((jsonDecode(text) as Map<String, Object?>)['format'] != 1) {
        throw const FormatException('not format 1');
      }
      found = _parse(text);
    } on Object catch (e) {
      throw FormatException('not a journal: $e');
    }
    if (!found.every((e) => e.sound)) throw const FormatException('a reading is damaged');
    final seen = {for (final e in _entries) e.id};
    final fresh = [for (final e in found) if (seen.add(e.id)) e];
    if (fresh.isNotEmpty) {
      _entries = [..._entries, ...fresh]..sort(_newestFirst);
      if (!await _save()) {
        final ids = {for (final e in fresh) e.id};
        _entries = [for (final e in _entries) if (!ids.contains(e.id)) e];
        notifyListeners();
        await _save();
        throw StateError('the journal could not be saved');
      }
      notifyListeners();
    }
    return (added: fresh.length, already: found.length - fresh.length);
  }

  Future<void> add(Entry entry) async {
    _entries = [entry, ..._entries];
    notifyListeners();
    await _save();
  }

  Future<void> setNotes(String id, String notes) async {
    _entries = [for (final e in _entries) e.id == id ? e.withNotes(notes) : e];
    notifyListeners();
    await _save();
  }

  Future<void> delete(String id) async {
    _entries = [for (final e in _entries) if (e.id != id) e];
    notifyListeners();
    await _save();
  }

  // Saves run one after another, each writing the whole journal as it stands.
  Future<bool> _saving = Future.value(true);

  String _json() => const JsonEncoder.withIndent(' ').convert({
        'format': 1,
        'readings': [for (final e in _entries) e.toJson()],
      });

  /// Whether it was saved.
  Future<bool> _save() {
    if (_readOnly) return Future.value(false);
    final json = _json();
    return _saving = _saving.then((_) => store.write(json));
  }
}

/// The journal, for every screen below the app.
class JournalScope extends InheritedNotifier<Journal> {
  const JournalScope({super.key, required Journal journal, required super.child})
      : super(notifier: journal);

  static Journal of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<JournalScope>()!.notifier!;

  static Journal read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<JournalScope>()!.notifier!;
}
