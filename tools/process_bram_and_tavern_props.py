"""Generate Tahap 12B assets for tavern (The Moonlit Tankard — Bram):
- 1 custom NPC sprite matching Kuroha's exact proportions & thin 1-px colored outline:
    assets/sprites/npcs/innkeeper_bram.png (128x64, 2-frame idle)
    Cream apron, rolled linen sleeves, muted teal vest, thick mustache, shoulder towel, foaming tankard!
- 1 woven muted-teal & cream tavern area rug texture:
    assets/buildings/textures/rug_tavern_dining.png (64x64)
- 18 unique tavern prop/decal PNGs (0% reuse from library, noble_manor, armory, blacksmith):
    Exterior (4): sign_tavern_moonlit_tankard, prop_tavern_terrace_bench,
                  prop_tavern_terrace_kegs, prop_tavern_terrace_lantern
    Interior (14): prop_tavern_bar_kegs, prop_tavern_bottle_shelf, prop_tavern_bar_stool,
                   prop_tavern_tankard_tray, prop_tavern_chalkboard, decal_tavern_ale_spill,
                   prop_tavern_booth_set, prop_tavern_candle_cluster, prop_tavern_wall_sconce,
                   prop_tavern_bard_lute, prop_tavern_firewood, prop_tavern_cauldron,
                   prop_tavern_moon_banner, prop_tavern_potted_herb,
                   prop_tavern_understair_kegs, prop_tavern_ledger_desk,
                   prop_tavern_luggage_trunk, prop_tavern_dining_table_a,
                   prop_tavern_dining_table_b, prop_tavern_chandelier
- 1 preview sheet comparing Bram side-by-side with Kuroha frame 0:
    tavern_bram_and_props_preview.png
"""

from pathlib import Path
import math
import random
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
NPC_DIR = ROOT / "assets" / "sprites" / "npcs"
PROP_DIR = ROOT / "assets" / "buildings" / "props"
TEX_DIR = ROOT / "assets" / "buildings" / "textures"
ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")

for d in (NPC_DIR, PROP_DIR, TEX_DIR):
    d.mkdir(parents=True, exist_ok=True)


