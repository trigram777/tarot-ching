"""The coin cast, and the left card and hidden trit it derives (PROOF.md §1-2).

A cast is 18 ordered coins: line 1's three coins first, line 6's last. Read as an 18-bit number
with heads = 1 and line 1's first coin as the highest bit, it gives H in 0..262,143.

262,144 = 66 · 3,971 + 58, so the first 262,086 values give (L, t) = (H mod 22, ⌊H/22⌋ mod 3),
exactly uniform over 22 × 3. The 58 values above that are not recast: the hexagram stands, and
**steering tosses** (the three coins tossed once more, read the same way, 0..7) extend the
leftover until it lands in a whole number of 66-blocks:

    value, size = H - 262,086, 58
    value, size = value·8 + c, size·8        # 464 states: the first 462 = 66·7 resolve
    ...and the 2 that don't carry into further tosses the same way (2 → 16 → 128 → ...).

Each step keeps ``value`` uniform over ``size`` states, so whatever resolves is uniform over a
multiple of 66, and (L, t) stays exactly uniform; the hexagram keeps the true three-coin odds
because no cast is ever thrown away. One cast in about 4,520 needs a steering toss. About one
in a million needs more, and then at least three: 2 leftover states become 16 with the second
toss, too few for a block of 66, and the third resolves 66 of 128.
"""

from __future__ import annotations

from collections.abc import Iterable, Sequence
from dataclasses import dataclass

from .hexagram import Hexagram, Line

N_COINS = 18
SPACE = 1 << N_COINS  # 262,144
CELLS = 66  # 22 left cards × 3 trits
ACCEPT = SPACE - SPACE % CELLS  # 262,086


def coins_value(coins: Sequence[bool]) -> int:
    """Read ordered coins as a binary number, the first coin highest, heads = 1."""
    value = 0
    for coin in coins:
        value = value * 2 + int(bool(coin))
    return value


def value_coins(value: int, n: int) -> tuple[bool, ...]:
    return tuple(bool(value >> (n - 1 - i) & 1) for i in range(n))


@dataclass(frozen=True)
class Cast:
    coins: tuple[bool, ...]  # 18, line 1's three first

    def __post_init__(self) -> None:
        if len(self.coins) != N_COINS:
            raise ValueError(f"a cast is {N_COINS} coins, got {len(self.coins)}")

    @classmethod
    def from_value(cls, h: int) -> Cast:
        if not 0 <= h < SPACE:
            raise ValueError(f"H must be in 0..{SPACE - 1}, got {h}")
        return cls(value_coins(h, N_COINS))

    @property
    def h(self) -> int:
        return coins_value(self.coins)

    @property
    def lines(self) -> tuple[Line, ...]:
        return tuple(Line(self.coins[3 * i : 3 * i + 3]) for i in range(6))  # type: ignore[arg-type]

    @property
    def primary(self) -> Hexagram:
        return Hexagram(tuple(line.polarity for line in self.lines))  # type: ignore[arg-type]

    @property
    def outcome(self) -> Hexagram | None:
        """The relating hexagram, or None when no line moves."""
        if not any(line.moving for line in self.lines):
            return None
        return Hexagram(tuple(line.outcome_polarity for line in self.lines))  # type: ignore[arg-type]

    @property
    def needs_steering(self) -> bool:
        return self.h >= ACCEPT


@dataclass(frozen=True)
class Left:
    left: int  # L, the left card's major index
    trit: int  # t, hidden: picks the right card among the three the middle card allows
    steering_used: int  # how many steering tosses it took (0 for almost every cast)


class NeedsSteering(Exception):
    """The cast and the steering tosses given so far don't settle the left card yet."""


def derive_left(h: int, steering: Iterable[int] = ()) -> Left:
    """Derive (L, t) from H, using steering tosses (each 0..7) only if H needs them.

    Raises NeedsSteering if more tosses are needed, and ValueError if more were given than used.
    """
    tosses = list(steering)
    value, size, used = h, SPACE, 0
    while True:
        whole = size - size % CELLS
        if value < whole:
            if used < len(tosses):
                raise ValueError(f"{len(tosses)} steering tosses given, only {used} needed")
            return Left(left=value % 22, trit=(value // 22) % 3, steering_used=used)
        if used == len(tosses):
            raise NeedsSteering(f"this cast needs steering toss {used + 1}")
        toss = tosses[used]
        if not 0 <= toss < 8:
            raise ValueError(f"a steering toss is three coins, 0..7; got {toss}")
        value, size, used = (value - whole) * 8 + toss, (size - whole) * 8, used + 1
