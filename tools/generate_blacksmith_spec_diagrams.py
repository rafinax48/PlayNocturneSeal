"""Generate clean labeled wireframe/schematic diagrams for Tahap 11: blacksmith (Bengkel Tempa Borin).

Outputs (schematic line-and-box diagrams, NOT concept art):
- docs/diagrams/blacksmith_front_elevation_diagram.png
- docs/diagrams/blacksmith_floorplan_diagram.png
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


BG = (245, 243, 239)
GRID = (225, 221, 214)
INK = (34, 31, 30)
MUTED = (98, 94, 90)
RED_RULE = (164, 58, 42)
GREEN_OK = (44, 118, 76)
DIM_BLUE = (48, 86, 134)

SOOT = (44, 42, 41)
ASH_STONE = (104, 100, 96)
SCORCH_BRICK = (112, 62, 48)
OAK_DARK = (92, 68, 48)
DUTCH_OAK = (132, 94, 64)
BRONZE = (146, 104, 60)
EMBER = (232, 106, 30)
FLOOR_FILL = (224, 222, 218)
WALK_OK = (234, 236, 232)


def draw_dashed_rect(draw, box, color, width=2, dash=10):
    x1, y1, x2, y2 = box
    for x in range(x1, x2, dash * 2):
        draw.line([(x, y1), (min(x + dash, x2), y1)], fill=color, width=width)
        draw.line([(x, y2), (min(x + dash, x2), y2)], fill=color, width=width)
    for y in range(y1, y2, dash * 2):
        draw.line([(x1, y), (x1, min(y + dash, y2))], fill=color, width=width)
        draw.line([(x2, y), (x2, min(y + dash, y2))], fill=color, width=width)


def draw_dim_h(draw, x1, x2, y, label, font, color=DIM_BLUE, text_offset=10, ext_from_y=None):
    if ext_from_y is not None:
        draw.line([(x1, ext_from_y), (x1, y + 8)], fill=(186, 190, 196), width=1)
        draw.line([(x2, ext_from_y), (x2, y + 8)], fill=(186, 190, 196), width=1)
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
    W, H = 1440, 920
    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)

    f_t = load_font(26, True)
    f_sub = load_font(14)
    f_h = load_font(16, True)
    f_sm = load_font(12)
    f_dim = load_font(13, True)

    draw.rectangle([0, 0, W, 80], fill=(232, 228, 222))
    draw.line([(0, 80), (W, 80)], fill=INK, width=2)
    draw.text((34, 15), "DIAGRAM TAMPAK DEPAN (FRONT ELEVATION) — BENGKEL TEMPA (blacksmith)", fill=INK, font=f_t)
    draw.text(
        (34, 50),
        "Skematik teknis garis & kotak (bukan konsep)  |  Skala: 100 px = 1.00 m  |  Kavling: 5.80 m (L) x 4.40 m (D)  |  Puncak 5.22 m < 5.62 m (library)",
        fill=MUTED,
        font=f_sub,
    )

    S = 100.0
    cx = 470
    by = 755

    def px(xm: float) -> int:
        return int(round(cx + xm * S))

    def py(ym: float) -> int:
        return int(round(by - ym * S))

    for xm in range(-30, 31, 5):
        draw.line([(px(xm / 10.0), py(5.8)), (px(xm / 10.0), py(-0.2))], fill=GRID, width=1)
    for ym in range(0, 60, 5):
        draw.line([(px(-3.2), py(ym / 10.0)), (px(3.2), py(ym / 10.0))], fill=GRID, width=1)

    draw.line([(px(-3.3), by), (px(3.3), by)], fill=INK, width=3)
    draw_dashed_rect(draw, (px(-2.90), py(5.62), px(2.90), py(0.0)), RED_RULE, width=2, dash=12)
    draw.rectangle([px(-2.90), py(5.90), px(0.25), py(5.68)], fill=BG)
    draw.text((px(-2.88), py(5.87)), "BATAS KAVLING: L 5.80 m | T < library (5.62 m)", fill=RED_RULE, font=f_sm)

    # Massive tapering stone & scorched-brick chimney (east rear: x = +1.05..+2.65, crown 5.22 m)
    draw.polygon([(px(1.05), py(0.0)), (px(2.65), py(0.0)), (px(2.48), py(5.06)), (px(1.22), py(5.06))], fill=ASH_STONE, outline=INK)
    draw.line([(px(1.05), py(0.0)), (px(1.22), py(5.06)), (px(2.48), py(5.06)), (px(2.65), py(0.0))], fill=INK, width=2)
    # Iron tension bands
    for iy in (3.10, 4.15):
        draw.line([(px(1.16), py(iy)), (px(2.54), py(iy))], fill=SOOT, width=4)
    # Chimney cap & scorched collar
    draw.rectangle([px(1.12), py(5.22), px(2.58), py(5.02)], fill=SCORCH_BRICK, outline=INK, width=2)

    # Main broad low workshop block (x = -2.85..+0.95, eave 2.45, ridge 3.42)
    draw.rectangle([px(-2.85), py(2.45), px(0.95), py(0.92)], fill=ASH_STONE, outline=INK, width=2)
    draw.rectangle([px(-2.85), py(0.92), px(0.95), py(0.0)], fill=SCORCH_BRICK, outline=INK, width=2)
    # Low pitched soot-dark roof
    draw.polygon([(px(-2.96), py(2.45)), (px(-0.95), py(3.42)), (px(1.06), py(2.45))], fill=SOOT, outline=INK)
    draw.line([(px(-2.96), py(2.45)), (px(-0.95), py(3.42)), (px(1.06), py(2.45)), (px(-2.96), py(2.45))], fill=INK, width=2)
    # Small recessed barred workshop window (west)
    draw.rectangle([px(-2.52), py(1.94), px(-2.04), py(1.36)], fill=(64, 58, 54), outline=INK, width=2)
    draw.line([(px(-2.28), py(1.94)), (px(-2.28), py(1.36))], fill=INK, width=2)
    draw.line([(px(-2.52), py(1.65)), (px(-2.04), py(1.65))], fill=INK, width=2)

    # Dutch door (pintu setengah) oak entrance at x = -1.15 (1.16 x 1.78 m, y = 0.14..1.92)
    draw.rectangle([px(-1.73), py(1.92), px(-0.57), py(0.14)], fill=DUTCH_OAK, outline=INK, width=2)
    draw.line([(px(-1.73), py(1.03)), (px(-0.57), py(1.03))], fill=SOOT, width=3)  # mid horizontal split!
    draw.line([(px(-1.68), py(0.22)), (px(-0.62), py(0.98))], fill=OAK_DARK, width=2)  # lower brace
    draw.ellipse([px(-0.78), py(1.12), px(-0.68), py(1.04)], fill=BRONZE, outline=INK)
    draw.rectangle([px(-1.85), py(0.14), px(-0.45), py(0.0)], fill=ASH_STONE, outline=INK, width=2)
    # Door wall lantern (neutral warm, far left of door)
    draw.rectangle([px(-2.02), py(1.74), px(-1.88), py(1.50)], fill=(238, 198, 128), outline=INK, width=1)

    # Open lean-to canopy on east front (x = +0.55..+2.82, slanted roof 2.68 -> 2.04 m)
    draw.polygon([(px(0.55), py(2.68)), (px(2.82), py(2.68)), (px(2.88), py(2.04)), (px(0.49), py(2.04))], fill=SOOT, outline=INK)
    draw.line([(px(0.55), py(2.68)), (px(2.82), py(2.68))], fill=BRONZE, width=2)
    # Heavy charred timber canopy posts
    for cpx in (0.64, 2.72):
        draw.rectangle([px(cpx - 0.08), py(2.04), px(cpx + 0.08), py(0.0)], fill=OAK_DARK, outline=INK, width=2)
    # Glowing arched facade forge opening behind lean-to (x = +1.72)
    draw.rectangle([px(1.22), py(1.42), px(2.22), py(0.65)], fill=EMBER, outline=INK, width=2)
    draw.pieslice([px(1.22), py(1.88), px(2.22), py(0.96)], start=180, end=360, fill=EMBER, outline=INK, width=2)
    draw.text((px(1.24), py(0.38)), "Slot Prop 11B", fill=(238, 226, 208), font=f_sm)

    # UNIFORM LABEL POSITION (y = 2.95 m, x = -1.15 — clear of Dutch door & chimney!)
    ly = py(2.95)
    draw.rectangle([px(-1.98), ly - 13, px(-0.32), ly + 13], fill=(255, 248, 234), outline=BRONZE, width=2)
    lbl = "Label Pintu (y = 2.95 m)"
    tb = draw.textbbox((0, 0), lbl, font=f_sm)
    draw.text((px(-1.15) - (tb[2] - tb[0]) // 2, ly - (tb[3] - tb[1]) // 2 - 1), lbl, fill=INK, font=f_sm)

    # Dimensions
    draw_dim_h(draw, px(-2.85), px(0.95), by + 34, "Bengkel Utama 3.80 m", f_dim, ext_from_y=by)
    draw_dim_h(draw, px(1.05), px(2.65), by + 34, "Cerobong 1.60 m", f_dim, ext_from_y=by)
    draw_dim_h(draw, px(-2.90), px(2.90), by + 76, "Kavling Maks = 5.80 m", f_dim, color=RED_RULE, ext_from_y=by)

    draw_dim_v(draw, py(5.22), py(0.0), px(3.22), "5.22 m", f_dim, color=GREEN_OK, side="right", text_y_override=py(2.85))
    draw.text((px(3.32), py(2.50)), "(< 5.62 m)", fill=GREEN_OK, font=f_sm)
    draw_dim_v(draw, py(3.42), py(0.0), px(-3.26), "Atap 3.42 m", f_dim, side="left")
    draw_dim_v(draw, py(1.92), py(0.14), px(-3.26), "Pintu 1.78 m", f_sm, side="left", text_y_override=py(1.00))

    pn = 975
    draw.rectangle([pn, 110, W - 32, H - 34], fill=(239, 235, 229), outline=INK, width=2)
    draw.text((pn + 20, 126), "SPESIFIKASI EKSTERIOR (blacksmith)", fill=INK, font=f_h)
    draw.line([(pn + 20, 152), (W - 52, 152)], fill=INK, width=1)
    rows = [
        ("Kavling", "5.80 m (L) x 4.40 m (D) | x = -13.4"),
        ("Tinggi Puncak", "5.22 m (cerobong) < 5.62 m [OK]"),
        ("Siluet", "Lebar-rendah + cerobong + lean-to"),
        ("Atap", "Jelaga gelap (BUKAN biru armory)"),
        ("Tungku Luar", "Bukaan lengkung bara di x = +1.72"),
        ("Pintu", "Dutch door ek (build_standard_door)"),
        ("DoorAnchor", "(-1.15, 0.14, 0.42)"),
        ("ReturnAnchor", "(-1.15, 0.0, 2.05)"),
        ("Label Pintu", "y = 2.95 m, z = -0.18 (seragam!)"),
        ("Lampu Eksterior", "Maks 2 OmniLight3D tanpa bayangan"),
    ]
    ry = 170
    for k, v in rows:
        draw.text((pn + 20, ry), f"{k}:", fill=INK, font=load_font(12, True))
        draw.text((pn + 148, ry), v, fill=(52, 50, 48), font=load_font(12))
        ry += 29

    draw.line([(pn + 20, ry + 12), (W - 52, ry + 12)], fill=INK, width=1)
    draw.text((pn + 20, ry + 24), "PALET (NO BIRU / GADING / BURGUNDI)", fill=INK, font=f_h)
    sw = [
        ("#262424", "Hitam jelaga (atap/besi)", (38, 36, 36)),
        ("#56534F", "Abu besi (batu/lantai)", (86, 83, 79)),
        ("#5C3428", "Bata gosong", (92, 52, 40)),
        ("#8C6239", "Tembaga / perunggu", (140, 98, 57)),
        ("#6E4E34", "Pintu setengah ek", (110, 78, 52)),
        ("#E86A1E", "Oranye bara (titik api saja)", (232, 106, 30)),
    ]
    sy = ry + 58
    for hx, desc, rgb in sw:
        draw.rectangle([pn + 20, sy, pn + 54, sy + 20], fill=rgb, outline=INK, width=1)
        draw.text((pn + 64, sy + 2), f"{hx}  —  {desc}", fill=INK, font=load_font(12))
        sy += 32

    out = OUT_DIR / "blacksmith_front_elevation_diagram.png"
    img.save(out, "PNG")
    img.save(ART_DIR / "blacksmith_front_elevation_diagram.png", "PNG")
    print(f"Saved: {out}")


def build_floorplan():
    W, H = 1480, 920
    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)

    f_t = load_font(26, True)
    f_sub = load_font(14)
    f_h = load_font(16, True)
    f_sm = load_font(12)
    f_smb = load_font(12, True)
    f_dim = load_font(13, True)

    draw.rectangle([0, 0, W, 80], fill=(232, 228, 222))
    draw.line([(0, 80), (W, 80)], fill=INK, width=2)
    draw.text((34, 15), "DIAGRAM DENAH INTERIOR (FLOORPLAN) — BENGKEL TEMPA (blacksmith)", fill=INK, font=f_t)
    draw.text(
        (34, 50),
        "Bengkel 10.80 m (X) x 8.00 m (Z) x 3.05 m (Y)  |  Tanpa tangga & karpet  |  Kerangka 11A (putus = rencana prop 11B)",
        fill=MUTED,
        font=f_sub,
    )

    S = 76.0
    cx = 520
    cz = 475

    def px(xm: float) -> int:
        return int(round(cx + xm * S))

    def pz(zm: float) -> int:
        return int(round(cz + zm * S))

    draw.rectangle([px(-5.40), pz(-4.00), px(5.40), pz(4.00)], fill=WALK_OK, outline=INK, width=4)
    for xm in range(-5, 6):
        draw.line([(px(xm), pz(-4.00)), (px(xm), pz(4.00))], fill=(214, 214, 210), width=1)
    for zm in range(-4, 5):
        draw.line([(px(-5.40), pz(zm)), (px(5.40), pz(zm))], fill=(214, 214, 210), width=1)

    # Massive central-rear stone & brick forge hearth + smoke hood (x = -0.55, z = -3.62)
    draw.rectangle([px(-1.85), pz(-4.00), px(0.75), pz(-2.98)], fill=SCORCH_BRICK, outline=INK, width=3)
    draw.rectangle([px(-1.25), pz(-3.76), px(0.15), pz(-3.16)], fill=EMBER, outline=INK, width=2)
    draw.text((px(-1.45), pz(-2.88)), "Tungku Batu & Api (11A)", fill=INK, font=f_smb)

    # Low octagonal dark basalt enhance dais (x = +1.15, z = +0.25, r = 0.88)
    draw.ellipse([px(0.27), pz(-0.63), px(2.03), pz(1.13)], fill=(122, 118, 114), outline=BRONZE, width=3)
    draw.text((px(0.84), pz(-0.02)), "Dais Enhance", fill=BG, font=f_smb)
    draw.text((px(0.95), pz(0.24)), "(Slot 11B)", fill=BG, font=f_sm)

    # Borin NPCAnchor (+1.15, -0.75)
    draw.ellipse([px(0.85), pz(-1.05), px(1.45), pz(-0.45)], fill=BRONZE, outline=INK, width=2)
    draw.text((px(1.09), pz(-0.86)), "B", fill=(255, 255, 255), font=f_smb)
    draw.rectangle([px(0.18), pz(-1.46), px(2.54), pz(-1.14)], fill=WALK_OK)
    draw.text((px(0.22), pz(-1.40)), "Borin (+1.15, -0.75) [Enhance]", fill=INK, font=f_smb)

    # Future 11B zones (dashed)
    draw_dashed_rect(draw, (px(-4.75), pz(-2.85), px(-2.45), pz(-0.95)), MUTED, width=2, dash=8)
    draw.text((px(-4.45), pz(-2.05)), "[11B] Bellows,", fill=MUTED, font=f_sm)
    draw.text((px(-4.45), pz(-1.80)), "Slack Tub, Anvil", fill=MUTED, font=f_sm)

    draw_dashed_rect(draw, (px(-4.65), pz(0.45), px(-2.35), pz(2.45)), MUTED, width=2, dash=8)
    draw.text((px(-4.40), pz(1.30)), "[11B] Batu Asah", fill=MUTED, font=f_sm)
    draw.text((px(-4.40), pz(1.56)), "& Rak Perkakas", fill=MUTED, font=f_sm)

    draw_dashed_rect(draw, (px(2.85), pz(-2.45), px(4.95), pz(0.15)), MUTED, width=2, dash=8)
    draw.text((px(3.05), pz(-1.25)), "[11B] Tumpukan", fill=MUTED, font=f_sm)
    draw.text((px(3.05), pz(-1.00)), "Ingot & Peti Besi", fill=MUTED, font=f_sm)

    # Iron-grated workshop vents
    for wz in (-1.20, 1.35):
        draw.rectangle([px(-5.48), pz(wz - 0.34), px(-5.28), pz(wz + 0.34)], fill=(120, 126, 134), outline=INK, width=2)
    for wz in (-0.35, 1.75):
        draw.rectangle([px(5.28), pz(wz - 0.34), px(5.48), pz(wz + 0.34)], fill=(120, 126, 134), outline=INK, width=2)

    # 3 shadowless OmniLight3D markers
    for li, (lx, lz, dx_lbl, dy_lbl) in enumerate(
        [(-0.55, -2.25, 0.20, -0.14), (0.65, 0.45, -0.34, 0.16), (-3.20, 0.35, 0.20, -0.14)],
        start=1,
    ):
        draw.ellipse([px(lx - 0.14), pz(lz - 0.14), px(lx + 0.14), pz(lz + 0.14)], fill=(255, 206, 86), outline=EMBER, width=2)
        draw.text((px(lx + dx_lbl), pz(lz + dy_lbl)), f"L{li}", fill=INK, font=f_smb)

    # South low wall + open exit (wood threshold, NO carpet!)
    draw.rectangle([px(-5.40), pz(3.86), px(-1.00), pz(4.04)], fill=ASH_STONE, outline=INK, width=2)
    draw.rectangle([px(1.00), pz(3.86), px(5.40), pz(4.04)], fill=ASH_STONE, outline=INK, width=2)
    draw.rectangle([px(-1.00), pz(3.86), px(1.00), pz(4.06)], fill=OAK_DARK, outline=GREEN_OK, width=2)
    draw.text((px(-0.84), pz(4.14)), "PINTU KELUAR (2.00 m)", fill=GREEN_OK, font=f_smb)
    draw.text((px(-5.28), pz(4.14)), "Dinding selatan rendah (0.44 m — tanpa karpet)", fill=MUTED, font=f_sm)

    draw_dim_h(draw, px(-5.40), px(5.40), pz(-4.46), "Lebar Bengkel = 10.80 m", f_dim, text_offset=-18, ext_from_y=pz(-4.00))
    draw_dim_v(draw, pz(-4.00), pz(4.00), px(-5.92), "8.00 m", f_dim, side="left")

    pn = 1015
    draw.rectangle([pn, 110, W - 32, H - 34], fill=(239, 235, 229), outline=INK, width=2)
    draw.text((pn + 20, 126), "LEGENDA & CEK TAHAP 11A/11B", fill=INK, font=f_h)
    draw.line([(pn + 20, 152), (W - 52, 152)], fill=INK, width=1)
    items = [
        (SCORCH_BRICK, "Tungku batu & bata gosong (11A, api + percikan)"),
        ((122, 118, 114), "Dais basal oktagonal (slot Enhance Anvil 11B)"),
        (BRONZE, "Borin — NPCAnchor (+1.15, -0.75) [mode=enhance]"),
        ((255, 206, 86), "L1–L3: Maks 3 OmniLight3D tanpa bayangan"),
        (FLOOR_FILL, "Lantai flagstone ~0.44–0.56 m, nat tipis lembut"),
    ]
    ly = 170
    for rgb, txt in items:
        draw.rectangle([pn + 20, ly, pn + 48, ly + 17], fill=rgb, outline=INK, width=1)
        draw.text((pn + 58, ly + 1), txt, fill=INK, font=f_sm)
        ly += 28

    draw.line([(pn + 20, ly + 8), (W - 52, ly + 8)], fill=INK, width=1)
    draw.text((pn + 20, ly + 20), "PROP UNIK 11B (0% REUSE)", fill=INK, font=f_h)
    props = [
        "- borin_blacksmith.png (celemek kulit, palu)",
        "- Landasan enhance khusus berukir rune",
        "- Landasan kerja luar & dalam, bak celup air",
        "- Bellows besar, batu asah, dinding perkakas",
        "- Tumpukan ingot, arang, tong air, papan nama",
    ]
    py_t = ly + 50
    for pr in props:
        draw.text((pn + 24, py_t), pr, fill=INK, font=f_sm)
        py_t += 24

    draw.line([(pn + 20, py_t + 10), (W - 52, py_t + 10)], fill=INK, width=1)
    draw.text((pn + 20, py_t + 22), "CHECKLIST WAJIB TAHAP 11A", fill=INK, font=f_h)
    checks = [
        "[OK] Tanpa biru, gading, atau burgundi",
        "[OK] Puncak 5.22 m < library (5.62 m)",
        "[OK] Dutch door ek + lentera netral-hangat",
        "[OK] Label seragam y=2.95, z=-0.18",
        "[OK] Tanpa tangga, karpet & debug marker",
        "[OK] Enhance modal Borin tetap berfungsi",
    ]
    cy_c = py_t + 52
    for ch in checks:
        draw.text((pn + 24, cy_c), ch, fill=GREEN_OK, font=load_font(12, True))
        cy_c += 24

    out = OUT_DIR / "blacksmith_floorplan_diagram.png"
    img.save(out, "PNG")
    img.save(ART_DIR / "blacksmith_floorplan_diagram.png", "PNG")
    print(f"Saved: {out}")


if __name__ == "__main__":
    build_front_elevation()
    build_floorplan()
