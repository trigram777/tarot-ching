# /// script
# requires-python = ">=3.11"
# dependencies = ["fonttools==4.61.1"]
# ///
"""The Noto Serif subsets that draw the web version's text.

    uv run app/tool/subset_latin.py           (from the repo root)

On Android the app's text is in the phone's own serif. A browser gives a Flutter web app no
fonts of its own, and by default Flutter fetches what it lacks from Google's servers; the web
version sends nothing anywhere, so it bundles its text font instead. On Android these files are
in the APK but unused (`lib/ui/look.dart`).

Noto Serif v2.015 (20 Nov 2024, the latest release), unhinted, from the notofonts.github.io
repository at the commit that published it, used only if each file's git blob hash is the one
GitHub lists for it; its license from the latin-greek-cyrillic repository at that release's tag.
The weights the app uses: Regular, Italic, Medium (buttons) and SemiBold. Kept: Latin with its
extensions and combining marks, Greek and Cyrillic, punctuation, currency and letter-like signs,
arrows and mathematical operators: every character of the app's own text and the card names,
and most of what a reader types in a question. A script beyond these shows as an empty box
rather than be fetched from anyone.

Writes app/assets/fonts/NotoSerif-*.ttf and OFL-NotoSerif.txt.
"""

from __future__ import annotations

import hashlib
import os
import sys
import urllib.request
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

REPO = Path(__file__).resolve().parents[2]
OUT = REPO / "app" / "assets" / "fonts"
HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")) / "tarot-ching"
COMMIT = "28b15b4b43b7bed62b5cf6e6b0b5ff5846270535"  # notofonts.github.io, NotoSerif-v2.015
FONTS = f"https://raw.githubusercontent.com/notofonts/notofonts.github.io/{COMMIT}/"
TAG = "NotoSerif-v2.015"
LICENSE = f"https://raw.githubusercontent.com/notofonts/latin-greek-cyrillic/{TAG}/"
FILES = {  # url base, path -> git blob sha1 (GitHub's contents and trees APIs)
    (FONTS, "fonts/NotoSerif/unhinted/ttf/NotoSerif-Regular.ttf"): "9fe4b29864584227cfb601a37011b51da779d378",
    (FONTS, "fonts/NotoSerif/unhinted/ttf/NotoSerif-Italic.ttf"): "d3e58d62e2cb73411ae23a36e3dd5b6e1b362724",
    (FONTS, "fonts/NotoSerif/unhinted/ttf/NotoSerif-Medium.ttf"): "4aae31ef27c6646bd7f0ffadf6bf17865df4619d",
    (FONTS, "fonts/NotoSerif/unhinted/ttf/NotoSerif-SemiBold.ttf"): "bb521ba3d5bf5ab6502f4721bbe6073e465100ab",
    (LICENSE, "OFL.txt"): "6843f31878c9945e1e71e1baa275546b4eefead8",
}
RANGES = [
    (0x0020, 0x024F),  # Basic Latin to Latin Extended-B
    (0x0300, 0x036F),  # combining marks
    (0x0370, 0x03FF),  # Greek
    (0x0400, 0x052F),  # Cyrillic
    (0x1E00, 0x1EFF),  # Latin Extended Additional
    (0x2000, 0x206F),  # general punctuation
    (0x20A0, 0x20CF),  # currency
    (0x2100, 0x214F),  # letter-like
    (0x2190, 0x21FF),  # arrows
    (0x2200, 0x22FF),  # mathematical operators
]


def git_blob_sha1(data: bytes) -> str:
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def fetch(base: str, path: str) -> Path:
    local = HOME / "noto-serif" / TAG / Path(path).name
    want = FILES[(base, path)]
    if not local.exists():
        local.parent.mkdir(parents=True, exist_ok=True)
        print(f"fetching {base + path}")
        with urllib.request.urlopen(base + path) as r:
            data = r.read()
        if git_blob_sha1(data) != want:
            sys.exit(f"{path}: git blob hash mismatch; not used")
        local.write_bytes(data)
    if git_blob_sha1(local.read_bytes()) != want:
        sys.exit(f"{local}: git blob hash mismatch; delete it to fetch it again")
    return local


TRIGRAM_SYMBOLS = set(range(0x2630, 0x2638))  # ☰ to ☷: the engine has them, no screen shows them


def used() -> set[int]:
    """Every character of the app's code, comments aside, and of the engine's vectors, the Han
    ones aside (those are Noto Serif TC's): its text, the card names, the math's signs."""
    code = [
        line
        for f in (REPO / "app" / "lib").rglob("*.dart")
        for line in f.read_text(encoding="utf-8").splitlines()
        if not line.lstrip().startswith("//")
    ]
    code += [f.read_text(encoding="utf-8") for f in (REPO / "vectors").glob("*.json")]
    return {ord(c) for t in code for c in t if 0x20 <= ord(c) < 0x2E80} - TRIGRAM_SYMBOLS


def main() -> None:
    unicodes = [u for a, b in RANGES for u in range(a, b + 1)]
    options = subset.Options()
    options.hinting = False
    options.layout_features = ["kern", "liga", "mark", "mkmk", "ccmp", "locl"]
    options.name_IDs = ["*"]  # keep the font's names and its copyright and license notices
    options.notdef_outline = True
    OUT.mkdir(parents=True, exist_ok=True)
    for (base, path) in FILES:
        if not path.endswith(".ttf"):
            continue
        font = TTFont(fetch(base, path), recalcTimestamp=False)  # keeps the source's date
        sub = subset.Subsetter(options)
        sub.populate(unicodes=unicodes)
        sub.subset(font)
        out = OUT / Path(path).name
        font.save(out)
        cmap = TTFont(out).getBestCmap()
        missing = sorted(set(used()) - set(cmap))
        if missing:
            sys.exit(f"{out.name} has no glyph for {''.join(map(chr, missing))}")
        print(f"{out.stat().st_size / 1024:.0f} KB: {out.relative_to(REPO)}")
    (OUT / "OFL-NotoSerif.txt").write_bytes(fetch(LICENSE, "OFL.txt").read_bytes())


if __name__ == "__main__":
    main()
