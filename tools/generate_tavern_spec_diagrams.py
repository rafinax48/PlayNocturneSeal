"""Generate clean labeled wireframe/schematic diagrams for Tahap 12: tavern (The Moonlit Tankard).

Outputs (schematic line-and-box diagrams, NOT concept art):
- docs/diagrams/tavern_front_elevation_diagram.png
- docs/diagrams/tavern_floorplan_diagram.png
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


BG = (245, 243, 238)
GRID = (224, 220, 212)
INK = (34, 30, 28)
MUTED = (96, 90, 84)
RED_RULE = (164, 58, 42)
GREEN_OK = (44, 118, 76)
DIM_BLUE = (48, 86, 134)

PLASTER = (156, 142, 122)
OAK_DARK = (72, 54, 40)
OAK_DOOR = (132, 90, 56)
TEAL_MUTE = (68, 108, 100)
MOON_YEL = (232, 194, 92)
CEDAR_ROOF = (82, 64, 54)
STONE_WARM = (104, 96, 86)
FLOOR_FILL = (228, 222, 212)
WALK_OK = (236, 234, 226)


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

    draw.rectangle([0, 0, W, 80], fill=(232, 227, 219))
    draw.line([(0, 80), (W, 80)], fill=INK, width=2)
    draw.text((34, 15), "DIAGRAM TAMPAK DEPAN (FRONT ELEVATION) - THE MOONLIT TANKARD (tavern)", fill=INK, font=f_t)
    draw.text(
        (34, 50),
        "Skematik teknis garis & kotak (bukan konsep)  |  Skala: 100 px = 1.00 m  |  Kavling: 5.80 m (L) x 4.40 m (D)  |  Puncak 5.28 m < 5.62 m (library)",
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

    # Tall smoking brick/stone chimney (east slope x = +1.78..+2.52, crown 5.28 m)
    draw.rectangle([px(1.78), py(5.16), px(2.52), py(3.60)], fill=STONE_WARM, outline=INK, width=2)
    draw.rectangle([px(1.70), py(5.28), px(2.60), py(5.12)], fill=CEDAR_ROOF, outline=INK, width=2)

    # Ground floor (recessed beneath jetty, x = -2.70..+2.70, y = 0..2.22 m)
    draw.rectangle([px(-2.70), py(2.22), px(2.70), py(0.52)], fill=PLASTER, outline=INK, width=2)
    draw.rectangle([px(-2.70), py(0.52), px(2.70), py(0.0)], fill=STONE_WARM, outline=INK, width=2)

    # Small raised east timber terrace deck (x = +0.55..+2.72)
    draw.rectangle([px(0.55), py(0.14), px(2.72), py(0.0)], fill=OAK_DARK, outline=INK, width=2)
    draw.rectangle([px(0.62), py(0.82), px(2.68), py(0.74)], fill=OAK_DARK, outline=INK, width=1)
    for tx in (0.65, 1.65, 2.64):
        draw.rectangle([px(tx - 0.05), py(0.84), px(tx + 0.05), py(0.14)], fill=OAK_DARK, outline=INK, width=1)
    draw.text((px(0.88), py(0.45)), "Teras (Slot 12B)", fill=(242, 236, 224), font=f_sm)

    # Wide-plank oak double door w/ crescent-moon panes at x = -0.78 (1.36 x 1.82 m)
    draw.rectangle([px(-1.46), py(1.96), px(-0.10), py(0.14)], fill=OAK_DOOR, outline=INK, width=2)
    draw.line([(px(-0.78), py(1.96)), (px(-0.78), py(0.14))], fill=INK, width=2)
    # Crescent moon window glints on both door leaves
    for dx in (-1.12, -0.44):
        draw.ellipse([px(dx - 0.16), py(1.74), px(dx + 0.16), py(1.38)], fill=MOON_YEL, outline=OAK_DARK, width=2)
    draw.rectangle([px(-1.58), py(0.14), px(0.02), py(0.0)], fill=STONE_WARM, outline=INK, width=2)
    # Wall lantern left of door
    draw.rectangle([px(-1.74), py(1.76), px(-1.58), py(1.52)], fill=MOON_YEL, outline=INK, width=1)
    # Small ground floor west window w/ muted teal shutters
    draw.rectangle([px(-2.45), py(1.72), px(-1.95), py(1.12)], fill=MOON_YEL, outline=TEAL_MUTE, width=3)

    # Jettied overhanging 2nd floor (x = -2.86..+2.86, y = 2.22..3.76 m)
    draw.rectangle([px(-2.86), py(3.76), px(2.86), py(2.22)], fill=PLASTER, outline=INK, width=2)
    draw.rectangle([px(-2.88), py(2.34), px(2.88), py(2.16)], fill=OAK_DARK, outline=INK, width=2)  # bressummer beam
    for bx in (-2.55, -1.55, -0.55, 0.55, 1.55, 2.55):
        draw.polygon([(px(bx - 0.08), py(2.16)), (px(bx + 0.08), py(2.16)), (px(bx + 0.04), py(1.88)), (px(bx - 0.04), py(1.88))], fill=OAK_DARK, outline=INK)
    # Asymmetric half-timber studs & braces
    for sx in (-2.82, -1.42, -0.10, 1.32, 2.82):
        draw.line([(px(sx), py(3.76)), (px(sx), py(2.34))], fill=OAK_DARK, width=4)
    draw.line([(px(-2.82), py(3.74)), (px(-2.22), py(3.15))], fill=OAK_DARK, width=3)
    draw.line([(px(1.32), py(2.36)), (px(2.10), py(3.10))], fill=OAK_DARK, width=3)

    # 3 upper windows w/ muted teal-green shutters (asymmetric, clear of label!)
    for wx, ww, lit in [(-2.08, 0.66, True), (0.60, 0.92, True), (2.06, 0.64, False)]:
        fill_w = MOON_YEL if lit else (120, 114, 96)
        draw.rectangle([px(wx - ww * 0.5 - 0.16), py(3.42), px(wx - ww * 0.5), py(2.64)], fill=TEAL_MUTE, outline=INK, width=1)
        draw.rectangle([px(wx + ww * 0.5), py(3.42), px(wx + ww * 0.5 + 0.16), py(2.64)], fill=TEAL_MUTE, outline=INK, width=1)
        draw.rectangle([px(wx - ww * 0.5), py(3.42), px(wx + ww * 0.5), py(2.64)], fill=fill_w, outline=OAK_DARK, width=2)

    # Large hanging sign wrought-iron bracket on west jetty corner (slot for 12B Tankard+Moon sign)
    draw.line([(px(-2.86), py(2.88)), (px(-3.26), py(2.88))], fill=INK, width=3)
    draw_dashed_rect(draw, (px(-3.24), py(2.82), px(-2.72), py(2.14)), MOON_YEL, width=2, dash=6)

    # Steep large gable roof (y = 3.74..4.95 m)
    draw.polygon([(px(-3.00), py(3.74)), (px(0.0), py(4.95)), (px(3.00), py(3.74))], fill=CEDAR_ROOF, outline=INK)
    draw.line([(px(-3.00), py(3.74)), (px(0.0), py(4.95)), (px(3.00), py(3.74))], fill=OAK_DARK, width=4)
    # Gable attic half-timber triangle + crescent louver
    draw.polygon([(px(-2.40), py(3.76)), (px(0.0), py(4.70)), (px(2.40), py(3.76))], fill=PLASTER, outline=OAK_DARK)
    draw.ellipse([px(-0.24), py(4.42), px(0.24), py(3.98)], fill=TEAL_MUTE, outline=OAK_DARK, width=2)

    # UNIFORM LABEL POSITION (y = 2.86 m, x = -0.78 — raised cleanly above door lintel, clear of sign/windows/chimney!)
    ly = py(2.86)
    draw.rectangle([px(-1.58), ly - 13, px(0.02), ly + 13], fill=(255, 250, 236), outline=TEAL_MUTE, width=2)
    lbl = "Label Pintu (y = 2.86 m)"
    tb = draw.textbbox((0, 0), lbl, font=f_sm)
    draw.text((px(-0.78) - (tb[2] - tb[0]) // 2, ly - (tb[3] - tb[1]) // 2 - 1), lbl, fill=INK, font=f_sm)

    # Dimensions
    draw_dim_h(draw, px(-2.70), px(2.70), by + 34, "Dasar 5.40 m (Lantai 2 Jetty 5.72 m)", f_dim, ext_from_y=by)
    draw_dim_h(draw, px(-2.90), px(2.90), by + 76, "Kavling Maks = 5.80 m", f_dim, color=RED_RULE, ext_from_y=by)

    draw_dim_v(draw, py(5.28), py(0.0), px(3.22), "5.28 m", f_dim, color=GREEN_OK, side="right", text_y_override=py(2.85))
    draw.text((px(3.32), py(2.50)), "(< 5.62 m)", fill=GREEN_OK, font=f_sm)
    draw_dim_v(draw, py(4.95), py(0.0), px(-3.36), "Atap 4.95 m", f_dim, side="left", text_y_override=py(3.55))
    draw_dim_v(draw, py(2.22), py(0.0), px(-3.36), "Jetty 2.22 m", f_sm, side="left", text_y_override=py(1.15))

    pn = 975
    draw.rectangle([pn, 110, W - 32, H - 34], fill=(239, 235, 228), outline=INK, width=2)
    draw.text((pn + 20, 126), "SPESIFIKASI EKSTERIOR (tavern)", fill=INK, font=f_h)
    draw.line([(pn + 20, 152), (W - 52, 152)], fill=INK, width=1)
    rows = [
        ("Kavling", "5.80 m (L) x 4.40 m (D) | x = -20.6"),
        ("Tinggi Puncak", "5.28 m (cerobong) < 5.62 m [OK]"),
        ("Siluet", "2 lantai jetty + pelana + teras"),
        ("Atap", "Sirap cedar gelap tua (#4A3A30)"),
        ("Pintu", "Ganda ek hangat + kaca bulan sabit"),
        ("DoorAnchor", "(-0.78, 0.14, 0.42)"),
        ("ReturnAnchor", "(-0.78, 0.0, 2.05)"),
        ("Label Pintu", "y = 2.86 m, z = -0.15 (seragam!)"),
        ("Lampu Eksterior", "Maks 2 OmniLight3D tanpa bayangan"),
    ]
    ry = 170
    for k, v in rows:
        draw.text((pn + 20, ry), f"{k}:", fill=INK, font=load_font(12, True))
        draw.text((pn + 148, ry), v, fill=(52, 50, 48), font=load_font(12))
        ry += 29

    draw.line([(pn + 20, ry + 10), (W - 52, ry + 10)], fill=INK, width=1)
    draw.text((pn + 20, ry + 22), "PALET MOONLIT TANKARD (UNIK)", fill=INK, font=f_h)
    sw = [
        ("#8A7C6A", "Plester kusam hangat (no silau)", (138, 124, 106)),
        ("#3D2E22", "Balok ek gelap (half-timber)", (61, 46, 34)),
        ("#7B5434", "Pintu ganda ek cokelat hangat", (123, 84, 52)),
        ("#3E625C", "Kusen & shutter hijau-teal kusam", (62, 98, 92)),
        ("#E6C25A", "Aksen kuning bulan (kaca/lentera)", (230, 194, 90)),
        ("#4A3A30", "Atap sirap cedar gelap tua", (74, 58, 48)),
    ]
    sy = ry + 56
    for hx, desc, rgb in sw:
        draw.rectangle([pn + 20, sy, pn + 54, sy + 20], fill=rgb, outline=INK, width=1)
        draw.text((pn + 64, sy + 2), f"{hx}  -  {desc}", fill=INK, font=load_font(12))
        sy += 32

    out = OUT_DIR / "tavern_front_elevation_diagram.png"
    img.save(out, "PNG")
    img.save(ART_DIR / "tavern_front_elevation_diagram.png", "PNG")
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

    draw.rectangle([0, 0, W, 80], fill=(232, 227, 219))
    draw.line([(0, 80), (W, 80)], fill=INK, width=2)
    draw.text((34, 15), "DIAGRAM DENAH INTERIOR (FLOORPLAN) - THE MOONLIT TANKARD (tavern)", fill=INK, font=f_t)
    draw.text(
        (34, 50),
        "Ruang non-persegi 5 zona (11.20 x 8.20 x 3.25 m)  |  Galeri Lt.2 SISI TIMUR (bukan belakang)  |  Lorong >= 1.60 m",
        fill=MUTED,
        font=f_sub,
    )

    S = 74.0
    cx = 515
    cz = 475

    def px(xm: float) -> int:
        return int(round(cx + xm * S))

    def pz(zm: float) -> int:
        return int(round(cz + zm * S))

    draw.rectangle([px(-5.60), pz(-4.10), px(5.60), pz(4.10)], fill=WALK_OK, outline=INK, width=4)
    for xm in range(-5, 6):
        draw.line([(px(xm), pz(-4.10)), (px(xm), pz(4.10))], fill=(214, 212, 206), width=1)
    for zm in range(-4, 5):
        draw.line([(px(-5.60), pz(zm)), (px(5.60), pz(zm))], fill=(214, 212, 206), width=1)

    # ZONA 1: L-shaped Bar Counter (NW)
    draw.rectangle([px(-5.50), pz(-4.00), px(-0.95), pz(-1.55)], fill=(212, 206, 198), outline=OAK_DARK, width=1)
    draw.rectangle([px(-4.70), pz(-1.82), px(-0.98), pz(-1.35)], fill=OAK_DARK, outline=INK, width=2)
    draw.rectangle([px(-1.42), pz(-3.25), px(-0.98), pz(-1.35)], fill=OAK_DARK, outline=INK, width=2)
    draw.text((px(-4.55), pz(-1.68)), "Z1: Konter Bar L", fill=(246, 238, 224), font=f_smb)
    # Bram behind L-bar
    draw.ellipse([px(-3.00), pz(-2.85), px(-2.40), pz(-2.25)], fill=OAK_DOOR, outline=INK, width=2)
    draw.text((px(-2.78), pz(-2.68)), "B", fill=(255, 255, 255), font=f_smb)
    draw.text((px(-3.75), pz(-3.35)), "Bram (-2.70, -2.55) [Dialogue]", fill=INK, font=f_smb)

    # ZONA 2: West Recessed Booths (3 structural wing walls)
    for bz in (0.45, 2.05, 3.65):
        draw.rectangle([px(-5.60), pz(bz - 0.14), px(-3.80), pz(bz + 0.14)], fill=TEAL_MUTE, outline=INK, width=2)
    draw_dashed_rect(draw, (px(-5.38), pz(0.68), px(-3.98), pz(1.82)), MUTED, width=2, dash=6)
    draw_dashed_rect(draw, (px(-5.38), pz(2.28), px(-3.98), pz(3.42)), MUTED, width=2, dash=6)
    draw.text((px(-5.26), pz(1.14)), "Z2: Bilik 1", fill=INK, font=f_sm)
    draw.text((px(-5.26), pz(2.74)), "Z2: Bilik 2", fill=INK, font=f_sm)

    # ZONA 3: Raised Bard Stage + Stone Inglenook Fireplace (N-Center)
    draw.rectangle([px(-0.20), pz(-4.00), px(2.65), pz(-1.55)], fill=(208, 192, 166), outline=OAK_DARK, width=2)
    draw.rectangle([px(0.10), pz(-4.05), px(1.90), pz(-3.18)], fill=STONE_WARM, outline=INK, width=2)
    draw.rectangle([px(0.50), pz(-3.82), px(1.50), pz(-3.26)], fill=(232, 132, 46), outline=INK, width=1)
    draw.text((px(0.05), pz(-1.90)), "Z3: Panggung + Perapian", fill=INK, font=f_smb)

    # ZONA 4: East Side Decorative 2nd Floor Gallery + Blocked Stairs (NOT rear wall!)
    draw.rectangle([px(3.75), pz(-4.00), px(5.55), pz(3.10)], fill=(198, 206, 202), outline=TEAL_MUTE, width=2)
    draw.text((px(3.92), pz(-2.85)), "Z4: Galeri Lt.2", fill=INK, font=f_smb)
    draw.text((px(3.92), pz(-2.55)), "(Sisi Timur,", fill=MUTED, font=f_sm)
    draw.text((px(3.92), pz(-2.30)), "2 Pintu Kamar)", fill=MUTED, font=f_sm)
    # Blocked staircase along East-South
    draw.rectangle([px(4.10), pz(0.25), px(5.45), pz(2.90)], fill=OAK_DARK, outline=RED_RULE, width=2)
    for sy in range(8):
        zz = 0.45 + sy * 0.30
        draw.line([(px(4.12), pz(zz)), (px(5.42), pz(zz))], fill=(180, 152, 118), width=1)
    draw.text((px(4.18), pz(3.05)), "Tangga Diblokir", fill=RED_RULE, font=f_sm)

    # ZONA 5: Central Dining + South Entry Draft Screen
    draw_dashed_rect(draw, (px(-1.95), pz(-0.20), px(2.25), pz(1.85)), MUTED, width=2, dash=8)
    draw.text((px(-1.20), pz(0.68)), "Z5: Area Makan Tengah (Slot 2 Meja 12B)", fill=MUTED, font=f_sm)
    draw.rectangle([px(1.45), pz(2.55), px(3.05), pz(2.82)], fill=OAK_DARK, outline=INK, width=2)
    draw.text((px(1.50), pz(2.92)), "Penyekat Pintu", fill=INK, font=f_sm)

    # 3 shadowless OmniLight3D markers
    for li, (lx, lz, dx, dz) in enumerate(
        [(1.00, -2.35, 0.22, -0.12), (-0.45, 0.45, 0.22, -0.12), (-3.25, 1.25, 0.22, -0.12)],
        start=1,
    ):
        draw.ellipse([px(lx - 0.14), pz(lz - 0.14), px(lx + 0.14), pz(lz + 0.14)], fill=MOON_YEL, outline=INK, width=2)
        draw.text((px(lx + dx), pz(lz + dz)), f"L{li}", fill=INK, font=f_smb)

    # South low cutaway wall + open exit
    draw.rectangle([px(-5.60), pz(3.96), px(-1.05), pz(4.14)], fill=STONE_WARM, outline=INK, width=2)
    draw.rectangle([px(1.05), pz(3.96), px(5.60), pz(4.14)], fill=STONE_WARM, outline=INK, width=2)
    draw.rectangle([px(-1.05), pz(3.96), px(1.05), pz(4.16)], fill=OAK_DOOR, outline=GREEN_OK, width=2)
    draw.text((px(-0.88), pz(4.24)), "PINTU KELUAR (2.10 m)", fill=GREEN_OK, font=f_smb)

    draw_dim_h(draw, px(-5.60), px(5.60), pz(-4.54), "Lebar Total = 11.20 m (5 Zona Terukur)", f_dim, text_offset=-18, ext_from_y=pz(-4.10))
    draw_dim_v(draw, pz(-4.10), pz(4.10), px(-6.08), "8.20 m", f_dim, side="left")

    pn = 1015
    draw.rectangle([pn, 110, W - 32, H - 34], fill=(239, 235, 228), outline=INK, width=2)
    draw.text((pn + 20, 126), "TARGET KEPADATAN & CEK 12A/12B", fill=INK, font=f_h)
    draw.line([(pn + 20, 152), (W - 52, 152)], fill=INK, width=1)
    items = [
        (OAK_DARK, "Z1: Bar L + Bram (target 6 prop 12B)"),
        (TEAL_MUTE, "Z2: 2 Bilik Barat (target 6 prop 12B)"),
        (STONE_WARM, "Z3: Panggung + Perapian (target 5 prop 12B)"),
        ((198, 206, 202), "Z4: Galeri Timur + Tangga Blokir (4 prop)"),
        (WALK_OK, "Z5: Area Makan + Penyekat (target 5 prop)"),
        (MOON_YEL, "L1-L3: Maks 3 OmniLight3D tanpa bayangan"),
    ]
    ly = 170
    for rgb, txt in items:
        draw.rectangle([pn + 20, ly, pn + 48, ly + 17], fill=rgb, outline=INK, width=1)
        draw.text((pn + 58, ly + 1), txt, fill=INK, font=f_sm)
        ly += 28

    draw.line([(pn + 20, ly + 8), (W - 52, ly + 8)], fill=INK, width=1)
    draw.text((pn + 20, ly + 20), "RENCANA TAHAP 12B (0% REUSE)", fill=INK, font=f_h)
    props = [
        "- innkeeper_bram.png (proporsi 1:1 Kuroha)",
        "- Papan nama besar Tankard + Bulan Sabit",
        "- Rak tong & botol bar, 3 kursi bar, nampan",
        "- 2 set bilik makan + 2 meja makan tengah",
        "- Bangku penyanyi + lute, kuali perapian",
        "- Meja buku tamu, tong bawah galeri, bagasi",
    ]
    py_t = ly + 50
    for pr in props:
        draw.text((pn + 24, py_t), pr, fill=INK, font=f_sm)
        py_t += 24

    draw.line([(pn + 20, py_t + 10), (W - 52, py_t + 10)], fill=INK, width=1)
    draw.text((pn + 20, py_t + 22), "CHECKLIST WAJIB TAHAP 12A", fill=INK, font=f_h)
    checks = [
        "[OK] Bentuk interior non-persegi (5 zona)",
        "[OK] Galeri Lt.2 SISI TIMUR (bukan library)",
        "[OK] Puncak 5.28 m < library (5.62 m)",
        "[OK] Pintu ganda ek hangat + bulan sabit",
        "[OK] Label seragam y=2.86, z=-0.15",
        "[OK] Dialog Bram (tavern_keeper) utuh",
    ]
    cy_c = py_t + 52
    for ch in checks:
        draw.text((pn + 24, cy_c), ch, fill=GREEN_OK, font=load_font(12, True))
        cy_c += 24

    out = OUT_DIR / "tavern_floorplan_diagram.png"
    img.save(out, "PNG")
    img.save(ART_DIR / "tavern_floorplan_diagram.png", "PNG")
    print(f"Saved: {out}")


if __name__ == "__main__":
    build_front_elevation()
    build_floorplan()
