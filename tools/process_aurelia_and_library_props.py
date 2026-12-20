"""Generate custom Aurelia NPC sprite (128x64, 2-frame) and 14 crisp pixel-art props for Tahap 9B: library.

All assets created here are PIL-authored temporary assets to be logged in TODO.md under TAHAP GANTI ASET NANO BANANA.
"""

from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
AURELIA_OUT = ROOT / "assets" / "sprites" / "npcs" / "librarian_aurelia.png"
PROP_DIR = ROOT / "assets" / "buildings" / "props"
PREVIEW_OUT = Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\library_aurelia_and_props_preview.png"
)

PROP_DIR.mkdir(parents=True, exist_ok=True)
AURELIA_OUT.parent.mkdir(parents=True, exist_ok=True)


def add_outline(im: Image.Image, color: tuple[int, int, int, int] = (32, 22, 18, 255)) -> Image.Image:
    arr = np.array(im)
    alpha = arr[:, :, 3] > 128
    dilated = alpha.copy()
    h, w = alpha.shape
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        ys = slice(max(0, dy), h + min(0, dy))
        xs = slice(max(0, dx), w + min(0, dx))
        src_y = slice(max(0, -dy), h + min(0, -dy))
        src_x = slice(max(0, -dx), w + min(0, -dx))
        dilated[ys, xs] |= alpha[src_y, src_x]
    arr[dilated & (~alpha)] = color
    return Image.fromarray(arr, mode="RGBA")


