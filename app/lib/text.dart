/// Every piece of the app's text, in one place.
///
/// It is sober throughout:
/// no magic, fate or divination, and no card or hexagram meanings.
library;

const String appName = 'Tarot-Ching';

/// The app's version, as `pubspec.yaml` gives it (a test keeps the two in step).
const String appVersion = '1.1.1';

// Home.
const String newReading = 'New reading';
/// The web version, on a screen taller than it is wide.
const String turnSideways = 'Turn your screen sideways: the app is laid out in landscape.';
const String journal = 'Journal';
const String cards = 'Cards';
const String about = 'About';

// Doing it by hand (before the first reading, and in About).
const String byHandTitle = 'Doing it by hand';
const List<String> byHand = [
  'Tarot-Ching works best when you do as much of it yourself as you can: toss real coins for the '
      'cast, and draw the middle card from a real Tarot de Marseille deck. This way the cast '
      'becomes your own act, made at that moment. Alejandro Jodorowsky held that the unconscious '
      'responds to concrete, symbolic acts more readily than to ideas about them. A small physical '
      'ritual (tossing, shuffling, drawing) is a way of taking part in the reading with the body as '
      'well as the mind.',
  'If you don’t have coins or a deck, the app can simulate either or both. The reading works the '
      'same way.',
];
const String byHandContinue = 'Continue';

// The cast.
const String castTitle = 'The cast';
const String question = 'Question (optional)';
const String tossOwnCoins = 'Toss my own coins';
const String simulateCast = 'Simulate the cast';
const String castHowTo =
    'Toss three coins for each line, starting with the bottom line. Use the same three coins '
    'throughout and always read them in the same order, for example left to right as they land, '
    'or one coin at a time. The order matters: two casts that make the same hexagram can still '
    'lead to different cards.';
const String castEnter =
    'Tap each coin to heads or tails, coin 1 first, in the order you read them.';
String lineN(int n) => 'Line $n';
String confirmLine(int n) => 'Confirm line $n';
String undoLine(int n) => 'Undo line $n';
String linesSoFar(int n) => '$n of 6 lines';
const String heads = 'Heads';
const String tails = 'Tails';
String coinLabel(int n, bool? c) =>
    'Coin $n, ${c == null ? 'not set' : (c ? 'heads' : 'tails')}';
const String simulating = 'Simulating the cast';
const String leftCardIs = 'The left card';
const String drawMiddle = 'Draw the middle card';

// Leaving a reading.
const String abandonTitle = 'Leave this reading?';
const String abandonBody = 'A reading is kept in the journal once its right card is shown. This '
    'one will not be kept.';
const String abandonYes = 'Leave';
const String abandonNo = 'Stay';

// The draw.
const String drawTitle = 'The draw';
String drawText(String left) =>
    'Your left card is $left. Take it out of your deck, shuffle well (about seven riffle '
    'shuffles), and draw one card. Enter the card you drew.';
const String drewACard = 'I drew a card';
const String simulateDraw = 'Simulate the draw';
const String pickTitle = 'The card you drew';
const List<String> pickerTabs = ['Majors', 'Bâtons', 'Coupes', 'Deniers', 'Épées'];
const String confirmDrawTitle = 'Is this the card you drew?';
const String confirmDrawYes = 'Yes';
const String confirmDrawNo = 'No';
const String simulatedDrawText = 'The middle card is drawn from the 77 cards left.';
const String showRight = 'Show the right card';

// The spread.
const String showMath = 'Show the math';
/// On a tablet or a computer, while the math is open beside the spread.
const String hideMath = 'Hide the math';
const String notes = 'Notes';
const String addNotes = 'Add notes';
const String editNotes = 'Edit notes';
const String done = 'Done';
const String notesSaved = 'Saved';
const String still = 'still';
const String dongLabel = '動 dòng';
const String shuangdongLabel = '雙動 shuāngdòng';
const String spreadHint = 'Tap a card to show its lines, and again to see it full size.';
const String closeFullSize = 'Close';

// The cards (the browser from Home, and a card full size).
const String cardsTitle = 'The cards';
const String seeFullSize = 'see it full size';
const String previousCard = 'Previous card';
const String nextCard = 'Next card';

// The journal.
const String journalEmpty = 'No readings yet. A reading is kept here once its right card is shown.';
const String deleteReading = 'Delete';
const String deleteTitle = 'Delete this reading?';
const String deleteBody = 'It will be removed from the journal for good.';
const String deleteYes = 'Delete';
const String deleteNo = 'Keep';
const String physical = 'by hand';
const String simulated = 'simulated';
const String exportJournal = 'Export';
const String importJournal = 'Import';
String _readings(int n) => n == 1 ? '1 reading' : '$n readings';
String exported(int n) => '${_readings(n)} exported.';
const String exportFailed = 'The journal could not be exported.';
String imported(int added, int already) => switch ((added, already)) {
      (0, 0) => 'That journal has no readings in it.',
      (0, 1) => 'Nothing to add: its 1 reading is already here.',
      (0, _) => 'Nothing to add: its $already readings are already here.',
      (_, 0) => '${_readings(added)} added.',
      _ => '${_readings(added)} added. ${_readings(already)} already here, left as '
          '${already == 1 ? 'it was' : 'they were'}.',
    };
const String importUnreadable =
    'That file is not a Tarot-Ching journal, or it is damaged. Nothing was added.';
const String importFailed = 'The journal could not be imported. Nothing was added.';
const String selectAReading = 'Choose a reading.';

