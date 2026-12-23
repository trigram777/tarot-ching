"""The 78 cards of the Tarot de Marseille and their canonical indices.

The indices drive the math, so they never change: a major's index is its number (Le Mat is 0),
and a minor's is ``suit * 14 + rank`` with the suits in the order Bâtons, Coupes, Épées,
Deniers and the ranks As..Dix, Valet, Cavalier, Reine, Roi. This is the placeholder script's
order; changing it would change which middle card leads to which right card.

A card's name is the one printed on it in the CBD Tarot de Marseille (``art/cbd/original/``),
exactly as printed: capitals, the deck's spelling, its interpuncts (·) and apostrophes (’), and
its word breaks, run-together words included. Arcane XIII prints no name, so it has
none and is shown by its numeral. The pips print no name either; theirs is made in the deck's
style, from the rank in French and the suit as the suit's court cards mostly print it, and
``name_is_printed`` says so. Modern French and English names remain as aliases for parsing.
"""

from __future__ import annotations

import re
import unicodedata
from dataclasses import dataclass
from typing import Literal

Kind = Literal["major", "minor"]

# (index, numeral printed on the card or None, name printed on the card or None,
#  modern French name and English name, both used only as aliases)
MAJORS: tuple[tuple[int, str | None, str | None, str, str], ...] = (
    (0, None, "LE·MAT", "Le Mat", "The Fool"),
    (1, "I", "LE·BATELEUR", "Le Bateleur", "The Magician"),
    (2, "II", "LA·PAPESSE", "La Papesse", "The High Priestess"),
    (3, "III", "L’IMPERATRICE", "L'Impératrice", "The Empress"),
    (4, "IIII", "L’EMPEREUR", "L'Empereur", "The Emperor"),
    (5, "V", "LE·PAPE", "Le Pape", "The Hierophant"),
    (6, "VI", "LAMOVREVX", "L'Amoureux", "The Lovers"),
    (7, "VII", "LE CHARIOT", "Le Chariot", "The Chariot"),
    (8, "VIII", "LA JUSTICE", "La Justice", "Justice"),
    (9, "VIIII", "L’HERMITE", "L'Ermite", "The Hermit"),
    (10, "X", "L’A·ROVE·DE·FORTVNE", "La Roue de Fortune", "Wheel of Fortune"),
    (11, "XI", "LA·FORCE", "La Force", "Strength"),
    (12, "XII", "LE·PENDU", "Le Pendu", "The Hanged Man"),
    (13, "XIII", None, "Arcane XIII", "Death"),
    (14, "XIIII", "TEMPERANCE", "Tempérance", "Temperance"),
    (15, "XV", "LE·DIABLE", "Le Diable", "The Devil"),
    (16, "XVI", "LA·MAISON·DIEV", "La Maison Dieu", "The Tower"),
    (17, "XVII", "LE TOILLE", "L'Étoile", "The Star"),
    (18, "XVIII", "LA·LUNE", "La Lune", "The Moon"),
    (19, "XVIIII", "LE·SOLEIL", "Le Soleil", "The Sun"),
    (20, "XX", "LE·JUGEMENT", "Le Jugement", "Judgement"),
    (21, "XXI", "LE·MONDE", "Le Monde", "The World"),
)

# (modern French, English alias, the suit in a pip's name: as its court cards mostly print it)
SUITS: tuple[tuple[str, str, str], ...] = (
    ("Bâtons", "Wands", "DE BATON"),
    ("Coupes", "Cups", "DE COUPE"),
    ("Épées", "Swords", "D’EPEE"),
    ("Deniers", "Pentacles", "DE DENIERS"),
)

# (modern French, English alias, the rank in a pip's name)
RANKS: tuple[tuple[str, str, str | None], ...] = (
    ("As", "Ace", "AS"),
    ("Deux", "Two", "DEUX"),
    ("Trois", "Three", "TROIS"),
    ("Quatre", "Four", "QUATRE"),
    ("Cinq", "Five", "CINQ"),
    ("Six", "Six", "SIX"),
    ("Sept", "Seven", "SEPT"),
    ("Huit", "Eight", "HUIT"),
    ("Neuf", "Nine", "NEUF"),
    ("Dix", "Ten", "DIX"),
    ("Valet", "Page", None),
    ("Cavalier", "Knight", None),
    ("Reine", "Queen", None),
    ("Roi", "King", None),
)

# The court cards' names as printed: Valet, Cavalier, Reyne, Roy, in the suit order above.
COURTS: tuple[tuple[str, str, str, str], ...] = (
    ("VALET DEBATON·", "CAVALIER·DEBATON·", "REYNE DE BASTON·", "ROY·DE·BATON"),
    ("VALET·DE COUPE", "CAVALIER·DECOUPE", "REYNE DE COUPE", "ROY DE COUPE"),
    ("VALET·D’EPEE", "CAVALIER D’EPEE", "REYNE·DEPEE", "ROY·D EPEE"),
    ("VALET·DE·DENIERS", "CAVALIER·DE·DENIERS", "REYNE·DEDENIERS", "ROY·DE DENIERS"),
)

N_MAJORS = 22
N_MINORS = 56