def auto_outline(img: Image.Image, outline_rgba=(42, 34, 32, 255)) -> Image.Image:
    """Crisp 1-px 4-neighbor colored outline matching Kuroha's line weight."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 180:
                    dst[x, y] = outline_rgba
                    break
    return out


# ============================================================
# 1. INNKEEPER BRAM SPRITE (128x64, 1:1 Kuroha scale & thin outline!)
#    Cream apron + muted teal vest + rolled sleeves + thick mustache + shoulder towel + foaming tankard!
# ============================================================
def _draw_bram_frame(frame_idx: int) -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bob = 1 if frame_idx == 1 else 0
    mug_lift = -1 if frame_idx == 1 else 0

    OUT = (46, 36, 34, 255)
    SKIN = (228, 184, 152, 255)
    SKIN_SH = (194, 148, 118, 255)
    SKIN_HI = (242, 204, 174, 255)
    HAIR = (116, 72, 46, 255)
    HAIR_HI = (154, 102, 66, 255)
    HAIR_DK = (78, 48, 32, 255)
    TEAL = (62, 114, 104, 255)
    TEAL_HI = (94, 152, 140, 255)
    TEAL_DK = (42, 78, 72, 255)
    SHIRT = (222, 212, 194, 255)
    SHIRT_SH = (182, 170, 152, 255)
    APRON = (226, 216, 196, 255)
    APRON_HI = (242, 236, 222, 255)
    APRON_SH = (178, 166, 146, 255)
    PANTS = (62, 54, 48, 255)
    PANTS_DK = (44, 38, 34, 255)
    BOOT = (64, 46, 34, 255)
    BOOT_HI = (96, 72, 52, 255)
    GOLD = (224, 184, 82, 255)
    MUG = (138, 92, 52, 255)
    MUG_DK = (92, 60, 34, 255)
    FOAM = (248, 244, 230, 255)

    # 3/4 stance leather shoes/boots grounded at y=60-61 (matching Kuroha!)
    d.polygon([(24, 55 + bob), (29, 55 + bob), (29, 60), (22, 60), (22, 58)], fill=BOOT)
    d.line([(23, 58), (27, 58)], fill=BOOT_HI)
    d.polygon([(33, 55 + bob), (39, 55 + bob), (41, 61), (34, 61), (33, 59)], fill=BOOT)
    d.line([(34, 58), (39, 58)], fill=BOOT_HI)

    # Trousers below cream apron
    d.polygon([(25, 48 + bob), (30, 48 + bob), (29, 56 + bob), (24, 56 + bob)], fill=PANTS_DK)
    d.polygon([(32, 48 + bob), (38, 48 + bob), (39, 56 + bob), (33, 56 + bob)], fill=PANTS)

    # Viewer-left rolled shirt sleeve + forearm resting comfortably at waist
    d.polygon([(22, 26 + bob), (26, 26 + bob), (25, 32 + bob), (21, 31 + bob)], fill=SHIRT)
    d.line([(21, 31 + bob), (24, 31 + bob)], fill=SHIRT_SH)
    d.polygon([(21, 32 + bob), (24, 32 + bob), (24, 39 + bob), (20, 39 + bob)], fill=SKIN)
    d.point((21, 33 + bob), fill=SKIN_HI)

    # Torso: muted teal innkeeper waistcoat (pops crisply against dark bar!)
    d.polygon([(25, 25 + bob), (37, 25 + bob), (39, 29 + bob), (37, 39 + bob), (25, 39 + bob), (23, 29 + bob)], fill=TEAL)
    d.line([(26, 26 + bob), (36, 26 + bob)], fill=TEAL_HI)
    d.line([(24, 30 + bob), (25, 37 + bob)], fill=TEAL_DK)
    d.line([(37, 30 + bob), (37, 37 + bob)], fill=TEAL_DK)
    # Shirt collar V-neck & brass vest buttons
    d.polygon([(29, 25 + bob), (33, 25 + bob), (31, 29 + bob)], fill=SHIRT)
    d.point((31, 31 + bob), fill=GOLD)
    d.point((31, 34 + bob), fill=GOLD)

    # Cream tavern apron tied at waist (clean & bright against dark oak bar!)
    d.rectangle([25, 35 + bob, 37, 37 + bob], fill=TEAL_DK)
    d.polygon([(25, 37 + bob), (37, 37 + bob), (39, 51 + bob), (31, 52 + bob), (24, 51 + bob)], fill=APRON)
    d.line([(26, 38 + bob), (25, 50 + bob)], fill=APRON_SH)
    d.line([(36, 38 + bob), (38, 50 + bob)], fill=APRON_SH)
    d.rectangle([28, 38 + bob, 34, 47 + bob], fill=APRON_HI)
    # Teal trim stripe near apron hem
    d.line([(25, 49 + bob), (38, 49 + bob)], fill=TEAL)

    # Bar cloth / kitchen towel draped over Bram's left shoulder (viewer-left shoulder!)
    d.polygon([(23, 24 + bob), (27, 24 + bob), (28, 35 + bob), (24, 36 + bob), (22, 29 + bob)], fill=APRON_HI)
    d.line([(24, 33 + bob), (27, 33 + bob)], fill=TEAL)
    d.line([(23, 25 + bob), (24, 35 + bob)], fill=APRON_SH)

    # Viewer-right arm: rolled sleeve + raised forearm holding foaming wooden tankard!
    d.polygon([(36, 26 + bob), (40, 26 + bob), (42, 32 + bob), (38, 33 + bob)], fill=SHIRT)
    d.polygon([(38, 31 + bob), (43, 30 + bob + mug_lift), (44, 35 + bob + mug_lift), (39, 36 + bob)], fill=SKIN)
    d.point((40, 31 + bob), fill=SKIN_HI)
    # Foaming oak & brass ale tankard held cheerfully upright!
    my = 23 + bob + mug_lift
    d.rectangle([42, my, 49, my + 10], fill=MUG)
    d.rectangle([42, my, 44, my + 10], fill=MUG_DK)
    d.line([(42, my + 2), (49, my + 2)], fill=GOLD)
    d.line([(42, my + 8), (49, my + 8)], fill=GOLD)
    # Handle on right side of tankard
    d.rectangle([49, my + 2, 51, my + 8], outline=MUG_DK, width=1)
    # Fluffy overflowing cream ale foam top!
    d.rounded_rectangle([41, my - 3, 50, my + 1], radius=2, fill=FOAM)
    d.point((43, my + 2), fill=FOAM)
    d.point((46, my + 3), fill=FOAM)

    # Neck
    d.rectangle([29, 22 + bob, 33, 25 + bob], fill=SKIN_SH)

    # Rounded friendly head matching Kuroha's ~15x15 proportions
    d.ellipse([24, 7 + bob, 38, 22 + bob], fill=SKIN)
    d.rectangle([26, 12 + bob, 35, 19 + bob], fill=SKIN_HI)
    # Rosy warm tavern-keeper cheeks
    d.point((26, 17 + bob), fill=(214, 146, 126, 255))
    d.point((36, 17 + bob), fill=(214, 146, 126, 255))

    # Friendly squinting/smiling eyes
    d.rectangle([27, 14 + bob, 28, 16 + bob], fill=(46, 34, 30, 255))
    d.point((27, 14 + bob), fill=(138, 96, 72, 255))
    d.rectangle([33, 14 + bob, 34, 16 + bob], fill=(46, 34, 30, 255))
    d.point((33, 14 + bob), fill=(138, 96, 72, 255))
    d.line([(26, 12 + bob), (29, 12 + bob)], fill=HAIR_DK)
    d.line([(32, 12 + bob), (35, 12 + bob)], fill=HAIR_DK)

    # SIGNATURE THICK HANDLEBAR MUSTACHE (clean chin — distinct from Borin's beard!)
    d.polygon([(24, 18 + bob), (29, 17 + bob), (33, 17 + bob), (38, 18 + bob), (37, 20 + bob), (33, 19 + bob), (29, 19 + bob), (25, 20 + bob)], fill=HAIR)
    d.line([(26, 18 + bob), (36, 18 + bob)], fill=HAIR_HI)
    d.point((31, 20 + bob), fill=SKIN_SH)  # cheerful smile below mustache

    # Tousled warm auburn-chestnut hair (distinct silhouette without hat/headband!)
    d.chord([23, 5 + bob, 39, 16 + bob], start=175, end=365, fill=HAIR)
    d.polygon([(23, 9 + bob), (25, 9 + bob), (25, 15 + bob), (23, 13 + bob)], fill=HAIR_DK)
    d.polygon([(37, 9 + bob), (39, 9 + bob), (39, 15 + bob), (37, 15 + bob)], fill=HAIR_DK)
    d.arc([25, 6 + bob, 37, 12 + bob], start=195, end=340, fill=HAIR_HI, width=1)
    d.polygon([(28, 5 + bob), (32, 4 + bob), (34, 6 + bob)], fill=HAIR_HI)  # small friendly hair tuft

    return auto_outline(img, OUT)


def build_bram_sprite() -> Image.Image:
    sheet = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    f0 = _draw_bram_frame(0)
    f1 = _draw_bram_frame(1)
    sheet.paste(f0, (0, 0))
    sheet.paste(f1, (64, 0))
    out = NPC_DIR / "innkeeper_bram.png"
    sheet.save(out, "PNG")
    print(f"Saved: {out} bbox_f0={f0.getbbox()} size={sheet.size}")
    return f0


# ============================================================
# 2. WOVEN MUTED-TEAL & CREAM TAVERN AREA RUG (64x64)
# ============================================================
def build_rug_tavern_dining() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (48, 72, 68, 255))
    d = ImageDraw.Draw(img)
    rng = random.Random(12201)
    TEAL = (52, 78, 74)
    TEAL_DK = (36, 56, 54)
    CREAM = (176, 162, 138)
    GOLD = (188, 154, 78)
    UMBER = (108, 74, 50)
    for y in range(64):
        for x in range(64):
            n = rng.randint(-5, 5)
            weave = 3 if ((x + y) % 2 == 0) else -3
            img.putpixel((x, y), (TEAL[0] + n + weave, TEAL[1] + n + weave, TEAL[2] + n + weave, 255))
    # Outer cream & gold geometric border (breaks brown floor!)
    d.rectangle([2, 2, 61, 61], outline=TEAL_DK, width=2)
    d.rectangle([5, 5, 58, 58], outline=CREAM, width=2)
    d.rectangle([9, 9, 54, 54], outline=GOLD, width=1)
    # Subtle center moon-diamond medallion
    d.polygon([(32, 16), (48, 32), (32, 48), (16, 32)], fill=UMBER, outline=CREAM)
    d.polygon([(32, 22), (42, 32), (32, 42), (22, 32)], fill=TEAL_DK, outline=GOLD)
    d.ellipse([28, 28, 35, 35], fill=GOLD)
    out = TEX_DIR / "rug_tavern_dining.png"
    img.save(out, "PNG")
    print(f"Saved: {out}")
    return img


# ============================================================
# 3. 20 UNIQUE TAVERN PROPS & DECALS (0% REUSE)
# ============================================================
def _save_prop(name: str, img: Image.Image) -> Image.Image:
    out = PROP_DIR / name
    img.save(out, "PNG")
    print(f"Saved: {out} ({img.size})")
    return img


def build_sign_moonlit_tankard() -> Image.Image:
    """Large hanging tavern signboard: foaming Tankard + glowing Moon-Yellow Crescent Moon on teal-framed oak shield."""
    img = Image.new("RGBA", (80, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    IRON = (46, 44, 46, 255)
    IRON_HI = (96, 94, 98, 255)
    OAK = (94, 68, 44, 255)
    TEAL = (48, 86, 80, 255)
    TEAL_HI = (78, 128, 118, 255)
    MOON = (244, 206, 96, 255)
    MOON_HI = (255, 236, 152, 255)
    MUG = (146, 98, 56, 255)
    MUG_DK = (96, 62, 36, 255)
    FOAM = (248, 244, 228, 255)
    # Top wrought-iron suspension rings
    d.rectangle([16, 4, 20, 14], fill=IRON_HI)
    d.rectangle([60, 4, 64, 14], fill=IRON_HI)
    # Ornate curved wooden shield board w/ teal border
    d.rounded_rectangle([8, 12, 72, 70], radius=10, fill=TEAL, outline=IRON, width=3)
    d.rounded_rectangle([12, 16, 68, 66], radius=7, fill=(36, 48, 52, 255), outline=TEAL_HI, width=2)
    # Glowing crescent moon behind tankard (left/upper!)
    d.ellipse([16, 20, 50, 54], fill=MOON)
    d.ellipse([25, 20, 55, 50], fill=(36, 48, 52, 255))
    d.arc([17, 21, 49, 53], start=110, end=250, fill=MOON_HI, width=2)
    # Foaming oak & brass Tankard foreground (right/center!)
    d.rectangle([38, 32, 58, 60], fill=MUG, outline=IRON, width=1)
    d.rectangle([38, 32, 43, 60], fill=MUG_DK)
    d.rectangle([38, 38, 58, 41], fill=MOON)
    d.rectangle([38, 53, 58, 56], fill=MOON)
    d.rectangle([58, 36, 64, 54], outline=MOON, width=3)
    d.rounded_rectangle([35, 25, 60, 34], radius=4, fill=FOAM)
    d.rectangle([42, 33, 46, 40], fill=FOAM)
    # Small gold stars
    d.point((22, 58), fill=MOON_HI)
    d.point((60, 22), fill=MOON_HI)
    return _save_prop("sign_tavern_moonlit_tankard.png", auto_outline(img))


def build_prop_terrace_bench() -> Image.Image:
    img = Image.new("RGBA", (80, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (112, 82, 54, 255)
    DK = (68, 48, 32, 255)
    HI = (146, 108, 72, 255)
    TEAL = (62, 104, 96, 255)
    TEAL_HI = (94, 144, 134, 255)
    # Backrest & legs
    d.rectangle([10, 14, 70, 26], fill=OAK)
    d.line([(10, 15), (70, 15)], fill=HI)
    d.rectangle([12, 14, 17, 50], fill=DK)
    d.rectangle([63, 14, 68, 50], fill=DK)
    # Seat plank & cozy muted-teal cushion (asymmetric, slightly offset!)
    d.rectangle([8, 32, 72, 38], fill=OAK)
    d.line([(8, 32), (72, 32)], fill=HI)
    d.rounded_rectangle([16, 28, 44, 34], radius=3, fill=TEAL)
    d.line([(18, 29), (42, 29)], fill=TEAL_HI)
    return _save_prop("prop_tavern_terrace_bench.png", auto_outline(img))


def build_prop_terrace_kegs() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    WOOD = (116, 84, 54, 255)
    DK = (72, 50, 32, 255)
    HI = (148, 110, 74, 255)
    IRON = (44, 44, 46, 255)
    BRASS = (196, 158, 76, 255)
    # Upright big ale keg (left)
    d.rounded_rectangle([8, 22, 36, 58], radius=6, fill=WOOD)
    d.rectangle([9, 27, 14, 54], fill=DK)
    d.rectangle([28, 27, 34, 54], fill=HI)
    d.rectangle([8, 30, 36, 33], fill=IRON)
    d.rectangle([8, 48, 36, 51], fill=IRON)
    d.ellipse([10, 19, 34, 27], fill=DK, outline=HI, width=1)
    # Smaller keg tilted beside it (right) + mug sitting on top!
    d.rounded_rectangle([34, 32, 56, 58], radius=5, fill=WOOD)
    d.rectangle([34, 38, 56, 41], fill=IRON)
    d.rectangle([34, 50, 56, 53], fill=IRON)
    d.rectangle([42, 43, 47, 47], fill=BRASS)
    # Foaming mug resting on tall barrel
    d.rectangle([18, 12, 25, 21], fill=(138, 92, 52, 255))
    d.rectangle([17, 10, 26, 13], fill=(246, 240, 224, 255))
    return _save_prop("prop_tavern_terrace_kegs.png", auto_outline(img))


def build_prop_terrace_lantern() -> Image.Image:
    """Hanging brass moon-lantern + small terracotta potted herb box."""
    img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    IRON = (44, 44, 46, 255)
    MOON = (244, 206, 94, 255)
    CORE = (255, 240, 178, 255)
    POT = (146, 86, 58, 255)
    LEAF = (68, 126, 76, 255)
    LEAF_HI = (106, 168, 108, 255)
    # Lantern post & warm lantern
    d.rectangle([22, 6, 26, 56], fill=IRON)
    d.rectangle([16, 10, 32, 13], fill=IRON)
    d.rectangle([17, 13, 31, 27], fill=MOON, outline=IRON, width=2)
    d.rectangle([20, 16, 28, 24], fill=CORE)
    # Small potted green herb at base
    d.polygon([(12, 46), (36, 46), (32, 59), (16, 59)], fill=POT)
    for lx, ly in ((16, 41), (24, 38), (31, 42), (20, 44), (28, 44)):
        d.ellipse([lx - 4, ly - 3, lx + 4, ly + 3], fill=LEAF)
        d.point((lx, ly - 1), fill=LEAF_HI)
    return _save_prop("prop_tavern_terrace_lantern.png", auto_outline(img))


def build_prop_bar_kegs() -> Image.Image:
    img = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (114, 82, 52, 255)
    DK = (68, 48, 30, 255)
    HI = (148, 110, 74, 255)
    IRON = (44, 44, 46, 255)
    BRASS = (210, 168, 78, 255)
    # Heavy timber cradle
    d.rectangle([6, 48, 90, 56], fill=DK)
    for bx in (20, 48, 76):
        d.ellipse([bx - 13, 18, bx + 13, 48], fill=OAK, outline=IRON, width=2)
        d.ellipse([bx - 10, 22, bx + 10, 44], outline=HI, width=1)
        d.line([(bx - 9, 29), (bx + 9, 29)], fill=DK)
        d.line([(bx - 9, 37), (bx + 9, 37)], fill=DK)
        d.rectangle([bx - 2, 34, bx + 2, 42], fill=BRASS)
        d.rectangle([bx - 4, 39, bx + 4, 42], fill=BRASS)
    return _save_prop("prop_tavern_bar_kegs.png", auto_outline(img))


def build_prop_bottle_shelf() -> Image.Image:
    img = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    WOOD = (92, 66, 44, 255)
    DK = (58, 42, 28, 255)
    d.rectangle([6, 26, 90, 31], fill=WOOD)
    d.rectangle([6, 52, 90, 57], fill=WOOD)
    d.rectangle([8, 10, 13, 58], fill=DK)
    d.rectangle([83, 10, 88, 58], fill=DK)
    # Colorful emerald, amber, cream-ceramic & teal bottles (breaks monochrome brown!)
    bottles = [
        (16, 12, 22, 26, (66, 136, 86, 255)),
        (25, 14, 31, 26, (214, 152, 62, 255)),
        (34, 11, 41, 26, (58, 124, 116, 255)),
        (48, 15, 55, 26, (216, 202, 174, 255)),
        (60, 12, 67, 26, (176, 88, 66, 255)),
        (71, 14, 78, 26, (66, 136, 86, 255)),
        (18, 37, 26, 52, (206, 156, 70, 255)),
        (30, 39, 37, 52, (132, 92, 54, 255)),
        (44, 36, 52, 52, (62, 126, 118, 255)),
        (58, 38, 66, 52, (224, 212, 188, 255)),
        (70, 40, 79, 52, (148, 102, 60, 255)),
    ]
    for x1, y1, x2, y2, col in bottles:
        d.rectangle([x1, y1 + 4, x2, y2], fill=col)
        mx = (x1 + x2) // 2
        d.rectangle([mx - 1, y1, mx + 1, y1 + 5], fill=col)
        d.point((x1 + 1, y1 + 6), fill=(246, 242, 228, 255))
    return _save_prop("prop_tavern_bottle_shelf.png", auto_outline(img))


def build_prop_bar_stool() -> Image.Image:
    img = Image.new("RGBA", (48, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (114, 82, 54, 255)
    DK = (68, 48, 32, 255)
    TEAL = (64, 112, 102, 255)
    TEAL_HI = (98, 154, 142, 255)
    # 3 splayed tall legs + cross rungs
    d.line([(16, 22), (11, 52)], fill=DK, width=3)
    d.line([(32, 22), (37, 52)], fill=DK, width=3)
    d.line([(24, 22), (24, 50)], fill=OAK, width=3)
    d.line([(13, 40), (35, 40)], fill=OAK, width=2)
    # Round seat w/ muted teal padded top!
    d.ellipse([10, 14, 38, 25], fill=OAK)
    d.ellipse([12, 13, 36, 22], fill=TEAL)
    d.arc([14, 14, 34, 20], start=190, end=340, fill=TEAL_HI, width=1)
    return _save_prop("prop_tavern_bar_stool.png", auto_outline(img))


def build_prop_tankard_tray() -> Image.Image:
    img = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    TRAY = (112, 82, 54, 255)
    BRASS = (212, 174, 82, 255)
    MUG = (146, 98, 56, 255)
    FOAM = (248, 244, 228, 255)
    d.ellipse([6, 28, 58, 43], fill=TRAY, outline=BRASS, width=2)
    # Tall brass pitcher + 2 foaming tankards
    d.polygon([(14, 34), (24, 34), (22, 15), (16, 15)], fill=BRASS)
    d.rectangle([28, 18, 38, 35], fill=MUG)
    d.rounded_rectangle([27, 14, 39, 19], radius=2, fill=FOAM)
    d.rectangle([42, 21, 51, 36], fill=MUG)
    d.rounded_rectangle([41, 17, 52, 22], radius=2, fill=FOAM)
    return _save_prop("prop_tavern_tankard_tray.png", auto_outline(img))


def build_prop_chalkboard() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    WOOD = (104, 74, 48, 255)
    SLATE = (44, 52, 50, 255)
    CHALK = (228, 220, 198, 255)
    MOON = (234, 196, 92, 255)
    d.rectangle([8, 8, 56, 56], fill=WOOD)
    d.rectangle([13, 13, 51, 51], fill=SLATE)
    d.line([(18, 19), (46, 19)], fill=MOON, width=2)
    for ly in (26, 33, 40, 46):
        d.line([(17, ly), (36 + (ly % 5) * 2, ly)], fill=CHALK, width=2)
        d.rectangle([44, ly - 1, 47, ly + 1], fill=MOON)
    return _save_prop("prop_tavern_chalkboard.png", auto_outline(img))


def build_decal_ale_spill() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    rng = random.Random(12202)
    for y in range(64):
        for x in range(64):
            dist = math.hypot((x - 32.0) / 24.0, (y - 32.0) / 18.0)
            if dist < 1.0:
                a = int(max(0, (1.0 - dist) ** 1.6 * 115) + rng.randint(-12, 12))
                if a > 18:
                    img.putpixel((x, y), (46, 32, 20, min(130, a)))
    return _save_prop("decal_tavern_ale_spill.png", img)


def build_prop_booth_set() -> Image.Image:
    """Cozy booth table w/ cream runner, teal cushioned fixed benches, mugs & glowing candle (96x72)."""
    img = Image.new("RGBA", (96, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (110, 80, 52, 255)
    DK = (66, 46, 30, 255)
    HI = (144, 108, 72, 255)
    CREAM = (224, 214, 192, 255)
    TEAL = (58, 102, 94, 255)
    TEAL_HI = (88, 140, 128, 255)
    MUG = (154, 106, 62, 255)
    MOON = (248, 212, 98, 255)
    # Left & right booth benches w/ teal cushions
    d.rectangle([6, 22, 24, 60], fill=DK)
    d.rectangle([10, 32, 26, 44], fill=TEAL)
    d.line([(10, 33), (26, 33)], fill=TEAL_HI)
    d.rectangle([72, 22, 90, 60], fill=DK)
    d.rectangle([70, 32, 86, 44], fill=TEAL)
    d.line([(70, 33), (86, 33)], fill=TEAL_HI)
    # Heavy center oak table + cream runner
    d.rectangle([28, 34, 34, 62], fill=DK)
    d.rectangle([62, 34, 68, 62], fill=DK)
    d.rectangle([22, 26, 74, 36], fill=OAK)
    d.line([(22, 26), (74, 26)], fill=HI)
    d.rectangle([38, 26, 58, 42], fill=CREAM)
    # Foaming tankards, plate & glowing candle
    d.rectangle([28, 18, 34, 26], fill=MUG)
    d.rectangle([27, 16, 35, 19], fill=(248, 244, 228, 255))
    d.rectangle([62, 19, 68, 26], fill=MUG)
    d.rectangle([46, 17, 50, 26], fill=(242, 232, 206, 255))
    d.ellipse([45, 11, 51, 18], fill=MOON)
    return _save_prop("prop_tavern_booth_set.png", auto_outline(img))


def build_prop_candle_cluster() -> Image.Image:
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    BRASS = (196, 158, 76, 255)
    WAX = (238, 228, 204, 255)
    FLAME = (252, 214, 92, 255)
    d.ellipse([10, 34, 38, 43], fill=BRASS)
    for cx, top_y in ((18, 20), (25, 14), (31, 24)):
        d.rectangle([cx - 2, top_y, cx + 2, 37], fill=WAX)
        d.ellipse([cx - 2, top_y - 6, cx + 2, top_y], fill=FLAME)
        d.point((cx, top_y - 3), fill=(255, 248, 214, 255))
    return _save_prop("prop_tavern_candle_cluster.png", auto_outline(img))


def build_prop_wall_sconce() -> Image.Image:
    img = Image.new("RGBA", (48, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    IRON = (46, 46, 48, 255)
    MOON = (246, 208, 92, 255)
    CORE = (255, 242, 184, 255)
    LEAF = (72, 128, 82, 255)
    d.rectangle([21, 8, 27, 46], fill=IRON)
    d.rectangle([14, 16, 34, 20], fill=IRON)
    d.rectangle([16, 20, 32, 34], fill=MOON, outline=IRON, width=2)
    d.rectangle([19, 23, 29, 31], fill=CORE)
    # Small green ivy sprig curled over sconce bracket
    d.ellipse([12, 11, 20, 17], fill=LEAF)
    d.ellipse([28, 12, 36, 18], fill=LEAF)
    return _save_prop("prop_tavern_wall_sconce.png", auto_outline(img))


def build_prop_bard_lute() -> Image.Image:
    """Wooden bard stool + carved pear-shaped lute leaning beside it."""
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (114, 82, 52, 255)
    DK = (68, 48, 30, 255)
    LUTE = (182, 126, 68, 255)
    LUTE_HI = (218, 164, 98, 255)
    TEAL = (62, 108, 98, 255)
    # Stool (left)
    d.line([(16, 34), (12, 58)], fill=DK, width=3)
    d.line([(30, 34), (34, 58)], fill=DK, width=3)
    d.line([(23, 34), (23, 56)], fill=OAK, width=3)
    d.ellipse([10, 28, 36, 37], fill=TEAL, outline=OAK, width=2)
    # Carved lute leaning on right
    d.ellipse([32, 34, 52, 56], fill=LUTE, outline=DK, width=2)
    d.ellipse([38, 41, 46, 49], fill=DK, outline=LUTE_HI, width=1)
    d.line([(43, 35), (50, 12)], fill=DK, width=4)
    d.line([(43, 35), (50, 12)], fill=LUTE_HI, width=1)
    d.line([(49, 10), (54, 15)], fill=DK, width=3)
    return _save_prop("prop_tavern_bard_lute.png", auto_outline(img))


def build_prop_firewood() -> Image.Image:
    img = Image.new("RGBA", (64, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    BASK = (118, 88, 56, 255)
    DK = (76, 54, 34, 255)
    LOG = (158, 122, 82, 255)
    BARK = (86, 60, 40, 255)
    d.polygon([(10, 28), (54, 28), (48, 51), (16, 51)], fill=BASK, outline=DK, width=2)
    for lx in (18, 28, 38, 46, 24, 34, 42):
        ly = 24 if lx in (18, 28, 38, 46) else 17
        d.ellipse([lx - 5, ly - 4, lx + 5, ly + 4], fill=LOG, outline=BARK, width=2)
    return _save_prop("prop_tavern_firewood.png", auto_outline(img))


def build_prop_cauldron() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    IRON = (48, 48, 52, 255)
    HI = (94, 96, 102, 255)
    STEW = (176, 122, 54, 255)
    STEAM = (230, 226, 214, 175)
    # Chain hook & kettle belly
    d.line([(32, 6), (32, 22)], fill=HI, width=3)
    d.ellipse([14, 24, 50, 56], fill=IRON)
    d.arc([18, 28, 44, 50], start=130, end=230, fill=HI, width=2)
    d.ellipse([16, 20, 48, 30], fill=STEW, outline=HI, width=2)
    d.ellipse([22, 11, 30, 18], fill=STEAM)
    d.ellipse([34, 8, 42, 15], fill=STEAM)
    return _save_prop("prop_tavern_cauldron.png", auto_outline(img))


def build_prop_moon_banner() -> Image.Image:
    img = Image.new("RGBA", (64, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (86, 62, 40, 255)
    TEAL = (48, 86, 80, 255)
    TEAL_DK = (32, 58, 54, 255)
    MOON = (236, 198, 90, 255)
    CREAM = (224, 214, 190, 255)
    d.rectangle([8, 8, 56, 13], fill=OAK)
    d.polygon([(12, 13), (52, 13), (52, 64), (32, 74), (12, 64)], fill=TEAL, outline=MOON, width=2)
    d.polygon([(16, 17), (48, 17), (48, 61), (32, 69), (16, 61)], outline=CREAM)
    # Crescent moon emblem in center
    d.ellipse([20, 26, 44, 50], fill=MOON)
    d.ellipse([27, 25, 48, 46], fill=TEAL)
    d.point((38, 36), fill=CREAM)
    d.line([(14, 65), (32, 74), (50, 65)], fill=TEAL_DK, width=2)
    return _save_prop("prop_tavern_moon_banner.png", auto_outline(img))


def build_prop_potted_herb() -> Image.Image:
    """Fresh green potted fern/herb plant breaking up brown wood palette!"""
    img = Image.new("RGBA", (48, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    POT = (148, 86, 56, 255)
    POT_HI = (182, 114, 78, 255)
    LEAF_DK = (48, 96, 58, 255)
    LEAF = (74, 138, 82, 255)
    LEAF_HI = (118, 182, 114, 255)
    d.polygon([(12, 34), (36, 34), (32, 51), (16, 51)], fill=POT)
    d.rectangle([10, 31, 38, 36], fill=POT_HI)
    for lx, ly, rx, ry in [(15, 24, 7, 5), (33, 24, 7, 5), (24, 16, 8, 6), (18, 19, 6, 5), (30, 19, 6, 5), (24, 26, 9, 5)]:
        d.ellipse([lx - rx, ly - ry, lx + rx, ly + ry], fill=LEAF_DK)
        d.ellipse([lx - rx + 1, ly - ry + 1, lx + rx - 2, ly + ry - 2], fill=LEAF)
        d.point((lx - 1, ly - 1), fill=LEAF_HI)
    return _save_prop("prop_tavern_potted_herb.png", auto_outline(img))


def build_prop_understair_kegs() -> Image.Image:
    img = Image.new("RGBA", (80, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (108, 78, 50, 255)
    DK = (66, 46, 30, 255)
    IRON = (44, 44, 46, 255)
    BRASS = (206, 166, 76, 255)
    d.rectangle([8, 14, 72, 58], fill=DK)
    for row_y in (24, 45):
        for cx in (24, 56):
            d.ellipse([cx - 12, row_y - 9, cx + 12, row_y + 9], fill=OAK, outline=IRON, width=2)
            d.rectangle([cx - 2, row_y + 1, cx + 2, row_y + 6], fill=BRASS)
    return _save_prop("prop_tavern_understair_kegs.png", auto_outline(img))


def build_prop_ledger_desk() -> Image.Image:
    """Innkeeper guest-book desk w/ open cream ledger, quill & teal bookmark."""
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (104, 74, 48, 255)
    DK = (64, 44, 28, 255)
    HI = (138, 102, 68, 255)
    PAGE = (234, 224, 198, 255)
    TEAL = (62, 114, 104, 255)
    d.rectangle([14, 24, 50, 58], fill=OAK)
    d.rectangle([18, 28, 46, 52], fill=DK)
    d.polygon([(10, 24), (54, 24), (50, 15), (14, 15)], fill=HI)
    # Open guest ledger book + teal ribbon + white feather quill
    d.rectangle([18, 14, 46, 22], fill=PAGE, outline=DK, width=1)
    d.line([(32, 14), (32, 22)], fill=DK)
    d.line([(35, 16), (35, 25)], fill=TEAL, width=2)
    d.line([(44, 16), (52, 6)], fill=(244, 240, 228, 255), width=2)
    return _save_prop("prop_tavern_ledger_desk.png", auto_outline(img))


def build_prop_luggage_trunk() -> Image.Image:
    """Traveler's strapped leather chest + rolled green bedroll & teal ribbon."""
    img = Image.new("RGBA", (64, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    LEATH = (116, 76, 48, 255)
    DK = (72, 46, 30, 255)
    BRASS = (206, 168, 82, 255)
    ROLL = (68, 114, 82, 255)
    ROLL_HI = (104, 156, 114, 255)
    # Rolled traveler's green bedroll on top!
    d.rounded_rectangle([14, 14, 50, 25], radius=5, fill=ROLL)
    d.line([(16, 16), (48, 16)], fill=ROLL_HI, width=2)
    d.rectangle([22, 14, 25, 25], fill=DK)
    d.rectangle([39, 14, 42, 25], fill=DK)
    # Strapped chest below
    d.rectangle([10, 24, 54, 50], fill=LEATH)
    d.rectangle([10, 24, 54, 28], fill=DK)
    d.rectangle([18, 24, 22, 50], fill=DK)
    d.rectangle([42, 24, 46, 50], fill=DK)
    d.rectangle([29, 26, 35, 32], fill=BRASS)
    return _save_prop("prop_tavern_luggage_trunk.png", auto_outline(img))


def build_prop_dining_table_a() -> Image.Image:
    """Proportional central tavern dining table A: cream runner, stew bowls, foaming mugs, crooked stool (112x76)."""
    img = Image.new("RGBA", (112, 76), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (112, 82, 54, 255)
    DK = (66, 46, 30, 255)
    HI = (146, 110, 74, 255)
    CREAM = (226, 216, 194, 255)
    TEAL = (62, 108, 98, 255)
    MUG = (154, 106, 62, 255)
    FOAM = (248, 244, 228, 255)
    MOON = (250, 212, 92, 255)
    # Left stool (upright) & right stool (slightly crooked/tilted — anti-slop!)
    d.rectangle([8, 42, 24, 68], fill=DK)
    d.ellipse([6, 36, 26, 45], fill=TEAL, outline=OAK, width=1)
    d.polygon([(88, 44), (104, 41), (106, 68), (90, 69)], fill=DK)
    d.ellipse([86, 36, 106, 45], fill=OAK, outline=HI, width=1)
    # Heavy solid oak dining table + draped cream cloth
    d.rectangle([26, 36, 34, 68], fill=DK)
    d.rectangle([78, 36, 86, 68], fill=DK)
    d.rectangle([28, 54, 84, 59], fill=DK)
    d.rectangle([18, 26, 94, 38], fill=OAK)
    d.line([(18, 27), (94, 27)], fill=HI, width=2)
    d.rectangle([42, 26, 70, 44], fill=CREAM)
    # Stew bowls, foaming tankards, candle & bread!
    d.ellipse([26, 21, 38, 28], fill=(176, 116, 56, 255), outline=DK)
    d.rectangle([45, 16, 52, 26], fill=MUG)
    d.rectangle([44, 14, 53, 17], fill=FOAM)
    d.rectangle([62, 17, 69, 26], fill=MUG)
    d.rectangle([61, 15, 70, 18], fill=FOAM)
    d.rectangle([55, 17, 58, 26], fill=(242, 232, 206, 255))
    d.ellipse([54, 11, 59, 17], fill=MOON)
    d.ellipse([75, 20, 88, 28], fill=(198, 146, 82, 255))
    return _save_prop("prop_tavern_dining_table_a.png", auto_outline(img))


def build_prop_dining_table_b() -> Image.Image:
    """Proportional central tavern dining table B: teal cloth runner, wine bottle, cheese, benches (112x76)."""
    img = Image.new("RGBA", (112, 76), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    OAK = (104, 76, 50, 255)
    DK = (62, 44, 28, 255)
    HI = (138, 102, 68, 255)
    TEAL = (54, 96, 88, 255)
    TEAL_HI = (84, 134, 122, 255)
    CHEESE = (232, 194, 86, 255)
    WINE = (62, 128, 80, 255)
    CREAM = (224, 214, 192, 255)
    # Front wooden tavern bench + rear bench peeking
    d.rectangle([24, 34, 32, 64], fill=DK)
    d.rectangle([80, 34, 88, 64], fill=DK)
    d.rectangle([16, 25, 96, 37], fill=OAK)
    d.line([(16, 26), (96, 26)], fill=HI, width=2)
    # Teal table runner w/ cream stripes
    d.rectangle([38, 25, 74, 43], fill=TEAL)
    d.line([(40, 25), (40, 42)], fill=CREAM)
    d.line([(72, 25), (72, 42)], fill=CREAM)
    d.line([(42, 26), (70, 26)], fill=TEAL_HI)
    # Tall green wine bottle, cheese wedge, mug & ceramic plates
    d.rectangle([28, 12, 34, 26], fill=WINE)
    d.rectangle([30, 8, 32, 13], fill=WINE)
    d.polygon([(46, 25), (60, 25), (56, 17)], fill=CHEESE)
    d.ellipse([66, 21, 78, 27], fill=CREAM)
    d.rectangle([80, 17, 86, 26], fill=(154, 106, 62, 255))
    # Foreground sturdy wooden bench (shifted slightly asymmetric)
    d.rectangle([22, 48, 86, 55], fill=OAK)
    d.line([(22, 48), (86, 48)], fill=HI)
    d.rectangle([26, 55, 32, 68], fill=DK)
    d.rectangle([76, 55, 82, 68], fill=DK)
    return _save_prop("prop_tavern_dining_table_b.png", auto_outline(img))


def build_prop_chandelier() -> Image.Image:
    """Wrought-iron wagon-wheel tavern chandelier w/ warm moon-yellow candles (96x64)."""
    img = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    IRON = (48, 46, 48, 255)
    HI = (94, 92, 96, 255)
    WAX = (238, 228, 202, 255)
    FLAME = (252, 214, 92, 255)
    d.line([(48, 2), (48, 38)], fill=HI, width=3)
    d.line([(48, 14), (16, 42)], fill=IRON, width=2)
    d.line([(48, 14), (80, 42)], fill=IRON, width=2)
    d.ellipse([10, 34, 86, 54], outline=IRON, width=4)
    d.ellipse([12, 36, 84, 52], outline=HI, width=1)
    for cx, cy in [(18, 38), (34, 46), (48, 35), (62, 46), (78, 38)]:
        d.rectangle([cx - 2, cy - 8, cx + 2, cy], fill=WAX)
        d.ellipse([cx - 2, cy - 14, cx + 2, cy - 8], fill=FLAME)
    return _save_prop("prop_tavern_chandelier.png", auto_outline(img))


# ============================================================
# 4. PREVIEW SHEET (BRAM VS KUROHA + ALL UNIQUE PROPS)
# ============================================================
def build_preview(bram_f0: Image.Image, rug_tex: Image.Image, props: list[tuple[str, Image.Image]]) -> None:
    W, H = 1320, 860
    sheet = Image.new("RGB", (W, H), (30, 27, 25))
    d = ImageDraw.Draw(sheet)
    d.text((24, 14), "Tahap 12B - The Moonlit Tankard (Bram vs Kuroha 1:1 Scale/Outline Check + 20 Unique Tavern Props)", fill=(236, 224, 204))

    k_path = ROOT / "assets" / "sprites" / "characters" / "kuroha_sheet.png"
    k_f0 = Image.open(k_path).convert("RGBA").crop((0, 0, 64, 64))
    box_x, box_y = 24, 46
    d.rectangle([box_x, box_y, box_x + 440, box_y + 230], fill=(54, 48, 44), outline=(92, 134, 124), width=2)
    gy = box_y + 24 + 61 * 3
    d.line([(box_x + 12, gy), (box_x + 428, gy)], fill=(214, 178, 88), width=1)
    k_big = k_f0.resize((192, 192), Image.Resampling.NEAREST)
    b_big = bram_f0.resize((192, 192), Image.Resampling.NEAREST)
    sheet.paste(k_big, (box_x + 24, box_y + 24), k_big)
    sheet.paste(b_big, (box_x + 224, box_y + 24), b_big)
    d.text((box_x + 76, box_y + 6), "Kuroha (ref)", fill=(230, 224, 214))
    d.text((box_x + 272, box_y + 6), "Bram (baru)", fill=(238, 208, 124))

    rx = 490
    d.rectangle([rx, box_y, rx + 210, box_y + 230], fill=(44, 40, 38), outline=(92, 134, 124), width=2)
    d.text((rx + 18, box_y + 6), "rug_tavern_dining.png", fill=(224, 212, 192))
    r_big = rug_tex.resize((160, 160), Image.Resampling.NEAREST)
    sheet.paste(r_big, (rx + 25, box_y + 42), r_big)

    cols = 7
    cw, ch = 176, 132
    start_x, start_y = 24, 294
    for i, (name, im) in enumerate(props):
        c = i % cols
        r = i // cols
        px = start_x + c * (cw + 8)
        py = start_y + r * (ch + 8)
        d.rectangle([px, py, px + cw, py + ch], fill=(48, 44, 42), outline=(92, 86, 80), width=1)
        short = name.replace("prop_tavern_", "").replace(".png", "")
        d.text((px + 6, py + 5), short[:22], fill=(222, 210, 192))
        scale = min((cw - 18) / im.width, (ch - 30) / im.height, 2.0)
        nw, nh = int(im.width * scale), int(im.height * scale)
        p_big = im.resize((nw, nh), Image.Resampling.NEAREST)
        sheet.paste(p_big, (px + (cw - nw) // 2, py + 24 + (ch - 28 - nh) // 2), p_big)

    out = ART_DIR / "tavern_bram_and_props_preview.png"
    sheet.save(out, "PNG")
    print(f"Saved preview: {out}")


def main() -> None:
    bram_f0 = build_bram_sprite()
    rug_tex = build_rug_tavern_dining()
    props = [
        ("sign_tavern_moonlit_tankard.png", build_sign_moonlit_tankard()),
        ("prop_tavern_terrace_bench.png", build_prop_terrace_bench()),
        ("prop_tavern_terrace_kegs.png", build_prop_terrace_kegs()),
        ("prop_tavern_terrace_lantern.png", build_prop_terrace_lantern()),
        ("prop_tavern_bar_kegs.png", build_prop_bar_kegs()),
        ("prop_tavern_bottle_shelf.png", build_prop_bottle_shelf()),
        ("prop_tavern_bar_stool.png", build_prop_bar_stool()),
        ("prop_tavern_tankard_tray.png", build_prop_tankard_tray()),
        ("prop_tavern_chalkboard.png", build_prop_chalkboard()),
        ("decal_tavern_ale_spill.png", build_decal_ale_spill()),
        ("prop_tavern_booth_set.png", build_prop_booth_set()),
        ("prop_tavern_candle_cluster.png", build_prop_candle_cluster()),
        ("prop_tavern_wall_sconce.png", build_prop_wall_sconce()),
        ("prop_tavern_bard_lute.png", build_prop_bard_lute()),
        ("prop_tavern_firewood.png", build_prop_firewood()),
        ("prop_tavern_cauldron.png", build_prop_cauldron()),
        ("prop_tavern_moon_banner.png", build_prop_moon_banner()),
        ("prop_tavern_potted_herb.png", build_prop_potted_herb()),
        ("prop_tavern_understair_kegs.png", build_prop_understair_kegs()),
        ("prop_tavern_ledger_desk.png", build_prop_ledger_desk()),
        ("prop_tavern_luggage_trunk.png", build_prop_luggage_trunk()),
        ("prop_tavern_dining_table_a.png", build_prop_dining_table_a()),
        ("prop_tavern_dining_table_b.png", build_prop_dining_table_b()),
        ("prop_tavern_chandelier.png", build_prop_chandelier()),
    ]
    build_preview(bram_f0, rug_tex, props)


if __name__ == "__main__":
    main()