def build_aurelia_sheet() -> Image.Image:
    """
    Distinct silhouette from alchemist (NO pointy wizard hood, NO glowing potion vial!):
    - High neat chestnut-auburn bun with brass hairpin & soft side bangs
    - Prominent round brass-rimmed spectacles (kacamata bulat)
    - Long asymmetric dark-slate scarf with emerald-lamp-green stripe (#2F7D57) & brass fringe
    - Fitted midnight-charcoal scholar cardigan over ivory blouse & long dark pleated skirt
    - Right hand holding unrolled parchment scroll, left hand holding white-feathered quill pen
    Matches NPC scale: 128x64 (2 frames of 64x64), y = 5..61 (h = 57 px, feet at y = 61).
    """

    def draw_frame(bob: int, scarf_sway: int, quill_tilt: int) -> Image.Image:
        im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)

        # Shoes (feet anchored cleanly at y = 61)
        d.rounded_rectangle([24, 57, 30, 61], radius=1, fill=(58, 38, 28, 255))
        d.rounded_rectangle([34, 57, 40, 61], radius=1, fill=(52, 34, 24, 255))
        d.line([25, 58, 29, 58], fill=(98, 68, 48, 255))
        d.line([35, 58, 39, 58], fill=(92, 64, 44, 255))

        # Long dark pleated skirt (y = 43..57, slight flare)
        d.polygon([(23, 42 + bob), (41, 42 + bob), (44, 57), (20, 57)], fill=(40, 44, 56, 255))
        for px in (26, 30, 34, 38):
            d.line([(px, 43 + bob), (px + (1 if px > 32 else -1), 57)], fill=(28, 30, 40, 255))
        # Emerald woven trim near hem
        d.line([(21, 55), (43, 55)], fill=(47, 125, 87, 255))
        d.line([(21, 56), (43, 56)], fill=(176, 146, 78, 255))

        # Back flowing scarf tail (long asymmetric drape on left side)
        d.polygon(
            [
                (19, 28 + bob),
                (25, 29 + bob),
                (22 + scarf_sway, 51),
                (15 + scarf_sway, 52),
            ],
            fill=(38, 52, 58, 255),
        )
        # Emerald-lamp-green stripe down scarf + brass fringe
        d.polygon(
            [
                (21, 29 + bob),
                (23, 29 + bob),
                (19 + scarf_sway, 50),
                (17 + scarf_sway, 50),
            ],
            fill=(47, 125, 87, 255),
        )
        for fx in range(15, 22, 2):
            d.line([(fx + scarf_sway, 52), (fx + scarf_sway, 54)], fill=(198, 166, 86, 255))

        # Fitted midnight-charcoal scholar cardigan over ivory blouse
        d.rounded_rectangle([23, 29 + bob, 41, 43 + bob], radius=3, fill=(44, 50, 68, 255))
        # Warm ivory blouse V-front & cuffs
        d.polygon([(29, 29 + bob), (35, 29 + bob), (32, 37 + bob)], fill=(226, 218, 198, 255))
        d.line([(32, 30 + bob), (32, 42 + bob)], fill=(166, 152, 128, 255))
        # Leather belt + brass clasp
        d.rectangle([23, 40 + bob, 41, 42 + bob], fill=(82, 52, 32, 255))
        d.rectangle([30, 40 + bob, 34, 42 + bob], fill=(198, 164, 82, 255))

        # Left arm (viewer's right) holding feathered quill pen!
        d.polygon([(39, 30 + bob), (44, 31 + bob), (46, 39 + bob), (41, 40 + bob)], fill=(44, 50, 68, 255))
        d.rectangle([42, 38 + bob, 45, 41 + bob], fill=(238, 208, 182, 255))
        # Quill feather angled upward-outward
        d.line([(44, 39 + bob), (50 + quill_tilt, 26 + bob)], fill=(232, 226, 212, 255), width=2)
        d.polygon(
            [
                (47, 32 + bob),
                (52 + quill_tilt, 24 + bob),
                (53 + quill_tilt, 29 + bob),
                (48, 35 + bob),
            ],
            fill=(228, 224, 214, 255),
        )
        d.line([(46, 36 + bob), (44, 40 + bob)], fill=(47, 125, 87, 255))  # emerald ink tip accent

        # Right arm (viewer's left) holding unrolled parchment scroll!
        d.polygon([(19, 31 + bob), (24, 30 + bob), (23, 39 + bob), (18, 40 + bob)], fill=(44, 50, 68, 255))
        # Unrolled parchment scroll horizontally-angled in front of left torso
        d.rounded_rectangle([11, 35 + bob, 23, 47 + bob], radius=1, fill=(224, 210, 178, 255))
        d.line([13, 38 + bob, 21, 38 + bob], fill=(138, 118, 86, 255))
        d.line([13, 41 + bob, 20, 41 + bob], fill=(138, 118, 86, 255))
        d.line([13, 44 + bob, 19, 44 + bob], fill=(138, 118, 86, 255))
        # Brass scroll roller caps
        d.rectangle([10, 34 + bob, 24, 36 + bob], fill=(154, 116, 62, 255))
        d.rectangle([10, 46 + bob, 24, 48 + bob], fill=(154, 116, 62, 255))
        d.rectangle([19, 38 + bob, 22, 41 + bob], fill=(238, 208, 182, 255))  # hand gripping scroll

        # Neck & scarf collar wrapped neatly around neck
        d.rectangle([29, 25 + bob, 35, 29 + bob], fill=(234, 200, 174, 255))
        d.rounded_rectangle([22, 26 + bob, 41, 31 + bob], radius=2, fill=(44, 62, 68, 255))
        d.line([(23, 28 + bob), (40, 28 + bob)], fill=(47, 125, 87, 255))
        d.rectangle([28, 27 + bob, 30, 30 + bob], fill=(198, 166, 86, 255))  # scarf brooch

        # High chestnut-auburn librarian bun (y = 5..12) + brass hairpin
        d.ellipse([26, 5 + bob, 38, 14 + bob], fill=(112, 64, 44, 255))
        d.ellipse([28, 6 + bob, 34, 10 + bob], fill=(142, 86, 58, 255))
        d.line([(22, 7 + bob), (42, 12 + bob)], fill=(208, 172, 82, 255), width=1)
        d.ellipse([21, 6 + bob, 24, 9 + bob], fill=(47, 125, 87, 255))  # emerald jade hairpin bead

        # Hair back & face (y = 11..26)
        d.rounded_rectangle([23, 11 + bob, 41, 26 + bob], radius=6, fill=(104, 58, 40, 255))
        d.rounded_rectangle([25, 13 + bob, 39, 25 + bob], radius=4, fill=(240, 208, 182, 255))
        # Soft side bangs
        d.polygon([(23, 12 + bob), (31, 12 + bob), (26, 21 + bob), (23, 18 + bob)], fill=(124, 72, 48, 255))
        d.polygon([(33, 12 + bob), (41, 12 + bob), (41, 19 + bob), (37, 20 + bob)], fill=(124, 72, 48, 255))
        d.line([(27, 13 + bob), (36, 13 + bob)], fill=(154, 94, 64, 255))

        # Eyes + Prominent ROUND brass-rimmed spectacles (kacamata bulat)
        d.point([(28, 19 + bob), (36, 19 + bob)], fill=(44, 52, 72, 255))
        d.point([(28, 20 + bob), (36, 20 + bob)], fill=(62, 126, 102, 255))
        # Round glass frames
        d.ellipse([25, 17 + bob, 31, 22 + bob], outline=(212, 178, 86, 255))
        d.ellipse([33, 17 + bob, 39, 22 + bob], outline=(212, 178, 86, 255))
        d.line([(31, 19 + bob), (33, 19 + bob)], fill=(212, 178, 86, 255))
        # Tiny highlight glint on lenses
        d.point([(27, 18 + bob), (35, 18 + bob)], fill=(240, 246, 242, 255))
        # Subtle warm smile & blush
        d.point([(26, 22 + bob), (38, 22 + bob)], fill=(224, 168, 152, 255))
        d.line([(31, 23 + bob), (33, 23 + bob)], fill=(168, 108, 92, 255))

        return add_outline(im, (34, 22, 16, 255))

    sheet = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    sheet.paste(draw_frame(0, 0, 0), (0, 0))
    sheet.paste(draw_frame(1, 1, 1), (64, 0))
    return sheet


