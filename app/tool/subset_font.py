# /// script
# requires-python = ">=3.11"
# dependencies = ["fonttools==4.61.1"]
# ///
"""The Noto Serif TC subset that draws the app's traditional characters.

    uv run app/tool/subset_font.py            (from the repo root)

Android's fallback fonts draw a character shared between Chinese and Japanese in the form the
phone's language picks, so on an English phone a traditional character can come out in a Japanese
or simplified-style form. The app bundles just the
characters it uses, from Noto Serif TC Regular:

- every character of the 64 hexagram names and the 8 trigrams, read from vectors/hexagrams.json
  (written by the Python engine, so the font follows the spec), and 動 and 雙.

The font is fetched once into ~/.local/share/tarot-ching/ from the noto-cjk repository at the tag
Serif2.003 (the latest release, 30 Jul 2024), and used only if its git blob hash is the one GitHub
lists for that path at that tag: the release zips carry no published hash, but the repository's
own hash identifies the file. The subset keeps the glyphs' outlines unchanged and drops hinting
and the layout features the app doesn't use.

Writes app/assets/fonts/: NotoSerifTC-Subset.otf, its character list (chars.txt, which the app's
tests check against the engine), and the font's license (OFL.txt, SIL Open Font License 1.1).
"""

from __future__ import annotations

import hashlib
import json
import os
import shutil
import sys
import urllib.request
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

REPO = Path(__file__).resolve().parents[2]
OUT = REPO / "app" / "assets" / "fonts"
HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")) / "tarot-ching"
TAG = "Serif2.003"
BASE = f"https://raw.githubusercontent.com/notofonts/noto-cjk/{TAG}/Serif/"
FILES = {  # path under Serif/ -> git blob sha1 at the tag (GitHub's contents API)
    "SubsetOTF/TC/NotoSerifTC-Regular.otf": "abc153d74de8b1f0a84818dcab6cf8be647d8bc1",
    "LICENSE": "d952d62c065f3f35fb83a173496e90b21525aef3",
}
EXTRA = "動雙"


def git_blob_sha1(data: bytes) -> str:
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def fetch(path: str) -> Path:
    local = HOME / "noto-cjk" / TAG / path
    if not local.exists():
        local.parent.mkdir(parents=True, exist_ok=True)
        print(f"fetching {BASE + path}")
        with urllib.request.urlopen(BASE + path) as r:
            data = r.read()
        if git_blob_sha1(data) != FILES[path]:
            sys.exit(f"{path}: git blob hash mismatch; not used")
        local.write_bytes(data)
    if git_blob_sha1(local.read_bytes()) != FILES[path]:
        sys.exit(f"{local}: git blob hash mismatch; delete it to fetch it again")
    return local


def characters() -> str:
    data = json.loads((REPO / "vectors" / "hexagrams.json").read_text(encoding="utf-8"))
    chars = {ch for row in data["static"] for ch in row["character"]}
    # The trigrams' characters are hexagram names too (the doubled trigrams), so they are in.
    return "".join(sorted(chars | set(EXTRA)))


def main() -> None:
    font_path, license_path = fetch(next(iter(FILES))), fetch("LICENSE")
    chars = characters()
    options = subset.Options()
    options.hinting = False
    options.layout_features = ["locl", "vert"]  # no ligatures or kerning among these
    options.name_IDs = ["*"]  # keep the font's names and its copyright and license notices
    options.notdef_outline = True
    font = TTFont(font_path, recalcTimestamp=False)  # keeps the source's date: repeatable
    sub = subset.Subsetter(options)
    sub.populate(text=chars)
    sub.subset(font)
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "NotoSerifTC-Subset.otf"
    font.flavor = None
    font.save(out)

    cmap = TTFont(out).getBestCmap()
    missing = [ch for ch in chars if ord(ch) not in cmap]
    if missing:
        sys.exit(f"the font has no glyph for {''.join(missing)}")
    (OUT / "chars.txt").write_text(chars + "\n", encoding="utf-8")
    shutil.copyfile(license_path, OUT / "OFL.txt")
    print(f"{len(chars)} characters, {out.stat().st_size / 1024:.0f} KB: {out.relative_to(REPO)}")


if __name__ == "__main__":
    main()
