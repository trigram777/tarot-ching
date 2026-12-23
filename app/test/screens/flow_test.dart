// A whole reading through the app: a question, a simulated cast and draw, the reading kept once its
// right card is shown, notes added, then found in the journal, opened and deleted. On a phone and
// on a tablet, whose journal opens a reading beside the list.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Card;
import 'package:tarot_ching/journal.dart';
import 'package:tarot_ching/store/store_io.dart';
import 'package:tarot_ching/main.dart';
import 'package:tarot_ching/screens/journal_screen.dart';
import 'package:tarot_ching/settings.dart';
import 'package:tarot_ching/screens/spread_screen.dart';
import 'package:tarot_ching/text.dart' as text;

import '../harness.dart';

Future<Journal> aReading(WidgetTester tester, {required String question}) async {
  final dir = Directory.systemTemp.createTempSync('flow');
  addTearDown(() => dir.deleteSync(recursive: true));
  final journal = Journal(FileStore(File('${dir.path}/journal.json')));
  final settings = Settings(FileStore(File('${dir.path}/settings.json')))..byHandSeen = true;
  await tester.pumpWidget(TarotChingApp(rng: Random(5), journal: journal, settings: settings));
  await tester.tap(find.text(text.newReading));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), question);
  await tester.tap(find.text(text.simulateCast));
  await tester.pump(const Duration(seconds: 5));
  expect(journal.entries, isEmpty);
  await tester.tap(find.text(text.drawMiddle));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text.simulateDraw));
  await tester.pump();
  // Kept as soon as the right card is shown.
  expect(journal.entries, hasLength(1));
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
  expect(find.byType(SpreadScreen), findsOneWidget);
  return journal;
}

void main() {
  testWidgets('a reading on a phone, kept, noted, opened and deleted', (tester) async {
    useAPhone();
    final journal = await aReading(tester, question: 'What now?');
    final entry = journal.entries.single;
    expect(entry.question, 'What now?');
    expect(find.text('“What now?”'), findsOneWidget);

    await tester.tap(find.text(text.addNotes));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Written after.');
    await tester.tap(find.text(text.done));
    await tester.pumpAndSettle();
    expect(journal.entries.single.notes, 'Written after.');
    expect(find.text('Written after.'), findsOneWidget);
    expect(find.text(text.editNotes), findsOneWidget);

    // The reading is kept, so the way out asks nothing.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text(text.newReading), findsOneWidget);

    await tester.tap(find.text(text.journal));
    await tester.pumpAndSettle();
    expect(find.text(dateLabel(entry.saved)), findsOneWidget);
    await tester.tap(find.byType(EntryTile));
    await tester.pumpAndSettle();
    expect(find.text('“What now?”'), findsOneWidget);
    expect(find.text('Written after.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.deleteNo));
    await tester.pumpAndSettle();
    expect(journal.entries, hasLength(1));
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.deleteYes));
    await tester.pumpAndSettle();
    expect(journal.entries, isEmpty);
    expect(find.text(text.journalEmpty), findsOneWidget);
  });

  testWidgets('on a tablet the journal opens a reading beside its list', (tester) async {
    useATablet();
    addTearDown(useAPhone);
    final journal = await aReading(tester, question: '');
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.journal));
    await tester.pumpAndSettle();
    expect(find.text(text.selectAReading), findsOneWidget);
    await tester.tap(find.byType(EntryTile));
    await tester.pumpAndSettle();
    expect(find.byType(EntryTile), findsOneWidget);
    expect(tester.widget<SpreadScreen>(find.byType(SpreadScreen)).embedded, isTrue);
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.deleteYes));
    await tester.pumpAndSettle();
    expect(journal.entries, isEmpty);
    expect(find.byType(SpreadScreen), findsNothing);
  });
}