def _draw_bookshelf_variant(seed: int, style: int) -> Image.Image:
    """Varied dark-oak bookshelf interior face (64x64) with diverse spines, gaps, leaning books, & tiny relics."""
    rng = random.Random(seed)
    im = Image.new("RGBA", (64, 64), (44, 30, 22, 255))
    d = ImageDraw.Draw(im)

    palettes = [
        [(118, 44, 42), (144, 86, 52), (76, 56, 44), (168, 138, 88), (58, 72, 62)],       # var1: crimson/leather
        [(46, 62, 98), (48, 102, 78), (74, 52, 68), (156, 140, 112), (96, 66, 44)],       # var2: navy/emerald
        [(158, 136, 98), (132, 104, 68), (112, 74, 48), (82, 86, 68), (144, 82, 64)],     # var3: parchment/ochre
        [(88, 52, 78), (118, 98, 72), (74, 96, 82), (138, 68, 54), (62, 58, 74)],         # var4: plum/sage/seal
    ]
    pal = palettes[style % 4]

    # Shelf plank Y positions (3 tiers)
    shelf_ys = [20, 41, 61]
    tier_ranges = [(2, 20), (23, 41), (44, 61)]

    for ti, (y0, y1) in enumerate(tier_ranges):
        # Dark recessed back panel
        d.rectangle([2, y0, 61, y1 - 1], fill=(32, 22, 18, 255))

        x = 3
        while x < 59:
            # Intentional empty gap / ornament slot depending on variant & tier
            if (style == 0 and ti == 1 and 26 <= x <= 38) or (style == 2 and ti == 0 and 30 <= x <= 46):
                if style == 0 and ti == 1:
                    # Tiny brass hourglass sitting in gap
                    d.rectangle([30, y1 - 9, 36, y1 - 8], fill=(176, 144, 72, 255))
                    d.rectangle([30, y1 - 2, 36, y1 - 1], fill=(176, 144, 72, 255))
                    d.polygon([(31, y1 - 8), (35, y1 - 8), (33, y1 - 5)], fill=(208, 198, 174, 255))
                    d.polygon([(33, y1 - 5), (35, y1 - 2), (31, y1 - 2)], fill=(198, 172, 118, 255))
                    x = 39
                    continue
                x += 12
                continue

            if (style == 1 and ti == 0 and 16 <= x <= 26):
                # Brass candlestick in gap
                d.rectangle([19, y1 - 3, 24, y1 - 1], fill=(174, 142, 74, 255))
                d.rectangle([21, y1 - 8, 22, y1 - 3], fill=(224, 214, 188, 255))
                d.point([(21, y1 - 9), (22, y1 - 10)], fill=(248, 196, 92, 255))
                x = 27
                continue

            if (style == 3 and ti == 2 and 34 <= x <= 48):
                # Rolled parchment seal tubes
                for rx in (35, 39, 43):
                    d.rectangle([rx, y1 - 5, rx + 3, y1 - 1], fill=(206, 192, 158, 255))
                    d.point([(rx + 1, y1 - 3)], fill=(138, 46, 46, 255))
                x = 49
                continue

            # Occasional horizontal flat book stack
            if rng.random() < 0.16 and x < 47:
                sw = rng.randint(9, 13)
                sy = y1 - 1
                for _ in range(rng.randint(2, 3)):
                    c = rng.choice(pal)
                    d.rectangle([x, sy - 3, x + sw, sy], fill=c + (255,))
                    d.line([x + 1, sy - 2, x + sw - 1, sy - 2], fill=(214, 198, 162, 255))
                    sy -= 4
                x += sw + 2
                continue

            # Occasional leaning book at end of cluster
            if rng.random() < 0.15 and x < 53:
                c = rng.choice(pal)
                bh = rng.randint(10, 14)
                d.polygon([(x, y1 - 1), (x + 4, y1 - 1), (x + 8, y1 - bh), (x + 4, y1 - bh)], fill=c + (255,))
                x += 9
                continue

            # Normal vertical book spine
            bw = rng.randint(3, 5)
            if x + bw > 60:
                break
            bh = rng.randint(11, y1 - y0 - 1)
            c = rng.choice(pal)
            d.rectangle([x, y1 - bh, x + bw - 1, y1 - 1], fill=c + (255,))
            # Highlight edge & gold spine bands
            hi = tuple(min(220, ch + 28) for ch in c)
            d.line([x, y1 - bh, x, y1 - 1], fill=hi + (255,))
            if rng.random() < 0.65:
                d.line([x, y1 - bh + 3, x + bw - 1, y1 - bh + 3], fill=(198, 166, 92, 255))
                if bh > 13:
                    d.line([x, y1 - 4, x + bw - 1, y1 - 4], fill=(198, 166, 92, 255))
            x += bw + (1 if rng.random() < 0.14 else 0)

    # Oak shelf planks & vertical side frame stiles
    for sy in shelf_ys:
        d.rectangle([0, sy, 63, sy + 2], fill=(82, 54, 36, 255))
        d.line([0, sy, 63, sy], fill=(116, 82, 56, 255))
    d.rectangle([0, 0, 2, 63], fill=(74, 48, 32, 255))
    d.rectangle([61, 0, 63, 63], fill=(64, 42, 28, 255))
    d.rectangle([0, 0, 63, 2], fill=(96, 66, 44, 255))
    return im


