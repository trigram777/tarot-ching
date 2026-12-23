# The CBD Tarot de Marseille cards, upscaled

**CBD Tarot de Marseille by Dr. Yoav Ben-Dov, www.cbdtarot.com**, upscaled 4x for Tarot-Ching,
under the Creative Commons Attribution-NonCommercial-ShareAlike 3.0 Unported license
(`LICENSE.txt`, https://creativecommons.org/licenses/by-nc-sa/3.0/).

These are an adaptation of Ben-Dov's work: each is his 293×567 px CC scan (`original/`, with its
source and terms) upscaled 4x to 1172×2268 px by a neural upscaler. Nothing else was changed: no
retouching, recolouring or redrawing. They are shared under the same license as the scans.

## The files

- `<name>.webp`: the 78 cards and the back (`cardback.webp`), WebP quality 90, for the app. The
  names are the scans' (`original/README.md`): `a01`-`a22` the majors, `b` `c` `d` `e` the
  Bâtons, Coupes, Deniers and Épées, `01`-`14` from the As to the Roy.
- `half/<name>.webp`: the same 79 cards halved to 2x, 586×1134 px, for the app's spread, picker
  and journal (a decoded 4x card is 10.6 MB of memory). Each is its 4x master averaged 2x2 and
  saved as WebP quality 90 with sharp YUV: the same adaptation, under the same license.
  `half/manifest.json` lists them as `manifest.json` does. The folder is `half/`, not `2x/`,
  because Flutter would read a `2x/` folder as a resolution variant of the 4x files.
- `manifest.json`: for each file its sha256 and size, the scan it was made from (with that
  file's sha256) and what it shows; and how it was made.
- `masters/`: the lossless masters the WebP files are made from. Not in git: a GPU upscale isn't
  bit-for-bit repeatable across drivers, so they are kept by the nightly backup (`BACKUPS.md`).
- The title card (`original/z01.jpg`) isn't upscaled: the app gives the credit itself.
- `python3 art/deck.py` publishes the 79 4x files on the site, one file a card, at
  hepteract.com/tarot-ching/deck/, with this credit and license.

## How they were made

`python3 art/upscale.py` (from the repo root): waifu2x (nihui's ncnn-Vulkan build, 20250915,
checked against its published sha256), the cunet model, 4x, light denoise (`-n 1`); then
ImageMagick, WebP quality 90 with sharp YUV. Chosen by CLC on 13 Dec after a trial of six upscalers
(`DESIGN.md`, "The upscaler trial"). `uv run art/check_cards.py` checks every card against its
scan: colour (ΔE2000 on the flat colour, mean 0.31, at most 1.0) and contact sheets of the
whole cards and the printed names, which were looked over card by card.

`python3 art/halve.py` makes `half/` from the masters (ImageMagick `-scale 50%`, then the same
WebP settings), the same bytes on every run. `uv run art/check_cards.py --half` checks them the
same way (13 Dec): on the flat colour the 2x files are within ΔE2000 0.70 of the scan (mean
0.15); only the back stands out, as at 4x; and every printed name reads letter for letter.
