import itertools

from tarot_ching.cast import Cast
from tarot_ching.hexagram import HEXAGRAM_NAMES, TRIGRAMS, Hexagram, Line


def hexagram(lower: str, upper: str) -> Hexagram:
    by_name = {t.pinyin: pol for pol, t in TRIGRAMS.items()}
    return Hexagram(by_name[lower] + by_name[upper])


def test_king_wen_numbers_are_a_permutation_of_1_to_64():
    numbers = [Hexagram(p).number for p in itertools.product((0, 1), repeat=6)]
    assert sorted(numbers) == list(range(1, 65))
    assert set(HEXAGRAM_NAMES) == set(range(1, 65))


def test_known_hexagrams():
    assert hexagram("Qián", "Qián").number == 1
    assert hexagram("Kūn", "Kūn").number == 2
    assert hexagram("Zhèn", "Kǎn").number == 3   # water over thunder
    assert hexagram("Qián", "Kūn").number == 11  # earth over heaven
    assert hexagram("Kūn", "Qián").number == 12
    assert hexagram("Lí", "Kǎn").number == 63
    assert hexagram("Kǎn", "Lí").number == 64
    assert hexagram("Kūn", "Lí").label == "35 晉 Jìn"


def test_trigrams_read_bottom_to_top():
    assert TRIGRAMS[(1, 0, 0)].pinyin == "Zhèn"  # one yang line at the bottom
    assert TRIGRAMS[(0, 0, 1)].pinyin == "Gèn"   # one yang line at the top
    assert TRIGRAMS[(1, 1, 0)].pinyin == "Duì"   # open at the top


def test_line_values_from_three_coins():
    for coins in itertools.product((False, True), repeat=3):
        line = Line(coins)
        assert line.value == {0: 6, 1: 7, 2: 8, 3: 9}[sum(coins)]
    assert Line((False, False, False)).moving and Line((True, True, True)).moving
    assert Line((True, False, False)).polarity == 1  # 7, young yang
    assert Line((True, True, False)).polarity == 0   # 8, young yin


def test_outcome_flips_only_moving_lines():
    cast = Cast.from_value(int("110100101001000001", 2))  # 8 7 8 7 6 7
    assert [line.value for line in cast.lines] == [8, 7, 8, 7, 6, 7]
    assert cast.primary.polarities == (0, 1, 0, 1, 0, 1)
    assert cast.outcome.polarities == (0, 1, 0, 1, 1, 1)
    still = Cast.from_value(int("100100100100100100", 2))
    assert still.outcome is None
