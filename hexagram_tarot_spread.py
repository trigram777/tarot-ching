#!/usr/bin/env python3
"""
Hexagram-to-Three-Card Tarot Quint Spread Calculator
-----------------------------------------------------
Converts an 18-bit coin-toss binary string (0 = Tails/2, 1 = Heads/3,
ordered in 6 groups of 3 bits from bottom Line 1 to top Line 6) into:
  1. Primary & Relating I Ching Hexagrams (with trigrams)
  2. Left Major Arcana Quint card L (and hidden trit t for exact 1/21 mode)
  3. Non-repeating Right Major Arcana Quint card R given Middle card M

Uses only the Python 3 standard library.
"""

from __future__ import annotations

import argparse
import random
import re
import sys
from typing import Dict, List, Optional, Tuple

MAJOR_ARCANA: List[Tuple[int, str, str, str]] = [
    (0, "0", "The Fool", "Le Mat"),
    (1, "I", "The Magician", "Le Bateleur"),
    (2, "II", "The High Priestess", "La Papesse"),
    (3, "III", "The Empress", "L'Impératrice"),
    (4, "IV", "The Emperor", "L'Empereur"),
    (5, "V", "The Hierophant", "Le Pape"),
    (6, "VI", "The Lovers", "L'Amoureux"),
    (7, "VII", "The Chariot", "Le Chariot"),
    (8, "VIII", "Strength", "La Force"),
    (9, "IX", "The Hermit", "L'Ermite"),
    (10, "X", "Wheel of Fortune", "La Roue de Fortune"),
    (11, "XI", "Justice", "La Justice"),
    (12, "XII", "The Hanged Man", "Le Pendu"),
    (13, "XIII", "Death", "Arcane XIII"),
    (14, "XIV", "Temperance", "Tempérance"),
    (15, "XV", "The Devil", "Le Diable"),
    (16, "XVI", "The Tower", "La Maison Dieu"),
    (17, "XVII", "The Star", "L'Étoile"),
    (18, "XVIII", "The Moon", "La Lune"),
    (19, "XIX", "The Sun", "Le Soleil"),
    (20, "XX", "Judgement", "Le Jugement"),
    (21, "XXI", "The World", "Le Monde"),
]

SUITS: List[Tuple[str, str]] = [
    ("Wands", "Bâtons"),
    ("Cups", "Coupes"),
    ("Swords", "Épées"),
    ("Pentacles", "Deniers"),
]

RANKS: List[Tuple[str, str]] = [
    ("Ace", "As"),
    ("Two", "Deux"),
    ("Three", "Trois"),
    ("Four", "Quatre"),
    ("Five", "Cinq"),
    ("Six", "Six"),
    ("Seven", "Sept"),
    ("Eight", "Huit"),
    ("Nine", "Neuf"),
    ("Ten", "Dix"),
    ("Page", "Valet"),
    ("Knight", "Cavalier"),
    ("Queen", "Reine"),
    ("King", "Roi"),
]

# Keyed by (line1_pol, line2_pol, line3_pol) from bottom to top: 1 = Yang, 0 = Yin
TRIGRAMS: Dict[Tuple[int, int, int], Tuple[str, str, str]] = {
    (1, 1, 1): ("Heaven", "Qian", "☰"),
    (1, 1, 0): ("Lake", "Dui", "☱"),
    (1, 0, 1): ("Fire", "Li", "☲"),
    (1, 0, 0): ("Thunder", "Zhen", "☳"),
    (0, 1, 1): ("Wind", "Xun", "☴"),
    (0, 1, 0): ("Water", "Kan", "☵"),
    (0, 0, 1): ("Mountain", "Gen", "☶"),
    (0, 0, 0): ("Earth", "Kun", "☷"),
}

LINE_META: Dict[int, Tuple[str, str, int, int]] = {
    # value: (label, bar_symbol, primary_pol, relating_pol)
    6: ("Old Yin (changing)", "--x--", 0, 1),
    7: ("Young Yang", "-----", 1, 1),
    8: ("Young Yin", "-- --", 0, 0),
    9: ("Old Yang (changing)", "--o--", 1, 0),
}

TRIT_MAX_VALID_H = 262085  # 262086..262143 (58 states) rejected for exact 1/21
PURE_MAX_VALID_H = 262129  # 262130..262143 (14 states) rejected for pure 2-card mod 22


def clean_bits(raw: str) -> str:
    return re.sub(r"[^01]", "", raw)


def minor_name(m_idx: int) -> str:
    suit_i, rank_i = divmod(m_idx, 14)
    return f"{RANKS[rank_i][0]} of {SUITS[suit_i][0]}"


def major_label(idx: int) -> str:
    num, roman, eng, fr = MAJOR_ARCANA[idx]
    return f"{num} ({roman}) — {eng} [{fr}]"


