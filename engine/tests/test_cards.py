from tarot_ching.cards import DECK, Card, major, minor, parse_card
import pytest


def test_deck_is_78_distinct_cards():
    assert len(DECK) == 78 and len(set(DECK)) == 78
    assert len({c.id for c in DECK}) == 78


def test_canonical_minor_order_is_the_placeholders():
    # suit * 14 + rank; suits Bâtons, Coupes, Épées, Deniers; ranks As..Dix, Valet, Cavalier, Reine, Roi.
    # Changing this changes which middle card leads to which right card.
    assert parse_card("As de Bâtons") == minor(0)
    assert parse_card("Valet de Coupes") == minor(24)
    assert parse_card("As d'Épées") == minor(28)
    assert parse_card("Reine d'Épées") == minor(40)
    assert parse_card("Roi de Deniers") == minor(55)


def test_names_as_printed():
    # Exactly as the CBD deck prints them, quirks included.
    assert major(6).name == "LAMOVREVX"
    assert major(8).label == "VIII LA JUSTICE" and major(11).label == "XI LA·FORCE"
    assert major(10).name == "L’A·ROVE·DE·FORTVNE"
    assert major(17).name == "LE TOILLE"
    assert major(13).name is None and major(13).label == "XIII"
    assert minor(12).name == "REYNE DE BASTON·" and minor(13).name == "ROY·DE·BATON"
    assert minor(40).name == "REYNE·DEPEE"


def test_only_the_pips_have_made_names():
    for card in DECK:
        assert card.name_is_printed == (card.is_major or card.index % 14 >= 10)
    assert minor(0).name == "AS DE BATON" and minor(29).name == "DEUX D’EPEE"


def test_marseille_numerals():
    assert major(0).numeral is None and major(0).label == "LE·MAT"
    assert major(4).label == "IIII L’EMPEREUR"
    assert major(19).label == "XVIIII LE·SOLEIL"


@pytest.mark.parametrize("card", DECK, ids=lambda c: c.id)
def test_every_card_parses_from_its_id_name_and_label(card):
    assert parse_card(card.id) == card
    if card.name:
        assert parse_card(card.name) == card
        assert parse_card(card.name.lower()) == card
    assert parse_card(card.label) == card


@pytest.mark.parametrize("spec,expected", [
    ("Queen of Swords", minor(40)), ("3 of cups", minor(16)), ("ace of pentacles", minor(42)),
    ("deux d'epees", minor(29)), ("Valet de Coupes", minor(24)), ("page of cups", minor(24)),
    ("The Hermit", major(9)), ("IX", major(9)), ("VIIII", major(9)), ("9", major(9)),
    ("l’etoile", major(17)), ("the fool", major(0)), ("death", major(13)),
    ("La Justice", major(8)), ("Strength", major(11)), ("Lamovrevx", major(6)),
    ("le toille", major(17)), ("Reyne de Baston", minor(12)), ("roy d'epee", minor(41)),
])
def test_aliases(spec, expected):
    assert parse_card(spec) == expected


def test_unknown_card_is_an_error():
    with pytest.raises(ValueError):
        parse_card("Knight of Cheese")
    with pytest.raises(ValueError):
        Card("major", 22)
