/// "Doing it by hand", shown before the first reading, and About, which keeps it after that
/// from there: the credits, how it works, the source, the licenses, privacy and the
/// version.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../text.dart' as text;
import '../ui/look.dart';
import 'common.dart';

/// A page of text at a reading measure, with a way back when it has one.
class _Page extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  final bool back;

  /// A button right after the text, at its right edge, kept in view if the text scrolls.
  final Widget? action;

  const _Page({this.title, required this.children, this.back = true, this.action});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final wide = isWide(MediaQuery.sizeOf(context));
    return Scaffold(
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: back ? const BackArrow() : const SizedBox(width: 48),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  // The action follows the text, at the column's right edge; when the text is
                  // longer than the screen, the text scrolls and the action stays in view.
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          padding: EdgeInsets.fromLTRB(8, 18, 24, action == null ? 24 : 8),
                          children: [
                            if (title != null) ...[
                              Text(title!, style: titleStyle(look, wide)),
                              const SizedBox(height: 12),
                            ],
                            ...children,
                          ],
                        ),
                      ),
                      if (action != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 24, 12),
                          child: Align(alignment: Alignment.centerRight, child: action),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _paragraphs(BuildContext context, List<String> paragraphs) {
  final look = Look.of(context);
  final wide = isWide(MediaQuery.sizeOf(context));
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final p in paragraphs)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(p, style: bodyStyle(look, wide)),
        ),
    ],
  );
}

Widget _heading(BuildContext context, String s) {
  final look = Look.of(context);
  return Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(s, style: TextStyle(fontSize: 18, color: look.ink)),
  );
}

/// "Doing it by hand", before the first reading.
class ByHandScreen extends StatelessWidget {
  final VoidCallback onContinue;

  const ByHandScreen({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return _Page(
      title: text.byHandTitle,
      back: false,
      action: FilledButton(
        onPressed: onContinue,
        style: inkButton(look),
        child: const Text(text.byHandContinue),
      ),
      children: [_paragraphs(context, text.byHand)],
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    Widget link(String label, VoidCallback onTap) => Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(foregroundColor: look.ink, padding: EdgeInsets.zero),
        child: Text(label),
      ),
    );
    void licenseText(String title, String asset) => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LicenseTextScreen(title: title, asset: asset),
      ),
    );

    return _Page(
      title: text.appName,
      children: [
        _paragraphs(context, [text.aboutIntro]),
        _heading(context, text.byHandTitle),
        _paragraphs(context, text.byHand),
        _heading(context, text.howItWorksTitle),
        _paragraphs(context, text.howItWorks),
        _heading(context, text.steeringTitle),
        _paragraphs(context, [text.steering]),
        _heading(context, text.credits),
        _paragraphs(context, [text.cardCredit, text.jodorowskyCredit, text.fontCredit]),
        _heading(context, text.sourceTitle),
        SelectableText(text.source, style: bodyStyle(look, isWide(MediaQuery.sizeOf(context)))),
        const SizedBox(height: 10),
        _heading(context, text.privacyTitle),
        _paragraphs(context, [kIsWeb ? text.privacyWeb : text.privacy]),
        const SizedBox(height: 6),
        link(text.artLicense, () => licenseText(text.artLicense, 'assets/cards/LICENSE.txt')),
        link(text.fontLicense, () => licenseText(text.fontLicense, 'assets/fonts/OFL.txt')),
        link(
          text.packageLicenses,
          () => showLicensePage(
            context: context,
            applicationName: text.appName,
            applicationVersion: text.appVersion,
          ),
        ),
        const SizedBox(height: 10),
        Text(text.version(text.appVersion), style: TextStyle(color: look.faint)),
      ],
    );
  }
}

/// A license's text, as bundled.
class LicenseTextScreen extends StatelessWidget {
  final String title;
  final String asset;

  const LicenseTextScreen({super.key, required this.title, required this.asset});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return _Page(
      title: title,
      children: [
        FutureBuilder<String>(
          future: rootBundle.loadString(asset),
          builder: (context, snap) => Text(
            snap.data ?? '',
            style: TextStyle(fontSize: 12.5, color: look.ink, height: 1.4, fontFamily: mono),
          ),
        ),
      ],
    );
  }
}