def parse_middle_card(spec: str, excluded_major: int) -> Tuple[str, int, str]:
    """
    Parses a Middle card specification:
      - Minor card: e.g. "3 of Cups", "Queen of Swords", "Ace of Wands", "10 of Pentacles",
        or "minor:16"
      - Major card: e.g. "9", "IX", "The Hermit", "Hermit", "major:9"
    Returns (kind, index, display_name).
    """
    s = spec.strip()
    if not s:
        raise ValueError("Middle card specification cannot be empty.")

    lower = s.lower()

    if lower.startswith("minor:"):
        m_idx = int(lower.split(":", 1)[1].strip())
        if not (0 <= m_idx <= 55):
            raise ValueError(f"Minor index out of range 0..55: {m_idx}")
        return ("minor", m_idx, f"{minor_name(m_idx)} (Minor #{m_idx})")

    if lower.startswith("major:"):
        maj_idx = int(lower.split(":", 1)[1].strip())
        if not (0 <= maj_idx <= 21):
            raise ValueError(f"Major index out of range 0..21: {maj_idx}")
        if maj_idx == excluded_major:
            raise ValueError(
                f"Major Arcana {major_label(maj_idx)} is already the Left card and cannot repeat."
            )
        return ("major", maj_idx, major_label(maj_idx))

    rank_aliases: Dict[str, int] = {
        "ace": 0, "a": 0, "1": 0, "as": 0,
        "two": 1, "2": 1, "deux": 1,
        "three": 2, "3": 2, "trois": 2,
        "four": 3, "4": 3, "quatre": 3,
        "five": 4, "5": 4, "cinq": 4,
        "six": 5, "6": 5,
        "seven": 6, "7": 6, "sept": 6,
        "eight": 7, "8": 7, "huit": 7,
        "nine": 8, "9": 8, "neuf": 8,
        "ten": 9, "10": 9, "dix": 9,
        "page": 10, "valet": 10, "jack": 10,
        "knight": 11, "cavalier": 11,
        "queen": 12, "reine": 12,
        "king": 13, "roi": 13,
    }
    suit_aliases: Dict[str, int] = {
        "wands": 0, "wand": 0, "batons": 0, "bâtons": 0,
        "cups": 1, "cup": 1, "coupes": 1,
        "swords": 2, "sword": 2, "epees": 2, "épées": 2,
        "pentacles": 3, "pentacle": 3, "coins": 3, "deniers": 3,
    }
    m_match = re.match(r"^([a-z0-9éâèê]+)\s+of\s+([a-zéâèê]+)$", lower)
    if m_match:
        r_tok, s_tok = m_match.group(1), m_match.group(2)
        if r_tok in rank_aliases and s_tok in suit_aliases:
            m_idx = suit_aliases[s_tok] * 14 + rank_aliases[r_tok]
            return ("minor", m_idx, f"{minor_name(m_idx)} (Minor #{m_idx})")

    roman_map = {
        "i": 1, "ii": 2, "iii": 3, "iv": 4, "v": 5, "vi": 6,
        "vii": 7, "viii": 8, "ix": 9, "x": 10, "xi": 11, "xii": 12,
        "xiii": 13, "xiv": 14, "xv": 15, "xvi": 16, "xvii": 17,
        "xviii": 18, "xix": 19, "xx": 20, "xxi": 21,
    }
    maj_idx: Optional[int] = None
    if lower.isdigit():
        val = int(lower)
        if 0 <= val <= 21:
            maj_idx = val
    elif lower in roman_map:
        maj_idx = roman_map[lower]
    else:
        for num, _rom, eng, fr in MAJOR_ARCANA:
            if lower == eng.lower() or lower == fr.lower() or lower == f"the {eng.lower()}":
                maj_idx = num
                break

    if maj_idx is not None:
        if maj_idx == excluded_major:
            raise ValueError(
                f"Major Arcana {major_label(maj_idx)} is already the Left card and cannot repeat."
            )
        return ("major", maj_idx, major_label(maj_idx))

    raise ValueError(
        f"Could not recognize Middle card '{spec}'. "
        "Use a Major Arcana (e.g. 'IX', 'The Hermit', '9') or Minor Arcana (e.g. '3 of Cups', 'Queen of Swords')."
    )


def build_hexagram(bits: str) -> List[Dict[str, object]]:
    lines = []
    for i in range(6):
        chunk = bits[3 * i : 3 * (i + 1)]
        val = 6 + chunk.count("1")
        label, sym, pri_pol, rel_pol = LINE_META[val]
        lines.append({
            "line_num": i + 1,
            "bits": chunk,
            "value": val,
            "label": label,
            "symbol": sym,
            "pri_pol": pri_pol,
            "rel_pol": rel_pol,
        })
    return lines


