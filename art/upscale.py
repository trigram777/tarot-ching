"""Upscale the 78 cards and the back, 4x with waifu2x.

    python3 art/upscale.py            (from the repo root; standard library and ImageMagick 7)

Fetches the pinned waifu2x ncnn-Vulkan build into ~/.local/share/tarot-ching/ (once; refused
unless its sha256 matches), then for every card in art/cbd/original/manifest.json and the back:

    waifu2x cunet, 4x, light denoise (-n 1)   ->  art/cbd/masters/<name>.webp   lossless, not in git
    the master as WebP quality 90, sharp YUV  ->  art/cbd/<name>.webp           the app's, in git

and writes art/cbd/manifest.json. The masters are kept outside git: a GPU
run is not bit-for-bit repeatable across drivers, so they can't be rebuilt exactly. A card whose
master exists is not upscaled again (delete it to redo it); the app's files and the manifest are
always rewritten from the masters. Lossy WebP keeps colour at half resolution; sharp YUV keeps
it closer beside the black lines (ΔE2000 against the master, mean 0.96 -> 0.87) for 7% more bytes.
On the same machine a run repeats the trial's output pixel for pixel. The title card (z01) is left out: the app gives the credit
itself.
"""

from __future__ import annotations

import hashlib
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
ORIGINAL = REPO / "art" / "cbd" / "original"
OUT = REPO / "art" / "cbd"
MASTERS = OUT / "masters"

TOOL = {
    "name": "waifu2x-ncnn-vulkan",
    "version": "20250915",
    "url": "https://github.com/nihui/waifu2x-ncnn-vulkan/releases/download/20250915/"
           "waifu2x-ncnn-vulkan-20250915-linux.zip",
    "sha256": "848e0fba55657d34da90b775b8139e9806dc754798b029f95e106ba8850a731f",
}
MODEL, SCALE, NOISE = "models-cunet", 4, 1
QUALITY = 90
W, H = 293 * SCALE, 567 * SCALE
HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")) / "tarot-ching"


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(cmd: list[str]) -> str:
    done = subprocess.run(cmd, capture_output=True, text=True)
    if done.returncode != 0:
        sys.exit(f"failed: {' '.join(cmd)}\n{done.stdout}{done.stderr}")
    return done.stdout


def tool() -> Path:
    """The waifu2x binary, fetched and checked the first time."""
    zip_path = HOME / TOOL["url"].rsplit("/", 1)[1]
    unpacked = HOME / zip_path.stem
    exe = unpacked / zip_path.stem / TOOL["name"]
    if exe.exists():
        return exe
    HOME.mkdir(parents=True, exist_ok=True)
    if not zip_path.exists():
        print(f"fetching {TOOL['url']}")
        with urllib.request.urlopen(TOOL["url"]) as r, open(zip_path, "wb") as f:
            shutil.copyfileobj(r, f)
    if sha256(zip_path) != TOOL["sha256"]:
        zip_path.unlink()
        sys.exit(f"{zip_path.name}: sha256 mismatch, deleted; not used")
    with zipfile.ZipFile(zip_path) as z:
        for m in z.namelist():
            if m.startswith("/") or ".." in Path(m).parts:
                sys.exit(f"{zip_path.name}: unsafe path {m}")
        z.extractall(unpacked)
    exe.chmod(exe.stat().st_mode | stat.S_IXUSR)
    return exe


def size(path: Path) -> list[int]:
    w, h = run(["magick", "identify", "-format", "%w %h", str(path)]).split()
    return [int(w), int(h)]


def main() -> None:
    if shutil.which("magick") is None:
        sys.exit("needs ImageMagick 7 (magick)")
    source = json.loads((ORIGINAL / "manifest.json").read_text(encoding="utf-8"))
    todo = [e for e in source["files"]
            if "arcana" in e["depicts"] or e["depicts"].get("extra") == "card back"]
    assert len(todo) == 79, len(todo)

    exe = tool()
    MASTERS.mkdir(parents=True, exist_ok=True)
    files = []
    with tempfile.TemporaryDirectory() as tmp:
        for n, entry in enumerate(todo, 1):
            src = ORIGINAL / entry["file"]
            if sha256(src) != entry["sha256"]:
                sys.exit(f"{src.name} does not match its manifest")
            stem = src.stem
            master = MASTERS / f"{stem}.webp"
            if not master.exists():
                png = Path(tmp) / f"{stem}.png"
                run([str(exe), "-i", str(src), "-o", str(png), "-s", str(SCALE), "-n", str(NOISE),
                     "-m", str(exe.parent / MODEL)])
                run(["magick", str(png), "-define", "webp:lossless=true",
                     "-define", "webp:exact=true", str(master)])
                print(f"[{n}/{len(todo)}] {stem} upscaled")
            app = OUT / f"{stem}.webp"
            run(["magick", str(master), "-quality", str(QUALITY),
                 "-define", "webp:use-sharp-yuv=true", str(app)])
            assert size(master) == size(app) == [W, H], stem
            files.append({
                "file": app.name,
                "sha256": sha256(app),
                "size_px": [W, H],
                "source": entry["file"],
                "source_sha256": entry["sha256"],
                "master": f"masters/{master.name}",
                "master_sha256": sha256(master),
                "depicts": entry["depicts"],
            })

    manifest = {
        "title": source["title"] + ", upscaled",
        "author": source["author"],
        "site": source["site"],
        "credit": source["credit"] + "; upscaled 4x for Tarot-Ching",
        "adaptation": "Each card is Ben-Dov's 293x567 CC scan (original/), upscaled 4x by "
                      "waifu2x and saved as WebP. Nothing else was changed.",
        "license": source["license"],
        "license_url": source["license_url"],
        "method": {
            "tool": f"{TOOL['name']} {TOOL['version']}",
            "tool_url": TOOL["url"],
            "tool_sha256": TOOL["sha256"],
            "model": MODEL.removeprefix("models-"),
            "scale": SCALE,
            "noise": NOISE,
            "master": "WebP lossless, art/cbd/masters/ (not in git)",
            "app": f"WebP quality {QUALITY}, sharp YUV, from the master",
        },
        "size_px": [W, H],
        "files": files,
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
                                       encoding="utf-8")
    shutil.copyfile(ORIGINAL / "LICENSE.txt", OUT / "LICENSE.txt")
    total = sum((OUT / f["file"]).stat().st_size for f in files) / 2**20
    masters = sum((OUT / f["master"]).stat().st_size for f in files) / 2**20
    print(f"\n{len(files)} files: the app's {total:.1f} MB, the masters {masters:.1f} MB")


if __name__ == "__main__":
    main()
