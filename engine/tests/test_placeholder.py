"""The engine against the original placeholder script, run as it is, on a sample of casts."""
import random
import re
import subprocess
import sys
from pathlib import Path

import pytest

from tarot_ching.cast import ACCEPT, Cast
from tarot_ching.spread import make_reading, remaining_deck

SCRIPT = Path(__file__).resolve().parents[2] / "hexagram_tarot_spread.py"
pytestmark = pytest.mark.skipif(not SCRIPT.exists(), reason="the placeholder script is gone")


def placeholder(bits: str, middle: str) -> tuple[int, int]:
    out = subprocess.run([sys.executable, "-I", str(SCRIPT), "--bits", bits, "--middle", middle,
                          "--mode", "trit"], capture_output=True, text=True, check=True).stdout
    left = int(re.search(r"\[LEFT  Quint\] : (\d+)", out).group(1))
    right = int(re.search(r"\[RIGHT Quint\] : (\d+)", out).group(1))
    return left, right


def test_same_left_and_right_as_the_placeholder():
    rng = random.Random(22)
    for _ in range(40):
        h = rng.randrange(ACCEPT)
        cast = Cast.from_value(h)
        middle = rng.choice(remaining_deck(h % 22))
        reading = make_reading(cast, middle)
        assert placeholder(format(h, "018b"), middle.id) == (reading.left.index, reading.right.index)
