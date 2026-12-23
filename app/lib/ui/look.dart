/// The look: paper and ink, one serif; a card in motion is highlighted in the ink, and gold marks
/// only the hexagram's moving lines.
library;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The wider layout, chosen by screen size, not device type.
bool isWide(Size screen) => screen.shortestSide >= 600;

/// Android's own serif (Noto Serif on stock Android), for every Latin text in the app; on the
/// web, which has no fonts of its own to give, the bundled subsets of Noto Serif
/// (tool/subset_latin.py).
const String latinSerif = kIsWeb ? 'NotoSerif' : 'serif';

/// The license texts: Android's monospace; on the web, the bundled serif.
const String mono = kIsWeb ? latinSerif : 'monospace';

/// The bundled subset of Noto Serif TC (tool/subset_font.py), for the hexagram characters and
/// 動 and 雙動, marked zh-Hant so they keep their traditional forms.
const String hanSerif = 'NotoSerifTC';
const Locale zhHant = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');

class Look {
  final String id;
  final String description;
  final Brightness brightness;
  final Color paper;
  final Color ink;

  /// Secondary text and rules: ink, lighter.
  final Color faint;

  /// The moving lines in the hexagram, and nothing else. A card's highlight is the ink: a colour
  /// around a card would lend it a meaning, colour being part of the Marseille's language.
  final Color gold;

  const Look({
    required this.id,
    required this.description,
    required this.brightness,
    required this.paper,
    required this.ink,
    required this.faint,
    required this.gold,
  });

  /// The look of the theme in force: the light one, or the dark one when the phone is dark.
  static Look of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? looks[1] : looks[0];

  ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: ink,
      brightness: brightness,
    ).copyWith(
      surface: paper,
      onSurface: ink,
      primary: ink,
      onPrimary: paper,
      secondary: gold,
      outline: faint,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: paper,
      canvasColor: paper,
      dialogTheme: DialogThemeData(backgroundColor: paper),
      appBarTheme: AppBarTheme(
          backgroundColor: paper, foregroundColor: ink, elevation: 0, scrolledUnderElevation: 0),
      fontFamily: latinSerif,
      fontFamilyFallback: const [hanSerif],
    );
  }

  /// Han text: the hexagram characters, 動, 雙動.
  TextStyle han(double size, {Color? color}) => TextStyle(
        fontFamily: hanSerif,
        fontFamilyFallback: const [latinSerif],
        locale: zhHant,
        fontSize: size,
        color: color ?? ink,
        height: 1.2,
      );
}

const _paper = Color(0xFFFBFAF6);
const _ink = Color(0xFF1A1917);
const _night = Color(0xFF151412);
const _moon = Color(0xFFE9E6DF);

const List<Look> looks = [
  Look(
    id: 'light',
    description: 'paper and ink, the moving lines in dark gold',
    brightness: Brightness.light,
    paper: _paper,
    ink: _ink,
    faint: Color(0xFF726E66), // 4.9:1 on the paper, past WCAG's 4.5
    gold: Color(0xFFA67C12),
  ),
  Look(
    id: 'dark',
    description: 'the dark theme, the moving lines in gold',
    brightness: Brightness.dark,
    paper: _night,
    ink: _moon,
    faint: Color(0xFF9A958B),
    gold: Color(0xFFD8AE45),
  ),
];
