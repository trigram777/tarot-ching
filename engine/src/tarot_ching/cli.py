"""tarot-ching: compute a spread from your own cast and card, or simulate what you don't do.

    tarot-ching --ask                            # toss your coins and draw your card as it asks
    tarot-ching --coins "HHT TTH HTH THT HHH TTT" --middle "Valet de Coupes"
    tarot-ching                                  # simulate the cast and the draw
    tarot-ching --json --math

The best way to use it is to do as much of it for real as you can: toss real coins, and draw the
middle card from a real deck after taking the left card out of it. Coins are read in order:
line 1 (the bottom line) first, and within each line the same three coins in the same order
every time. Steering tosses are never yours: the calculator makes them.
"""

from __future__ import annotations

import argparse
import json
import random
import re
import sys
from dataclasses import dataclass

from .cards import Card, major, parse_card
from .cast import ACCEPT, Cast
from .spread import (
    POSITIONS, POWERS, Motion, Reading, Source, left_of, new_reading, offset, toss_coins,
)

YANG_BAR, YIN_BAR = "━━━━━━━", "━━━ ━━━"
MOVING_MARK = {6: "×", 9: "○"}
MOTION_TEXT = {Motion.STILL: "still", Motion.DONG: "動 dòng", Motion.SHUANGDONG: "雙動 shuāngdòng"}


def parse_coins(text: str, count: int = 18) -> tuple[bool, ...]:
    """H/T or 1/0, with any spacing or punctuation between them."""
    cleaned = re.sub(r"[\s,;|/_-]", "", text.upper())
    bad = set(cleaned) - set("HT10")
    if bad:
        raise ValueError(f"coins are H/T or 1/0, not {''.join(sorted(bad))!r}")
    if len(cleaned) != count:
        raise ValueError(f"expected {count} coins, got {len(cleaned)}")
    return tuple(ch in "H1" for ch in cleaned)


@dataclass
class Asked:
    cast: Cast
    cast_source: Source
    steering: list[int]
    middle: Card | None


def ask(prompt_input=input, say=print, rng: random.Random | None = None) -> Asked:
    """Walk the user through tossing their own coins and drawing their own card, in the
    system's order: the cast (and so the left card) first, then the draw from what's left."""
    rng = rng or random.SystemRandom()
    say("Toss three coins for each line, bottom line first. Read them in the same order every time.")
    say("Press Enter at line 1 to have the cast simulated instead.")
    coins: list[bool] = []
    for n in range(1, 7):
        while True:
            text = prompt_input(f"  line {n}: ").strip()
            if not text and n == 1:
                break
            try:
                coins += parse_coins(text, 3)
                break
            except ValueError as exc:
                say(f"  {exc}")
        if not coins:
            break
    if coins:
        cast, source = Cast(tuple(coins)), Source.PHYSICAL
    else:
        cast, source = Cast(toss_coins(18, rng)), Source.SIMULATED
    left, steering = left_of(cast, rng)
    return Asked(cast, source, steering, _ask_middle(prompt_input, say, major(left.left)))


def _ask_middle(prompt_input, say, left: Card) -> Card | None:
    say(f"Your left card is {left.label}. Take it out of your deck, shuffle, and draw one card.")
    while True:
        text = prompt_input("  middle card (Enter to simulate the draw): ").strip()
        if not text:
            return None
        try:
            card = parse_card(text)
        except ValueError as exc:
            say(f"  {exc}")
            continue
        if card == left:
            say("  that's the left card: put it aside and draw again")
            continue
        return card


