import json
import random

import pytest

from tarot_ching.cards import major
from tarot_ching.cast import ACCEPT, SPACE, Cast, derive_left
from tarot_ching.cli import ask, main
from tarot_ching.spread import Source, left_of, new_reading

CAST = "HHT THH HTH TTH TTT TTH"  # 8 8 8 7 6 7: 35 晉 Jìn, moving to 12 否 Pǐ
STEERED = format(SPACE - 2, "018b").replace("1", "H").replace("0", "T")  # needs a steering toss


def test_given_cast_and_middle(capsys):
    assert main(["--coins", CAST, "--middle", "Reine d'Épées", "--json"]) == 0
    r = json.loads(capsys.readouterr().out)
    assert r["sources"] == {"cast": "physical", "middle": "physical"}
    assert r["primary"]["number"] == 35 and r["outcome"]["number"] == 12
    assert r["cards"]["left"]["id"] == "major:13" and r["cards"]["middle"]["id"] == "minor:40"
    assert r["cards"]["right"]["id"] == "major:4" and r["trit"] == 2
    assert r["motion"] == {"left": "still", "middle": "still", "right": "dong"}
    assert "fourth" not in r and "has_fourth" not in r  # always three cards


def test_text_and_math(capsys):
    assert main(["--coins", CAST, "--middle", "minor:40", "--math"]) == 0
    out = capsys.readouterr().out
    assert "35 晉 Jìn" in out and "IIII L’EMPEREUR" in out and "R = (L + Δ) mod 22" in out
    assert "your coins" in out and "simulated draw" not in out


def test_steering_is_always_the_calculators(capsys):
    assert main(["--coins", STEERED, "--middle", "Valet de Coupes", "--json", ]) == 0
    r = json.loads(capsys.readouterr().out)
    assert r["h"] >= ACCEPT and len(r["steering"]) >= 1
    assert r["sources"]["cast"] == "physical"
    with pytest.raises(SystemExit):
        main(["--coins", STEERED, "--steer", "HTH"])  # the user never gives steering tosses


def test_simulated_parts_are_marked(capsys):
    assert main(["--json"]) == 0
    assert json.loads(capsys.readouterr().out)["sources"] == {"cast": "simulated", "middle": "simulated"}
    assert main(["--coins", CAST]) == 0
    assert "(simulated draw)" in capsys.readouterr().out


def test_errors(capsys):
    assert main(["--coins", "HHT"]) == 1
    err = capsys.readouterr().err
    assert "expected 18 coins" in err
    assert main(["--coins", CAST, "--middle", "XIII"]) == 1
    assert "take the left card out" in capsys.readouterr().err
    assert main(["--middle", "XIII"]) == 1  # a card drawn before the cast
    assert "--ask" in capsys.readouterr().err


def feed(*answers):
    it = iter(answers)
    return lambda _prompt: next(it)


def test_ask_with_own_coins_and_card(capsys):
    lines = CAST.split()
    assert main(["--ask", "--json"], prompt_input=feed(*lines, "XIII", "Reine d'Épées")) == 0
    out = capsys.readouterr().out
    assert "Take it out of your deck" in out and "that's the left card" in out
    r = json.loads(out[out.index("{"):])
    assert r["sources"] == {"cast": "physical", "middle": "physical"}
    assert r["cards"]["right"]["id"] == "major:4"


def test_ask_simulates_the_cast_before_the_draw():
    said = []
    a = ask(feed("", ""), said.append, random.Random(3))
    assert a.cast_source is Source.SIMULATED and a.middle is None
    left = derive_left(a.cast.h, a.steering).left
    assert any(major(left).label in s for s in said)  # the left card is shown before the draw


def test_ask_keeps_the_left_card_it_showed_for_a_steered_cast():
    cast = Cast.from_value(SPACE - 1)
    for seed in range(30):
        left, steering = left_of(cast, random.Random(seed))
        reading = new_reading(cast=cast, middle=None, steering=steering, rng=random.Random(seed + 99))
        assert reading.left.index == left.left


def test_bad_line_is_asked_again(capsys):
    lines = CAST.split()
    assert main(["--ask"], prompt_input=feed(lines[0], "HH", *lines[1:], "")) == 0
    assert "expected 3 coins" in capsys.readouterr().out