def build_catalog_front() -> Image.Image:
    """Multi-drawer index catalog cabinet front (6 cols x 4 rows, 1 drawer slightly open w/ cream cards)."""
    im = Image.new("RGBA", (64, 64), (78, 52, 34, 255))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 3], fill=(114, 80, 52, 255))
    d.rectangle([0, 58, 63, 63], fill=(56, 36, 24, 255))
    for x in (0, 1, 62, 63):
        d.line([x, 0, x, 63], fill=(58, 38, 26, 255))

    dw, dh = 9, 12
    for row in range(4):
        for col in range(6):
            x0 = 3 + col * 10
            y0 = 6 + row * 13
            is_open = (row == 1 and col == 3)
            if is_open:
                # Drawer pulled slightly forward revealing cream index cards
                d.rectangle([x0 - 1, y0 + 2, x0 + dw, y0 + dh + 1], fill=(112, 78, 52, 255), outline=(36, 22, 14, 255))
                d.rectangle([x0 + 1, y0 - 1, x0 + dw - 2, y0 + 3], fill=(224, 212, 182, 255))
                d.line([x0 + 2, y0 + 1, x0 + dw - 3, y0 + 1], fill=(142, 122, 88, 255))
                d.rectangle([x0 + 3, y0 + 6, x0 + 5, y0 + 8], fill=(208, 174, 84, 255))
            else:
                v = ((row * 5 + col * 3) % 3) * 4 - 4
                d.rectangle([x0, y0, x0 + dw - 1, y0 + dh - 2], fill=(92 + v, 62 + v, 40 + v, 255), outline=(44, 28, 18, 255))
                d.line([x0 + 1, y0 + 1, x0 + dw - 2, y0 + 1], fill=(122, 86, 56, 255))
                # Brass label card plate + tiny pull ring
                d.rectangle([x0 + 2, y0 + 3, x0 + dw - 3, y0 + 5], fill=(196, 172, 118, 255))
                d.rectangle([x0 + 3, y0 + 7, x0 + 5, y0 + 8], fill=(176, 142, 68, 255))
    return im