def render(reading: Reading, *, math: bool = False) -> str:
    out: list[str] = []
    coins = "".join("H" if c else "T" for c in reading.cast.coins)
    source = "your coins" if reading.cast_source is Source.PHYSICAL else "simulated"
    out.append(f"Cast      {' '.join(coins[i:i + 3] for i in range(0, 18, 3))}   (line 1 first; {source})")
    out.append("")
    for n, line in reversed(list(enumerate(reading.cast.lines, start=1))):
        bar = YANG_BAR if line.polarity else YIN_BAR
        out.append(f"  {n}  {bar}  {line.value} {MOVING_MARK.get(line.value, ' ')}")
    out.append("")
    p = reading.primary
    out.append(f"Primary   {p.label}    {p.upper.label} over {p.lower.label}")
    if reading.outcome:
        o = reading.outcome
        out.append(f"Outcome   {o.label}    {o.upper.label} over {o.lower.label}")
    else:
        out.append("Outcome   none: no line moves, a still spread")
    out.append("")
    width = max(len(c.label) for c in (reading.left, reading.middle, reading.right))
    for pos, power, card, motion in zip(
        POSITIONS, POWERS, (reading.left, reading.middle, reading.right), reading.motion
    ):
        note = "   (simulated draw)" if pos == "middle" and reading.middle_source is Source.SIMULATED else ""
        out.append(f"  {pos:<7} {card.label:<{width}}   {power:<6} {MOTION_TEXT[motion]}{note}")
    if math:
        out.append("")
        out.extend(render_math(reading))
    return "\n".join(out)


def render_math(reading: Reading) -> list[str]:
    d, h = reading.derived, reading.cast.h
    lines = [f"H = {h}"]
    if d.steering_used:
        tosses = "toss" if d.steering_used == 1 else "tosses"
        made = " ".join(format(v, "03b").replace("1", "H").replace("0", "T") for v in reading.steering)
        lines.append(f"H ≥ {ACCEPT}: the calculator's steering {tosses} ({made}) settled "
                     f"L = {d.left}, t = {d.trit}")
    else:
        lines.append(f"L = H mod 22 = {d.left}    t = ⌊H/22⌋ mod 3 = {d.trit}")
    m = reading.middle
    delta = offset(m, d.left, d.trit)
    if m.is_major:
        dd = (m.index - d.left) % 22
        lines.append(f"middle is major {m.index}: d = ({m.index} − {d.left}) mod 22 = {dd}; "
                     f"Δ = ((4·{dd} − 3 + 3·{d.trit}) mod 21) + 1 = {delta}")
    else:
        lines.append(f"middle is minor {m.index}: Δ = (({m.index} + 7·{d.trit}) mod 21) + 1 = {delta}")
    lines.append(f"R = (L + Δ) mod 22 = ({d.left} + {delta}) mod 22 = {reading.right.index}")
    options = ", ".join(major(r).label for r in reading.right_options)
    lines.append(f"the three right cards this left and middle allow (t = 0, 1, 2): {options}")
    return lines


def main(argv: list[str] | None = None, prompt_input=input) -> int:
    ap = argparse.ArgumentParser(prog="tarot-ching", description=__doc__.split("\n\n")[0])
    ap.add_argument("--ask", action="store_true", help="walk through your own cast and draw")
    ap.add_argument("--coins", help="your cast: 18 coins, H/T or 1/0, line 1 first")
    ap.add_argument("--middle", help="the middle card you drew from your deck")
    ap.add_argument("--math", action="store_true", help="show how each card was derived")
    ap.add_argument("--json", action="store_true", help="print the reading as JSON")
    args = ap.parse_args(argv)

    try:
        if args.ask:
            if args.coins or args.middle:
                raise ValueError("--ask asks for the coins and the card itself")
            a = ask(prompt_input)
            reading = new_reading(cast=a.cast, middle=a.middle, steering=a.steering,
                                  cast_source=a.cast_source)
        else:
            cast = Cast(parse_coins(args.coins)) if args.coins else None
            middle = parse_card(args.middle) if args.middle else None
            if middle is not None and cast is None:
                raise ValueError("a card drawn before the cast: use --ask, which simulates the cast "
                                 "first and then asks for your draw")
            reading = new_reading(cast=cast, middle=middle)
    except ValueError as exc:
        print(f"tarot-ching: {exc}", file=sys.stderr)
        return 1

    if args.json:
        print(json.dumps(reading.to_dict(), ensure_ascii=False, indent=2))
    else:
        if args.ask:
            print()
        print(render(reading, math=args.math))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
