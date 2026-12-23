"""PROOF.md §1, and §2: the steering tosses that replace the recast."""
from collections import Counter
from fractions import Fraction

import pytest

from tarot_ching.cast import ACCEPT, SPACE, Cast, NeedsSteering, derive_left


def test_the_rejection_tail():
    assert SPACE == 262_144 and ACCEPT == 262_086 == 66 * 3_971


def test_accepted_casts_give_l_and_t_exactly_uniform_and_independent():
    counts = Counter()
    for h in range(ACCEPT):
        d = derive_left(h)
        assert d == derive_left(h) and d.steering_used == 0
        assert (d.left, d.trit) == (h % 22, (h // 22) % 3)  # the placeholder's formula
        counts[d.left, d.trit] += 1
    assert len(counts) == 66 and set(counts.values()) == {3_971}


def test_every_rejected_cast_has_lines_1_to_4_old_yang():
    for h in range(ACCEPT, SPACE):
        assert [line.value for line in Cast.from_value(h).lines][:4] == [9, 9, 9, 9]
        assert Cast.from_value(h).needs_steering


def _explore(depth: int):
    """Exact mass of each (L, t) over every rejected cast and every steering sequence up to
    `depth` tosses, and the mass still unresolved."""
    resolved: Counter = Counter()
    unresolved = Fraction(0)

    def walk(h: int, prefix: list[int], mass: Fraction) -> None:
        nonlocal unresolved
        try:
            d = derive_left(h, prefix)
        except NeedsSteering:
            if len(prefix) == depth:
                unresolved += mass
                return
            for toss in range(8):
                walk(h, prefix + [toss], mass / 8)
            return
        resolved[d.left, d.trit] += mass

    for h in range(ACCEPT, SPACE):
        walk(h, [], Fraction(1, SPACE))
    return resolved, unresolved


@pytest.mark.parametrize("depth", [1, 2, 3, 4])
def test_steering_keeps_l_and_t_exactly_uniform(depth):
    resolved, unresolved = _explore(depth)
    assert len(resolved) == 66 and len(set(resolved.values())) == 1  # every cell the same mass
    assert sum(resolved.values()) + unresolved == Fraction(58, SPACE)


def test_steering_rarely_needs_a_second_toss():
    _, after_one = _explore(1)
    assert after_one == Fraction(2, SPACE * 8)  # 2 of the 464 states carry over
    _, after_two = _explore(2)
    assert after_two == after_one  # 16 states: too few for a block of 66
    _, after_three = _explore(3)
    assert after_three == after_one * Fraction(62, 128)  # 66 of 128 resolve


def test_first_steering_toss_matches_the_design_formula():
    for h in range(ACCEPT, SPACE):
        for c in range(8):
            h2 = (h - ACCEPT) * 8 + c
            if h2 < 462:
                d = derive_left(h, [c])
                assert (d.left, d.trit, d.steering_used) == (h2 % 22, (h2 // 22) % 3, 1)


def test_steering_errors():
    with pytest.raises(NeedsSteering):
        derive_left(SPACE - 1)
    with pytest.raises(ValueError):
        derive_left(0, [3])  # not needed
    with pytest.raises(ValueError):
        derive_left(SPACE - 1, [8])  # three coins make 0..7
