"""The spread: left card from the cast, middle card drawn, right card derived (PROOF.md §3),
and the cards the moving lines put in motion.

The cast and the middle card are the user's own when they can be: coins they tossed, a card they
drew from a real deck (``Source.PHYSICAL``). Whatever they don't do is simulated
(``Source.SIMULATED``). Steering tosses are never the user's: they are part of the algorithm, not
of the cast, so the calculator always makes them itself.

Once the left and middle cards are seen, the right card is one of exactly three, and the hidden
trit picks which (``right_options``). The evenness holds over the draw, not over what the reader
can see.

The spread is always three cards. A moving line marks the card its set of lines maps to (lines 1-2
the left, 3-4 the middle, 5-6 the right) as 動 dòng, or 雙動 shuāngdòng when both lines of the set
move; the outcome hexagram shows where they move to.
"""

from __future__ import annotations

import random
from collections.abc import Sequence
from dataclasses import dataclass, field
from enum import Enum, IntEnum

from .cards import DECK, Card, major
from .cast import Cast, Left, NeedsSteering, derive_left
from .hexagram import Hexagram

POSITIONS = ("left", "middle", "right")
POWERS = ("earth", "human", "heaven")  # line sets 1-2, 3-4, 5-6, in the same order


class Source(str, Enum):
    PHYSICAL = "physical"  # the user's own coins or deck
    SIMULATED = "simulated"  # the calculator's random numbers


class Motion(IntEnum):
    STILL = 0
    DONG = 1  # 動 dòng: one line of the card's set moves
    SHUANGDONG = 2  # 雙動 shuāngdòng: both lines of the set move


def offset(middle: Card, left: int, trit: int) -> int:
    """Δ in 1..21: the right card is (L + Δ) mod 22."""
    if not middle.is_major:
        return (middle.index + 7 * trit) % 21 + 1
    if middle.index == left:
        raise ValueError("the middle card can't be the left card")
    d = (middle.index - left) % 22
    return (4 * d - 3 + 3 * trit) % 21 + 1


def right_card(left: int, trit: int, middle: Card) -> int:
    return (left + offset(middle, left, trit)) % 22


def right_options(left: int, middle: Card) -> tuple[int, int, int]:
    """The three right cards the left and middle cards allow, for trit 0, 1 and 2."""
    return tuple(right_card(left, t, middle) for t in range(3))  # type: ignore[return-value]


def motion_of(cast: Cast) -> tuple[Motion, Motion, Motion]:
    """Each card's motion, left to right: how many lines of its set move."""
    lines = cast.lines
    return tuple(Motion(lines[2 * p].moving + lines[2 * p + 1].moving) for p in range(3))  # type: ignore[return-value]


def remaining_deck(left: int) -> tuple[Card, ...]:
    """The 77 cards the middle card is drawn from."""
    return tuple(card for card in DECK if card != major(left))


@dataclass(frozen=True)
class Reading:
    cast: Cast
    steering: tuple[int, ...]
    derived: Left
    middle: Card
    right: Card
    cast_source: Source = Source.PHYSICAL
    middle_source: Source = Source.PHYSICAL
    motion: tuple[Motion, Motion, Motion] = field(init=False)

    def __post_init__(self) -> None:
        object.__setattr__(self, "motion", motion_of(self.cast))

    @property
    def left(self) -> Card:
        return major(self.derived.left)

    @property
    def primary(self) -> Hexagram:
        return self.cast.primary

    @property
    def outcome(self) -> Hexagram | None:
        return self.cast.outcome

    @property
    def right_options(self) -> tuple[int, int, int]:
        return right_options(self.derived.left, self.middle)

    def to_dict(self) -> dict:
        def hexagram(h: Hexagram | None) -> dict | None:
            if h is None:
                return None
            return {"number": h.number, "character": h.character, "pinyin": h.pinyin,
                    "upper": h.upper.pinyin, "lower": h.lower.pinyin}

        def card(c: Card) -> dict:
            return {"id": c.id, "label": c.label}

        return {
            "sources": {"cast": self.cast_source.value, "middle": self.middle_source.value},
            "coins": "".join("H" if c else "T" for c in self.cast.coins),
            "h": self.cast.h,
            "steering": list(self.steering),
            "lines": [line.value for line in self.cast.lines],
            "primary": hexagram(self.primary),
            "outcome": hexagram(self.outcome),
            "trit": self.derived.trit,
            "cards": {"left": card(self.left), "middle": card(self.middle), "right": card(self.right)},
            "right_options": [major(r).id for r in self.right_options],
            "motion": {pos: m.name.lower() for pos, m in zip(POSITIONS, self.motion)},
        }


def make_reading(
    cast: Cast,
    middle: Card,
    steering: Sequence[int] = (),
    *,
    cast_source: Source = Source.PHYSICAL,
    middle_source: Source = Source.PHYSICAL,
) -> Reading:
    """A reading from a given cast, middle card and steering tosses. Raises NeedsSteering if the
    cast needs a steering toss that wasn't given; ``new_reading`` makes them itself."""
    derived = derive_left(cast.h, steering)
    if middle == major(derived.left):
        raise ValueError(
            f"the middle card can't be the left card, {middle.label}: "
            "take the left card out of the deck before drawing"
        )
    right = major(right_card(derived.left, derived.trit, middle))
    return Reading(cast, tuple(steering), derived, middle, right, cast_source, middle_source)


def toss_coins(n: int, rng: random.Random) -> tuple[bool, ...]:
    return tuple(rng.getrandbits(1) == 1 for _ in range(n))


def steer(h: int, rng: random.Random) -> list[int]:
    """The steering tosses a cast needs, made by the calculator: none for almost every cast."""
    tosses: list[int] = []
    while True:
        try:
            derive_left(h, tosses)
            return tosses
        except NeedsSteering:
            tosses.append(rng.randrange(8))


def left_of(cast: Cast, rng: random.Random | None = None) -> tuple[Left, list[int]]:
    """The left card and trit of a cast, with the steering tosses it took. Pass those tosses on
    to ``new_reading`` so the reading keeps this left card."""
    tosses = steer(cast.h, rng or random.SystemRandom())
    return derive_left(cast.h, tosses), tosses


def new_reading(
    cast: Cast | None = None,
    middle: Card | None = None,
    rng: random.Random | None = None,
    steering: Sequence[int] | None = None,
    cast_source: Source | None = None,
) -> Reading:
    """A reading from the user's own cast and middle card, simulating whichever isn't given.

    The steering tosses are always the calculator's: pass ``steering`` only to reuse the ones
    ``left_of`` already made for this cast (to show the left card before the draw).
    ``cast_source`` marks a given cast that was simulated earlier.
    """
    rng = rng or random.SystemRandom()
    if cast_source is None:
        cast_source = Source.PHYSICAL if cast is not None else Source.SIMULATED
    middle_source = Source.PHYSICAL if middle is not None else Source.SIMULATED
    if cast is None:
        cast = Cast(toss_coins(18, rng))
    tosses = list(steering) if steering is not None else steer(cast.h, rng)
    derived = derive_left(cast.h, tosses)
    if middle is None:
        middle = rng.choice(remaining_deck(derived.left))
    return make_reading(cast, middle, tosses, cast_source=cast_source, middle_source=middle_source)
