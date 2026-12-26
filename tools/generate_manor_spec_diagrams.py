"""Generate clean labeled wireframe/schematic diagrams for Tahap 10: noble_manor (Rumah Bangsawan).

Outputs (schematic line-and-box diagrams, NOT concept art):
- docs/diagrams/manor_front_elevation_diagram.png
- docs/diagrams/manor_floorplan_diagram.png
"""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "docs" / "diagrams"
OUT_DIR.mkdir(parents=True, exist_ok=True)
ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")


def load_font(size: int, bold: bool = False) -> ImageFont.ImageFont:
    candidates = (
        ["C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"]
        if bold
        else ["C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"]
    )
    for path in candidates:
        p = Path(path)
        if p.exists():
            return ImageFont.truetype(str(p), size)
    return ImageFont.load_default()


BG = (246, 244, 240)
GRID = (226, 222, 214)
INK = (32, 30, 34)
MUTED = (98, 96, 106)
RED_RULE = (164, 48, 48)
GREEN_OK = (40, 118, 78)
DIM_BLUE = (44, 88, 146)

STONE_DARK = (108, 100, 96)
STONE_LIGHT = (132, 124, 118)
SLATE_ROOF = (58, 66, 82)
EBONY = (54, 42, 38)
BURGUNDY = (84, 34, 44)
DOOR_GOTH = (62, 28, 34)
GOLD_MUTE = (166, 138, 78)
WIN_WARM = (228, 182, 108)
FLOOR_FILL = (226, 224, 222)
WALK_OK = (232, 238, 234)


def draw_dashed_rect(draw: ImageDraw.ImageDraw, box, color, width=2, dash=10):
    x1, y1, x2, y2 = box
    for x in range(x1, x2, dash * 2):
        draw.line([(x, y1), (min(x + dash, x2), y1)], fill=color, width=width)
        draw.line([(x, y2), (min(x + dash, x2), y2)], fill=color, width=width)
    for y in range(y1, y2, dash * 2):
        draw.line([(x1, y), (x1, min(y + dash, y2))], fill=color, width=width)
        draw.line([(x2, y), (x2, min(y + dash, y2))], fill=color, width=width)