def build_short_shelf() -> Image.Image:
    """Low 2-tier front bookcase fill with oversized atlases, horizontal stacks, and leaning books."""
    rng = random.Random(9210)
    im = Image.new("RGBA", (64, 64), (58, 38, 26, 255))
    d = ImageDraw.Draw(im)
    pal = [(118, 48, 46), (48, 72, 92), (56, 98, 76), (164, 138, 92), (102, 64, 42)]
    for y0, y1 in [(4, 30), (34, 59)]:
        d.rectangle([3, y0, 60, y1], fill=(34, 24, 18, 255))
        x = 5
        while x < 56:
            if y0 == 4 and 22 <= x <= 38:
                # Oversized flat atlases
                for k, c in enumerate([(46, 66, 86), (126, 52, 48), (156, 132, 86)]):
                    d.rectangle([22, y1 - 4 - k * 5, 42, y1 - 1 - k * 5], fill=c + (255,))
                    d.line([24, y1 - 2 - k * 5, 40, y1 - 2 - k * 5], fill=(214, 198, 158, 255))
                x = 44
                continue
            bw = rng.randint(4, 6)
            bh = rng.randint(15, y1 - y0 - 2)
            c = rng.choice(pal)
            d.rectangle([x, y1 - bh, x + bw - 1, y1], fill=c + (255,))
            d.line([x, y1 - bh + 4, x + bw - 1, y1 - bh + 4], fill=(198, 166, 88, 255))
            x += bw + (1 if rng.random() < 0.2 else 0)
    d.rectangle([0, 30, 63, 33], fill=(92, 62, 40, 255))
    d.rectangle([0, 59, 63, 63], fill=(78, 52, 34, 255))
    d.rectangle([0, 0, 63, 4], fill=(108, 76, 50, 255))
    d.rectangle([0, 0, 3, 63], fill=(76, 50, 32, 255))
    d.rectangle([60, 0, 63, 63], fill=(64, 42, 28, 255))
    return im


