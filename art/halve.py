"""The cards halved to 2x, 586x1134, for the spread, the picker and the journal.

    python3 art/halve.py            (from the repo root; standard library and ImageMagick 7)

A decoded 4x card is 10.6 MB of memory, too much for a screen of them, so everything but the
full-size view uses these. For each file in
art/cbd/manifest.json:

    the lossless master, averaged 2x2 (ImageMagick's -scale 50%)   ->   art/cbd/half/<name>.webp
    as WebP quality 90 with sharp YUV, as the 4x files are

and writes art/cbd/half/manifest.json. A 2x2 average is the most faithful halving: each pixel is
the mean of the four it replaces, with no sharpening and no ringing, and it is what
art/check_cards.py undoes the upscale with. Made from the masters (art/cbd/masters/, outside git)
rather than from the app's 4x WebP, so the WebP loss isn't taken twice. ImageMagick's output is
the same on every run on the same machine.

The folder is half/, not 2x/: Flutter reads a folder named 2x beside its assets as their
resolution variant, and would swap these in for the 4x cards.
"""

from __future__ import annotations

import hashlib
import json
import shutil
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
CBD = REPO / "art" / "cbd"
OUT = CBD / "half"
QUALITY = 90


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(cmd: list[str]) -> str:
    done = subprocess.run(cmd, capture_output=True, text=True)
    if done.returncode != 0:
        sys.exit(f"failed: {' '.join(cmd)}\n{done.stdout}{done.stderr}")
    return done.stdout


def size(path: Path) -> list[int]:
    w, h = run(["magick", "identify", "-format", "%w %h", str(path)]).split()
    return [int(w), int(h)]


def main() -> None:
    if shutil.which("magick") is None:
        sys.exit("needs ImageMagick 7 (magick)")
    source = json.loads((CBD / "manifest.json").read_text(encoding="utf-8"))
    w, h = (n // 2 for n in source["size_px"])
    OUT.mkdir(exist_ok=True)
    files = []
    for entry in source["files"]:
        master = CBD / entry["master"]
        if not master.exists():
            sys.exit(f"{master} is missing: make it with art/upscale.py")
        if sha256(master) != entry["master_sha256"]:
            sys.exit(f"{master.name} does not match art/cbd/manifest.json")
        out = OUT / entry["file"]
        run(["magick", str(master), "-scale", "50%", "-quality", str(QUALITY),
             "-define", "webp:use-sharp-yuv=true", str(out)])
        assert size(out) == [w, h], out.name
        files.append({
            "file": out.name,
            "sha256": sha256(out),
            "size_px": [w, h],
            "master": entry["master"],
            "master_sha256": entry["master_sha256"],
            "depicts": entry["depicts"],
        })

    manifest = {
        "title": source["title"] + ", halved",
        "author": source["author"],
        "site": source["site"],
        "credit": source["credit"].replace("upscaled 4x", "upscaled 2x"),
        "adaptation": "Each card is Ben-Dov's 293x567 CC scan (../original/), upscaled 4x by "
                      "waifu2x (../manifest.json), then averaged down to 2x and saved as WebP. "
                      "Nothing else was changed.",
        "license": source["license"],
        "license_url": source["license_url"],
        "method": {
            "from": "the 4x lossless masters (../masters/, not in git)",
            "halving": "ImageMagick -scale 50%: each pixel the mean of the 2x2 it replaces",
            "app": f"WebP quality {QUALITY}, sharp YUV",
        },
        "size_px": [w, h],
        "files": files,
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
                                       encoding="utf-8")
    total = sum((OUT / f["file"]).stat().st_size for f in files) / 2**20
    print(f"{len(files)} files in {OUT.relative_to(REPO)}: {total:.1f} MB")


if __name__ == "__main__":
    main()
