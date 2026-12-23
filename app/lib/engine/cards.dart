/// The 78 cards of the Tarot de Marseille and their canonical indices.
///
/// A port of `engine/src/tarot_ching/cards.py`, which is the spec: read its docstring for why the
/// indices and names are what they are. The indices drive the math, so they never change: a
/// major's index is its number (Le Mat is 0), and a minor's is `suit * 14 + rank`, with the suits
/// in the order Bâtons, Coupes, Épées, Deniers and the ranks As..Dix, Valet, Cavalier, Reine, Roi.
///
/// A card's name is the one printed on it in the CBD deck, exactly as printed; Arcane XIII has
/// none, and the pips' names are made in the deck's style (`nameIsPrinted` is false for them).
/// The Python module's parser of free-text names is not ported: the app picks cards by id.
library;

enum Kind { major, minor }

const int nMajors = 22;
const int nMinors = 56;

/// (numeral printed on the card or null, name printed on the card or null), by index.
const List<(String?, String?)> majorsPrinted = [
  (null, 'LE·MAT'),
  ('I', 'LE·BATELEUR'),
  ('II', 'LA·PAPESSE'),
  ('III', 'L’IMPERATRICE'),
  ('IIII', 'L’EMPEREUR'),
  ('V', 'LE·PAPE'),
  ('VI', 'LAMOVREVX'),
  ('VII', 'LE CHARIOT'),
  ('VIII', 'LA JUSTICE'),
  ('VIIII', 'L’HERMITE'),
  ('X', 'L’A·ROVE·DE·FORTVNE'),
  ('XI', 'LA·FORCE'),
  ('XII', 'LE·PENDU'),
  ('XIII', null),
  ('XIIII', 'TEMPERANCE'),
  ('XV', 'LE·DIABLE'),
  ('XVI', 'LA·MAISON·DIEV'),
  ('XVII', 'LE TOILLE'),
  ('XVIII', 'LA·LUNE'),
  ('XVIIII', 'LE·SOLEIL'),
  ('XX', 'LE·JUGEMENT'),
  ('XXI', 'LE·MONDE'),
];

/// The suit in a pip's name, as the suit's court cards mostly print it, in suit order.
const List<String> suitsInPipNames = ['DE BATON', 'DE COUPE', 'D’EPEE', 'DE DENIERS'];

/// The suits' modern French names, in suit order (the picker's tabs).
const List<String> suitNames = ['Bâtons', 'Coupes', 'Épées', 'Deniers'];

/// The rank in a pip's name, As..Dix.
const List<String> pipRanks = [
  'AS', 'DEUX', 'TROIS', 'QUATRE', 'CINQ', 'SIX', 'SEPT', 'HUIT', 'NEUF', 'DIX', //
];

/// The court cards' names as printed: Valet, Cavalier, Reyne, Roy, in suit order.
const List<List<String>> courtsPrinted = [
  ['VALET DEBATON·', 'CAVALIER·DEBATON·', 'REYNE DE BASTON·', 'ROY·DE·BATON'],
  ['VALET·DE COUPE', 'CAVALIER·DECOUPE', 'REYNE DE COUPE', 'ROY DE COUPE'],
  ['VALET·D’EPEE', 'CAVALIER D’EPEE', 'REYNE·DEPEE', 'ROY·D EPEE'],
  ['VALET·DE·DENIERS', 'CAVALIER·DE·DENIERS', 'REYNE·DEDENIERS', 'ROY·DE DENIERS'],
];

class Card implements Comparable<Card> {
  final Kind kind;
  final int index;

  const Card._(this.kind, this.index);

  factory Card(Kind kind, int index) {
    final limit = kind == Kind.major ? nMajors : nMinors;
    if (index < 0 || index >= limit) {
      throw ArgumentError('no such card: ${kind.name}:$index');
    }
    return Card._(kind, index);
  }

  /// A card from its id, `major:18` or `minor:24`.
  factory Card.fromId(String id) {
    final m = RegExp(r'^(major|minor):(\d+)$').firstMatch(id);
    if (m == null) throw FormatException('not a card id', id);
    return Card(Kind.values.byName(m.group(1)!), int.parse(m.group(2)!));
  }

  /// A stable id, `major:18` or `minor:24`, shared with the Python engine and the test vectors.
  String get id => '${kind.name}:$index';

  bool get isMajor => kind == Kind.major;

  String? get numeral => isMajor ? majorsPrinted[index].$1 : null;

  /// For a minor, its suit (0..3, in suit order) and rank (0..13, As..Roi).
  int get suit => isMajor ? throw StateError('a major has no suit') : index ~/ 14;
  int get rank => isMajor ? throw StateError('a major has no rank') : index % 14;

  /// The name printed on the card; null for Arcane XIII.
  String? get name {
    if (isMajor) return majorsPrinted[index].$2;
    if (rank >= 10) return courtsPrinted[suit][rank - 10];
    return '${pipRanks[rank]} ${suitsInPipNames[suit]}';
  }

  /// Whether the name is the card's own: false for the pips, whose names are made.
  bool get nameIsPrinted => isMajor || index % 14 >= 10;

  /// The name with its numeral in front, as the card is shown: `XVIII LA·LUNE`.
  String get label => [numeral, name].whereType<String>().join(' ');

  /// The label as a screen reader is given it, the numeral in Arabic figures: `18 LA·LUNE`.
  /// TalkBack spells some Roman numerals out letter by letter (I, V, VI, VIIII, X, XVIIII, XX:
  /// heard on a device), and the deck's VIIII and XIIII aren't the usual forms.
  String get spokenLabel => [if (numeral != null) '$index', name].whereType<String>().join(' ');

  /// The stem of the card's image in `art/cbd/`, named as the scans are: the majors a01..a21
  /// with Le Mat a22, and the suits Bâtons b, Coupes c, Deniers d, Épées e (not the canonical
  /// suit order), each 01..14 from the As to the Roy.
  String get artStem {
    if (isMajor) return 'a${(index == 0 ? 22 : index).toString().padLeft(2, '0')}';
    return '${'bced'[suit]}${(rank + 1).toString().padLeft(2, '0')}';
  }

  @override
  bool operator ==(Object other) => other is Card && other.kind == kind && other.index == index;

  @override
  int get hashCode => Object.hash(kind, index);

  @override
  int compareTo(Card other) =>
      kind != other.kind ? kind.index - other.kind.index : index - other.index;

  @override
  String toString() => 'Card($id)';
}

Card major(int index) => Card(Kind.major, index);
Card minor(int index) => Card(Kind.minor, index);

/// The 78 cards in canonical order: the majors, then the minors.
final List<Card> deck = List.unmodifiable([
  for (var i = 0; i < nMajors; i++) major(i),
  for (var i = 0; i < nMinors; i++) minor(i),
]);
