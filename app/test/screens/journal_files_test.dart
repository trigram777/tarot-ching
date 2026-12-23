// The journal's Export and Import: what each says, and that a file refused leaves the journal be.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:tarot_ching/engine/engine.dart';
import 'package:tarot_ching/files/files.dart';
import 'package:tarot_ching/journal.dart';
import 'package:tarot_ching/screens/journal_screen.dart';
import 'package:tarot_ching/store/store.dart';
import 'package:tarot_ching/text.dart' as text;
import 'package:tarot_ching/ui/look.dart';

import '../harness.dart';

class _Memory implements Store {
  String? kept;

  @override
  Future<String?> read() async => kept;

  @override
  Future<bool> write(String t) async {
    kept = t;
    return true;
  }

  @override
  Future<void> setAside() async {}
}

class _Files implements Files {
  String? name;
  Uint8List? saved;
  Uint8List? toOpen;
  bool cancel = false, broken = false;

  @override
  Future<bool> save(String name, Uint8List bytes) async {
    if (broken) throw StateError('no room');
    if (cancel) return false;
    this.name = name;
    saved = bytes;
    return true;
  }

  @override
  Future<Uint8List?> open() async {
    if (broken) throw StateError('gone');
    return cancel ? null : toOpen;
  }
}

Entry entryAt(int day) => Entry.of(newReading(rng: Random(day)),
    question: 'day $day', at: DateTime(2026, 12, day, 20));

void main() {
  setUp(useAPhone);

  Future<(Journal, _Files)> open(WidgetTester tester, List<Entry> entries) async {
    final journal = Journal(_Memory());
    for (final e in entries) {
      await journal.add(e);
    }
    final files = _Files();
    await tester.pumpWidget(JournalScope(
      journal: journal,
      child: MaterialApp(theme: looks[0].theme(), home: JournalScreen(files: files)),
    ));
    return (journal, files);
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, String label) =>
      tester.widget<TextButton>(find.widgetWithText(TextButton, label)).enabled;

  testWidgets('exported from one journal, imported into another', (tester) async {
    final (journal, files) = await open(tester, [entryAt(1), entryAt(2)]);
    await tap(tester, text.exportJournal);
    expect(find.text('2 readings exported.'), findsOneWidget);
    expect(files.name, matches(r'^tarot-ching-journal-\d{4}-\d\d-\d\d\.json$'));
    expect(files.saved, journal.export());

    await tester.pumpWidget(const SizedBox());
    final (other, theirs) = await open(tester, [entryAt(2)]);
    theirs.toOpen = files.saved;
    await tap(tester, text.importJournal);
    expect(find.text('1 reading added. 1 reading already here, left as it was.'), findsOneWidget);
    expect(other.entries, hasLength(2));
    expect(find.byType(EntryTile), findsNWidgets(2));
  });

  testWidgets('an empty journal has nothing to export, but can import', (tester) async {
    await open(tester, []);
    expect(enabled(tester, text.exportJournal), isFalse);
    expect(enabled(tester, text.importJournal), isTrue);
  });

  testWidgets('a picker left says nothing; a failure says so', (tester) async {
    final (journal, files) = await open(tester, [entryAt(1)]);
    files.cancel = true;
    await tap(tester, text.exportJournal);
    await tap(tester, text.importJournal);
    expect(find.byType(SnackBar), findsNothing);
    files
      ..cancel = false
      ..broken = true;
    await tap(tester, text.exportJournal);
    expect(find.text(text.exportFailed), findsOneWidget);
    await tap(tester, text.importJournal);
    expect(find.text(text.importFailed), findsOneWidget);
    files
      ..broken = false
      ..toOpen = utf8.encode('{"a": 1}');
    await tap(tester, text.importJournal);
    expect(find.text(text.importUnreadable), findsOneWidget);
    expect(journal.entries, hasLength(1));
    expect(enabled(tester, text.importJournal), isTrue);
  });
}
