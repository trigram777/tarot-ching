"""PROOF.md §3: the right card, checked over every case."""
from collections import Counter
from fractions import Fraction

import pytest

from tarot_ching.cards import major
from tarot_ching.spread import offset, remaining_deck, right_card, right_options


def all_cases():
    for L in range(22):
        for t in range(3):
            for m in remaining_deck(L):
                yield L, t, m, right_card(L, t, m)


def test_middle_is_drawn_from_77():
    for L in range(22):
        deck = remaining_deck(L)
        assert len(deck) == 77 and major(L) not in deck


def test_no_major_repeats():  # Proof 3.1
    for L, t, m, R in all_cases():
        assert R != L
        if m.is_major:
            assert R != m.index


def test_major_branch_is_a_bijection_for_each_trit():  # Proof 3.2
    for L in range(22):
        for t in range(3):
            deltas = [offset(m, L, t) for m in remaining_deck(L) if m.is_major]
            assert sorted(deltas) == list(range(1, 22))


@pytest.mark.parametrize("branch,count", [("minor", 8), ("major", 3), ("both", 11)])
def test_right_is_exactly_1_in_21_given_left(branch, count):  # Proof 3.4, both branches
    for L in range(22):
        counts = Counter(R for L_, t, m, R in all_cases() if L_ == L
                         and (branch == "both" or (m.kind == branch)))
        assert set(counts) == set(range(22)) - {L}
        assert set(counts.values()) == {count}


def test_right_is_exactly_1_in_22_overall():  # Proof 3.5, L uniform
    mass = Counter()
    for L, t, m, R in all_cases():
        mass[R] += Fraction(1, 22 * 3 * 77)
    assert set(mass.values()) == {Fraction(1, 22)}


def test_left_and_middle_allow_exactly_three_right_cards():  # Proof 3.6
    for L in range(22):
        for m in remaining_deck(L):
            options = right_options(L, m)
            assert len(set(options)) == 3 and L not in options
            assert not m.is_major or m.index not in options


def test_pure_mode_cannot_be_flat():  # Proposition 3.3: why the trit is needed
    for L in range(22):
        counts = Counter(right_card(L, 0, m) for m in remaining_deck(L))
        assert sorted(Counter(counts.values()).items()) == [(3, 7), (4, 14)]
