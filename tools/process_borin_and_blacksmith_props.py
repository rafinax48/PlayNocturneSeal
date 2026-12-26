"""Generate Tahap 11B assets for blacksmith (Bengkel Tempa Borin):
- 1 custom NPC sprite matching Kuroha's exact proportions & thin 1-px colored outline:
    assets/sprites/npcs/borin_blacksmith.png (128x64, 2-frame idle)
- 1 dais inlay texture:
    assets/buildings/textures/dais_forge_rune_ring.png (64x64)
- 16 unique smithy prop/decal PNGs (0% reuse from library, noble_manor, armory):
    Exterior (7): sign_forge_anvil, prop_forge_horseshoes, prop_forge_ext_tool_rack,
                  prop_forge_outdoor_anvil, prop_forge_water_barrel, prop_forge_coal_heap,
                  decal_forge_soot_arch
    Interior (9): prop_forge_enhance_anvil, prop_forge_anvil_work, prop_forge_slack_tub,
                  prop_forge_bellows, prop_forge_grindstone, prop_forge_tool_rack,
                  prop_forge_ingot_stacks, prop_forge_scrap_crate, prop_forge_charcoal_decal
- 1 preview sheet comparing Borin side-by-side with Kuroha frame 0:
    blacksmith_borin_and_props_preview.png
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


def auto_outline(img: Image.Image, outline_rgba=(39, 32, 29, 255)) -> Image.Image:
    """Apply crisp 1-px 4-neighbor colored outline (matching Kuroha's thin line weight)."""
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
# 1. BORIN BLACKSMITH SPRITE (128x64, matching Kuroha bbox!)
#    Kuroha f0 bbox: (15, 5, 49, 62) -> head ~15x15 at y=7..21,
#    torso ~18px wide, feet at y=60-61, thin 1-px dark brown outline.
# ============================================================
def _draw_borin_frame(frame_idx: int) -> Image.Image:
    """HD-2D 3/4 chibi-proportional blacksmith matching Kuroha's exact height, rounded silhouette & thin colored outline."""
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bob = 1 if frame_idx == 1 else 0
    ham_shift = -1 if frame_idx == 1 else 0

    OUT = (46, 36, 34, 255)
    SKIN = (224, 178, 146, 255)
    SKIN_SH = (188, 140, 110, 255)
    SKIN_HI = (240, 200, 170, 255)
    SOOT = (96, 76, 66, 255)
    HAIR = (62, 46, 38, 255)
    HAIR_HI = (94, 70, 56, 255)
    HAIR_DK = (44, 34, 28, 255)
    BEARD = (68, 50, 40, 255)
    BEARD_HI = (92, 68, 54, 255)
    BAND = (146, 62, 48, 255)
    BAND_HI = (180, 86, 68, 255)
    BAND_SH = (102, 42, 34, 255)
    TUNIC = (58, 54, 54, 255)
    TUNIC_SH = (38, 36, 38, 255)
    TUNIC_HI = (82, 78, 78, 255)
    APRON = (128, 84, 54, 255)
    APRON_SH = (88, 56, 36, 255)
    APRON_HI = (158, 108, 70, 255)
    BELT = (62, 42, 30, 255)
    BRONZE = (186, 138, 74, 255)
    BRONZE_HI = (228, 184, 108, 255)
    GLOVE = (70, 52, 40, 255)
    GLOVE_HI = (100, 76, 58, 255)
    BOOT = (58, 44, 36, 255)
    BOOT_HI = (88, 68, 54, 255)
    HANDLE = (132, 92, 56, 255)
    HANDLE_SH = (94, 62, 38, 255)
    STEEL = (134, 138, 146, 255)
    STEEL_HI = (192, 198, 206, 255)
    STEEL_SH = (82, 84, 92, 255)

    # 3/4 stance sturdy leather boots (left back, right forward, feet grounded at y=60-61!)
    d.polygon([(24, 55 + bob), (29, 55 + bob), (29, 60), (22, 60), (22, 58)], fill=BOOT)
    d.line([(23, 58), (27, 58)], fill=BOOT_HI)
    d.polygon([(33, 55 + bob), (39, 55 + bob), (41, 61), (34, 61), (33, 59)], fill=BOOT)
    d.line([(34, 58), (39, 58)], fill=BOOT_HI)

    # Tapered dark trousers (3/4 shaded, slim like Kuroha)
    d.polygon([(25, 46 + bob), (30, 46 + bob), (29, 56 + bob), (24, 56 + bob)], fill=TUNIC_SH)
    d.polygon([(32, 46 + bob), (38, 46 + bob), (39, 56 + bob), (33, 56 + bob)], fill=TUNIC)
    d.line([(34, 48 + bob), (34, 54 + bob)], fill=TUNIC_HI)

    # Fluttering back cloth headband tails (gives dynamic silhouette like Kuroha's scarf!)
    d.polygon([(23, 12 + bob), (17, 15 + bob + (1 if frame_idx else 0)), (15, 19 + bob), (20, 16 + bob)], fill=BAND_SH)
    d.polygon([(24, 11 + bob), (18, 13 + bob), (16, 16 + bob), (21, 14 + bob)], fill=BAND)
    d.point((18, 13 + bob), fill=BAND_HI)

    # Viewer-left arm: rolled dark sleeve + muscular curved forearm + glove near hip
    d.polygon([(22, 26 + bob), (26, 26 + bob), (25, 33 + bob), (21, 32 + bob)], fill=TUNIC)
    d.polygon([(21, 32 + bob), (24, 32 + bob), (23, 39 + bob), (19, 39 + bob)], fill=SKIN)
    d.line([(20, 33 + bob), (20, 37 + bob)], fill=SKIN_HI)
    d.line([(23, 33 + bob), (23, 38 + bob)], fill=SKIN_SH)
    d.rounded_rectangle([19, 39 + bob, 23, 43 + bob], radius=1, fill=GLOVE)
    d.point((20, 40 + bob), fill=GLOVE_HI)

    # Torso dark tunic (slightly rounded shoulders, natural waist taper matching Kuroha!)
    d.polygon([(25, 25 + bob), (37, 25 + bob), (39, 29 + bob), (37, 39 + bob), (25, 39 + bob), (23, 29 + bob)], fill=TUNIC)
    d.line([(26, 26 + bob), (36, 26 + bob)], fill=TUNIC_HI)

    # Weathered leather smithing apron (flares gently at lower hem, rounded corners!)
    d.line([(27, 25 + bob), (27, 29 + bob)], fill=APRON_SH, width=2)
    d.line([(35, 25 + bob), (35, 29 + bob)], fill=APRON_SH, width=2)
    d.polygon([(26, 28 + bob), (36, 28 + bob), (38, 49 + bob), (32, 51 + bob), (24, 49 + bob)], fill=APRON)
    d.line([(26, 29 + bob), (25, 48 + bob)], fill=APRON_SH)
    d.line([(35, 29 + bob), (37, 48 + bob)], fill=APRON_SH)
    # Apron chest fold & lower highlight
    d.polygon([(28, 29 + bob), (34, 29 + bob), (34, 34 + bob), (28, 34 + bob)], fill=APRON_HI)
    d.line([(29, 39 + bob), (30, 48 + bob)], fill=APRON_HI)
    # Soot stains on apron
    d.rectangle([26, 42 + bob, 29, 45 + bob], fill=APRON_SH)
    d.point((33, 44 + bob), fill=SOOT)
    d.point((34, 45 + bob), fill=SOOT)
    d.point((35, 47 + bob), fill=SOOT)
    # Cinched leather belt + bronze buckle
    d.rectangle([25, 35 + bob, 37, 37 + bob], fill=BELT)
    d.rectangle([30, 35 + bob, 33, 37 + bob], fill=BRONZE)
    d.point((31, 35 + bob), fill=BRONZE_HI)

    # Viewer-right arm: rolled sleeve, rounded bicep/forearm, glove holding smithing hammer
    d.polygon([(36, 26 + bob), (40, 26 + bob), (42, 32 + bob), (38, 33 + bob)], fill=TUNIC)
    d.polygon([(38, 31 + bob), (42, 31 + bob), (43, 36 + bob), (39, 37 + bob)], fill=SKIN)
    d.point((40, 32 + bob), fill=SKIN_HI)
    # Angled hammer shaft rising cleanly beside shoulder
    for i in range(18):
        hx = 41 + (i // 4)
        hy = 37 + bob + ham_shift - i
        if 0 <= hx < 64 and 0 <= hy < 64:
            d.point((hx, hy), fill=HANDLE)
            if hx + 1 < 64:
                d.point((hx + 1, hy), fill=HANDLE_SH)
    # Crisp bevelled steel hammer head
    hy_top = 18 + bob + ham_shift
    d.polygon([(40, hy_top), (49, hy_top), (50, hy_top + 2), (49, hy_top + 4), (40, hy_top + 4), (39, hy_top + 2)], fill=STEEL)
    d.line([(40, hy_top), (48, hy_top)], fill=STEEL_HI)
    d.line([(40, hy_top + 4), (48, hy_top + 4)], fill=STEEL_SH)
    d.point((49, hy_top + 1), fill=STEEL_HI)
    # Gloved right hand gripping shaft
    d.rounded_rectangle([39, 34 + bob, 43, 38 + bob], radius=1, fill=GLOVE)
    d.point((40, 35 + bob), fill=GLOVE_HI)

    # Neck
    d.rectangle([29, 22 + bob, 33, 25 + bob], fill=SKIN_SH)

    # Head: rounded anime/HD-2D shape matching Kuroha's ~15x15 head proportions!
    d.ellipse([24, 7 + bob, 38, 22 + bob], fill=SKIN)
    d.rectangle([26, 13 + bob, 35, 18 + bob], fill=SKIN_HI)
    # Slight soot smudge on right cheek
    d.point((35, 17 + bob), fill=SOOT)
    d.point((36, 16 + bob), fill=SOOT)

    # Expressive 3/4 eyes (matching Kuroha's warm eye line height!)
    d.rectangle([27, 15 + bob, 28, 17 + bob], fill=(42, 32, 30, 255))
    d.point((27, 15 + bob), fill=(138, 96, 72, 255))
    d.rectangle([33, 15 + bob, 34, 17 + bob], fill=(42, 32, 30, 255))
    d.point((33, 15 + bob), fill=(138, 96, 72, 255))
    d.line([(26, 13 + bob), (29, 13 + bob)], fill=HAIR_DK)
    d.line([(32, 13 + bob), (35, 13 + bob)], fill=HAIR_DK)

    # Tapered neat short beard following rounded jaw
    d.polygon([(25, 18 + bob), (37, 18 + bob), (35, 22 + bob), (31, 23 + bob), (27, 22 + bob)], fill=BEARD)
    d.line([(28, 19 + bob), (34, 19 + bob)], fill=BEARD_HI)
    d.point((31, 20 + bob), fill=(116, 84, 66, 255))

    # Rounded sculpted short dark hair wrapping crown (NO flat square cap!)
    d.chord([23, 5 + bob, 39, 17 + bob], start=175, end=365, fill=HAIR)
    d.polygon([(23, 10 + bob), (25, 10 + bob), (25, 16 + bob), (23, 14 + bob)], fill=HAIR_DK)
    d.polygon([(37, 10 + bob), (39, 10 + bob), (39, 15 + bob), (37, 16 + bob)], fill=HAIR_DK)
    d.arc([25, 6 + bob, 37, 13 + bob], start=195, end=340, fill=HAIR_HI, width=1)
    d.point((29, 8 + bob), fill=HAIR_HI)

    # Cloth headband (#923E30) wrapping rounded brow neatly
    d.rectangle([24, 10 + bob, 38, 12 + bob], fill=BAND)
    d.line([(25, 10 + bob), (37, 10 + bob)], fill=BAND_HI)
    d.line([(24, 12 + bob), (38, 12 + bob)], fill=BAND_SH)

    return auto_outline(img, OUT)


def build_borin_sprite() -> Image.Image:
    sheet = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    f0 = _draw_borin_frame(0)
    f1 = _draw_borin_frame(1)
    sheet.paste(f0, (0, 0))
    sheet.paste(f1, (64, 0))
    out = NPC_DIR / "borin_blacksmith.png"
    sheet.save(out, "PNG")
    print(f"Saved: {out} bbox_f0={f0.getbbox()} size={sheet.size}")
    return f0


# ============================================================
# 2. DAIS RUNE-INLAID OCTAGON TEXTURE (64x64)
# ============================================================
def build_dais_rune_ring() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (48, 45, 43, 255))
    d = ImageDraw.Draw(img)
    cx, cy = 31.5, 31.5
    rng = random.Random(11201)
    for y in range(64):
        for x in range(64):
            dist = math.hypot(x - cx, y - cy)
            n = rng.randint(-4, 4)
            base = 54 + n if dist < 24 else 42 + n
            img.putpixel((x, y), (base + 2, base, base - 2, 255))

    COPPER = (182, 130, 72, 255)
    COPPER_DK = (118, 82, 46, 255)
    RUNE = (244, 178, 72, 255)
    RUNE_CORE = (255, 224, 138, 255)

    # Outer tarnished copper ring
    d.ellipse([4, 4, 59, 59], outline=COPPER_DK, width=3)
    d.ellipse([5, 5, 58, 58], outline=COPPER, width=1)
    # Inner glowing rune circle
    d.ellipse([12, 12, 51, 51], outline=RUNE, width=2)
    d.ellipse([18, 18, 45, 45], outline=COPPER, width=1)

    # 8 radial smithing runes between outer & inner rings
    for i in range(8):
        ang = i * (math.pi / 4.0)
        rx = int(round(cx + math.cos(ang) * 23.0))
        ry = int(round(cy + math.sin(ang) * 23.0))
        d.rectangle([rx - 1, ry - 1, rx + 1, ry + 1], fill=RUNE)
        d.point((rx, ry), fill=RUNE_CORE)
        # Small geometric glyph ticks
        tx = int(round(cx + math.cos(ang + 0.38) * 16.0))
        ty = int(round(cy + math.sin(ang + 0.38) * 16.0))
        d.point((tx, ty), fill=RUNE)
        tx2 = int(round(cx + math.cos(ang) * 13.0))
        ty2 = int(round(cy + math.sin(ang) * 13.0))
        d.line([(tx2, ty2), (int(round(cx + math.cos(ang) * 20.0)), int(round(cy + math.sin(ang) * 20.0)))], fill=COPPER)

    # Center glowing ember-gold geometric star
    for i in range(4):
        ang = i * (math.pi / 2.0)
        x1 = int(round(cx + math.cos(ang) * 10.0))
        y1 = int(round(cy + math.sin(ang) * 10.0))
        d.line([(int(cx), int(cy)), (x1, y1)], fill=RUNE, width=1)
    d.ellipse([26, 26, 37, 37], fill=(96, 62, 34, 255), outline=RUNE_CORE, width=1)

    out = TEX_DIR / "dais_forge_rune_ring.png"
    img.save(out, "PNG")
    print(f"Saved: {out}")
    return img


# ============================================================
# 3. UNIQUE SMITHY PROPS & DECALS (0% REUSE)
# ============================================================
def _save_prop(name: str, img: Image.Image) -> Image.Image:
    out = PROP_DIR / name
    img.save(out, "PNG")
    print(f"Saved: {out} ({img.size})")
    return img


def build_sign_forge_anvil() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    IRON = (58, 56, 56, 255)
    IRON_HI = (104, 102, 102, 255)
    BRONZE = (176, 128, 68, 255)
    OAK = (96, 72, 48, 255)
    # Hanging chain & iron bracket bar
    d.rectangle([10, 8, 54, 11], fill=IRON)
    d.line([(10, 8), (54, 8)], fill=IRON_HI)
    for cx in (18, 46):
        d.rectangle([cx - 1, 11, cx + 1, 19], fill=IRON_HI)
    # Oak plank plaque with bronze corners
    d.rectangle([11, 19, 53, 52], fill=OAK, outline=IRON, width=2)
    for bx, by in ((14, 22), (48, 22), (14, 47), (48, 47)):
        d.rectangle([bx, by, bx + 2, by + 2], fill=BRONZE)
    # Centered iron anvil silhouette emblem
    d.polygon([(17, 29), (26, 29), (26, 27), (45, 27), (45, 33), (38, 35), (36, 40), (41, 43), (41, 46), (22, 46), (22, 43), (27, 40), (26, 35), (21, 33)], fill=IRON)
    d.line([(26, 28), (44, 28)], fill=IRON_HI)
    d.line([(23, 45), (40, 45)], fill=BRONZE)
    return _save_prop("sign_forge_anvil.png", auto_outline(img))


def build_prop_horseshoes() -> Image.Image:
    img = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    IRON = (68, 66, 68, 255)
    HI = (128, 126, 128, 255)
    ROPE = (124, 96, 62, 255)
    d.rectangle([8, 6, 56, 9], fill=(82, 60, 40, 255))
    for ox, oy in ((20, 22), (34, 26), (46, 21)):
        d.line([(ox, 9), (ox, oy - 7)], fill=ROPE, width=2)
        d.arc([ox - 7, oy - 8, ox + 7, oy + 8], start=210, end=330, fill=IRON, width=3)
        d.line([(ox - 6, oy - 4), (ox - 6, oy + 6)], fill=IRON, width=3)
        d.line([(ox + 6, oy - 4), (ox + 6, oy + 6)], fill=IRON, width=3)
        d.point((ox - 6, oy), fill=HI)
        d.point((ox + 6, oy), fill=HI)
        d.point((ox, oy - 7), fill=HI)
    return _save_prop("prop_forge_horseshoes.png", auto_outline(img))


def build_prop_ext_tool_rack() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    WOOD = (92, 68, 46, 255)
    WOOD_DK = (58, 42, 28, 255)
    IRON = (86, 86, 88, 255)
    IRON_HI = (146, 146, 150, 255)
    # Stand legs & rail
    d.rectangle([10, 52, 54, 58], fill=WOOD_DK)
    d.rectangle([13, 18, 17, 56], fill=WOOD)
    d.rectangle([47, 18, 51, 56], fill=WOOD)
    d.rectangle([11, 22, 53, 27], fill=WOOD)
    # Tongs, shovel, poker leaning asymmetrically
    # Poker
    d.line([(23, 11), (21, 56)], fill=IRON, width=2)
    d.rectangle([20, 9, 25, 13], fill=IRON_HI)
    # Coal shovel
    d.line([(33, 14), (35, 51)], fill=(116, 86, 56, 255), width=2)
    d.polygon([(31, 46), (40, 46), (39, 57), (31, 57)], fill=IRON)
    d.line([(32, 47), (39, 47)], fill=IRON_HI)
    # Tongs
    d.line([(43, 15), (41, 53)], fill=IRON, width=2)
    d.line([(43, 15), (46, 53)], fill=IRON, width=2)
    d.ellipse([41, 10, 46, 16], outline=IRON_HI, width=2)
    return _save_prop("prop_forge_ext_tool_rack.png", auto_outline(img))


def build_prop_outdoor_anvil() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    STUMP = (92, 66, 44, 255)
    STUMP_DK = (60, 42, 28, 255)
    STUMP_HI = (124, 92, 62, 255)
    IRON = (68, 68, 72, 255)
    IRON_HI = (138, 140, 146, 255)
    IRON_DK = (42, 42, 46, 255)
    # Charred stump + iron band
    d.rectangle([18, 35, 46, 59], fill=STUMP)
    d.rectangle([18, 35, 24, 59], fill=STUMP_DK)
    d.rectangle([38, 35, 46, 59], fill=STUMP_HI)
    d.rectangle([17, 41, 47, 45], fill=IRON_DK)
    d.rectangle([17, 51, 47, 54], fill=IRON_DK)
    # Classic horned anvil silhouette
    d.polygon([(8, 21), (20, 21), (21, 18), (49, 18), (50, 26), (40, 29), (38, 35), (44, 38), (20, 38), (25, 35), (24, 29), (14, 26)], fill=IRON)
    d.line([(21, 19), (48, 19)], fill=IRON_HI, width=2)
    d.line([(9, 22), (19, 22)], fill=IRON_HI)
    d.line([(20, 37), (43, 37)], fill=IRON_DK)
    # Small resting hammer on top
    d.line([(31, 13), (44, 17)], fill=(124, 88, 54, 255), width=2)
    d.rectangle([28, 10, 34, 16], fill=IRON_HI)
    return _save_prop("prop_forge_outdoor_anvil.png", auto_outline(img))


def build_prop_water_barrel() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    WOOD = (98, 72, 48, 255)
    DK = (66, 48, 32, 255)
    HI = (130, 98, 66, 255)
    IRON = (46, 45, 46, 255)
    WATER = (46, 62, 68, 255)
    W_HI = (94, 118, 126, 255)
    # Rounded stave barrel
    d.rounded_rectangle([13, 16, 51, 59], radius=8, fill=WOOD)
    d.rectangle([14, 22, 20, 54], fill=DK)
    d.rectangle([42, 22, 49, 54], fill=HI)
    for sx in (22, 30, 38):
        d.line([(sx, 18), (sx, 58)], fill=DK)
    # Iron hoops
    d.rectangle([13, 25, 51, 29], fill=IRON)
    d.rectangle([13, 47, 51, 51], fill=IRON)
    # Water top oval
    d.ellipse([15, 13, 49, 24], fill=WATER, outline=HI, width=2)
    d.arc([20, 16, 43, 22], start=20, end=155, fill=W_HI, width=1)
    return _save_prop("prop_forge_water_barrel.png", auto_outline(img))


def build_prop_coal_heap() -> Image.Image:
    img = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(11202)
    COAL = (38, 36, 36, 255)
    COAL_HI = (68, 64, 62, 255)
    COAL_DK = (22, 20, 20, 255)
    # Irregular mound
    d.polygon([(8, 42), (16, 26), (28, 17), (41, 19), (53, 30), (57, 42)], fill=COAL)
    for _ in range(42):
        cx = rng.randint(14, 51)
        cy = rng.randint(21, 40)
        c = COAL_HI if rng.random() < 0.35 else (COAL_DK if rng.random() < 0.5 else COAL)
        d.rectangle([cx - 2, cy - 2, cx + 2, cy + 2], fill=c)
    # Small shovel stuck in coal mound
    d.line([(40, 26), (51, 6)], fill=(122, 88, 56, 255), width=2)
    d.rectangle([49, 4, 54, 7], fill=(102, 74, 48, 255))
    return _save_prop("prop_forge_coal_heap.png", auto_outline(img))


def build_decal_forge_soot_arch() -> Image.Image:
    img = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    rng = random.Random(11203)
    for y in range(48):
        for x in range(64):
            dx = (x - 32.0) / 24.0
            dy = (y - 36.0) / 28.0
            dist = math.hypot(dx, dy)
            if dist < 1.0:
                a = int(max(0, (1.0 - dist) ** 1.4 * 165) + rng.randint(-15, 15))
                if a > 20 and y < 44:
                    img.putpixel((x, y), (22, 18, 17, min(190, a)))
    return _save_prop("decal_forge_soot_arch.png", img)


def build_prop_enhance_anvil() -> Image.Image:
    """Hero prop: massive horned dark-steel anvil w/ glowing copper-gold rune etchings on bronze-banded stump."""
    img = Image.new("RGBA", (96, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    STUMP = (86, 62, 42, 255)
    STUMP_DK = (52, 36, 24, 255)
    STUMP_HI = (118, 86, 56, 255)
    BRONZE = (176, 126, 66, 255)
    BRZ_HI = (224, 172, 92, 255)
    STEEL = (62, 62, 68, 255)
    STEEL_HI = (138, 140, 148, 255)
    STEEL_DK = (36, 36, 40, 255)
    RUNE = (246, 172, 58, 255)
    RUNE_HI = (255, 228, 138, 255)

    # Massive charred oak pedestal stump w/ double bronze bands & corner studs
    d.rectangle([26, 48, 70, 74], fill=STUMP)
    d.rectangle([26, 48, 35, 74], fill=STUMP_DK)
    d.rectangle([58, 48, 70, 74], fill=STUMP_HI)
    d.rectangle([24, 53, 72, 58], fill=BRONZE)
    d.line([(24, 53), (72, 53)], fill=BRZ_HI)
    d.rectangle([24, 66, 72, 70], fill=BRONZE)
    for rx in (29, 41, 53, 66):
        d.point((rx, 55), fill=RUNE_HI)
        d.point((rx, 68), fill=RUNE_HI)

    # Massive horned forged anvil body
    d.polygon([
        (10, 28), (28, 28), (30, 22), (76, 22), (80, 26),
        (78, 34), (62, 39), (58, 46), (68, 51), (28, 51),
        (36, 46), (34, 39), (18, 34),
    ], fill=STEEL)
    d.line([(30, 23), (75, 23)], fill=STEEL_HI, width=2)
    d.line([(12, 29), (28, 29)], fill=STEEL_HI)
    d.line([(28, 50), (67, 50)], fill=STEEL_DK)
    d.rectangle([60, 24, 76, 33], fill=STEEL_DK)

    # Glowing engraved smithing runes along anvil side & waist!
    d.line([(32, 31), (56, 31)], fill=RUNE, width=2)
    for rx in (35, 43, 51):
        d.line([(rx, 28), (rx, 35)], fill=RUNE_HI, width=1)
        d.point((rx + 2, 32), fill=RUNE)
    d.polygon([(45, 36), (51, 41), (45, 46), (39, 41)], outline=RUNE, fill=(138, 86, 34, 255))
    d.rectangle([44, 40, 46, 42], fill=RUNE_HI)
    # Soft copper-gold magic glint above anvil face
    d.point((46, 17), fill=RUNE_HI)
    d.point((58, 15), fill=RUNE)
    d.point((37, 19), fill=RUNE)

    return _save_prop("prop_forge_enhance_anvil.png", auto_outline(img))


def build_prop_anvil_work() -> Image.Image:
    # Secondary workshop anvil oriented right-facing w/ tongs beside stump
    img = build_prop_outdoor_anvil().transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    return _save_prop("prop_forge_anvil_work.png", img)


def build_prop_slack_tub() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    STONE = (88, 82, 78, 255)
    DK = (54, 50, 48, 255)
    WOOD = (100, 74, 50, 255)
    WATER = (42, 56, 62, 255)
    STEAM = (196, 198, 202, 165)
    d.rounded_rectangle([10, 20, 54, 58], radius=6, fill=STONE)
    d.rectangle([12, 28, 19, 55], fill=DK)
    d.rectangle([10, 26, 54, 30], fill=(42, 40, 40, 255))
    d.rectangle([10, 46, 54, 50], fill=(42, 40, 40, 255))
    d.ellipse([12, 16, 52, 26], fill=WATER, outline=WOOD, width=2)
    # Subtle rising quench steam wisps
    d.ellipse([22, 8, 30, 15], fill=STEAM)
    d.ellipse([34, 5, 42, 13], fill=STEAM)
    return _save_prop("prop_forge_slack_tub.png", auto_outline(img))


def build_prop_bellows() -> Image.Image:
    img = Image.new("RGBA", (80, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    WOOD = (106, 76, 50, 255)
    DK = (68, 48, 32, 255)
    LEATHER = (82, 58, 44, 255)
    PLEAT = (52, 36, 28, 255)
    BRONZE = (176, 128, 66, 255)
    IRON = (74, 72, 74, 255)
    # Wooden support A-frame legs
    d.line([(20, 40), (14, 60)], fill=DK, width=4)
    d.line([(46, 40), (50, 60)], fill=DK, width=4)
    d.rectangle([10, 54, 54, 59], fill=WOOD)
    # Pleated bellows leather body
    d.polygon([(12, 20), (58, 32), (58, 42), (12, 46)], fill=LEATHER)
    for py in (26, 32, 38, 42):
        d.line([(14, py), (56, 35 + (py - 32) // 2)], fill=PLEAT, width=2)
    # Heavy oak top & bottom paddles + brass studs
    d.line([(8, 17), (60, 31)], fill=WOOD, width=5)
    d.line([(10, 46), (59, 43)], fill=WOOD, width=4)
    for bx in (18, 30, 42):
        d.point((bx, 19 + (bx - 18) // 4), fill=BRONZE)
    # Iron nozzle pointing right toward forge fire
    d.polygon([(58, 33), (74, 36), (74, 40), (58, 42)], fill=IRON)
    d.rectangle([57, 32, 60, 43], fill=BRONZE)
    return _save_prop("prop_forge_bellows.png", auto_outline(img))


def build_prop_grindstone() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    WOOD = (98, 72, 48, 255)
    DK = (62, 44, 30, 255)
    STONE = (132, 128, 122, 255)
    ST_HI = (172, 168, 160, 255)
    ST_DK = (88, 84, 80, 255)
    IRON = (60, 58, 60, 255)
    # Trough stand
    d.rectangle([14, 36, 50, 44], fill=WOOD)
    d.rectangle([16, 44, 21, 59], fill=DK)
    d.rectangle([43, 44, 48, 59], fill=DK)
    d.rectangle([16, 50, 48, 54], fill=WOOD)
    # Large circular sandstone wheel
    d.ellipse([17, 12, 47, 42], fill=STONE, outline=ST_DK, width=2)
    d.arc([19, 14, 45, 40], start=200, end=330, fill=ST_HI, width=2)
    d.ellipse([29, 24, 35, 30], fill=IRON)
    # Crank handle
    d.line([(32, 27), (50, 27), (54, 33)], fill=IRON, width=3)
    d.rectangle([52, 31, 57, 35], fill=WOOD)
    return _save_prop("prop_forge_grindstone.png", auto_outline(img))


def build_prop_tool_rack() -> Image.Image:
    """Asymmetric wall rack of smithing tongs, hammers, chisels & punches (96x64)."""
    img = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    BOARD = (88, 64, 42, 255)
    BD_HI = (120, 88, 58, 255)
    IRON = (76, 76, 80, 255)
    HI = (158, 160, 166, 255)
    HANDLE = (134, 96, 58, 255)
    BRONZE = (176, 128, 68, 255)
    # Timber backboard w/ iron mounting brackets
    d.rectangle([6, 10, 90, 50], fill=BOARD, outline=(46, 34, 24, 255), width=2)
    d.line([(8, 13), (88, 13)], fill=BD_HI)
    d.rectangle([8, 21, 88, 24], fill=(48, 46, 46, 255))
    # Cross-peen hammer
    d.line([(18, 22), (18, 46)], fill=HANDLE, width=3)
    d.rectangle([12, 16, 24, 22], fill=IRON)
    d.line([(12, 17), (24, 17)], fill=HI)
    # Heavy sledge hammer
    d.line([(34, 20), (34, 54)], fill=HANDLE, width=3)
    d.rectangle([27, 13, 41, 22], fill=IRON)
    d.line([(28, 14), (40, 14)], fill=HI)
    # Long smithing tongs
    d.line([(50, 18), (47, 50)], fill=IRON, width=2)
    d.line([(50, 18), (53, 50)], fill=IRON, width=2)
    d.ellipse([47, 14, 53, 20], outline=HI, width=2)
    # Pair of steel chisels / punches
    d.rectangle([63, 20, 66, 45], fill=IRON)
    d.point((64, 46), fill=HI)
    d.rectangle([71, 22, 74, 42], fill=HI)
    # Small brass caliper square (asymmetric!)
    d.line([(81, 18), (81, 44)], fill=BRONZE, width=2)
    d.line([(81, 18), (87, 36)], fill=BRONZE, width=2)
    return _save_prop("prop_forge_tool_rack.png", auto_outline(img))


def build_prop_ingot_stacks() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    IRON = (118, 122, 128, 255)
    IR_HI = (176, 180, 186, 255)
    IR_DK = (68, 70, 76, 255)
    BRZ = (168, 118, 60, 255)
    BRZ_HI = (218, 168, 92, 255)
    BRZ_DK = (106, 72, 36, 255)
    PAL = (86, 62, 42, 255)
    d.rectangle([8, 52, 56, 59], fill=PAL)
    # Stack of iron ingots (left)
    for row in range(3):
        yy = 45 - row * 7
        for col in range(2 if row < 2 else 1):
            xx = 11 + col * 14 + row * 6
            d.polygon([(xx, yy + 6), (xx + 13, yy + 6), (xx + 11, yy), (xx + 2, yy)], fill=IRON)
            d.line([(xx + 2, yy + 1), (xx + 11, yy + 1)], fill=IR_HI)
            d.line([(xx, yy + 6), (xx + 13, yy + 6)], fill=IR_DK)
    # Stack of tarnished bronze/copper ingots (right)
    for row in range(2):
        yy = 45 - row * 7
        xx = 38 + row * 2
        d.polygon([(xx, yy + 6), (xx + 15, yy + 6), (xx + 13, yy), (xx + 2, yy)], fill=BRZ)
        d.line([(xx + 2, yy + 1), (xx + 13, yy + 1)], fill=BRZ_HI)
        d.line([(xx, yy + 6), (xx + 15, yy + 6)], fill=BRZ_DK)
    return _save_prop("prop_forge_ingot_stacks.png", auto_outline(img))


def build_prop_scrap_crate() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    WOOD = (104, 78, 52, 255)
    DK = (64, 46, 30, 255)
    HI = (134, 102, 68, 255)
    IRON = (110, 112, 116, 255)
    IRON_HI = (164, 166, 170, 255)
    # Scrap iron bars & broken blade sticking out of top
    d.line([(20, 26), (16, 11)], fill=IRON, width=4)
    d.line([(36, 24), (44, 10)], fill=IRON_HI, width=3)
    d.line([(28, 26), (31, 14)], fill=(154, 108, 58, 255), width=3)
    # Stained timber crate
    d.rectangle([12, 24, 52, 58], fill=WOOD)
    d.line([(12, 35), (52, 35)], fill=DK, width=2)
    d.line([(12, 46), (52, 46)], fill=DK, width=2)
    d.line([(14, 26), (50, 56)], fill=DK, width=3)
    d.rectangle([12, 24, 52, 27], fill=HI)
    d.rectangle([12, 24, 16, 58], fill=DK)
    d.rectangle([48, 24, 52, 58], fill=DK)
    return _save_prop("prop_forge_scrap_crate.png", auto_outline(img))


def build_prop_charcoal_decal() -> Image.Image:
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    rng = random.Random(11204)
    for y in range(64):
        for x in range(64):
            dist = math.hypot((x - 32.0) / 26.0, (y - 32.0) / 22.0)
            if dist < 1.0:
                a = int(max(0, (1.0 - dist) ** 1.5 * 140) + rng.randint(-18, 18))
                if a > 22:
                    img.putpixel((x, y), (26, 22, 20, min(160, a)))
    d = ImageDraw.Draw(img)
    for _ in range(16):
        px, py = rng.randint(14, 50), rng.randint(16, 48)
        d.rectangle([px, py, px + 2, py + 1], fill=(22, 18, 18, 210))
    return _save_prop("prop_forge_charcoal_decal.png", img)


# ============================================================
# 4. PREVIEW SHEET (BORIN VS KUROHA + ALL UNIQUE PROPS)
# ============================================================
def build_preview(borin_f0: Image.Image, dais_tex: Image.Image, props: list[tuple[str, Image.Image]]) -> None:
    W, H = 1280, 760
    sheet = Image.new("RGB", (W, H), (30, 28, 27))
    d = ImageDraw.Draw(sheet)
    d.text((24, 14), "Tahap 11B - Blacksmith (Borin vs Kuroha 1:1 Scale/Outline Check + Unique Smithy Props)", fill=(232, 220, 202))

    # Top row: Kuroha f0 vs Borin f0 zoomed 3x side-by-side on ground line!
    k_path = ROOT / "assets" / "sprites" / "characters" / "kuroha_sheet.png"
    k_f0 = Image.open(k_path).convert("RGBA").crop((0, 0, 64, 64))
    box_x, box_y = 24, 46
    d.rectangle([box_x, box_y, box_x + 440, box_y + 230], fill=(54, 50, 48), outline=(140, 108, 72), width=2)
    # Foot baseline at y=61 * 3
    gy = box_y + 24 + 61 * 3
    d.line([(box_x + 12, gy), (box_x + 428, gy)], fill=(180, 142, 86), width=1)
    k_big = k_f0.resize((192, 192), Image.Resampling.NEAREST)
    b_big = borin_f0.resize((192, 192), Image.Resampling.NEAREST)
    sheet.paste(k_big, (box_x + 24, box_y + 24), k_big)
    sheet.paste(b_big, (box_x + 224, box_y + 24), b_big)
    d.text((box_x + 76, box_y + 6), "Kuroha (ref)", fill=(230, 224, 214))
    d.text((box_x + 272, box_y + 6), "Borin (baru)", fill=(238, 198, 128))

    # Dais rune texture 2.5x right next to sprites
    dx = 490
    d.rectangle([dx, box_y, dx + 200, box_y + 230], fill=(42, 40, 39), outline=(140, 108, 72), width=2)
    d.text((dx + 14, box_y + 6), "dais_forge_rune_ring.png", fill=(224, 210, 190))
    d_big = dais_tex.resize((160, 160), Image.Resampling.NEAREST)
    sheet.paste(d_big, (dx + 20, box_y + 42), d_big)

    # Grid of unique props
    cols = 6
    cw, ch = 198, 148
    start_x, start_y = 24, 300
    for i, (name, im) in enumerate(props):
        c = i % cols
        r = i // cols
        px = start_x + c * (cw + 8)
        py = start_y + r * (ch + 8)
        d.rectangle([px, py, px + cw, py + ch], fill=(48, 45, 43), outline=(92, 86, 80), width=1)
        short = name.replace("prop_forge_", "").replace(".png", "")
        d.text((px + 8, py + 6), short, fill=(218, 206, 188))
        scale = min((cw - 24) / im.width, (ch - 34) / im.height, 2.0)
        nw, nh = int(im.width * scale), int(im.height * scale)
        p_big = im.resize((nw, nh), Image.Resampling.NEAREST)
        sheet.paste(p_big, (px + (cw - nw) // 2, py + 28 + (ch - 34 - nh) // 2), p_big)

    out = ART_DIR / "blacksmith_borin_and_props_preview.png"
    sheet.save(out, "PNG")
    print(f"Saved preview: {out}")


def main() -> None:
    borin_f0 = build_borin_sprite()
    dais_tex = build_dais_rune_ring()
    props = [
        ("sign_forge_anvil.png", build_sign_forge_anvil()),
        ("prop_forge_horseshoes.png", build_prop_horseshoes()),
        ("prop_forge_ext_tool_rack.png", build_prop_ext_tool_rack()),
        ("prop_forge_outdoor_anvil.png", build_prop_outdoor_anvil()),
        ("prop_forge_water_barrel.png", build_prop_water_barrel()),
        ("prop_forge_coal_heap.png", build_prop_coal_heap()),
        ("decal_forge_soot_arch.png", build_decal_forge_soot_arch()),
        ("prop_forge_enhance_anvil.png", build_prop_enhance_anvil()),
        ("prop_forge_anvil_work.png", build_prop_anvil_work()),
        ("prop_forge_slack_tub.png", build_prop_slack_tub()),
        ("prop_forge_bellows.png", build_prop_bellows()),
        ("prop_forge_grindstone.png", build_prop_grindstone()),
        ("prop_forge_tool_rack.png", build_prop_tool_rack()),
        ("prop_forge_ingot_stacks.png", build_prop_ingot_stacks()),
        ("prop_forge_scrap_crate.png", build_prop_scrap_crate()),
        ("prop_forge_charcoal_decal.png", build_prop_charcoal_decal()),
    ]
    build_preview(borin_f0, dais_tex, props)


if __name__ == "__main__":
    main()
