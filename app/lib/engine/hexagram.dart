/// Lines, trigrams and hexagrams of the three-coin cast.
///
/// A port of `engine/src/tarot_ching/hexagram.py`, which is the spec. Three coins make a line:
/// heads counts 3 and tails 2, so the sum is 6 (old yin, moving), 7 (young yang), 8 (young yin)
/// or 9 (old yang, moving). Lines are numbered 1 to 6 from the bottom. A moving line flips in the
/// outcome hexagram.
///
/// Hexagrams carry only their King Wen number, character and pinyin: no English names, judgments
/// or commentary.
library;

const int yang = 1;
const int yin = 0;

class Trigram {
  final String symbol;
  final String character;
  final String pinyin;

  const Trigram(this.symbol, this.character, this.pinyin);

  String get label => '$symbol $character $pinyin';
}

/// Keyed by the polarities of its lines, bottom to top, read as a binary number with the bottom
/// line highest: (1, 1, 0) is 0b110.
const Map<int, Trigram> trigrams = {
  0x7: Trigram('☰', '乾', 'Qián'),
  0x6: Trigram('☱', '兌', 'Duì'),
  0x5: Trigram('☲', '離', 'Lí'),
  0x4: Trigram('☳', '震', 'Zhèn'),
  0x3: Trigram('☴', '巽', 'Xùn'),
  0x2: Trigram('☵', '坎', 'Kǎn'),
  0x1: Trigram('☶', '艮', 'Gèn'),
  0x0: Trigram('☷', '坤', 'Kūn'),
};

// The standard King Wen lookup: rows are the upper trigram, columns the lower, both in this order.
const List<String> _kwOrder = ['Qián', 'Zhèn', 'Kǎn', 'Gèn', 'Kūn', 'Xùn', 'Lí', 'Duì'];
const List<List<int>> _kwTable = [
  [1, 25, 6, 33, 12, 44, 13, 10],
  [34, 51, 40, 62, 16, 32, 55, 54],
  [5, 3, 29, 39, 8, 48, 63, 60],
  [26, 27, 4, 52, 23, 18, 22, 41],
  [11, 24, 7, 15, 2, 46, 36, 19],
  [9, 42, 59, 53, 20, 57, 37, 61],
  [14, 21, 64, 56, 35, 50, 30, 38],
  [43, 17, 47, 31, 45, 28, 49, 58],
];

/// King Wen number -> (character, pinyin).
const Map<int, (String, String)> hexagramNames = {
  1: ('乾', 'Qián'), 2: ('坤', 'Kūn'), 3: ('屯', 'Zhūn'), 4: ('蒙', 'Méng'),
  5: ('需', 'Xū'), 6: ('訟', 'Sòng'), 7: ('師', 'Shī'), 8: ('比', 'Bǐ'),
  9: ('小畜', 'Xiǎo Chù'), 10: ('履', 'Lǚ'), 11: ('泰', 'Tài'), 12: ('否', 'Pǐ'),
  13: ('同人', 'Tóng Rén'), 14: ('大有', 'Dà Yǒu'), 15: ('謙', 'Qiān'), 16: ('豫', 'Yù'),
  17: ('隨', 'Suí'), 18: ('蠱', 'Gǔ'), 19: ('臨', 'Lín'), 20: ('觀', 'Guān'),
  21: ('噬嗑', 'Shì Hé'), 22: ('賁', 'Bì'), 23: ('剝', 'Bō'), 24: ('復', 'Fù'),
  25: ('無妄', 'Wú Wàng'), 26: ('大畜', 'Dà Chù'), 27: ('頤', 'Yí'), 28: ('大過', 'Dà Guò'),
  29: ('坎', 'Kǎn'), 30: ('離', 'Lí'), 31: ('咸', 'Xián'), 32: ('恆', 'Héng'),
  33: ('遯', 'Dùn'), 34: ('大壯', 'Dà Zhuàng'), 35: ('晉', 'Jìn'), 36: ('明夷', 'Míng Yí'),
  37: ('家人', 'Jiā Rén'), 38: ('睽', 'Kuí'), 39: ('蹇', 'Jiǎn'), 40: ('解', 'Xiè'),
  41: ('損', 'Sǔn'), 42: ('益', 'Yì'), 43: ('夬', 'Guài'), 44: ('姤', 'Gòu'),
  45: ('萃', 'Cuì'), 46: ('升', 'Shēng'), 47: ('困', 'Kùn'), 48: ('井', 'Jǐng'),
  49: ('革', 'Gé'), 50: ('鼎', 'Dǐng'), 51: ('震', 'Zhèn'), 52: ('艮', 'Gèn'),
  53: ('漸', 'Jiàn'), 54: ('歸妹', 'Guī Mèi'), 55: ('豐', 'Fēng'), 56: ('旅', 'Lǚ'),
  57: ('巽', 'Xùn'), 58: ('兌', 'Duì'), 59: ('渙', 'Huàn'), 60: ('節', 'Jié'),
  61: ('中孚', 'Zhōng Fú'), 62: ('小過', 'Xiǎo Guò'), 63: ('既濟', 'Jì Jì'), 64: ('未濟', 'Wèi Jì'),
};

class Line {
  /// The three coins, true = heads, in the order they are read.
  final List<bool> coins;

  Line(List<bool> coins) : coins = List.unmodifiable(coins) {
    if (coins.length != 3) throw ArgumentError('a line is three coins, got ${coins.length}');
  }

  int get value => 6 + coins.where((c) => c).length;
  bool get moving => value == 6 || value == 9;
  int get polarity => value.isOdd ? yang : yin;
  int get outcomePolarity => moving ? 1 - polarity : polarity;
}

/// A static hexagram: six polarities, bottom to top.
class Hexagram {
  final List<int> polarities;

  Hexagram(List<int> polarities) : polarities = List.unmodifiable(polarities) {
    if (polarities.length != 6 || polarities.any((p) => p != yin && p != yang)) {
      throw ArgumentError('a hexagram is six polarities, 0 or 1: $polarities');
    }
  }

  static int _key(Iterable<int> lines) => lines.fold(0, (k, p) => k * 2 + p);

  Trigram get lower => trigrams[_key(polarities.sublist(0, 3))]!;
  Trigram get upper => trigrams[_key(polarities.sublist(3, 6))]!;

  /// The King Wen number, 1..64.
  int get number => _kwTable[_kwOrder.indexOf(upper.pinyin)][_kwOrder.indexOf(lower.pinyin)];

  String get character => hexagramNames[number]!.$1;
  String get pinyin => hexagramNames[number]!.$2;
  String get label => '$number $character $pinyin';

  @override
  bool operator ==(Object other) =>
      other is Hexagram && _key(other.polarities) == _key(polarities);

  @override
  int get hashCode => _key(polarities);
}
