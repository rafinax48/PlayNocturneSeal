"""Generate custom Lord Valerian NPC sprite (128x64, 2-frame) and 14 unique manor props for Tahap 10B: noble_manor.

0% reuse of library props! All PIL-authored assets are logged in TODO.md under TAHAP GANTI ASET NANO BANANA.
"""

from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
VALERIAN_OUT = ROOT / "assets" / "sprites" / "npcs" / "lord_valerian.png"
PROP_DIR = ROOT / "assets" / "buildings" / "props"
PREVIEW_OUT = Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\manor_valerian_and_props_preview.png"
)
PROP_DIR.mkdir(parents=True, exist_ok=True)
VALERIAN_OUT.parent.mkdir(parents=True, exist_ok=True)


def add_outline(im: Image.Image, color=(28, 18, 18, 255)) -> Image.Image:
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


def build_valerian_sheet() -> Image.Image:
    """
    Distinct aristocratic Gothic silhouette (ZERO red robe, ZERO full gray beard like guildmaster!):
    - Neat swept-back charcoal hair with silver temple streaks
    - Sharp noble face with thin dark mustache (kumis tipis)
    - Long dark charcoal-ebony high-collared coat (mantel panjang gelap berkerah tinggi)
    - Wine-burgundy inner lapel trim & crisp cream ascot/cravat
    - Tarnished-gold chain of office (rantai emas) draped across chest
    - Slender ebony walking cane with gleaming silver pommel (tongkat berujung perak)
    Matches exact NPC scale: 128x64 (2 frames of 64x64), y = 5..61 (h = 57 px, feet y = 61).
    """

    def frame(bob: int, gleam: bool) -> Image.Image:
        im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)

        # Polished dark boots anchored at y = 61
        d.rounded_rectangle([24, 57, 30, 61], radius=1, fill=(32, 26, 28, 255))
        d.rounded_rectangle([34, 57, 40, 61], radius=1, fill=(28, 22, 24, 255))
        d.line([25, 58, 28, 58], fill=(92, 82, 88, 255))
        d.line([35, 58, 38, 58], fill=(84, 76, 82, 255))

        # Dark trousers
        d.rectangle([25, 49, 29, 57], fill=(42, 38, 44, 255))
        d.rectangle([35, 49, 39, 57], fill=(38, 34, 40, 255))

        # Long dark charcoal-ebony flared noble coat (y = 24..54)
        d.polygon([(21, 24 + bob), (43, 24 + bob), (45, 54), (19, 54)], fill=(38, 36, 44, 255))
        # Subtle shoulder highlight & vertical coat seam
        d.line([(23, 25 + bob), (21, 53)], fill=(62, 58, 68, 255))
        d.line([(41, 25 + bob), (43, 53)], fill=(54, 50, 60, 255))
        # Wine-burgundy inner lining visible down center slit
        d.polygon([(30, 28 + bob), (34, 28 + bob), (36, 54), (28, 54)], fill=(86, 28, 40, 255))
        # Hem tarnished-gold trim
        d.line([(20, 53), (44, 53)], fill=(168, 138, 74, 255))

        # Crisp cream ascot / cravat & double-breasted buttons
        d.polygon([(28, 24 + bob), (36, 24 + bob), (32, 35 + bob)], fill=(228, 218, 198, 255))
        d.line([(32, 26 + bob), (32, 34 + bob)], fill=(184, 170, 146, 255))
        d.ellipse([31, 28 + bob, 33, 30 + bob], fill=(176, 42, 52, 255))  # ruby tie pin
        for by in (34, 39, 44):
            d.point([(27, by + bob), (37, by + bob)], fill=(198, 166, 84, 255))

        # Tarnished-gold chain of office (rantai emas) draped across chest
        d.arc([23, 22 + bob, 41, 36 + bob], start=15, end=165, fill=(214, 178, 86, 255), width=2)
        d.rectangle([30, 35 + bob, 34, 38 + bob], fill=(224, 188, 92, 255))

        # High dramatic stand-up Gothic coat collar (kerah tinggi!)
        d.polygon([(21, 18 + bob), (27, 23 + bob), (25, 28 + bob), (20, 24 + bob)], fill=(48, 42, 52, 255))
        d.polygon([(43, 18 + bob), (37, 23 + bob), (39, 28 + bob), (44, 24 + bob)], fill=(48, 42, 52, 255))
        d.line([(21, 18 + bob), (25, 24 + bob)], fill=(116, 36, 50, 255))
        d.line([(43, 18 + bob), (39, 24 + bob)], fill=(116, 36, 50, 255))

        # Arms: left arm tucked behind/at hip, right hand gripping ebony cane with silver pommel!
        d.rectangle([18, 26 + bob, 22, 41 + bob], fill=(38, 36, 44, 255))
        d.rectangle([19, 39 + bob, 22, 42 + bob], fill=(236, 206, 182, 255))
        d.rectangle([42, 26 + bob, 46, 39 + bob], fill=(38, 36, 44, 255))
        d.rectangle([43, 38 + bob, 47, 41 + bob], fill=(236, 206, 182, 255))

        # Ebony walking cane with gleaming SILVER pommel (x = 46..48, y = 37..61)
        d.line([(46, 39 + bob), (46, 61)], fill=(28, 22, 26, 255), width=2)
        d.rectangle([44, 36 + bob, 49, 39 + bob], fill=(214, 222, 232, 255))
        d.point([(48, 36 + bob)], fill=(246, 250, 255, 255) if gleam else (188, 198, 210, 255))
        d.rectangle([45, 60, 48, 61], fill=(184, 192, 206, 255))  # silver ferrule tip

        # Sharp aristocratic face (y = 11..23)
        d.rounded_rectangle([26, 11 + bob, 38, 23 + bob], radius=3, fill=(238, 206, 182, 255))
        # Neat swept-back charcoal hair with silver temple streaks (y = 5..14)
        d.rounded_rectangle([24, 5 + bob, 40, 14 + bob], radius=4, fill=(46, 48, 56, 255))
        d.line([(26, 7 + bob), (38, 7 + bob)], fill=(122, 128, 140, 255))  # silver comb sheen
        d.line([(25, 11 + bob), (27, 15 + bob)], fill=(178, 184, 194, 255))  # left silver streak
        d.line([(39, 11 + bob), (37, 15 + bob)], fill=(178, 184, 194, 255))  # right silver streak
        # Sharp eyes & brows
        d.line([(27, 15 + bob), (30, 15 + bob)], fill=(44, 42, 48, 255))
        d.line([(34, 15 + bob), (37, 15 + bob)], fill=(44, 42, 48, 255))
        d.point([(28, 17 + bob), (36, 17 + bob)], fill=(38, 42, 54, 255))
        # Thin aristocratic dark mustache (kumis tipis — NO big beard!)
        d.line([(29, 20 + bob), (31, 19 + bob)], fill=(48, 44, 48, 255))
        d.line([(33, 19 + bob), (35, 20 + bob)], fill=(48, 44, 48, 255))

        return add_outline(im, (26, 18, 20, 255))

    sheet = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    sheet.paste(frame(0, False), (0, 0))
    sheet.paste(frame(1, True), (64, 0))
    return sheet


