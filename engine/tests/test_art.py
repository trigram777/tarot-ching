"""The art: the CC scans in art/cbd/original/, unaltered, and the cards upscaled from them."""

import hashlib
import json
from pathlib import Path

ORIGINAL = Path(__file__).resolve().parents[2] / "art" / "cbd" / "original"
MANIFEST = json.loads((ORIGINAL / "manifest.json").read_text(encoding="utf-8"))


def test_every_file_matches_its_hash():
    for entry in MANIFEST["files"]:
        data = (ORIGINAL / entry["file"]).read_bytes()
        assert hashlib.sha256(data).hexdigest() == entry["sha256"], entry["file"]


def test_no_image_is_missing_from_the_manifest():
    listed = {entry["file"] for entry in MANIFEST["files"]}
    assert {p.name for p in ORIGINAL.glob("*.jpg")} == listed


def test_each_of_the_78_cards_appears_once():
    cards = [entry["depicts"] for entry in MANIFEST["files"] if "arcana" in entry["depicts"]]
    keys = {(c["arcana"], c.get("numeral"), c.get("suit"), c.get("rank")) for c in cards}
    assert len(cards) == len(keys) == 78
    assert sum(c["arcana"] == "major" for c in cards) == 22
    for suit in ("Bâtons", "Coupes", "Deniers", "Épées"):
        assert sum(c.get("suit") == suit for c in cards) == 14


# The upscaled cards in art/cbd/ (art/upscale.py): the app's files, made from those scans.

CBD = ORIGINAL.parent
UPSCALED = json.loads((CBD / "manifest.json").read_text(encoding="utf-8"))


def webp_size(data: bytes) -> tuple[int, int]:
    """Width and height from a WebP file's header (lossy, lossless or extended)."""
    assert data[:4] == b"RIFF" and data[8:12] == b"WEBP"
    kind, body = data[12:16], data[20:]
    if kind == b"VP8 ":
        assert body[3:6] == b"\x9d\x01\x2a"
        return (int.from_bytes(body[6:8], "little") & 0x3FFF,
                int.from_bytes(body[8:10], "little") & 0x3FFF)
    if kind == b"VP8L":
        bits = int.from_bytes(body[1:5], "little")
        return (bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1
    assert kind == b"VP8X"
    return int.from_bytes(body[4:7], "little") + 1, int.from_bytes(body[7:10], "little") + 1


def test_every_upscaled_file_matches_its_hash_and_size():
    for entry in UPSCALED["files"]:
        data = (CBD / entry["file"]).read_bytes()
        assert hashlib.sha256(data).hexdigest() == entry["sha256"], entry["file"]
        assert list(webp_size(data)) == entry["size_px"] == UPSCALED["size_px"], entry["file"]


def test_no_upscaled_file_is_missing_from_the_manifest():
    assert {p.name for p in CBD.glob("*.webp")} == {e["file"] for e in UPSCALED["files"]}


def test_the_upscales_are_of_the_78_cards_and_the_back_from_these_scans():
    scans = {e["file"]: e for e in MANIFEST["files"]}
    for entry in UPSCALED["files"]:
        scan = scans[entry["source"]]
        assert entry["source_sha256"] == scan["sha256"]
        assert entry["depicts"] == scan["depicts"]
        assert Path(entry["file"]).stem == Path(entry["source"]).stem
    wanted = {e["file"] for e in MANIFEST["files"]
              if "arcana" in e["depicts"] or e["depicts"].get("extra") == "card back"}
    assert {e["source"] for e in UPSCALED["files"]} == wanted
    assert len(UPSCALED["files"]) == 79


def test_the_upscales_carry_the_credit_and_the_license():
    assert UPSCALED["credit"].startswith(MANIFEST["credit"])
    assert UPSCALED["license"] == MANIFEST["license"]
    assert (CBD / "LICENSE.txt").read_bytes() == (ORIGINAL / "LICENSE.txt").read_bytes()