def draw_dim_h(draw, x1, x2, y, label, font, color=DIM_BLUE, text_offset=10, ext_from_y=None):
    if ext_from_y is not None:
        draw.line([(x1, ext_from_y), (x1, y + 8)], fill=(186, 194, 208), width=1)
        draw.line([(x2, ext_from_y), (x2, y + 8)], fill=(186, 194, 208), width=1)
    draw.line([(x1, y), (x2, y)], fill=color, width=2)
    draw.line([(x1, y - 7), (x1, y + 7)], fill=color, width=2)
    draw.line([(x2, y - 7), (x2, y + 7)], fill=color, width=2)
    bb = draw.textbbox((0, 0), label, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    tx, ty = (x1 + x2) // 2 - tw // 2, y + text_offset
    draw.rectangle([tx - 4, ty - 2, tx + tw + 4, ty + th + 2], fill=BG)
    draw.text((tx, ty), label, fill=color, font=font)


def draw_dim_v(draw, y1, y2, x, label, font, color=DIM_BLUE, side="right", text_y_override=None):
    draw.line([(x, y1), (x, y2)], fill=color, width=2)
    draw.line([(x - 7, y1), (x + 7, y1)], fill=color, width=2)
    draw.line([(x - 7, y2), (x + 7, y2)], fill=color, width=2)
    bb = draw.textbbox((0, 0), label, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    cy = text_y_override if text_y_override is not None else (y1 + y2) // 2
    tx = x + 10 if side == "right" else x - tw - 10
    ty = cy - th // 2
    draw.rectangle([tx - 3, ty - 2, tx + tw + 3, ty + th + 2], fill=BG)
    draw.text((tx, ty), label, fill=color, font=font)


def build_front_elevation():
    W, H = 1440, 940
    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)

    f_t = load_font(26, True)
    f_sub = load_font(14)
    f_h = load_font(16, True)
    f_sm = load_font(12)
    f_dim = load_font(13, True)

    draw.rectangle([0, 0, W, 80], fill=(234, 230, 224))
    draw.line([(0, 80), (W, 80)], fill=INK, width=2)
    draw.text((34, 15), "DIAGRAM TAMPAK DEPAN (FRONT ELEVATION) — RUMAH BANGSAWAN (noble_manor)", fill=INK, font=f_t)
    draw.text(
        (34, 50),
        "Skematik teknis garis & kotak (bukan konsep)  |  Skala: 100 px = 1.00 m  |  Kavling: 6.00 m (L) x 4.50 m (D)  |  Tinggi maks < 5.62 m (library)",
        fill=MUTED,
        font=f_sub,
    )

    S = 100.0
    cx = 470
    by = 770

    def px(xm: float) -> int:
        return int(round(cx + xm * S))

    def py(ym: float) -> int:
        return int(round(by - ym * S))

    for xm in range(-30, 31, 5):
        draw.line([(px(xm / 10.0), py(5.8)), (px(xm / 10.0), py(-0.2))], fill=GRID, width=1)
    for ym in range(0, 60, 5):
        draw.line([(px(-3.3), py(ym / 10.0)), (px(3.3), py(ym / 10.0))], fill=GRID, width=1)

    # Ground & lot envelope (6.00m wide, library ceiling reference at 5.62m)
    draw.line([(px(-3.35), by), (px(3.35), by)], fill=INK, width=3)
    draw_dashed_rect(draw, (px(-3.00), py(5.62), px(3.00), py(0.0)), RED_RULE, width=2, dash=12)
    draw.rectangle([px(-3.00), py(5.90), px(-0.10), py(5.68)], fill=BG)
    draw.text((px(-2.98), py(5.87)), "BATAS KAVLING: L 6.00 m | T < library (5.62 m)", fill=RED_RULE, font=f_sm)

    # Tall clustered stone chimney behind west wing (x = -2.35, peak 5.08 m)
    draw.rectangle([px(-2.62), py(4.92), px(-2.08), py(3.40)], fill=STONE_DARK, outline=INK, width=2)
    draw.rectangle([px(-2.70), py(5.08), px(-2.00), py(4.92)], fill=STONE_LIGHT, outline=INK, width=2)
    for cx_p in (-2.50, -2.20):
        draw.rectangle([px(cx_p - 0.08), py(5.22), px(cx_p + 0.08), py(5.08)], fill=EBONY, outline=INK, width=1)

    # East corner conical turret (x = +2.10, r = 0.84, body 0..3.68, cone 3.68..5.28, finial 5.44 m)
    draw.rectangle([px(1.26), py(3.68), px(2.94), py(0.0)], fill=STONE_DARK, outline=INK, width=2)
    draw.rectangle([px(1.20), py(3.74), px(3.00), py(3.56)], fill=STONE_LIGHT, outline=INK, width=2)
    # Lancet slits on turret
    for ty in (1.15, 2.48):
        draw.polygon([(px(2.02), py(ty)), (px(2.18), py(ty)), (px(2.18), py(ty + 0.62)), (px(2.10), py(ty + 0.80)), (px(2.02), py(ty + 0.62))], fill=WIN_WARM, outline=INK)
    # Conical slate roof
    draw.polygon([(px(1.12), py(3.74)), (px(2.10), py(5.28)), (px(3.08), py(3.74))], fill=SLATE_ROOF, outline=INK)
    draw.line([(px(1.12), py(3.74)), (px(2.10), py(5.28)), (px(3.08), py(3.74)), (px(1.12), py(3.74))], fill=INK, width=2)
    draw.line([(px(2.10), py(5.28)), (px(2.10), py(5.44))], fill=GOLD_MUTE, width=3)
    draw.ellipse([px(2.05), py(5.48), px(2.15), py(5.38)], fill=GOLD_MUTE, outline=INK)

    # Central/East entry wing (x = -0.55..+1.75, eave 3.10, steep roof 4.12)
    draw.rectangle([px(-0.55), py(3.10), px(1.75), py(0.0)], fill=STONE_DARK, outline=INK, width=2)
    draw.polygon([(px(-0.62), py(3.10)), (px(1.78), py(3.10)), (px(1.78), py(4.12)), (px(-0.62), py(4.12))], fill=SLATE_ROOF, outline=INK)
    draw.line([(px(-0.62), py(3.10)), (px(1.78), py(3.10))], fill=INK, width=2)

    # Taller West Gothic Gabled Wing (x = -2.85..+0.45, eave 3.42, peak 4.82)
    draw.rectangle([px(-2.85), py(3.42), px(0.45), py(0.0)], fill=STONE_DARK, outline=INK, width=2)
    draw.polygon([(px(-2.95), py(3.42)), (px(-1.20), py(4.82)), (px(0.55), py(3.42))], fill=SLATE_ROOF, outline=INK)
    draw.line([(px(-2.95), py(3.42)), (px(-1.20), py(4.82)), (px(0.55), py(3.42)), (px(-2.95), py(3.42))], fill=INK, width=2)
    # Stone gable wall inset
    draw.polygon([(px(-2.62), py(3.42)), (px(-1.20), py(4.56)), (px(0.22), py(3.42))], fill=STONE_DARK, outline=INK)
    # Small lancet attic vent
    draw.rectangle([px(-1.32), py(4.12), px(-1.08), py(3.72)], fill=EBONY, outline=INK, width=1)

    # Projecting 3-faceted ground-floor Bay Window (west wing x = -1.78, y = 0.36..2.02)
    draw.rectangle([px(-2.46), py(2.02), px(-1.10), py(0.36)], fill=STONE_LIGHT, outline=INK, width=2)
    for bx0, bx1 in [(-2.36, -2.02), (-1.96, -1.60), (-1.54, -1.20)]:
        draw.rectangle([px(bx0), py(1.86), px(bx1), py(0.68)], fill=WIN_WARM, outline=INK, width=1)
    # Small iron Balcony above Bay Window (y = 2.02..2.58)
    draw.rectangle([px(-2.48), py(2.14), px(-1.08), py(2.02)], fill=EBONY, outline=INK, width=2)
    for fx in range(-24, -10, 2):
        draw.line([(px(fx / 10.0), py(2.14)), (px(fx / 10.0), py(2.58))], fill=INK, width=2)
    draw.line([(px(-2.48), py(2.58)), (px(-1.08), py(2.58))], fill=INK, width=3)
    draw.rectangle([px(-2.12), py(3.12), px(-1.44), py(2.14)], fill=WIN_WARM, outline=INK, width=2)

    # Pointed Gothic double door at x = +0.20 (1.18 x 1.80 m, y = 0.24..2.04) — shifted onto entry wing center!
    # Note: make entry wing clearly visible from x = -0.35..+1.35 in front of turret
    draw.rectangle([px(-0.46), py(2.60), px(0.86), py(0.0)], fill=STONE_DARK, outline=INK, width=1)
    draw.rectangle([px(-0.39), py(2.04), px(0.79), py(0.24)], fill=DOOR_GOTH, outline=INK, width=2)
    draw.line([(px(0.20), py(2.04)), (px(0.20), py(0.24))], fill=INK, width=2)
    # Pointed Gothic arch hood & tympanum
    draw.polygon([(px(-0.44), py(2.04)), (px(0.20), py(2.66)), (px(0.84), py(2.04))], fill=STONE_LIGHT, outline=INK)
    draw.polygon([(px(-0.32), py(2.04)), (px(0.20), py(2.52)), (px(0.72), py(2.04))], fill=BURGUNDY, outline=INK)
    # Brass handles
    draw.ellipse([px(0.04), py(1.24), px(0.12), py(1.16)], outline=GOLD_MUTE, width=2)
    draw.ellipse([px(0.28), py(1.24), px(0.36), py(1.16)], outline=GOLD_MUTE, width=2)
    # Stone front steps
    draw.rectangle([px(-0.56), py(0.24), px(0.96), py(0.0)], fill=STONE_LIGHT, outline=INK, width=2)

    # Door label marker (y = 3.55 m — confirmed matching code & report!)
    ly = py(3.55)
    draw.rectangle([px(-0.62), ly - 12, px(1.02), ly + 12], fill=(255, 248, 232), outline=GOLD_MUTE, width=2)
    lbl_txt = "Label Pintu (y = 3.55 m)"
    tb = draw.textbbox((0, 0), lbl_txt, font=f_sm)
    draw.text((px(0.20) - (tb[2] - tb[0]) // 2, ly - (tb[3] - tb[1]) // 2 - 1), lbl_txt, fill=EBONY, font=f_sm)

    # Front courtyard low stone curb + wrought-iron spear fence + small gate piers (z = +0.44)
    draw.rectangle([px(-2.85), py(0.22), px(-0.68), py(0.0)], fill=STONE_LIGHT, outline=INK, width=1)
    draw.rectangle([px(1.08), py(0.22), px(2.85), py(0.0)], fill=STONE_LIGHT, outline=INK, width=1)
    for fx in range(-28, -7, 2):
        draw.line([(px(fx / 10.0), py(0.22)), (px(fx / 10.0), py(0.92))], fill=INK, width=2)
    for fx in range(11, 29, 2):
        draw.line([(px(fx / 10.0), py(0.22)), (px(fx / 10.0), py(0.92))], fill=INK, width=2)
    draw.line([(px(-2.85), py(0.76)), (px(-0.68), py(0.76))], fill=INK, width=2)
    draw.line([(px(1.08), py(0.76)), (px(2.85), py(0.76))], fill=INK, width=2)
    for gx in (-0.68, 1.08):
        draw.rectangle([px(gx - 0.14), py(1.08), px(gx + 0.14), py(0.0)], fill=STONE_LIGHT, outline=INK, width=2)
        draw.rectangle([px(gx - 0.08), py(1.36), px(gx + 0.08), py(1.12)], fill=WIN_WARM, outline=INK, width=1)

    # Dimensions
    draw_dim_h(draw, px(-2.85), px(0.45), by + 34, "Sayap Barat 3.30 m", f_dim, ext_from_y=by)
    draw_dim_h(draw, px(1.26), px(2.94), by + 34, "Turret 1.68 m", f_dim, ext_from_y=by)
    draw_dim_h(draw, px(-3.00), px(3.00), by + 76, "Kavling Maks = 6.00 m", f_dim, color=RED_RULE, ext_from_y=by)

    draw_dim_v(draw, py(5.44), py(0.0), px(-3.46), "5.44 m", f_dim, color=GREEN_OK, side="left", text_y_override=py(2.85))
    draw.text((px(-4.18), py(2.45)), "(< 5.62 m)", fill=GREEN_OK, font=f_sm)
    draw_dim_v(draw, py(5.22), py(3.42), px(-3.16), "Cerobong", f_sm, side="left", text_y_override=py(4.85))
    draw_dim_v(draw, py(5.28), py(3.74), px(3.32), "Kerucut 1.54 m", f_dim, side="right")
    draw_dim_v(draw, py(2.04), py(0.24), px(3.32), "Pintu 1.80 m", f_dim, side="right")

    # Right summary panel
    pn = 975
    draw.rectangle([pn, 110, W - 32, H - 34], fill=(240, 237, 231), outline=INK, width=2)
    draw.text((pn + 20, 126), "SPESIFIKASI EKSTERIOR (noble_manor)", fill=INK, font=f_h)
    draw.line([(pn + 20, 152), (W - 52, 152)], fill=INK, width=1)
    rows = [
        ("Kavling", "6.00 m (L) x 4.50 m (D) | x = -6.2"),
        ("Tinggi Puncak", "5.44 m (finial turret) < 5.62 m [OK]"),
        ("Siluet", "Asimetris 3 massa (NO pilar/kubah)"),
        ("Sayap Barat", "Gable Gotik 4.82 m + bay + balkon"),
        ("Cerobong", "Batu Gotik berkelompok 5.08–5.22 m"),
        ("Menara Sudut", "Tourelle timur r=0.84, kerucut 5.28 m"),
        ("Pintu Gotik", "build_standard_door_assembly()"),
        ("Warna Pintu", "Hitam kemerahan #34191D (bukan oranye)"),
        ("Halaman Depan", "Pagar besi tombak + gerbang terbuka"),
        ("DoorAnchor", "(0.20, 0.14, 0.56)"),
        ("ReturnAnchor", "(0.20, 0.0, 2.10)"),
        ("Label Pintu", "y = 3.55 m, z = -0.35 (bebas arch)"),
        ("Lampu Eksterior", "Maks 2 OmniLight3D tanpa bayangan"),
    ]
    ry = 168
    for k, v in rows:
        draw.text((pn + 20, ry), f"{k}:", fill=INK, font=load_font(12, True))
        draw.text((pn + 148, ry), v, fill=(52, 52, 62), font=load_font(12))
        ry += 27

    draw.line([(pn + 20, ry + 10), (W - 52, ry + 10)], fill=INK, width=1)
    draw.text((pn + 20, ry + 22), "PALET WARNA (TANPA GADING/HIJAU)", fill=INK, font=f_h)
    sw = [
        ("#524B47", "Batu gelap hangat", (82, 75, 71)),
        ("#2E2320", "Kayu eboni", (46, 35, 32)),
        ("#2D323D", "Atap slate curam", (45, 50, 61)),
        ("#461B24", "Burgundi anggur", (70, 27, 36)),
        ("#34191D", "Pintu Gotik eboni-merah", (52, 25, 29)),
        ("#9C8248", "Emas pudar", (156, 130, 72)),
    ]
    sy = ry + 54
    for hx, desc, rgb in sw:
        draw.rectangle([pn + 20, sy, pn + 54, sy + 20], fill=rgb, outline=INK, width=1)
        draw.text((pn + 64, sy + 2), f"{hx}  —  {desc}", fill=INK, font=load_font(12))
        sy += 30

    out = OUT_DIR / "manor_front_elevation_diagram.png"
    img.save(out, "PNG")
    img.save(ART_DIR / "manor_front_elevation_diagram.png", "PNG")
    print(f"Saved: {out}")


def build_floorplan():
    W, H = 1480, 940
    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)

    f_t = load_font(26, True)
    f_sub = load_font(14)
    f_h = load_font(16, True)
    f_sm = load_font(12)
    f_smb = load_font(12, True)
    f_dim = load_font(13, True)

    draw.rectangle([0, 0, W, 80], fill=(234, 230, 224))
    draw.line([(0, 80), (W, 80)], fill=INK, width=2)
    draw.text((34, 15), "DIAGRAM DENAH INTERIOR (FLOORPLAN) — RUMAH BANGSAWAN (noble_manor)", fill=INK, font=f_t)
    draw.text(
        (34, 50),
        "Aula 11.00 m (X) x 8.20 m (Z) x 3.10 m (Y)  |  Skala: 76 px = 1.00 m  |  Kerangka 10A (garis putus = rencana prop 10B)",
        fill=MUTED,
        font=f_sub,
    )

    S = 76.0
    cx = 520
    cz = 485

    def px(xm: float) -> int:
        return int(round(cx + xm * S))

    def pz(zm: float) -> int:
        return int(round(cz + zm * S))

    # Room shell
    draw.rectangle([px(-5.50), pz(-4.10), px(5.50), pz(4.10)], fill=WALK_OK, outline=INK, width=4)
    for xm in range(-5, 6):
        draw.line([(px(xm), pz(-4.10)), (px(xm), pz(4.10))], fill=(214, 220, 216), width=1)
    for zm in range(-4, 5):
        draw.line([(px(-5.50), pz(zm)), (px(5.50), pz(zm))], fill=(214, 220, 216), width=1)

    # Central burgundy runner (-3.15..+3.86)
    draw.rectangle([px(-0.90), pz(-3.15), px(0.90), pz(3.86)], fill=(198, 174, 178), outline=BURGUNDY, width=2)
    draw.text((px(-0.74), pz(0.95)), "Karpet Burgundi", fill=BURGUNDY, font=f_sm)

    # Rear landing (y = 1.92 m, z = -4.10..-2.85)
    draw.rectangle([px(1.65), pz(-4.10), px(5.38), pz(-2.85)], fill=(208, 200, 194), outline=EBONY, width=2)
    draw.text((px(1.85), pz(-3.68)), "Bordes Lt.2 Dekoratif (y=1.92)", fill=EBONY, font=f_smb)

    # Grand Decorative NE Staircase (x = +1.65..+5.25, z = -4.05..-2.35) — BLOKIR!
    draw.rectangle([px(1.65), pz(-2.85), px(5.25), pz(-2.15)], fill=(230, 196, 194), outline=RED_RULE, width=2)
    for st in range(10):
        sx = px(1.65 + st * 0.36)
        draw.line([(sx, pz(-2.85)), (sx, pz(-2.15))], fill=RED_RULE, width=1)
    draw.text((px(1.78), pz(-2.58)), "TANGGA DEKORATIF + HANDRAIL (BLOKIR y=0)", fill=RED_RULE, font=f_sm)

    # Monumental Gothic Fireplace (NW: x = -1.65, z = -3.86)
    draw.rectangle([px(-2.85), pz(-4.08), px(-0.45), pz(-3.36)], fill=STONE_DARK, outline=INK, width=2)
    draw.rectangle([px(-2.32), pz(-3.98), px(-0.98), pz(-3.46)], fill=(214, 118, 54), outline=INK, width=2)
    draw.text((px(-2.46), pz(-3.26)), "Perapian Gotik (Api)", fill=INK, font=f_smb)

    # Future 10B zones (dashed, NOT placed in 10A)
    draw_dashed_rect(draw, (px(-4.75), pz(-1.05), px(-1.95), pz(0.95)), MUTED, width=2, dash=8)
    draw.text((px(-4.35), pz(-0.18)), "[10B] Meja Makan", fill=MUTED, font=f_sm)
    draw.text((px(-4.35), pz(0.06)), "& Kursi Tinggi", fill=MUTED, font=f_sm)

    draw_dashed_rect(draw, (px(2.85), pz(0.75), px(5.05), pz(2.85)), MUTED, width=2, dash=8)
    draw.text((px(3.05), pz(1.60)), "[10B] Ruang Kerja", fill=MUTED, font=f_sm)
    draw.text((px(3.05), pz(1.86)), "Valerian", fill=MUTED, font=f_sm)

    draw.text((px(-5.30), pz(-3.84)), "[10B] Galeri Potret", fill=MUTED, font=f_sm)

    # East mullioned bay alcove
    draw.rectangle([px(5.32), pz(0.75), px(5.58), pz(2.35)], fill=WIN_WARM, outline=INK, width=2)
    draw.text((px(4.15), pz(2.96)), "Bay Window Timur", fill=INK, font=f_sm)

    # West lancet windows
    for wz in (-1.55, 1.25):
        draw.rectangle([px(-5.58), pz(wz - 0.36), px(-5.36), pz(wz + 0.36)], fill=WIN_WARM, outline=INK, width=2)

    # Lord Valerian NPCAnchor (2.45, 0, 1.85)
    draw.ellipse([px(2.15), pz(1.55), px(2.75), pz(2.15)], fill=BURGUNDY, outline=INK, width=2)
    draw.text((px(2.38), pz(1.74)), "V", fill=(255, 255, 255), font=f_smb)
    draw.text((px(1.52), pz(2.22)), "Lord Valerian (2.45, +1.85)", fill=BURGUNDY, font=f_smb)

    # 3 shadowless OmniLight3D markers
    for li, (lx, lz) in enumerate([(-1.65, -2.55), (0.0, 0.25), (3.65, 2.35)], start=1):
        draw.ellipse([px(lx - 0.14), pz(lz - 0.14), px(lx + 0.14), pz(lz + 0.14)], fill=(255, 212, 86), outline=GOLD_MUTE, width=2)
        draw.text((px(lx + 0.18), pz(lz - 0.14)), f"L{li}", fill=EBONY, font=f_smb)

    # South low wall + open exit
    draw.rectangle([px(-5.50), pz(3.96), px(-1.00), pz(4.14)], fill=STONE_LIGHT, outline=INK, width=2)
    draw.rectangle([px(1.00), pz(3.96), px(5.50), pz(4.14)], fill=STONE_LIGHT, outline=INK, width=2)
    draw.rectangle([px(-1.00), pz(3.96), px(1.00), pz(4.16)], fill=(238, 226, 200), outline=GREEN_OK, width=2)
    draw.text((px(-0.84), pz(4.24)), "PINTU KELUAR (2.00 m)", fill=GREEN_OK, font=f_smb)
    draw.text((px(-5.36), pz(4.24)), "Dinding selatan rendah (0.44 m — cutaway)", fill=MUTED, font=f_sm)

    draw_dim_h(draw, px(-5.50), px(5.50), pz(-4.56), "Lebar Aula = 11.00 m", f_dim, text_offset=-18, ext_from_y=pz(-4.10))
    draw_dim_v(draw, pz(-4.10), pz(4.10), px(-6.02), "8.20 m", f_dim, side="left")

    # Right legend panel
    pn = 1015
    draw.rectangle([pn, 110, W - 32, H - 34], fill=(240, 237, 231), outline=INK, width=2)
    draw.text((pn + 20, 126), "LEGENDA & CEK TAHAP 10A/10B", fill=INK, font=f_h)
    draw.line([(pn + 20, 152), (W - 52, 152)], fill=INK, width=1)
    items = [
        (STONE_DARK, "Perapian Gotik besar (bawaan 10A, api hidup)"),
        ((230, 196, 194), "Tangga besar dekoratif (BLOKIR y = 0.0)"),
        ((198, 174, 178), "Karpet burgundi gelap (32 px/m)"),
        (BURGUNDY, "Lord Valerian — NPCAnchor (+2.45, +1.85)"),
        ((255, 212, 86), "L1–L3: Maks 3 OmniLight3D tanpa bayangan"),
        (FLOOR_FILL, "Batu lantai ~0.44–0.56 m, nat tipis lembut"),
    ]
    ly = 168
    for rgb, txt in items:
        draw.rectangle([pn + 20, ly, pn + 48, ly + 17], fill=rgb, outline=INK, width=1)
        draw.text((pn + 58, ly + 1), txt, fill=INK, font=f_sm)
        ly += 27

    draw.line([(pn + 20, ly + 8), (W - 52, ly + 8)], fill=INK, width=1)
    draw.text((pn + 20, ly + 20), "PROP UNIK 10B (0% REUSE library)", fill=INK, font=f_h)
    props = [
        "- lord_valerian.png (sprite khusus)",
        "- Meja makan panjang & kursi tinggi",
        "- Galeri potret leluhur berbingkai emas",
        "- Lampu gantung besi tempa bertingkat",
        "- Meja kerja & kursi kulit Valerian",
        "- Tempat lilin berdiri & permadani dinding",
        "- Bufet perak & zirah hias dekat tangga",
    ]
    py_t = ly + 50
    for pr in props:
        draw.text((pn + 24, py_t), pr, fill=EBONY, font=f_sm)
        py_t += 23

    draw.line([(pn + 20, py_t + 10), (W - 52, py_t + 10)], fill=INK, width=1)
    draw.text((pn + 20, py_t + 22), "CHECKLIST WAJIB TAHAP 10A", fill=INK, font=f_h)
    checks = [
        "[OK] Tanpa serambi pilar, pedimen, atau kubah",
        "[OK] Tinggi 5.44 m < library (5.62 m)",
        "[OK] Pintu hitam-kemerahan Gotik (bukan oranye)",
        "[OK] Dinding batu hangat, bukan olive keruh",
        "[OK] Tanpa penanda debug di lantai",
        "[OK] Lorong >= 1.50 m, maks 3 OmniLight3D",
    ]
    cy_c = py_t + 52
    for ch in checks:
        draw.text((pn + 24, cy_c), ch, fill=GREEN_OK, font=load_font(12, True))
        cy_c += 24

    out = OUT_DIR / "manor_floorplan_diagram.png"
    img.save(out, "PNG")
    img.save(ART_DIR / "manor_floorplan_diagram.png", "PNG")
    print(f"Saved: {out}")


if __name__ == "__main__":
    build_front_elevation()
    build_floorplan()
