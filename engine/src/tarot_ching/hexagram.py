"""Lines, trigrams and hexagrams of the three-coin cast.

Three coins make a line: heads counts 3 and tails 2, so the sum is 6 (old yin, moving),
7 (young yang), 8 (young yin) or 9 (old yang, moving). Lines are numbered 1 to 6 from the
bottom. A moving line flips in the outcome (relating) hexagram.

Hexagrams carry only their King Wen number, character and pinyin: no English names, judgments
or commentary.
"""

from __future__ import annotations

from dataclasses import dataclass

YANG, YIN = 1, 0


@dataclass(frozen=True)
class Trigram:
    symbol: str
    character: str
    pinyin: str

    @property
    def label(self) -> str:
        return f"{self.symbol} {self.character} {self.pinyin}"


# Keyed by the polarities of its lines, bottom to top.
TRIGRAMS: dict[tuple[int, int, int], Trigram] = {
    (1, 1, 1): Trigram("☰", "乾", "Qián"),
    (1, 1, 0): Trigram("☱", "兌", "Duì"),
    (1, 0, 1): Trigram("☲", "離", "Lí"),
    (1, 0, 0): Trigram("☳", "震", "Zhèn"),
    (0, 1, 1): Trigram("☴", "巽", "Xùn"),
    (0, 1, 0): Trigram("☵", "坎", "Kǎn"),
    (0, 0, 1): Trigram("☶", "艮", "Gèn"),
    (0, 0, 0): Trigram("☷", "坤", "Kūn"),
}

# The standard King Wen lookup: rows are the upper trigram, columns the lower, both in this order.
_KW_ORDER = ("Qián", "Zhèn", "Kǎn", "Gèn", "Kūn", "Xùn", "Lí", "Duì")
_KW_TABLE = (
    (1, 25, 6, 33, 12, 44, 13, 10),
    (34, 51, 40, 62, 16, 32, 55, 54),
    (5, 3, 29, 39, 8, 48, 63, 60),
    (26, 27, 4, 52, 23, 18, 22, 41),
    (11, 24, 7, 15, 2, 46, 36, 19),
    (9, 42, 59, 53, 20, 57, 37, 61),
    (14, 21, 64, 56, 35, 50, 30, 38),
    (43, 17, 47, 31, 45, 28, 49, 58),
)

# King Wen number -> (character, pinyin)
HEXAGRAM_NAMES: dict[int, tuple[str, str]] = {
    1: ("乾", "Qián"), 2: ("坤", "Kūn"), 3: ("屯", "Zhūn"), 4: ("蒙", "Méng"),
    5: ("需", "Xū"), 6: ("訟", "Sòng"), 7: ("師", "Shī"), 8: ("比", "Bǐ"),
    9: ("小畜", "Xiǎo Chù"), 10: ("履", "Lǚ"), 11: ("泰", "Tài"), 12: ("否", "Pǐ"),
    13: ("同人", "Tóng Rén"), 14: ("大有", "Dà Yǒu"), 15: ("謙", "Qiān"), 16: ("豫", "Yù"),
    17: ("隨", "Suí"), 18: ("蠱", "Gǔ"), 19: ("臨", "Lín"), 20: ("觀", "Guān"),
    21: ("噬嗑", "Shì Hé"), 22: ("賁", "Bì"), 23: ("剝", "Bō"), 24: ("復", "Fù"),
    25: ("無妄", "Wú Wàng"), 26: ("大畜", "Dà Chù"), 27: ("頤", "Yí"), 28: ("大過", "Dà Guò"),
    29: ("坎", "Kǎn"), 30: ("離", "Lí"), 31: ("咸", "Xián"), 32: ("恆", "Héng"),
    33: ("遯", "Dùn"), 34: ("大壯", "Dà Zhuàng"), 35: ("晉", "Jìn"), 36: ("明夷", "Míng Yí"),
    37: ("家人", "Jiā Rén"), 38: ("睽", "Kuí"), 39: ("蹇", "Jiǎn"), 40: ("解", "Xiè"),
    41: ("損", "Sǔn"), 42: ("益", "Yì"), 43: ("夬", "Guài"), 44: ("姤", "Gòu"),
    45: ("萃", "Cuì"), 46: ("升", "Shēng"), 47: ("困", "Kùn"), 48: ("井", "Jǐng"),
    49: ("革", "Gé"), 50: ("鼎", "Dǐng"), 51: ("震", "Zhèn"), 52: ("艮", "Gèn"),
    53: ("漸", "Jiàn"), 54: ("歸妹", "Guī Mèi"), 55: ("豐", "Fēng"), 56: ("旅", "Lǚ"),
    57: ("巽", "Xùn"), 58: ("兌", "Duì"), 59: ("渙", "Huàn"), 60: ("節", "Jié"),
    61: ("中孚", "Zhōng Fú"), 62: ("小過", "Xiǎo Guò"), 63: ("既濟", "Jì Jì"), 64: ("未濟", "Wèi Jì"),
}


@dataclass(frozen=True)
class Line:
    coins: tuple[bool, bool, bool]  # True = heads, in the order the coins are read

    @property
    def value(self) -> int:
        return 6 + sum(self.coins)

    @property
    def moving(self) -> bool:
        return self.value in (6, 9)

    @property
    def polarity(self) -> int:
        return YANG if self.value % 2 else YIN

    @property
    def outcome_polarity(self) -> int:
        return 1 - self.polarity if self.moving else self.polarity


@dataclass(frozen=True)
class Hexagram:
    """A static hexagram: six polarities, bottom to top."""

    polarities: tuple[int, int, int, int, int, int]

    @property
    def lower(self) -> Trigram:
        return TRIGRAMS[self.polarities[0:3]]  # type: ignore[index]

    @property
    def upper(self) -> Trigram:
        return TRIGRAMS[self.polarities[3:6]]  # type: ignore[index]

    @property
    def number(self) -> int:
        """The King Wen number, 1..64."""
        return _KW_TABLE[_KW_ORDER.index(self.upper.pinyin)][_KW_ORDER.index(self.lower.pinyin)]

    @property
    def character(self) -> str:
        return HEXAGRAM_NAMES[self.number][0]

    @property
    def pinyin(self) -> str:
        return HEXAGRAM_NAMES[self.number][1]

    @property
    def label(self) -> str:
        return f"{self.number} {self.character} {self.pinyin}"