@dataclass(frozen=True, order=True)
class Card:
    kind: Kind
    index: int

    def __post_init__(self) -> None:
        limit = N_MAJORS if self.kind == "major" else N_MINORS
        if self.kind not in ("major", "minor") or not 0 <= self.index < limit:
            raise ValueError(f"no such card: {self.kind}:{self.index}")

    @property
    def id(self) -> str:
        """A stable id, ``major:18`` or ``minor:24``, shared with the app and the test vectors."""
        return f"{self.kind}:{self.index}"

    @property
    def is_major(self) -> bool:
        return self.kind == "major"

    @property
    def numeral(self) -> str | None:
        return MAJORS[self.index][1] if self.is_major else None

    @property
    def name(self) -> str | None:
        """The name printed on the card (see the module's docstring); None for Arcane XIII."""
        if self.is_major:
            return MAJORS[self.index][2]
        suit, rank = divmod(self.index, 14)
        if rank >= 10:
            return COURTS[suit][rank - 10]
        return f"{RANKS[rank][2]} {SUITS[suit][2]}"

    @property
    def name_is_printed(self) -> bool:
        """Whether the name is the card's own: False for the pips, whose names are made."""
        return self.is_major or self.index % 14 >= 10

    @property
    def label(self) -> str:
        """The name with its numeral in front, as the card is shown: ``XVIII LA·LUNE``."""
        parts = [p for p in (self.numeral, self.name) if p]
        return " ".join(parts)


def major(index: int) -> Card:
    return Card("major", index)


def minor(index: int) -> Card:
    return Card("minor", index)


DECK: tuple[Card, ...] = tuple(major(i) for i in range(N_MAJORS)) + tuple(
    minor(i) for i in range(N_MINORS)
)


def _norm(text: str) -> str:
    text = unicodedata.normalize("NFKD", text.replace("’", "'").replace("·", " "))
    text = "".join(ch for ch in text if not unicodedata.combining(ch))
    return re.sub(r"\s+", " ", text.strip().lower())


_ROMAN = {
    "i": 1, "ii": 2, "iii": 3, "iv": 4, "iiii": 4, "v": 5, "vi": 6, "vii": 7, "viii": 8,
    "ix": 9, "viiii": 9, "x": 10, "xi": 11, "xii": 12, "xiii": 13, "xiv": 14, "xiiii": 14,
    "xv": 15, "xvi": 16, "xvii": 17, "xviii": 18, "xix": 19, "xviiii": 19, "xx": 20, "xxi": 21,
}


def _build_aliases() -> dict[str, Card]:
    aliases: dict[str, Card] = {}
    for idx, _numeral, printed, french, english in MAJORS:
        card = major(idx)
        for alias in (printed, french, english, english.removeprefix("The "), str(idx), card.label):
            if alias:
                aliases[_norm(alias)] = card
    for roman, idx in _ROMAN.items():
        aliases[roman] = major(idx)
    extra = {"mat": 0, "arcane sans nom": 13, "l'arcane sans nom": 13, "maison dieu": 16}
    for alias, idx in extra.items():
        aliases[alias] = major(idx)

    rank_words: list[list[str]] = [[fr, en] for fr, en, _ in RANKS]
    for i, words in enumerate(rank_words):
        if i < 10:
            words.append(str(i + 1))
    rank_words[0].append("a")
    rank_words[10] += ["jack", "knave"]
    rank_words[12].append("reyne")
    rank_words[13].append("roy")
    suit_words = [[fr, en, en.rstrip("s")] for fr, en, _ in SUITS]
    suit_words[0] += ["batons", "baton", "baston", "clubs"]
    suit_words[3] += ["coins", "coin", "denier"]
    suit_words[1] += ["coupe"]
    suit_words[2] += ["epee", "spades"]
    for s, sw in enumerate(suit_words):
        for r, rw in enumerate(rank_words):
            card = minor(s * 14 + r)
            for rank_word in rw:
                for suit_word in sw:
                    rw_, sw_ = _norm(rank_word), _norm(suit_word)
                    aliases[f"{rw_} of {sw_}"] = card
                    aliases[f"{rw_} de {sw_}"] = card
                    aliases[f"{rw_} d'{sw_}"] = card
                    aliases[f"{rw_} d' {sw_}"] = card
    for card in DECK:
        if card.name:
            aliases[_norm(card.name)] = card
            aliases[_norm(card.label)] = card
    return aliases


_ALIASES = _build_aliases()


def parse_card(spec: str) -> Card:
    """Read a card from an id (``major:18``, ``minor:24``) or a French or English name.

    Majors: ``LA·LUNE``, ``La Lune``, ``XVIII``, ``18``, ``The Moon``. Minors: ``REYNE DE BASTON·``,
    ``Valet de Coupes``, ``Page of Cups``, ``3 of Swords``. Accents, case, interpuncts and the kind
    of apostrophe don't matter.
    """
    s = _norm(spec)
    m = re.fullmatch(r"(major|minor)\s*:\s*(\d+)", s)
    if m:
        return Card(m.group(1), int(m.group(2)))  # type: ignore[arg-type]
    for candidate in (s, s.removeprefix("the ")):
        if candidate in _ALIASES:
            return _ALIASES[candidate]
    raise ValueError(
        f"unknown card {spec!r}: give a major (La Lune, XVIII, 18) or a minor "
        "(Valet de Coupes, 3 of Swords), or an id (major:18, minor:24)"
    )
