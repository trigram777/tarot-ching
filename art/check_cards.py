# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "pillow", "scikit-image", "scipy"]
# ///
"""Check every upscaled card against its scan (lines, colours, lettering).

    uv run art/check_cards.py [--half] [--sheets art/trial/check]      (from the repo root)

For each file in art/cbd/manifest.json, in CIELAB ΔE2000 (about 1 is just noticeable):

    whole   the master averaged back down to 293x567 against the scan, every pixel
    flats   the same on the scan's flat colour, where nothing
            should move
    webp    the app's file against its master, at 4x: what the quality-90 WebP costs (mean, and
            the 99th percentile)

With --half it checks the 2x cards (art/halve.py, art/cbd/half/manifest.json) the same way:
whole and flats are the 2x file averaged down to 293x567, and webp is the file against the
master averaged 2x2, which is what halve.py encodes.

A card more than 3 standard deviations from the deck's mean on any of them is flagged. It also
writes contact sheets for the eye, scan beside upscale: the whole cards, and the name strips at
1:1 (the bottom of each card, where the deck prints the name). The sheets are rebuildable and
gitignored.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from skimage.color import deltaE_ciede2000, rgb2lab

REPO = Path(__file__).resolve().parent.parent
CBD = REPO / "art" / "cbd"
ORIGINAL = CBD / "original"


def lab(img: Image.Image) -> np.ndarray:
    return rgb2lab(np.asarray(img.convert("RGB"), dtype=np.float64) / 255.0)


def flat_mask(orig: np.ndarray) -> np.ndarray:
    ok = np.ones(orig.shape[:2], dtype=bool)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dy or dx:
                ok &= deltaE_ciede2000(orig, np.roll(orig, (dy, dx), axis=(0, 1))) < 2.5
    ok[[0, -1], :] = ok[:, [0, -1]] = False
    return ndimage.binary_erosion(ok)


def labelled(img: Image.Image, text: str) -> Image.Image:
    out = Image.new("RGB", (img.width, img.height + 18), "white")
    out.paste(img, (0, 18))
    ImageDraw.Draw(out).text((4, 3), text, fill="black")
    return out


def sheet(tiles: list[Image.Image], cols: int) -> Image.Image:
    w, h = max(t.width for t in tiles), max(t.height for t in tiles)
    rows = -(-len(tiles) // cols)
    out = Image.new("RGB", (cols * (w + 8), rows * (h + 8)), (200, 200, 200))
    for i, t in enumerate(tiles):
        out.paste(t, ((i % cols) * (w + 8), (i // cols) * (h + 8)))
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--half", action="store_true", help="check the 2x cards in art/cbd/half/")
    ap.add_argument("--sheets", type=Path, default=REPO / "art" / "trial" / "check")
    args = ap.parse_args()
    folder, scale = (CBD / "half", 2) if args.half else (CBD, 4)
    if args.half:
        args.sheets = args.sheets.with_name(args.sheets.name + "-half")
    args.sheets.mkdir(parents=True, exist_ok=True)
    manifest = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    sources = {f["file"]: f["source"]
               for f in json.loads((CBD / "manifest.json").read_text(encoding="utf-8"))["files"]}

    stats, pairs, names = [], [], []
    for f in manifest["files"]:
        scan = Image.open(ORIGINAL / sources[f["file"]]).convert("RGB")
        master = Image.open(CBD / f["master"]).convert("RGB")
        if scale == 2:
            master = master.reduce(2)
        app = Image.open(folder / f["file"]).convert("RGB")
        # What is compared with the scan: the master at 4x, the app's own file at 2x (its master
        # averaged down would be the 4x master's numbers again).
        shown = app if args.half else master
        o, back = lab(scan), lab(shown.reduce(scale))
        d = deltaE_ciede2000(o, back)
        m = flat_mask(o)
        dw = deltaE_ciede2000(lab(master), lab(app))
        stats.append((d.mean(), d[m].mean(), dw.mean(), np.percentile(dw, 99)))
        stem = Path(f["file"]).stem
        pairs.append(labelled(Image.fromarray(np.hstack([
            np.asarray(scan.resize((293, 567), Image.Resampling.NEAREST)),
            np.asarray(shown.resize((293, 567), Image.Resampling.LANCZOS))])), stem))
        # The name strip: the bottom 46 px of the scan, at 2x, over the same strip of the upscale.
        names.append(labelled(Image.fromarray(np.vstack([
            np.asarray(scan.crop((0, 521, 293, 567)).resize((586, 92), Image.Resampling.NEAREST)),
            np.asarray(shown.crop((0, 521 * scale, 293 * scale, 567 * scale))
                       .resize((586, 92), Image.Resampling.LANCZOS))
        ])), stem))

    s = np.array(stats)
    mean, sd = s.mean(axis=0), s.std(axis=0)
    cols = ("whole", "flats", "webp", "webp p99")
    print(f"{'':9s}" + "".join(f"{c:>10s}" for c in cols))
    print(f"{'mean':9s}" + "".join(f"{v:10.2f}" for v in mean))
    print(f"{'max':9s}" + "".join(f"{v:10.2f}" for v in s.max(axis=0)))
    print(f"{'(card)':9s}" + "".join(f"{Path(manifest['files'][i]['file']).stem:>10s}"
                                     for i in s.argmax(axis=0)))
    flagged = [(Path(f["file"]).stem, [c for c, v, mu, sg in zip(cols, row, mean, sd)
                                       if v > mu + 3 * sg])
               for f, row in zip(manifest["files"], s)]
    flagged = [(n, c) for n, c in flagged if c]
    print("\nflagged (over 3 sd):", ", ".join(f"{n} ({'/'.join(c)})" for n, c in flagged) or "none")

    for k in range(0, len(pairs), 12):
        sheet(pairs[k:k + 12], 6).save(args.sheets / f"cards-{k // 12 + 1:02d}.png")
    for k in range(0, len(names), 20):
        sheet(names[k:k + 20], 4).save(args.sheets / f"names-{k // 20 + 1:02d}.png")
    print(f"\nsheets: {args.sheets}")


if __name__ == "__main__":
    main()
