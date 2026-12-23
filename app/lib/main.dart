import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/engine.dart';
import 'flow.dart';
import 'journal.dart';
import 'settings.dart';
import 'store/store.dart';
import 'screens/about_screen.dart';
import 'screens/cards_screen.dart';
import 'screens/cast_screen.dart';
import 'screens/common.dart';
import 'screens/draw_screen.dart';
import 'screens/journal_screen.dart';
import 'screens/spread_screen.dart';
import 'text.dart' as text;
import 'ui/look.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Landscape, always; the manifest says so too. A browser decides for
  // itself.
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }
  final (journalStore, settingsStore) = await openStores();
  final journal = Journal(journalStore);
  final settings = Settings(settingsStore);
  await Future.wait([journal.load(), settings.load()]);
  registerLicenses();
  runApp(TarotChingApp(rng: Random.secure(), journal: journal, settings: settings));
}

/// The art's and the fonts' licenses, beside the packages' on Flutter's page of licenses.
void registerLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        ['CBD Tarot de Marseille (the card images)'],
        await rootBundle.loadString('assets/cards/LICENSE.txt'));
    yield LicenseEntryWithLineBreaks(
        ['Noto Serif TC'], await rootBundle.loadString('assets/fonts/OFL.txt'));
    yield LicenseEntryWithLineBreaks(['Noto Serif (the web version\'s text)'],
        await rootBundle.loadString('assets/fonts/OFL-NotoSerif.txt'));
  });
}

class TarotChingApp extends StatelessWidget {
  /// The randomness for the simulated cast and draw and the steering tosses; a test passes its
  /// own.
  final Random rng;
  final Journal journal;
  final Settings settings;

  const TarotChingApp(
      {super.key, required this.rng, required this.journal, required this.settings});

  @override
  Widget build(BuildContext context) {
    return JournalScope(
      journal: journal,
      child: MaterialApp(
        title: text.appName,
        debugShowCheckedModeBanner: false,
        theme: looks[0].theme(),
        darkTheme: looks[1].theme(),
        builder: kIsWeb ? (context, child) => _WebScale(child: _Landscape(child: child!)) : null,
        // "Doing it by hand" comes first, the first time.
        home: settings.byHandSeen ? HomeScreen(rng: rng) : _FirstRun(rng: rng, settings: settings),
      ),
    );
  }
}

/// The web version on a big screen: the app is drawn for phones and tablets, and a computer's
/// window at the browser's 100% made it look small. Everything is
/// enlarged with the window past a large tablet's 1280 × 760, up to 1.25 times, as the browser's
/// own zoom would: the app lays out in the smaller size, drawn larger.
class _WebScale extends StatelessWidget {
  final Widget child;

  const _WebScale({required this.child});

  static double factor(Size window) =>
      min(window.width / 1280, window.height / 760).clamp(1.0, 1.25).toDouble();

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final k = factor(mq.size);
    if (k == 1.0) return child;
    final size = mq.size / k;
    return MediaQuery(
      data: mq.copyWith(
        size: size,
        devicePixelRatio: mq.devicePixelRatio * k,
        padding: mq.padding / k,
        viewPadding: mq.viewPadding / k,
        viewInsets: mq.viewInsets / k,
      ),
      child: FittedBox(
        fit: BoxFit.fill,
        alignment: Alignment.topLeft,
        child: SizedBox(width: size.width, height: size.height, child: child),
      ),
    );
  }
}

/// The web version on a screen taller than it is wide: a browser can't be held to landscape as
/// the app is, so it asks to be turned. The app stays beneath, so a reading in progress is kept.
class _Landscape extends StatelessWidget {
  final Widget child;

  const _Landscape({required this.child});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final upright = size.height > size.width;
    final look = Look.of(context);
    return Stack(children: [
      ExcludeSemantics(excluding: upright, child: child),
      if (upright)
        Positioned.fill(
          child: Material(
            color: look.paper,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(text.turnSideways,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, color: look.ink, height: 1.4)),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _FirstRun extends StatelessWidget {
  final Random rng;
  final Settings settings;

  const _FirstRun({required this.rng, required this.settings});

  @override
  Widget build(BuildContext context) => ByHandScreen(onContinue: () {
        settings.setByHandSeen();
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => HomeScreen(rng: rng)));
      });
}

class HomeScreen extends StatelessWidget {
  final Random rng;

  const HomeScreen({super.key, required this.rng});

  void _newReading(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CastScreen(rng: rng, onDone: (done) => _toDraw(context, done)),
    ));
  }

  // The cast is fixed once the draw begins: the cast screen is replaced, not kept below it.
  void _toDraw(BuildContext context, CastDone done) {
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => DrawScreen(cast: done, rng: rng, onDone: (r) => _toSpread(context, done.question, r)),
    ));
  }

  /// The right card is shown: the reading is kept in the journal from here.
  void _toSpread(BuildContext context, String question, Reading reading) {
    final entry = Entry.of(reading, question: question);
    JournalScope.read(context).add(entry);
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => SpreadScreen(reading: reading, reveal: true, entryId: entry.id),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(text.appName, style: TextStyle(fontSize: 34, color: look.ink)),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: () => _newReading(context),
                  style: inkButton(look),
                  child: const Text(text.newReading),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const JournalScreen())),
                  style: TextButton.styleFrom(foregroundColor: look.ink),
                  child: const Text(text.journal),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CardsScreen())),
                  style: TextButton.styleFrom(foregroundColor: look.ink),
                  child: const Text(text.cards),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AboutScreen())),
                  style: TextButton.styleFrom(foregroundColor: look.ink),
                  child: const Text(text.about),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