def build_sign_open_book() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([6, 10, 57, 53], radius=5, fill=(44, 52, 74, 255), outline=(188, 152, 72, 255), width=3)
    d.rounded_rectangle([10, 14, 53, 49], radius=3, fill=(32, 38, 56, 255), outline=(128, 102, 52, 255))
    # Open illuminated book
    d.polygon([(14, 40), (31, 44), (31, 24), (16, 21)], fill=(228, 216, 186, 255))
    d.polygon([(49, 40), (32, 44), (32, 24), (47, 21)], fill=(214, 200, 170, 255))
    d.line([(31, 24), (31, 44)], fill=(122, 92, 46, 255), width=2)
    for ly in (27, 31, 35):
        d.line([(18, ly), (28, ly + 2)], fill=(96, 78, 54, 255))
        d.line([(35, ly + 2), (45, ly)], fill=(96, 78, 54, 255))
    # Crossed subtle quill behind top center
    d.line([(24, 22), (40, 16)], fill=(212, 178, 86, 255), width=2)
    return add_outline(im)


def build_rolling_ladder() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Two slightly tapered oak rails
    d.line([(20, 6), (17, 60)], fill=(116, 78, 48, 255), width=4)
    d.line([(44, 6), (47, 60)], fill=(98, 66, 40, 255), width=4)
    for ry in (14, 23, 32, 41, 50):
        d.rectangle([18, ry, 46, ry + 3], fill=(138, 96, 58, 255))
        d.line([19, ry, 45, ry], fill=(168, 122, 76, 255))
    # Top brass hooks & bottom iron caster wheels
    for hx in (18, 42):
        d.rectangle([hx, 3, hx + 5, 9], fill=(198, 162, 76, 255))
    for wx in (15, 45):
        d.ellipse([wx, 57, wx + 5, 62], fill=(64, 66, 74, 255))
    return add_outline(im)


