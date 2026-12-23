"""The entropy the fourth card can use, counted exactly over every cast.

Kept as the record of why the fourth card was dropped (PROOF.md §5): the
spread is always three cards now, and nothing in the engine uses this.

    uv run python lab/entropy.py        (from engine/)

The fourth card F comes after L, M and R are seen, so whatever chooses it must be what those
cards leave unused. M is drawn independently of the cast once L is known, and L, M and R together
fix the trit t (R is one of three, one per trit). So, given the three cards, the only chance left is
the rest of the cast: the casts that give this (L, t). This script counts them in every "cell"
(L, t, plus whatever else about the cast is conditioned on) and asks how far that is from what an
exactly even F needs: F's pool is 19 cards when M is a major (it excludes L, M, R) and 20 when M is
a minor, so a cell of N equally likely casts gives an exact F from the cast alone only if the pool
divides N. Otherwise N mod pool of its casts must be settled by calculator tosses (steering), and
that is the least any exact derivation can do (no derivation can put more than ⌊N/pool⌋ casts on
any card).

Levels of conditioning, coarse to fine (each is what a reading may show):
    all        every cast, as if each had a fourth card (the baseline: q = ⌊H/66⌋)
    moving     a line moves, so there is a fourth card
    cards      which cards are in motion (the fourth card's place)
    motion     each card still, 動 or 雙動 (the lines drawn to it)
    lines      which lines move (shown in the primary hexagram)
    hexagrams  every line's value: the primary and outcome hexagrams themselves

The 58 casts that need steering for L (lines 1 to 4 old yang) have no q of their own; their (L, t)
mass is spread by their first steering toss, exactly. They are counted as needing a calculator toss
for F too.
"""

from __future__ import annotations

from collections import Counter, defaultdict
from fractions import Fraction
from math import log2

from tarot_ching.cast import ACCEPT, CELLS, SPACE, NeedsSteering, derive_left

POOL_MAJOR, POOL_MINOR = 19, 20  # F's pool when M is a major / a minor
P_MAJOR = Fraction(21, 77)  # P(M is a major | L)


def heads(h: int, line: int) -> int:
    """Heads among line `line`'s three coins (0-based, line 1 first, in the highest bits)."""
    return bin(h >> (15 - 3 * line) & 7).count("1")


def moving_mask(h: int) -> int:
    return sum(1 << i for i in range(6) if heads(h, i) in (0, 3))


def outcome_value(h: int) -> int:
    """H': each moving line's three coins flipped (HHH <-> TTT): a bijection on the casts."""
    return h ^ sum(7 << (15 - 3 * i) for i in range(6) if heads(h, i) in (0, 3))


def level_key(level: str, h: int):
    m = moving_mask(h)
    if level == "all":
        return 0
    if m == 0:
        return None  # a still cast: no fourth card
    if level == "moving":
        return 1
    sets = tuple((m >> 2 * p & 1) + (m >> 2 * p + 1 & 1) for p in range(3))
    if level == "cards":
        return tuple(n > 0 for n in sets)
    if level == "motion":
        return sets
    if level == "lines":
        return m
    if level == "hexagrams":
        return tuple(6 + heads(h, i) for i in range(6))
    raise ValueError(level)


LEVELS = ("all", "moving", "cards", "motion", "lines", "hexagrams")