// About.
const String aboutIntro =
    'Tarot-Ching is a meditation system devised by Chris Coleman: an I Ching coin cast that derives '
    'a three-card Tarot de Marseille spread. The left card comes from the cast, the middle card is '
    'drawn, and the right card is derived from both, each exactly evenly. It is a free, '
    'non-commercial tool for reflection. It gives no meanings for the cards or the hexagrams; the '
    'reading is yours to make.';
const String credits = 'Credits';
const String cardCredit =
    'Card images: CBD Tarot de Marseille by Dr. Yoav Ben-Dov, www.cbdtarot.com, licensed CC '
    'BY-NC-SA, upscaled for this app and shared under the same license.';
const String jodorowskyCredit =
    'Approaching the Tarot itself as a ritualized metalanguage follows from Alejandro Jodorowsky.';
const String fontCredit =
    'The Chinese characters are set in Noto Serif TC, under the SIL Open Font License.';
const String sourceTitle = 'The source';
const String source =
    'The code is free software under the GNU General Public License, version 3 or later: '
    'github.com/trigram777/tarot-ching';
const String howItWorksTitle = 'How it works';
const List<String> howItWorks = [
  'The 18 coins of the cast give the hexagram and, read as one binary number, the left card: '
      'each of the 22 majors exactly as likely as any other.',
  'The middle card is drawn from the 77 cards left. The right card is then one of three majors, '
      'and the cast picks which, again exactly evenly.',
  'Moving lines put the card of their set in motion: lines 1 and 2 the left card, 3 and 4 the '
      'middle, 5 and 6 the right. Every reading’s “Show the math” sets out each step.',
];
const String privacyTitle = 'Privacy';
const String privacy =
    'Nothing leaves your phone. The app has no internet access, no accounts, no analytics and no '
    'ads. The journal is kept in the app’s own storage, and goes into Android’s backup of your '
    'phone if you have it on. You can export it as a file, which goes only where you save it.';
/// The same, in the web version.
const String privacyWeb =
    'Nothing you enter here is sent anywhere. The web version has no accounts, no analytics and no '
    'ads. The journal is kept in this browser’s own storage on your device, and clearing the '
    'browser’s data for this site clears it. You can export it as a file, which goes only where you '
    'save it.';
const String artLicense = 'The cards’ license';
const String fontLicense = 'The font’s license';
const String packageLicenses = 'Software licenses';
String version(String v) => 'Version $v';

// Show the math.
const String mathTitle = 'The math';
const String mathCastHead = 'The cast';
const String mathCast = 'Each coin is a binary digit, heads 1 and tails 0. Read in order, line 1’s '
    'three coins first, the 18 coins make one number, H, from 0 to 262,143.';
const String mathLinesHead = 'The lines';
const String mathLinesWords = 'Each line, from the bottom, is the sum of its coins, heads 3 and '
    'tails 2. A 6 or a 9 is a moving line: it changes in the outcome hexagram.';
const String mathSteeringHead = 'The steering tosses';
String mathToss(int n) => 'toss $n';
String mathSteering(int n) =>
    'This cast is one of the 58 at the top of the range, which can’t be shared evenly among the '
    'cards, so the app tossed three coins ${n == 1 ? 'once' : '$n times'} more and carried on '
    'from there.';
const String mathLeftHead = 'The left card';
const String mathLeft = 'The remainder after dividing by 22. Every card from 0 (LE·MAT) to 21 '
    'comes up exactly as often as every other.';
const String mathTritHead = 'The hidden choice';
const String mathTrit = 'A second number from the same cast, 0, 1 or 2, each exactly as likely, '
    'and kept hidden until the middle card is drawn.';
const String mathRightHead = 'The right card';
String mathRightMajor(String middle) =>
    'The middle card, $middle, is a major, M, and d counts how far it is past the left card, '
    'round the 22 majors. The right card is Δ places past the left card, and Δ is never 0, so it '
    'is never the left card itself.';
String mathRightMinor(String middle, int m) =>
    'The middle card, $middle, is a minor, number m = $m of the 56 (Bâtons, Coupes, Épées, '
    'Deniers, each from the As to the Roy, counted from 0). The right card is Δ places past the '
    'left card, round the 22 majors, and Δ is never 0, so it is never the left card itself.';
const String mathThreeHead = 'The three it could be';
const String mathPicked = 'picked';
const String mathThree = 'Once the left and middle cards are known, the right card can only be '
    'one of these three, one for each value of the hidden choice. Over every cast and draw, '
    'each right card is exactly as likely.';
const String mathMotionHead = 'The motion';
String mathLines(int first) => 'Lines $first and ${first + 1}';
String mathMoving(List<String> lines) =>
    lines.length == 1 ? 'line ${lines[0]} moves' : 'lines ${lines.join(' and ')} move';
const String mathMotion = 'Each card has a set of two lines: 1 and 2 the left card, 3 and 4 the '
    'middle, 5 and 6 the right. A card is 動 dòng when one of its lines moves, and 雙動 '
    'shuāngdòng when both do.';
const String mathSourcesHead = 'By hand or simulated';
const String mathCastBy = 'The cast';
const String mathMiddleBy = 'The middle card';
const String mathSources = 'The steering tosses, when a cast needs them, are always the app’s.';

// When the app has to do something itself (the math view and About).
const String steeringTitle = 'When the app has to do something itself';
const String steering =
    'Now and then (about once in 4,500 casts) the arithmetic needs a little more randomness to '
    'keep every card equally likely. The app adds it itself, without changing your cast or your '
    'hexagram. This is part of the system’s arithmetic, not of your cast.';