def build_green_lamp() -> Image.Image:
    """Classic brass banker reading lamp with emerald-green glass shade (#2F7D57–#58B884)."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Brass weighted base & stem
    d.ellipse([20, 52, 44, 60], fill=(176, 138, 64, 255))
    d.ellipse([22, 53, 42, 58], fill=(214, 176, 86, 255))
    d.rectangle([30, 28, 34, 54], fill=(184, 146, 68, 255))
    d.line([31, 28, 31, 54], fill=(224, 188, 98, 255))
    # Brass shade arm
    d.line([20, 26, 44, 26], fill=(198, 158, 76, 255), width=2)
    # Emerald glass banker shade
    d.polygon([(14, 34), (50, 34), (44, 20), (20, 20)], fill=(47, 125, 87, 255))
    d.polygon([(17, 32), (47, 32), (42, 22), (22, 22)], fill=(68, 158, 112, 255))
    d.line([24, 23, 38, 23], fill=(124, 208, 162, 255), width=2)
    # Warm bulb glow slit underneath
    d.rectangle([18, 33, 46, 36], fill=(238, 214, 132, 255))
    # Tiny brass pull chain
    d.line([41, 35, 41, 43], fill=(208, 176, 88, 255))
    d.point([(41, 44)], fill=(232, 198, 108, 255))
    return add_outline(im)


def build_globe() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Turned mahogany stand & tripod feet
    d.polygon([(20, 58), (32, 50), (44, 58)], fill=(86, 52, 34, 255))
    d.rectangle([30, 44, 34, 56], fill=(108, 66, 42, 255))
    d.rectangle([24, 42, 40, 45], fill=(176, 142, 72, 255))
    # Brass meridian ring
    d.ellipse([14, 10, 50, 46], outline=(198, 162, 76, 255), width=3)
    # Antique parchment-ocean globe sphere
    d.ellipse([18, 14, 46, 42], fill=(64, 102, 108, 255))
    # Continents (muted ochre/olive)
    d.polygon([(22, 20), (30, 18), (33, 25), (27, 29), (22, 26)], fill=(158, 146, 104, 255))
    d.polygon([(34, 24), (43, 26), (41, 35), (35, 36)], fill=(144, 134, 94, 255))
    # Subtle latitude/longitude grid lines
    d.line([18, 28, 46, 28], fill=(116, 146, 142, 255))
    d.ellipse([27, 14, 37, 42], outline=(98, 132, 128, 255))
    # Brass finial atop globe
    d.ellipse([30, 6, 34, 10], fill=(214, 178, 86, 255))
    return add_outline(im)


def build_scroll_rack() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([10, 8, 53, 59], radius=2, fill=(78, 52, 34, 255))
    d.rectangle([13, 12, 50, 54], fill=(42, 28, 20, 255))
    rng = random.Random(9220)
    ribbons = [(138, 48, 48), (47, 125, 87), (176, 142, 72)]
    for ry in (15, 29, 43):
        for rx in range(16, 48, 8):
            col = (218 - rng.randint(0, 20), 204 - rng.randint(0, 20), 170 - rng.randint(0, 18), 255)
            d.ellipse([rx, ry, rx + 6, ry + 7], fill=col)
            d.ellipse([rx + 2, ry + 2, rx + 4, ry + 5], fill=(138, 118, 86, 255))
            rc = rng.choice(ribbons)
            d.point([(rx + 3, ry + 7)], fill=rc + (255,))
        d.rectangle([12, ry + 9, 51, ry + 11], fill=(102, 68, 44, 255))
    # Top cornice
    d.rectangle([8, 6, 55, 10], fill=(116, 80, 52, 255))
    return add_outline(im)


def build_lectern() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Stepped carved dark-oak pedestal base
    d.rectangle([18, 54, 46, 60], fill=(78, 50, 32, 255))
    d.rectangle([22, 48, 42, 54], fill=(96, 64, 42, 255))
    d.rectangle([27, 26, 37, 48], fill=(86, 56, 36, 255))
    d.line([29, 26, 29, 48], fill=(118, 82, 54, 255))
    # Slanted desk shelf
    d.polygon([(12, 28), (52, 28), (47, 16), (17, 16)], fill=(108, 72, 46, 255))
    # Open illuminated chronicle with brass corners
    d.polygon([(16, 25), (31, 27), (31, 14), (19, 13)], fill=(228, 218, 190, 255))
    d.polygon([(48, 25), (33, 27), (33, 14), (45, 13)], fill=(214, 202, 174, 255))
    d.line([32, 14, 32, 27], fill=(138, 104, 52, 255), width=2)
    d.rectangle([19, 15, 22, 19], fill=(148, 52, 52, 255))  # illuminated drop cap
    for ly in (18, 21, 24):
        d.line([23, ly, 29, ly + 1], fill=(108, 88, 62, 255))
        d.line([35, ly + 1, 43, ly], fill=(108, 88, 62, 255))
    # Green bookmark ribbon hanging off desk front
    d.line([33, 27, 35, 36], fill=(47, 125, 87, 255), width=2)
    return add_outline(im)


def build_book_stacks() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Left tall uneven stack
    stack_left = [
        (8, 51, 32, 58, (118, 48, 46)),
        (10, 44, 31, 51, (48, 66, 94)),
        (7, 38, 30, 44, (148, 118, 72)),
        (11, 32, 29, 38, (54, 96, 74)),
    ]
    for x0, y0, x1, y1, c in stack_left:
        d.rectangle([x0, y0, x1, y1], fill=c + (255,))
        d.rectangle([x0 + 3, y0 + 2, x1 - 1, y1 - 2], fill=(224, 212, 184, 255))
    # Right lower stack + rolled parchment & ink bottle
    d.rectangle([34, 52, 56, 58], fill=(92, 56, 42, 255))
    d.rectangle([36, 46, 54, 52], fill=(158, 138, 98, 255))
    # Ink bottle
    d.rounded_rectangle([42, 36, 50, 46], radius=2, fill=(44, 56, 76, 255))
    d.rectangle([44, 33, 48, 36], fill=(184, 152, 76, 255))
    return add_outline(im)


def build_chair() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # High dark-oak slatted backrest
    d.rectangle([20, 12, 24, 42], fill=(96, 62, 40, 255))
    d.rectangle([40, 12, 44, 42], fill=(82, 52, 34, 255))
    d.rectangle([20, 12, 44, 16], fill=(116, 78, 50, 255))
    for sx in (28, 35):
        d.rectangle([sx, 16, sx + 2, 38], fill=(104, 68, 44, 255))
    # Cushioned midnight-green velvet seat
    d.rounded_rectangle([16, 36, 48, 44], radius=2, fill=(47, 102, 78, 255))
    d.line([18, 37, 46, 37], fill=(74, 134, 104, 255))
    d.rectangle([17, 42, 47, 45], fill=(86, 56, 36, 255))
    # Turned wooden legs
    for lx in (19, 42):
        d.rectangle([lx, 45, lx + 3, 59], fill=(78, 50, 32, 255))
    d.line([22, 53, 42, 53], fill=(92, 60, 38, 255))
    return add_outline(im)


def main() -> None:
    aurelia = build_aurelia_sheet()
    aurelia.save(AURELIA_OUT, "PNG")
    print(f"Saved NPC: {AURELIA_OUT} {aurelia.size}")

    props = {
        "sign_library_open_book.png": build_sign_open_book(),
        "prop_library_bookshelf_var1.png": _draw_bookshelf_variant(9201, 0),
        "prop_library_bookshelf_var2.png": _draw_bookshelf_variant(9202, 1),
        "prop_library_bookshelf_var3.png": _draw_bookshelf_variant(9203, 2),
        "prop_library_bookshelf_var4.png": _draw_bookshelf_variant(9204, 3),
        "prop_library_catalog_front.png": build_catalog_front(),
        "prop_library_short_shelf.png": build_short_shelf(),
        "prop_library_rolling_ladder.png": build_rolling_ladder(),
        "prop_library_green_lamp.png": build_green_lamp(),
        "prop_library_globe.png": build_globe(),
        "prop_library_scroll_rack.png": build_scroll_rack(),
        "prop_library_lectern.png": build_lectern(),
        "prop_library_book_stacks.png": build_book_stacks(),
        "prop_library_chair.png": build_chair(),
    }

    for fname, im in props.items():
        p = PROP_DIR / fname
        im.save(p, "PNG")
        print(f"Saved prop: {p} {im.size}")

    # Build clean preview sheet (Aurelia 2x zoomed + 14 props 2x zoomed)
    cell = 128
    pad = 16
    cols = 5
    prop_items = list(props.items())
    rows = 3
    W = cols * cell + (cols + 1) * pad
    H = 190 + rows * (cell + 24) + pad * 2
    sheet = Image.new("RGB", (W, H), (30, 32, 42))
    sd = ImageDraw.Draw(sheet)
    sd.text((pad, 12), "Tahap 9B — Aurelia (librarian_aurelia.png) & 14 Library Props (PIL Temporary Assets)", fill=(232, 224, 206))

    # Top row: Aurelia 2x scaled side by side
    aur_zoom = aurelia.resize((256, 128), Image.NEAREST)
    sheet.paste(aur_zoom, (pad, 40), aur_zoom)
    sd.text((pad + 276, 56), "librarian_aurelia.png (128x64, 2-frame)\n- High auburn bun + brass hairpin\n- Round brass spectacles\n- Long scarf w/ emerald accent\n- Holding parchment scroll & quill pen", fill=(214, 224, 214))

    for i, (fname, im) in enumerate(prop_items):
        c = i % cols
        r = i // cols
        ox = pad + c * (cell + pad)
        oy = 190 + r * (cell + 24)
        sd.rectangle([ox, oy, ox + cell - 1, oy + cell - 1], fill=(42, 44, 54), outline=(88, 92, 108))
        zoom = im.resize((cell, cell), Image.NEAREST)
        sheet.paste(zoom, (ox, oy), zoom)
        short = fname.replace("prop_library_", "").replace("sign_library_", "sign_").replace(".png", "")
        sd.text((ox, oy + cell + 4), short, fill=(210, 204, 188))

    sheet.save(PREVIEW_OUT, "PNG")
    print(f"Saved preview: {PREVIEW_OUT}")


if __name__ == "__main__":
    main()