def steered_mass(h: int) -> dict[tuple[int, int], Fraction]:
    """The (L, t) mass of a cast that needs steering, over the calculator's tosses."""
    mass: dict[tuple[int, int], Fraction] = defaultdict(Fraction)
    for c in range(8):
        try:
            d = derive_left(h, [c])
            mass[d.left, d.trit] += Fraction(1, 8)
        except NeedsSteering:  # the leftover is uniform from here on, so it resolves evenly
            for cell in range(CELLS):
                mass[cell % 22, cell // 22] += Fraction(1, 8 * CELLS)
    return mass


def pct(x) -> str:
    return f"{100 * float(x):.4g}%"


def main() -> None:
    # counts[level][class][(L, t)] = unsteered casts; steer[level][class][(L, t)] = steered mass
    counts = {lv: defaultdict(Counter) for lv in LEVELS}
    steer = {lv: defaultdict(lambda: defaultdict(Fraction)) for lv in LEVELS}
    qmod = {lv: Counter() for lv in ("all", "moving")}  # (L, t, p, q mod p)
    outcome = Counter()  # facts about H' over moving casts
    joint = Counter()  # (L, t, L', t') over moving casts where both are unsteered

    for h in range(SPACE):
        keys = {lv: level_key(lv, h) for lv in LEVELS}
        if h < ACCEPT:
            cell = (h % 22, h // 22 % 3)
            q = h // CELLS
            for lv, k in keys.items():
                if k is not None:
                    counts[lv][k][cell] += 1
            for lv in qmod:
                if keys[lv] is not None:
                    for p in (POOL_MAJOR, POOL_MINOR):
                        qmod[lv][cell, p, q % p] += 1
        else:
            for cell, w in steered_mass(h).items():
                for lv, k in keys.items():
                    if k is not None:
                        steer[lv][k][cell] += w
        if keys["moving"] is not None:
            h2 = outcome_value(h)
            outcome["moving"] += 1
            outcome["outcome steered"] += h2 >= ACCEPT
            outcome["steered"] += h >= ACCEPT
            if h < ACCEPT and h2 < ACCEPT:
                outcome["same left"] += h2 % 22 == h % 22
                outcome["same cell"] += h2 % CELLS == h % CELLS
                outcome["odd shift"] += (h2 - h) % 2
                joint[h % 22, h // 22 % 3, h2 % 22, h2 // 22 % 3] += 1

    print(__doc__.split("\n\n")[0], end="\n\n")
    print("Mass per (L, t) over all casts: 2^18 / 66 =", f"{SPACE / CELLS:.3f}", "casts\n")

    for lv in LEVELS:
        report(lv, counts[lv], steer[lv])

    print("== q = ⌊H/66⌋ by itself, unsteered casts ==")
    for lv in qmod:
        for p in (POOL_MAJOR, POOL_MINOR):
            worst = 0.0
            for (L, t) in ((L, t) for L in range(22) for t in range(3)):
                row = [qmod[lv][(L, t), p, r] for r in range(p)]
                worst = max(worst, max(row) / min(row) - 1)
            print(f"  {lv:7} q mod {p}: most / least common residue in a cell, worst cell: +{pct(worst)}")
    print()

    print("== The outcome cast H' (moving casts) ==")
    n = outcome["moving"]
    print(f"  moving casts: {n:,} of {SPACE:,} ({pct(Fraction(n, SPACE))})")
    print(f"  H needs steering: {outcome['steered']}; H' needs steering: {outcome['outcome steered']}")
    both = sum(joint.values())
    print(f"  L' = L (the outcome's own left card repeats L): {pct(Fraction(outcome['same left'], both))}"
          f" (1/22 = {pct(Fraction(1, 22))})")
    per_cell = defaultdict(Counter)
    for (L, t, L2, t2), c in joint.items():
        per_cell[L, t][L2, t2] += c
    never = sum(1 for row in per_cell.values() for a in range(22) for b in range(3) if not row[a, b])
    hi = max(max(row.values()) for row in per_cell.values())
    print(f"  (L', t') given (L, t): {never} of {CELLS * CELLS} pairs never occur; the most common "
          f"has {hi} casts (even would be ~{both / CELLS / CELLS:.0f})")
    print(f"  of those, (L', t') = (L, t): {outcome['same cell']}; L' - L odd: "
          f"{pct(Fraction(outcome['odd shift'], both))} (only line 6's flip changes H's parity)")
    print("  H -> H' maps each class of every level but 'hexagrams' onto itself (it swaps 6 and 9 in")
    print("  'hexagrams'), so given any level H' has exactly the entropy H has: it adds no chance.")
    print()

    spread_size_report(counts, steer)


def spread_size_report(counts, steer) -> None:
    """L and R given the spread size: three cards (still) or four (a line moves)."""
    from tarot_ching.cards import DECK, major
    from tarot_ching.spread import right_card

    every = {cell: counts["all"][0][cell] + steer["all"][0].get(cell, 0) for cell in counts["all"][0]}
    moving = {cell: counts["moving"][1][cell] + steer["moving"][1].get(cell, 0) for cell in every}
    sizes = {"three": {c: every[c] - moving[c] for c in every}, "four": moving}
    print("== L, t and R given the spread size (they are exact over all casts) ==")
    for name, mass in sizes.items():
        total = sum(mass.values())
        l_off = t_off = r_off = rl_off = 0.0
        p_r = Counter()
        for L in range(22):
            ml = sum(mass[L, t] for t in range(3))
            l_off = max(l_off, abs(float(ml * 22 / total) - 1))
            t_off = max(t_off, max(abs(float(mass[L, t] * 3 / ml) - 1) for t in range(3)))
            p_rl = Counter()
            for t in range(3):
                for m in DECK:
                    if m != major(L):
                        p_rl[right_card(L, t, m)] += Fraction(mass[L, t], 77)
            rl_off = max(rl_off, max(abs(float(p_rl[r] * 21 / ml) - 1) for r in range(22) if r != L))
            p_r.update(p_rl)
        r_off = max(abs(float(p_r[r] * 22 / total) - 1) for r in range(22))
        print(f"  {name} cards ({pct(total / SPACE)} of casts): L off 1/22 by {pct(l_off)}; t given L off"
              f" 1/3 by {pct(t_off)}; R given L off 1/21 by {pct(rl_off)}; R off 1/22 by {pct(r_off)}")
    print()


def report(lv: str, classes, steered) -> None:
    total = Fraction(0)
    toss = {POOL_MAJOR: Fraction(0), POOL_MINOR: Fraction(0)}
    small = {POOL_MAJOR: Fraction(0), POOL_MINOR: Fraction(0)}
    bits = 0.0
    empty = cells = 0
    divisible = {POOL_MAJOR: 0, POOL_MINOR: 0}
    skew_lt = skew_l = 0.0
    sizes = []
    for k in set(classes) | set(steered):
        row, srow = classes.get(k, Counter()), steered.get(k, {})
        mass = sum(row.values()) + sum(srow.values(), Fraction(0))
        total += mass
        per_l = Counter()
        for L in range(22):
            for t in range(3):
                n, s = row.get((L, t), 0), srow.get((L, t), Fraction(0))
                cells += 1
                per_l[L] += n + s
                if n + s == 0:
                    empty += 1
                    continue
                skew_lt = max(skew_lt, abs(float((n + s) * CELLS / mass) - 1))
                for p in toss:
                    toss[p] += n % p + s
                    if n < p:
                        small[p] += n + s
                    divisible[p] += n % p == 0 and n > 0
                if n:
                    bits += (n + float(s)) * log2(n)
                sizes.append(n)
        skew_l = max(skew_l, max(abs(float(per_l[L] * 22 / mass) - 1) for L in range(22)))
    sizes.sort()
    mixed = P_MAJOR * toss[POOL_MAJOR] + (1 - P_MAJOR) * toss[POOL_MINOR]
    print(f"== {lv}: {len(set(classes) | set(steered))} classes, {float(total):,.0f} casts ==")
    print(f"  (L, t) given the class: worst cell off 1/66 by {pct(skew_lt)}; L off 1/22 by {pct(skew_l)};"
          f" {empty} of {cells} cells impossible")
    print(f"  casts in a cell (unsteered): median {sizes[len(sizes) // 2]}, range {sizes[0]}..{sizes[-1]};"
          f" mean {bits / float(total):.2f} bits (a pool of 20 is {log2(20):.2f})")
    print(f"  cells the pool divides: 19 → {divisible[19]}, 20 → {divisible[20]} of {cells - empty}")
    print(f"  readings whose cell has fewer casts than the pool: 19 → {pct(small[19] / total)},"
          f" 20 → {pct(small[20] / total)}")
    print(f"  least share of readings an exact F must leave to calculator tosses:"
          f" M major {pct(toss[19] / total)}, M minor {pct(toss[20] / total)}, overall {pct(mixed / total)}")
    print()


if __name__ == "__main__":
    main()
