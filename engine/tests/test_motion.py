import itertools
import math
from fractions import Fraction

from tarot_ching.cast import Cast
from tarot_ching.spread import Motion, motion_of

WAYS = {6: 1, 7: 3, 8: 3, 9: 1}  # of the 8 ways three coins land


def cast_of(values):
    return Cast(tuple(i < v - 6 for v in values for i in range(3)))


def test_line_sets_map_to_cards():
    assert motion_of(cast_of([6, 7, 8, 8, 8, 8])) == (Motion.DONG, Motion.STILL, Motion.STILL)
    assert motion_of(cast_of([7, 8, 9, 6, 8, 7])) == (Motion.STILL, Motion.SHUANGDONG, Motion.STILL)
    assert motion_of(cast_of([7, 8, 7, 8, 7, 9])) == (Motion.STILL, Motion.STILL, Motion.DONG)


def test_odds_of_a_still_spread():
    still = sum(Fraction(math.prod(WAYS[v] for v in vs), 8**6)
                for vs in itertools.product(WAYS, repeat=6)
                if cast_of(vs).outcome is None)
    assert still == Fraction(3, 4) ** 6  # 17.8%


def test_outcome_hexagram_iff_a_card_moves():
    for vs in itertools.product(WAYS, repeat=6):
        cast = cast_of(vs)
        assert (cast.outcome is not None) == any(m != Motion.STILL for m in motion_of(cast))
