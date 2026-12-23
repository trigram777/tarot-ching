/// The journal: the readings, newest first, each by its date, its
/// hexagrams and its three cards; opening one shows its spread as it was, with its question and
/// notes. On a tablet the list is beside the reading it has open.
library;

import 'package:material_ui/material_ui.dart' hide Card;

import '../engine/engine.dart';
import '../files/files.dart';
import '../journal.dart';
import '../text.dart' as text;
import '../ui/card_view.dart';
import '../ui/look.dart';
import 'spread_screen.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

/// 13 Dec 2026, 20:15
String dateLabel(DateTime t) {
  final l = t.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.day} ${_months[l.month - 1]} ${l.year}, ${two(l.hour)}:${two(l.minute)}';
}

/// 30 → 44, or 30 when no line moves; the arrow drawn, since the serif has none.
Widget hexagramsLabel(Reading r, TextStyle style) {
  final size = style.fontSize!;
  return Text.rich(TextSpan(style: style, children: [
    TextSpan(text: '${r.primary.number}'),
    if (r.outcome != null) ...[
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: size * 0.3),
          child: CustomPaint(
              size: Size(size * 1.1, size * 0.6), painter: ArrowPainter(style.color!)),
        ),
      ),
      TextSpan(text: '${r.outcome!.number}'),
    ],
  ]));
}

Future<bool> confirmDelete(BuildContext context) async {
  final look = Look.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(text.deleteTitle),
      content: const Text(text.deleteBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(foregroundColor: look.ink),
          child: const Text(text.deleteNo),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: look.ink),
          child: const Text(text.deleteYes),
        ),
      ],
    ),
  );
  return yes ?? false;
}

class JournalScreen extends StatefulWidget {
  /// Where an export goes and an import comes from; a test passes its own.
  final Files files;

  const JournalScreen({super.key, this.files = const DeviceFiles()});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  /// The reading open beside the list, on a tablet.
  String? _open;

  Future<void> _delete(Entry entry, {bool pop = false}) async {
    if (!await confirmDelete(context) || !mounted) return;
    // The journal changes at once; its file is written behind.
    JournalScope.read(context).delete(entry.id);
    if (pop) Navigator.of(context).pop();
    if (_open == entry.id) setState(() => _open = null);
  }

  /// The file picker is open, or a file on its way.
  bool _busy = false;

  /// Do one thing with a file, then say what came of it; null says nothing.
  Future<void> _withFile(Future<String?> Function() work) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final said = await work();
    if (!mounted) return;
    setState(() => _busy = false);
    if (said == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(said)));
  }

  Future<String?> _export() async {
    final journal = JournalScope.read(context);
    final count = journal.entries.length;
    final day = DateTime.now().toIso8601String().split('T').first;
    try {
      final saved = await widget.files.save('tarot-ching-journal-$day.json', journal.export());
      return saved ? text.exported(count) : null;
    } on Object catch (e) {
      debugPrint('the journal could not be exported: $e');
      return text.exportFailed;
    }
  }

  Future<String?> _import() async {
    final journal = JournalScope.read(context);
    try {
      final bytes = await widget.files.open();
      if (bytes == null) return null;
      final (:added, :already) = await journal.import(bytes);
      return text.imported(added, already);
    } on FormatException catch (e) {
      debugPrint('the file could not be imported: $e');
      return text.importUnreadable;
    } on Object catch (e) {
      debugPrint('the journal could not be imported: $e');
      return text.importFailed;
    }
  }

  void _openOnPhone(Entry entry) {
    final journal = JournalScope.read(context);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (routeContext) => SpreadScreen(
        reading: entry.reading,
        entryId: entry.id,
        onDelete: () async {
          if (!await confirmDelete(routeContext) || !routeContext.mounted) return;
          journal.delete(entry.id);
          Navigator.of(routeContext).pop();
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final wide = isWide(MediaQuery.sizeOf(context));
    final entries = JournalScope.of(context).entries;
    final open = _open == null ? null : JournalScope.of(context).byId(_open!);

    final list = entries.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(text.journalEmpty,
                  textAlign: TextAlign.center, style: TextStyle(color: look.faint)),
            ),
          )
        : ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: entries.length,
            separatorBuilder: (_, _) =>
                Divider(height: 1, color: look.faint.withValues(alpha: 0.25)),
            itemBuilder: (context, i) {
              final e = entries[i];
              return EntryTile(
                entry: e,
                selected: wide && e.id == _open,
                onTap: () => wide ? setState(() => _open = e.id) : _openOnPhone(e),
              );
            },
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text(text.journal),
        toolbarHeight: wide ? 56 : 48,
        actions: [
          TextButton(
            onPressed: _busy ? null : () => _withFile(_import),
            style: TextButton.styleFrom(foregroundColor: look.ink),
            child: const Text(text.importJournal),
          ),
          TextButton(
            onPressed: _busy || entries.isEmpty ? null : () => _withFile(_export),
            style: TextButton.styleFrom(foregroundColor: look.ink),
            child: const Text(text.exportJournal),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: !wide
            ? list
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 360, child: list),
                  VerticalDivider(width: 1, color: look.faint.withValues(alpha: 0.3)),
                  Expanded(
                    child: open == null
                        ? Center(
                            child: Text(entries.isEmpty ? '' : text.selectAReading,
                                style: TextStyle(color: look.faint)))
                        : SpreadScreen(
                            key: ValueKey(open.id),
                            reading: open.reading,
                            entryId: open.id,
                            embedded: true,
                            onDelete: () => _delete(open),
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// A reading in the list: its date, its hexagrams, its question if any, and its three cards.
class EntryTile extends StatelessWidget {
  final Entry entry;
  final bool selected;
  final VoidCallback onTap;

  const EntryTile({super.key, required this.entry, required this.onTap, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final r = entry.reading;
    final cards = [r.left, r.middle, r.right];
    return Semantics(
      button: true,
      selected: selected,
      label: '${dateLabel(entry.saved)}. Hexagram ${r.primary.number} ${r.primary.pinyin}'
          '${r.outcome == null ? '' : ', changing to ${r.outcome!.number} ${r.outcome!.pinyin}'}. '
          '${cards.map((c) => c.spokenLabel).join(', ')}.'
          '${entry.question.isEmpty ? '' : ' ${entry.question}'}',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: selected ? look.ink.withValues(alpha: 0.06) : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            for (final c in cards) ...[
              CardImage(asset: cardAsset(c), height: 72),
              const SizedBox(width: 4),
            ],
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dateLabel(entry.saved), style: TextStyle(color: look.ink, fontSize: 15)),
                  hexagramsLabel(r, TextStyle(color: look.faint, fontSize: 13.5)),
                  if (entry.question.isNotEmpty)
                    Text(entry.question,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: look.faint, fontSize: 13.5, fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
