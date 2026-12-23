"""Write the test vectors the app's port of the engine must reproduce exactly.

    python -m tarot_ching.vectors [OUT_DIR]      # default: the repo's vectors/

- cards.json      the 78 cards: id, numeral, name, name_is_printed, label, in canonical order
- hexagrams.json  the 64 hexagrams by line polarity (bottom first) with King Wen number and
                  trigrams, and all 4,096 line-value sequences with primary, outcome and motion
- left.json       H -> (L, t) for every H that needs steering, along every sequence of steering
                  tosses up to four deep (null where four don't settle it), plus a seeded
                  sample of the rest
- right.json      every (L, t, middle) -> R: 66 × 77 = 5,082 cases
- readings.json   whole readings, as ``Reading.to_dict`` gives them (the journal stores this
                  shape): a seeded sample of casts and middle cards, with every source, and
                  casts that need one steering toss and three

The tests check that the committed files match what this writes.
"""

from __future__ import annotations

import itertools
import json
import random
import sys
from pathlib import Path

from .cards import DECK
from .cast import ACCEPT, SPACE, Cast, NeedsSteering, derive_left
from .hexagram import Hexagram
from .spread import POSITIONS, Source, make_reading, motion_of, remaining_deck, right_card

REPO_VECTORS = Path(__file__).resolve().parents[3] / "vectors"


def cards() -> list[dict]:
    return [{"id": c.id, "numeral": c.numeral, "name": c.name, "name_is_printed": c.name_is_printed,
             "label": c.label} for c in DECK]


def _line_coins(value: int) -> tuple[bool, bool, bool]:
    heads = value - 6
    return tuple(i < heads for i in range(3))  # type: ignore[return-value]


def hexagrams() -> dict:
    statics = []
    for pol in itertools.product((0, 1), repeat=6):
        h = Hexagram(pol)  # type: ignore[arg-type]
        statics.append({"polarities": "".join(map(str, pol)), "number": h.number,
                        "character": h.character, "pinyin": h.pinyin,
                        "upper": h.upper.pinyin, "lower": h.lower.pinyin})
    casts = []
    for values in itertools.product((6, 7, 8, 9), repeat=6):
        coins = tuple(c for v in values for c in _line_coins(v))
        cast = Cast(coins)
        outcome = cast.outcome
        casts.append({"lines": "".join(map(str, values)), "primary": cast.primary.number,
                      "outcome": outcome.number if outcome else None,
                      "motion": [int(m) for m in motion_of(cast)]})
    return {"line_sets": dict(zip(POSITIONS, ("1-2", "3-4", "5-6"))),
            "static": statics, "casts": casts}


def left(depth: int = 4) -> list[dict]:
    rows = []
    rng = random.Random(1760)
    for h in sorted(rng.sample(range(ACCEPT), 500)) + [0, ACCEPT - 1]:
        d = derive_left(h)
        rows.append({"h": h, "steering": [], "left": d.left, "trit": d.trit})

    def walk(h: int, prefix: list[int]) -> None:
        try:
            d = derive_left(h, prefix)
        except NeedsSteering:
            if len(prefix) == depth:
                rows.append({"h": h, "steering": prefix, "left": None, "trit": None})
            else:
                for toss in range(8):
                    walk(h, prefix + [toss])
            return
        rows.append({"h": h, "steering": prefix, "left": d.left, "trit": d.trit})

    for h in range(ACCEPT, SPACE):
        walk(h, [])
    return rows


def right() -> list[dict]:
    return [{"left": L, "trit": t, "middle": m.id, "right": right_card(L, t, m)}
            for L in range(22) for t in range(3) for m in remaining_deck(L)]


def readings() -> list[dict]:
    rng = random.Random(1761)
    cases = [(h, []) for h in sorted(rng.sample(range(ACCEPT), 200))]
    cases += [(ACCEPT, [0]), (ACCEPT + 30, [5]), (SPACE - 1, [0]), (SPACE - 1, [6, 3, 7]),
              (SPACE - 1, [7, 0, 1])]
    rows = []
    for i, (h, steering) in enumerate(cases):
        left = derive_left(h, steering).left
        middle = rng.choice(remaining_deck(left))
        sources = (Source.PHYSICAL, Source.SIMULATED)
        reading = make_reading(Cast.from_value(h), middle, steering,
                               cast_source=sources[i % 2], middle_source=sources[i // 2 % 2])
        rows.append(reading.to_dict())
    return rows


def _dump(rows: object) -> str:
    """One JSON row a line for lists of rows, so a diff shows the case that changed."""
    if isinstance(rows, list):
        return "[\n" + ",\n".join(json.dumps(r, ensure_ascii=False) for r in rows) + "\n]\n"
    assert isinstance(rows, dict)
    parts = [f"{json.dumps(k)}: " + (_dump(v).rstrip("\n") if isinstance(v, list) else json.dumps(v, ensure_ascii=False))
             for k, v in rows.items()]
    return "{\n" + ",\n".join(parts) + "\n}\n"


def build() -> dict[str, str]:
    return {"cards.json": _dump(cards()), "hexagrams.json": _dump(hexagrams()),
            "left.json": _dump(left()), "right.json": _dump(right()),
            "readings.json": _dump(readings())}


def main(argv: list[str] | None = None) -> int:
    argv = sys.argv[1:] if argv is None else argv
    out = Path(argv[0]) if argv else REPO_VECTORS
    out.mkdir(parents=True, exist_ok=True)
    for name, text in build().items():
        (out / name).write_text(text, encoding="utf-8")
        print(f"wrote {out / name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