def compute_spread(bits: str, mode: str, middle_spec: str) -> None:
    cleaned = clean_bits(bits)
    if len(cleaned) != 18:
        raise ValueError(f"Expected exactly 18 binary digits (0/1), got {len(cleaned)} in '{bits}'.")

    h_val = int(cleaned, 2)
    max_valid = TRIT_MAX_VALID_H if mode == "trit" else PURE_MAX_VALID_H
    if h_val > max_valid:
        raise ValueError(
            f"18-bit integer H={h_val} falls in the rejection tail (> {max_valid}) "
            f"for '{mode}' mode. Toss again for exact uniformity."
        )

    left_l = h_val % 22
    trit_t = ((h_val // 22) % 3) if mode == "trit" else 0

    kind, m_idx, m_label = parse_middle_card(middle_spec, excluded_major=left_l)

    if kind == "minor":
        delta = ((m_idx + 7 * trit_t) % 21) + 1
        detail = f"Minor m={m_idx}; Delta = (({m_idx} + 7*{trit_t}) mod 21) + 1 = {delta}"
    else:
        d_dist = ((m_idx - left_l) % 22 + 22) % 22
        delta = (((4 * d_dist - 3 + 3 * trit_t) % 21) + 21) % 21 + 1
        detail = (
            f"Major d=(({m_idx} - {left_l}) mod 22)={d_dist}; "
            f"Delta = ((4*{d_dist} - 3 + 3*{trit_t}) mod 21) + 1 = {delta}"
        )

    right_r = (left_l + delta) % 22

    lines = build_hexagram(cleaned)
    low_pri = TRIGRAMS[(lines[0]["pri_pol"], lines[1]["pri_pol"], lines[2]["pri_pol"])]  # type: ignore[index]
    upp_pri = TRIGRAMS[(lines[3]["pri_pol"], lines[4]["pri_pol"], lines[5]["pri_pol"])]  # type: ignore[index]
    low_rel = TRIGRAMS[(lines[0]["rel_pol"], lines[1]["rel_pol"], lines[2]["rel_pol"])]  # type: ignore[index]
    upp_rel = TRIGRAMS[(lines[3]["rel_pol"], lines[4]["rel_pol"], lines[5]["rel_pol"])]  # type: ignore[index]

    print()
    print("=== I CHING HEXAGRAM (Line 6 Top -> Line 1 Bottom) ===")
    for ln in reversed(lines):
        print(
            f"  Line {ln['line_num']} [{ln['bits']}] -> {ln['value']}  {ln['symbol']}  {ln['label']}"
        )
    print(f"  Primary Hexagram : Upper {upp_pri[2]} {upp_pri[0]} ({upp_pri[1]}) / Lower {low_pri[2]} {low_pri[0]} ({low_pri[1]})")
    print(f"  Relating Hexagram: Upper {upp_rel[2]} {upp_rel[0]} ({upp_rel[1]}) / Lower {low_rel[2]} {low_rel[0]} ({low_rel[1]})")

    mode_label = "Trit-Enhanced Exact 1/21" if mode == "trit" else "Pure Two-Card (t=0)"
    print()
    print(f"=== THREE-CARD QUINT SPREAD ({mode_label}) ===")
    print(f"  18-bit H = {h_val} (binary: {cleaned})")
    print(f"  [LEFT  Quint] : {major_label(left_l)}   (L = {h_val} mod 22 = {left_l})")
    print(f"  [MIDDLE Card] : {m_label}")
    print(f"  [RIGHT Quint] : {major_label(right_r)}   (R = ({left_l} + {delta}) mod 22 = {right_r})")
    print(f"  Derivation    : t = {trit_t} | {detail}")
    print()


def main(argv: Optional[List[str]] = None) -> int:
    parser = argparse.ArgumentParser(
        description="Compute a non-repeating 3-card Tarot quint spread from an 18-bit I Ching coin cast."
    )
    parser.add_argument("--bits", type=str, help="18-bit binary string (0=Tails/2, 1=Heads/3)")
    parser.add_argument("--toss", action="store_true", help="Randomly toss 18 valid coins")
    parser.add_argument(
        "--middle",
        type=str,
        help="Middle card drawn (e.g. '3 of Cups', 'Queen of Swords', 'IX', 'The Hermit')",
    )
    parser.add_argument(
        "--mode",
        choices=["trit", "pure"],
        default="trit",
        help="Reduction rule: 'trit' for exact 1/21 conditional flatness (default), or 'pure' for t=0",
    )
    args = parser.parse_args(argv)

    try:
        if args.toss:
            max_valid = TRIT_MAX_VALID_H if args.mode == "trit" else PURE_MAX_VALID_H
            h_rand = random.randint(0, max_valid)
            bits = format(h_rand, "018b")
        elif args.bits:
            bits = args.bits
        else:
            raw_bits = input("Enter 18 coin tosses as 0/1 (or press Enter to toss randomly): ").strip()
            if not raw_bits:
                max_valid = TRIT_MAX_VALID_H if args.mode == "trit" else PURE_MAX_VALID_H
                bits = format(random.randint(0, max_valid), "018b")
            else:
                bits = raw_bits

        if args.middle:
            middle = args.middle
        else:
            middle = input("Enter drawn Middle card (e.g. '3 of Cups' or 'The Hermit'): ").strip()

        compute_spread(bits=bits, mode=args.mode, middle_spec=middle)
        return 0
    except ValueError as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
