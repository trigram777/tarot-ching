// "Doing it by hand" before the first reading only, and About: the credits, the source, the
// licenses, privacy and a version that matches pubspec.yaml.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tarot_ching/journal.dart';
import 'package:tarot_ching/store/store_io.dart';
import 'package:tarot_ching/main.dart';
import 'package:tarot_ching/screens/about_screen.dart';
import 'package:tarot_ching/settings.dart';
import 'package:tarot_ching/text.dart' as text;

import '../harness.dart';

void main() {
  setUp(useAPhone);

  test('the version is pubspec.yaml’s', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final v = RegExp(r'^version: (\S+)\+\d+$', multiLine: true).firstMatch(pubspec)!.group(1);
    expect(text.appVersion, v);
  });

  test('the settings remember that "Doing it by hand" was shown', () async {
    final dir = Directory.systemTemp.createTempSync('settings');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/settings.json');
    final s = Settings(FileStore(file));
    await s.load();
    expect(s.byHandSeen, isFalse);
    await s.setByHandSeen();
    final again = Settings(FileStore(file));
    await again.load();
    expect(again.byHandSeen, isTrue);
  });

  testWidgets('the first launch shows "Doing it by hand", then home', (tester) async {
    final dir = Directory.systemTemp.createTempSync('first');
    addTearDown(() => dir.deleteSync(recursive: true));
    final settings = Settings(FileStore(File('${dir.path}/settings.json')));
    await tester.pumpWidget(TarotChingApp(
        rng: Random(1), journal: Journal(FileStore(File('${dir.path}/journal.json'))), settings: settings));
    expect(find.text(text.byHandTitle), findsOneWidget);
    expect(find.text(text.newReading), findsNothing);
    await tester.tap(find.text(text.byHandContinue));
    await tester.pumpAndSettle();
    expect(settings.byHandSeen, isTrue);
    expect(find.text(text.newReading), findsOneWidget);
    // Home is the first route: there is no way back to the first-run page.
    expect(Navigator.of(tester.element(find.text(text.newReading))).canPop(), isFalse);
  });

  testWidgets('About: the credits, the source, privacy, the licenses and the version', (tester) async {
    await tester.pumpWidget(MaterialApp(home: const AboutScreen()));
    final s = find.byType(Scrollable).first;
    for (final t in [
      text.byHandTitle,
      text.steering,
      text.cardCredit,
      text.jodorowskyCredit,
      text.source,
      text.privacy,
      text.version(text.appVersion),
    ]) {
      await tester.scrollUntilVisible(find.text(t), 200, scrollable: s);
      expect(find.text(t), findsOneWidget);
    }
    await tester.scrollUntilVisible(find.text(text.artLicense), 200, scrollable: s);
    await tester.tap(find.text(text.artLicense));
    await tester.pumpAndSettle();
    expect(find.textContaining('Attribution-NonCommercial-ShareAlike'), findsOneWidget);
  });
}
