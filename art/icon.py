"""The launcher icon: 20 觀 Guān, its lines 1 and 2 moving in gold, to 61 中孚 Zhōng Fú.

    python3 art/icon.py        (from the repo root; Pillow)

The hexagram in its three sets, with no ○ or ×.
One geometry, in the adaptive icon's 108 units, writes everything:

- the adaptive icon (Android 8 and later), in `app/android/app/src/main/res/`: the paper as its
  background, the lines as a vector foreground, and the lines in one tone as the monochrome
  layer that Android 13's themed icons tint;
- the PNG icons for Android 7, which has no adaptive icons: the icon cut to a circle, at each
  density;
- the store's 512 px icon, `fastlane/metadata/android/en-US/images/icon.png`: the square that a
  launcher shows, which the stores round for themselves;
- the web version's, in `app/web/`: the favicon and the manifest's icons, the square that a
  launcher shows, and the maskable ones, the whole 108 units, which a launcher crops as it likes;
- `art/icon-drafts/icon-check.png` (not in git): the icon as launchers crop it, to look at.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / 'app/android/app/src/main/res'
STORE = ROOT / 'fastlane/metadata/android/en-US/images/icon.png'
WEB = ROOT / 'app/web'
CHECK = ROOT / 'art/icon-drafts/icon-check.png'

PAPER, INK, GOLD = '#FBFAF6', '#1A1917', '#A67C12'
PRIMARY = (0, 0, 0, 0, 1, 1)  # 20 觀, from the bottom, 1 yang and 0 yin
OUTCOME = (1, 1, 0, 0, 1, 1)  # 61 中孚: lines 1 and 2 move

# In the adaptive icon's 108 units: a launcher shows the middle 72, and only a circle of 66 is
# sure to show. The lines are 41 wide and the whole is 48.6 high, so its corners reach 31.8 from
# the centre, inside that circle's 33.
UNIT = 108
W, H, STEP, SETGAP = 0.38 * UNIT, 0.04 * UNIT, 0.064 * UNIT, 0.045 * UNIT
GAP = 0.2 * W  # a yin line's break


def rects():
    """(x0, y0, x1, y1, moving) for each bar, in 108 units with y down."""
    total = 5 * STEP + 2 * SETGAP + H
    x0, top = (UNIT - W) / 2, (UNIT - total) / 2
    x1, half = x0 + W, (W - GAP) / 2
    out = []
    for i in range(6):  # i from the bottom
        y = top + total - H - (i * STEP + (i // 2) * SETGAP)
        moving = PRIMARY[i] != OUTCOME[i]
        if PRIMARY[i]:
            out.append((x0, y, x1, y + H, moving))
        else:
            out.append((x0, y, x0 + half, y + H, moving))
            out.append((x1 - half, y, x1, y + H, moving))
    return out


def path(bars):
    return ''.join(f'M{a:.3f},{b:.3f}H{c:.3f}V{d:.3f}H{a:.3f}Z' for a, b, c, d, _ in bars)


def vector(groups):
    """A 108 dp vector drawable of (colour, bars) groups."""
    paths = '\n'.join(f'    <path android:fillColor="{c}" android:pathData="{path(bars)}" />'
                      for c, bars in groups if bars)
    return f'''<?xml version="1.0" encoding="utf-8"?>
<!-- Written by art/icon.py: 20 觀 Guān to 61 中孚 Zhōng Fú, its moving lines in gold. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
{paths}
</vector>
'''


ADAPTIVE = '''<?xml version="1.0" encoding="utf-8"?>
<!-- Written by art/icon.py. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
'''

COLOUR = f'''<?xml version="1.0" encoding="utf-8"?>
<!-- Written by art/icon.py: the app's paper. -->
<resources>
    <color name="ic_launcher_background">{PAPER}</color>
</resources>
'''


def raster(px):
    """The whole 108 units at px, drawn 8x and reduced."""
    k = 8
    s = px * k / UNIT
    im = Image.new('RGB', (px * k, px * k), PAPER)
    d = ImageDraw.Draw(im)
    for a, b, c, e, moving in rects():
        d.rectangle([round(a * s), round(b * s), round(c * s) - 1, round(e * s) - 1],
                    fill=GOLD if moving else INK)
    return im.resize((px, px), Image.LANCZOS)


def shown(px):
    """The middle 72 units a launcher shows, at px."""
    big = raster(px * 3 // 2)  # raster draws 8x already
    n = big.width
    return big.crop((n // 6, n // 6, n - n // 6, n - n // 6)).resize((px, px), Image.LANCZOS)


def circle(im):
    k = 4
    m = Image.new('L', (im.width * k, im.height * k), 0)
    ImageDraw.Draw(m).ellipse([0, 0, m.width - 1, m.height - 1], fill=255)
    out = im.convert('RGBA')
    out.putalpha(m.resize(im.size, Image.LANCZOS))
    return out


def main():
    bars = rects()
    (RES / 'mipmap-anydpi-v26').mkdir(exist_ok=True)
    (RES / 'mipmap-anydpi-v26/ic_launcher.xml').write_text(ADAPTIVE)
    (RES / 'values/ic_launcher_background.xml').write_text(COLOUR)
    (RES / 'drawable/ic_launcher_foreground.xml').write_text(vector(
        [(INK, [r for r in bars if not r[4]]), (GOLD, [r for r in bars if r[4]])]))
    (RES / 'drawable/ic_launcher_monochrome.xml').write_text(vector([('#FFFFFFFF', bars)]))
    # Android 7: 48 dp at each density.
    for name, px in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144),
                     ('xxxhdpi', 192)]:
        circle(shown(px)).save(RES / f'mipmap-{name}/ic_launcher.png', optimize=True)
    shown(512).save(STORE, optimize=True)
    shown(64).save(WEB / 'favicon.png', optimize=True)
    for px in (192, 512):
        shown(px).save(WEB / f'icons/Icon-{px}.png', optimize=True)
        raster(px).save(WEB / f'icons/Icon-maskable-{px}.png', optimize=True)
    # To look at: the circle, the rounded square and the squircle-ish square, at 96, 72 and 48.
    CHECK.parent.mkdir(exist_ok=True)
    sheet = Image.new('RGB', (40 + 120 * 6, 136), '#6E747A')
    for c, (px, shape) in enumerate([(p, s) for p in (96, 72, 48) for s in ('circle', 'square')]):
        icon = shown(px)
        m = Image.new('L', (px, px), 0)
        dm = ImageDraw.Draw(m)
        if shape == 'circle':
            dm.ellipse([0, 0, px - 1, px - 1], fill=255)
        else:
            dm.rounded_rectangle([0, 0, px - 1, px - 1], radius=px * 0.22, fill=255)
        sheet.paste(icon, (40 + 120 * c + (96 - px) // 2, 20 + (96 - px) // 2), m)
    sheet.save(CHECK)
    for p in sorted(RES.glob('*/ic_launcher*')) + [STORE, WEB / 'favicon.png'] + sorted(
            WEB.glob('icons/*.png')) + [CHECK]:
        print(p.relative_to(ROOT))


if __name__ == '__main__':
    main()