def build_sign_valerian_crest() -> Image.Image:
    """Framed Valerian coat-of-arms (replaces yellow square above fireplace — Shell Fix #4!)."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Ornate antique-gold outer frame
    d.rounded_rectangle([8, 6, 55, 57], radius=4, fill=(44, 34, 28, 255), outline=(196, 162, 82, 255), width=3)
    d.rectangle([12, 10, 51, 53], fill=(56, 22, 30, 255), outline=(146, 118, 56, 255))
    # Heraldic shield inside
    d.polygon([(18, 15), (45, 15), (45, 34), (32, 49), (18, 34)], fill=(36, 34, 42, 255), outline=(212, 178, 92, 255))
    # Quartered burgundy diagonal
    d.polygon([(19, 16), (32, 16), (32, 47), (19, 34)], fill=(112, 32, 44, 255))
    # Silver crowned raven/crest sigil
    d.polygon([(31, 20), (36, 26), (33, 39), (30, 39), (27, 26)], fill=(214, 220, 228, 255))
    d.polygon([(22, 26), (31, 28), (26, 33)], fill=(198, 206, 216, 255))
    d.polygon([(41, 26), (32, 28), (37, 33)], fill=(198, 206, 216, 255))
    d.line([(28, 19), (35, 19)], fill=(224, 190, 92, 255), width=2)  # small crown
    return add_outline(im)


def build_sign_stone_shield() -> Image.Image:
    """Carved stone & tarnished-gold shield relief above exterior Gothic door arch (Shell Fix #5)."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(10, 8), (53, 8), (53, 35), (32, 57), (10, 35)], fill=(118, 108, 98, 255), outline=(66, 58, 52, 255))
    d.polygon([(14, 12), (49, 12), (49, 33), (32, 51), (14, 33)], fill=(86, 32, 42, 255), outline=(198, 166, 86, 255))
    # Gold chevron & silver fleur-star
    d.line([(16, 34), (32, 20), (47, 34)], fill=(208, 174, 88, 255), width=4)
    d.ellipse([29, 28, 35, 34], fill=(218, 224, 232, 255))
    d.line([(32, 14), (32, 20)], fill=(218, 224, 232, 255), width=2)
    return add_outline(im)


def build_exterior_banner() -> Image.Image:
    """Deep wine-burgundy swallowtail heraldic banner with gold trim & sigil (Shell Fix #5)."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Iron crossbar
    d.rectangle([10, 5, 53, 9], fill=(42, 44, 52, 255))
    d.ellipse([8, 4, 12, 10], fill=(198, 164, 82, 255))
    d.ellipse([51, 4, 55, 10], fill=(198, 164, 82, 255))
    # Swallowtail banner cloth
    d.polygon([(16, 9), (47, 9), (47, 58), (32, 46), (16, 58)], fill=(96, 28, 40, 255))
    d.polygon([(19, 10), (44, 10), (44, 53), (32, 42), (19, 53)], fill=(116, 36, 48, 255))
    d.line([(17, 10), (17, 56)], fill=(198, 164, 82, 255), width=2)
    d.line([(46, 10), (46, 56)], fill=(198, 164, 82, 255), width=2)
    # Gold diamond sigil in center
    d.polygon([(32, 18), (40, 28), (32, 38), (24, 28)], outline=(216, 182, 92, 255), width=2)
    d.ellipse([29, 25, 35, 31], fill=(224, 218, 206, 255))
    return add_outline(im)


def build_portrait_lord() -> Image.Image:
    """Ancestral portrait #1: stern nobleman in dark velvet & silver collar, rectangular gold frame."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 6, 53, 57], fill=(176, 144, 72, 255), outline=(92, 70, 32, 255), width=2)
    d.rectangle([14, 10, 49, 53], fill=(42, 36, 42, 255))
    # Shoulders dark velvet + silver ruff collar
    d.polygon([(18, 52), (45, 52), (40, 34), (24, 34)], fill=(34, 30, 38, 255))
    d.polygon([(26, 34), (38, 34), (32, 41)], fill=(214, 218, 224, 255))
    # Face & white wig/hair
    d.ellipse([24, 16, 39, 34], fill=(218, 186, 158, 255))
    d.arc([22, 14, 41, 30], start=170, end=10, fill=(198, 198, 206, 255), width=5)
    d.point([(28, 24), (35, 24)], fill=(42, 36, 42, 255))
    d.line([(29, 29), (35, 29)], fill=(122, 118, 126, 255))
    return add_outline(im)


def build_portrait_lady() -> Image.Image:
    """Ancestral portrait #2 (DIFFERENT!): noble lady in cream & burgundy gown, arched gold frame."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.pieslice([10, 6, 53, 46], start=180, end=360, fill=(186, 152, 78, 255))
    d.rectangle([10, 26, 53, 57], fill=(186, 152, 78, 255))
    d.pieslice([14, 10, 49, 44], start=180, end=360, fill=(56, 36, 44, 255))
    d.rectangle([14, 27, 49, 53], fill=(56, 36, 44, 255))
    # Cream & burgundy gown shoulders
    d.polygon([(19, 52), (45, 52), (39, 34), (25, 34)], fill=(116, 38, 50, 255))
    d.polygon([(27, 34), (37, 34), (32, 46)], fill=(226, 214, 190, 255))
    # Auburn hair & oval face + pearl necklace
    d.ellipse([23, 14, 41, 32], fill=(116, 62, 42, 255))
    d.ellipse([26, 17, 38, 32], fill=(236, 206, 184, 255))
    d.point([(29, 24), (35, 24)], fill=(48, 42, 52, 255))
    for px in range(27, 38, 2):
        d.point([(px, 34)], fill=(238, 232, 222, 255))
    return add_outline(im)


def build_portrait_estate() -> Image.Image:
    """Ancestral painting #3 (DIFFERENT!): wide moonlit Gothic mountain manor landscape."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([4, 12, 59, 51], fill=(176, 144, 72, 255), outline=(90, 68, 32, 255), width=2)
    # Night sky gradient
    d.rectangle([8, 16, 55, 47], fill=(28, 34, 54, 255))
    d.rectangle([8, 28, 55, 47], fill=(42, 46, 66, 255))
    # Pale silver moon
    d.ellipse([42, 19, 50, 27], fill=(226, 224, 206, 255))
    # Distant mountains & tiny glowing manor silhouette
    d.polygon([(8, 44), (20, 29), (34, 38), (44, 28), (55, 44)], fill=(22, 24, 36, 255))
    d.rectangle([22, 34, 36, 44], fill=(44, 38, 42, 255))
    d.polygon([(34, 34), (38, 25), (42, 34)], fill=(38, 42, 54, 255))
    d.point([(25, 38), (29, 38), (38, 30)], fill=(238, 192, 98, 255))
    d.rectangle([8, 43, 55, 47], fill=(20, 22, 28, 255))
    return add_outline(im)


def build_tapestry_wall() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([6, 4, 57, 8], fill=(176, 144, 72, 255))
    d.rectangle([10, 8, 53, 56], fill=(92, 28, 40, 255))
    d.rectangle([14, 12, 49, 52], fill=(214, 202, 174, 255))
    d.rectangle([17, 15, 46, 49], fill=(78, 24, 36, 255))
    # Central antique-gold & silver emblem
    d.polygon([(32, 19), (42, 32), (32, 45), (22, 32)], fill=(176, 144, 72, 255))
    d.polygon([(32, 23), (38, 32), (32, 41), (26, 32)], fill=(216, 220, 226, 255))
    for fx in range(12, 52, 4):
        d.line([(fx, 56), (fx, 60)], fill=(186, 154, 82, 255), width=2)
    return add_outline(im)


def build_highback_chair() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Tall pointed Gothic carved ebony backrest
    d.rectangle([20, 12, 24, 44], fill=(56, 42, 38, 255))
    d.rectangle([40, 12, 44, 44], fill=(46, 34, 30, 255))
    d.polygon([(20, 12), (32, 4), (44, 12), (44, 18), (20, 18)], fill=(64, 48, 42, 255))
    # Wine-burgundy velvet cushion backrest & seat
    d.rectangle([24, 16, 40, 36], fill=(104, 32, 44, 255))
    d.line([25, 17, 39, 17], fill=(138, 48, 62, 255))
    d.rounded_rectangle([17, 38, 47, 45], radius=2, fill=(104, 32, 44, 255))
    d.line([19, 39, 45, 39], fill=(184, 152, 82, 255))  # brass stud trim
    # Legs
    for lx in (19, 41):
        d.rectangle([lx, 45, lx + 4, 60], fill=(46, 34, 30, 255))
    d.line([23, 54, 41, 54], fill=(64, 48, 42, 255))
    return add_outline(im)


def build_table_feast() -> Image.Image:
    """Silver goblet, platter, and gold candleholder w/ melted wax drips (non-monochrome cream/silver/gold!)."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Silver serving platter
    d.ellipse([10, 44, 54, 56], fill=(188, 196, 208, 255), outline=(108, 114, 126, 255))
    d.ellipse([16, 46, 48, 53], fill=(218, 224, 232, 255))
    # Gold central candleholder + melted wax drips
    d.rectangle([29, 26, 35, 48], fill=(198, 162, 76, 255))
    d.ellipse([24, 46, 40, 52], fill=(214, 178, 86, 255))
    d.rectangle([30, 14, 34, 26], fill=(238, 228, 206, 255))
    d.line([30, 20, 30, 25], fill=(246, 240, 224, 255))  # wax drip!
    d.ellipse([30, 8, 34, 14], fill=(252, 208, 96, 255))
    # Silver wine goblet & dark bottle
    d.rectangle([42, 34, 48, 46], fill=(188, 198, 210, 255))
    d.rectangle([44, 46, 46, 51], fill=(166, 176, 188, 255))
    d.rectangle([16, 30, 23, 49], fill=(56, 22, 30, 255))
    d.rectangle([18, 24, 21, 30], fill=(176, 142, 72, 255))
    return add_outline(im)


def build_chandelier() -> Image.Image:
    """2-tier wrought-iron & tarnished-gold Gothic wheel chandelier with warm wax candles."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Chain & crown hook
    for y in range(2, 18, 3):
        d.rectangle([30, y, 33, y + 2], fill=(64, 66, 76, 255))
    # Upper ring
    d.ellipse([18, 18, 46, 28], outline=(46, 48, 58, 255), width=3)
    d.arc([18, 18, 46, 28], start=10, end=170, fill=(188, 154, 78, 255), width=1)
    # Lower grand ring
    d.ellipse([6, 32, 58, 46], outline=(42, 44, 54, 255), width=4)
    d.arc([6, 32, 58, 46], start=5, end=175, fill=(198, 164, 82, 255), width=2)
    # Strut chains
    d.line([(32, 18), (12, 36)], fill=(68, 70, 80, 255), width=2)
    d.line([(32, 18), (52, 36)], fill=(68, 70, 80, 255), width=2)
    # Wax candles & warm flames
    for cx, cy in [(12, 32), (22, 22), (32, 30), (42, 22), (52, 32)]:
        d.rectangle([cx - 2, cy - 8, cx + 2, cy], fill=(236, 224, 198, 255))
        d.ellipse([cx - 2, cy - 13, cx + 2, cy - 8], fill=(252, 206, 94, 255))
    return add_outline(im)


def build_sideboard_silver() -> Image.Image:
    """Ebony credenza front + gleaming silver tea urn, silver platters & crystal decanter atop!"""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Ebony cabinet body (lower half y=24..60)
    d.rectangle([4, 24, 59, 60], fill=(56, 42, 38, 255))
    d.rectangle([2, 22, 61, 26], fill=(82, 62, 54, 255))
    for px0 in (8, 26, 44):
        d.rectangle([px0, 30, px0 + 12, 54], fill=(42, 30, 28, 255), outline=(148, 122, 68, 255))
        d.point([(px0 + 6, 42)], fill=(208, 174, 86, 255))
    # Gleaming silver tea urn + platters + goblets atop!
    d.ellipse([24, 7, 40, 22], fill=(208, 214, 224, 255), outline=(112, 118, 130, 255))
    d.line([(28, 10), (36, 10)], fill=(244, 248, 252, 255))
    d.rectangle([30, 4, 34, 7], fill=(198, 166, 82, 255))
    # Stacked silver platter left + goblets right
    d.ellipse([6, 12, 22, 23], fill=(188, 196, 208, 255), outline=(98, 104, 116, 255))
    d.rectangle([46, 11, 51, 22], fill=(196, 206, 218, 255))
    d.rectangle([53, 14, 57, 22], fill=(184, 194, 208, 255))
    return add_outline(im)


def build_study_desk() -> Image.Image:
    """Carved ebony writing desk front with brass handles, cream letters, red wax seal & silver inkwell."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([4, 22, 59, 27], fill=(82, 62, 54, 255))
    # Left & right drawer pedestals
    for x0 in (6, 42):
        d.rectangle([x0, 27, x0 + 15, 58], fill=(54, 40, 36, 255))
        for ry in (30, 40, 50):
            d.rectangle([x0 + 2, ry, x0 + 13, ry + 7], fill=(42, 30, 28, 255), outline=(122, 98, 56, 255))
            d.line([x0 + 6, ry + 3, x0 + 9, ry + 3], fill=(208, 174, 86, 255))
    # Center kneehole burgundy velvet blotter shadow
    d.rectangle([22, 27, 41, 34], fill=(48, 34, 32, 255))
    # Cream parchment letters + red wax seal + silver inkwell atop desk!
    d.polygon([(14, 14), (36, 14), (34, 22), (12, 22)], fill=(232, 222, 196, 255))
    d.ellipse([24, 16, 29, 21], fill=(158, 34, 42, 255))  # red wax seal
    d.rectangle([44, 13, 51, 22], fill=(192, 200, 212, 255))  # silver inkwell
    d.line([(48, 13), (54, 5)], fill=(236, 230, 216, 255), width=2)  # feather quill
    return add_outline(im)


def build_leather_armchair() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Wingback deep burgundy leather silhouette
    d.rounded_rectangle([14, 10, 50, 44], radius=5, fill=(96, 28, 40, 255))
    d.rounded_rectangle([18, 14, 46, 38], radius=3, fill=(118, 38, 52, 255))
    # Tufted diamond buttons
    for bx, by in [(26, 22), (38, 22), (32, 28), (26, 34), (38, 34)]:
        d.point([(bx, by)], fill=(64, 18, 26, 255))
    # Rolled arms with brass tacks
    d.rounded_rectangle([10, 28, 20, 46], radius=3, fill=(84, 24, 34, 255))
    d.rounded_rectangle([44, 28, 54, 46], radius=3, fill=(84, 24, 34, 255))
    d.rounded_rectangle([18, 38, 46, 48], radius=2, fill=(124, 42, 56, 255))
    # Brass trim tacks along seat edge
    for tx in range(18, 47, 5):
        d.point([(tx, 47)], fill=(198, 164, 82, 255))
    for lx in (16, 44):
        d.rectangle([lx, 48, lx + 4, 59], fill=(46, 34, 30, 255))
    return add_outline(im)


def build_candelabra_floor() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Tall iron & antique-gold 5-arm standing candelabra
    d.polygon([(20, 59), (32, 52), (44, 59)], fill=(58, 52, 46, 255))
    d.rectangle([30, 22, 34, 54], fill=(176, 144, 72, 255))
    # Curved side arms
    d.arc([16, 20, 48, 36], start=0, end=180, fill=(188, 154, 78, 255), width=2)
    d.arc([22, 18, 42, 30], start=0, end=180, fill=(198, 164, 82, 255), width=2)
    for cx, cy in [(16, 26), (23, 22), (32, 18), (41, 22), (48, 26)]:
        d.rectangle([cx - 2, cy - 8, cx + 2, cy], fill=(236, 226, 200, 255))
        d.line([cx - 2, cy - 4, cx - 2, cy - 1], fill=(246, 240, 224, 255))  # melted wax
        d.ellipse([cx - 2, cy - 13, cx + 2, cy - 8], fill=(252, 206, 94, 255))
    return add_outline(im)


def main() -> None:
    val = build_valerian_sheet()
    val.save(VALERIAN_OUT, "PNG")
    print(f"Saved NPC: {VALERIAN_OUT} {val.size}")

    props = {
        "sign_manor_valerian_crest.png": build_sign_valerian_crest(),
        "sign_manor_stone_shield.png": build_sign_stone_shield(),
        "prop_manor_exterior_banner.png": build_exterior_banner(),
        "prop_manor_portrait_lord.png": build_portrait_lord(),
        "prop_manor_portrait_lady.png": build_portrait_lady(),
        "prop_manor_portrait_estate.png": build_portrait_estate(),
        "prop_manor_tapestry_wall.png": build_tapestry_wall(),
        "prop_manor_highback_chair.png": build_highback_chair(),
        "prop_manor_table_feast.png": build_table_feast(),
        "prop_manor_chandelier.png": build_chandelier(),
        "prop_manor_sideboard_silver.png": build_sideboard_silver(),
        "prop_manor_study_desk.png": build_study_desk(),
        "prop_manor_leather_armchair.png": build_leather_armchair(),
        "prop_manor_candelabra_floor.png": build_candelabra_floor(),
    }

    for fname, im in props.items():
        p = PROP_DIR / fname
        im.save(p, "PNG")
        print(f"Saved prop: {p} {im.size}")

    cell = 128
    pad = 16
    cols = 5
    rows = 3
    W = cols * cell + (cols + 1) * pad
    H = 190 + rows * (cell + 24) + pad * 2
    sheet = Image.new("RGB", (W, H), (28, 24, 30))
    sd = ImageDraw.Draw(sheet)
    sd.text((pad, 12), "Tahap 10B — Lord Valerian (lord_valerian.png) & 14 Unique Manor Props (0% library reuse)", fill=(230, 220, 202))

    vz = val.resize((256, 128), Image.NEAREST)
    sheet.paste(vz, (pad, 40), vz)
    sd.text((pad + 276, 56), "lord_valerian.png (128x64, 2-frame)\n- Swept charcoal hair w/ silver streaks\n- Thin aristocratic mustache (no big beard)\n- Long dark high-collared coat + cream ascot\n- Tarnished-gold chain + ebony cane w/ silver pommel", fill=(224, 212, 198))

    for i, (fname, im) in enumerate(props.items()):
        c = i % cols
        r = i // cols
        ox = pad + c * (cell + pad)
        oy = 190 + r * (cell + 24)
        sd.rectangle([ox, oy, ox + cell - 1, oy + cell - 1], fill=(40, 36, 44), outline=(92, 84, 98))
        z = im.resize((cell, cell), Image.NEAREST)
        sheet.paste(z, (ox, oy), z)
        short = fname.replace("prop_manor_", "").replace("sign_manor_", "sign_").replace(".png", "")
        sd.text((ox, oy + cell + 4), short, fill=(214, 204, 188))

    sheet.save(PREVIEW_OUT, "PNG")
    print(f"Saved preview: {PREVIEW_OUT}")


if __name__ == "__main__":
    main()
