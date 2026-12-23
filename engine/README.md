# tarot-ching reference engine

The Python spec of the Tarot-Ching spread (proved in `../PROOF.md`). Standard library only.

```bash
uv run tarot-ching                      # toss the cast, draw the middle card
uv run tarot-ching --coins "HHT THH HTH TTH TTT TTH" --middle "Reine d'Épées" --math
uv run tarot-ching --json
uv run pytest -q                        # the proofs, checked over every case
uv run python -m tarot_ching.vectors    # rewrite ../vectors/ after a deliberate change
uv run python lab/entropy.py            # why the fourth card was dropped (`../PROOF.md` §5)
```

| module | what |
|---|---|
| `cards.py` | the 78 cards, their canonical indices (these drive the math), names as printed, parsing |
| `hexagram.py` | lines, trigrams, King Wen numbers, characters and pinyin |
| `cast.py` | the 18-coin cast, H, the left card and trit, steering tosses |
| `spread.py` | the right card, its three options, motion by line set, the reading |
| `vectors.py` | the test vectors in `../vectors/` that the app's port must reproduce, whole readings included (`readings.json`) |

The tests: `test_left.py` is PROOF.md §1-2, the left card and the steering tosses; `test_right.py`
is §3 (3.1-3.6, and why the trit is needed); `test_placeholder.py` checks the engine against the original
`hexagram_tarot_spread.py`; `test_vectors.py` fails if `../vectors/` is out of date.

`lab/entropy.py` is exploratory, not a test: it counts every case exactly and prints a report.
