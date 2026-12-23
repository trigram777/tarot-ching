# The CBD Tarot de Marseille scans, as released

**CBD Tarot de Marseille by Dr. Yoav Ben-Dov, www.cbdtarot.com**, under the Creative Commons
Attribution-NonCommercial-ShareAlike 3.0 Unported license (`LICENSE.txt`,
https://creativecommons.org/licenses/by-nc-sa/3.0/).

These are the 293×567 px files Ben-Dov released under that license, exactly as downloaded: not
cropped, recompressed or renamed. They are the source for the upscaled cards in `art/cbd/`
.

## Source

- One zip, `https://cbdtarot.com/dload/cbdtarot_jpgs_293x567.zip`, linked from
  https://cbdtarot.com/download/ as "all the CBD cards in 293x567 size jpg". Retrieved 13 Dec
  2026 (last modified 9 May 2022; sha256 `b56be2f6…61234`, in full in `manifest.json`).
- The terms: https://cbdtarot.com/about/share-and-use/ says the site's materials are under
  "Creative Commons by-nc-sa 3.0" and links to the 3.0 Unported license; the title card (`z01.jpg`)
  prints "BY-NC-SA 3.0 2011 Dr. Yoav Ben-Dov". The credit it asks for names the cards, Ben-Dov and
  the site, with a link where one can be given; it allows rewording.
- `manifest.json` records, for each file, its sha256, the zip it came from, its path in the zip,
  and the card it shows. `engine/tests/test_art.py` checks the files against it.

## The files

The zip's own names, kept as they are:

- `a01`-`a21`: the majors I to XXI, as numbered on the cards; `a22`: Le Mat, which has no number.
  The deck numbers La Justice VIII and La Force XI.
- `b`, `c`, `d`, `e`: Bâtons, Coupes, Deniers, Épées. In each, `01`-`10` are the As to the Dix and
  `11`-`14` the Valet, Cavalier, Reyne and Roy.
- Not cards: `z01.jpg`, the deck's title card, with the credit and license notice; `cardback.jpg`,
  the back. The zip's `z00.jpg`, a blank white card, is left out.
