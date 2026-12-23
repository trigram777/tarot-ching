/// What the screens share: the type sizes, the buttons in the ink, and leaving a reading.
library;

import 'package:material_ui/material_ui.dart';

import '../text.dart' as text;
import '../ui/look.dart';

TextStyle titleStyle(Look look, bool wide) =>
    TextStyle(fontSize: wide ? 26 : 21, color: look.ink, height: 1.25);

TextStyle bodyStyle(Look look, bool wide) =>
    TextStyle(fontSize: wide ? 16 : 14.5, color: look.ink, height: 1.45);

ButtonStyle inkButton(Look look) =>
    FilledButton.styleFrom(backgroundColor: look.ink, foregroundColor: look.paper);

ButtonStyle outlineButton(Look look) => OutlinedButton.styleFrom(
    foregroundColor: look.ink, side: BorderSide(color: look.ink.withValues(alpha: 0.6)));

/// Ask before leaving a reading that isn't saved yet (a reading abandoned before its
/// right card is shown is not kept).
Future<bool> confirmLeave(BuildContext context) async {
  final look = Look.of(context);
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(text.abandonTitle),
      content: const Text(text.abandonBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(foregroundColor: look.ink),
          child: const Text(text.abandonNo),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: look.ink),
          child: const Text(text.abandonYes),
        ),
      ],
    ),
  );
  return leave ?? false;
}

/// Leave the reading for home, asking first.
Future<void> leaveReading(BuildContext context) async {
  if (await confirmLeave(context) && context.mounted) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}

/// The system back gesture asks before it leaves a reading in progress.
class LeaveGuard extends StatelessWidget {
  final bool guard;
  final Widget child;

  const LeaveGuard({super.key, required this.guard, required this.child});

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !guard,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) leaveReading(context);
        },
        child: child,
      );
}

/// The way out of a reading in progress, top left.
class CloseReadingButton extends StatelessWidget {
  const CloseReadingButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.close),
        tooltip: text.abandonYes,
        color: Look.of(context).ink,
        onPressed: () => Navigator.of(context).maybePop(),
      );
}

/// The back arrow, top left, for screens outside a reading.
class BackArrow extends StatelessWidget {
  const BackArrow({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        color: Look.of(context).ink,
        onPressed: () => Navigator.of(context).maybePop(),
      );
}
