"""Generate clean labeled wireframe/schematic diagrams for Tahap 9: library (Arsip Kerajaan).

Outputs (schematic line-and-box diagrams, NOT concept art):
- docs/diagrams/library_front_elevation_diagram.png
- docs/diagrams/library_floorplan_diagram.png
"""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "docs" / "diagrams"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def load_font(size: int, bold: bool = False) -> ImageFont.ImageFont:
    candidates = []
    if bold:
        candidates = [
            "C:/Windows/Fonts/segoeuib.ttf",
            "C:/Windows/Fonts/arialbd.ttf",
            "C:/Windows/Fonts/DejaVuSans-Bold.ttf",
        ]
    else:
        candidates = [
            "C:/Windows/Fonts/segoeui.ttf",
            "C:/Windows/Fonts/arial.ttf",
            "C:/Windows/Fonts/DejaVuSans.ttf",
        ]
    for path in candidates:
        p = Path(path)
        if p.exists():
            return ImageFont.truetype(str(p), size)
    return ImageFont.load_default()


BG = (248, 246, 240)
GRID = (228, 224, 214)
INK = (36, 38, 44)
MUTED = (102, 106, 118)
DIM_BLUE = (42, 92, 152)
RED_RULE = (176, 58, 46)
GREEN_OK = (40, 122, 82)
IVORY_FILL = (218, 210, 192)
IVORY_LIGHT = (232, 226, 210)
DOME_FILL = (92, 122, 126)
DOME_RIB = (138, 114, 78)
MAHOGANY = (118, 72, 48)
WINDOW_FILL = (238, 198, 122)
OAK_FILL = (122, 92, 70)
OAK_LIGHT = (164, 132, 102)
MEZZ_FILL = (214, 206, 194)
CARPET_FILL = (196, 202, 222)
WALK_FILL = (236, 244, 238)
LAMP_GREEN = (47, 125, 87)
NPC_BLUE = (54, 66, 102)
AMBER_MARK = (198, 126, 32)


def draw_dim_h(
    draw: ImageDraw.ImageDraw,
    x1: int,
    x2: int,
    y: int,
    label: str,
    font: ImageFont.ImageFont,
    color=DIM_BLUE,
    tick: int = 8,
    text_offset: int = -18,
    ext_from_y: int | None = None,
):
    if ext_from_y is not None:
        draw.line([(x1, ext_from_y), (x1, y + (tick if y > ext_from_y else -tick))], fill=(185, 196, 214), width=1)
        draw.line([(x2, ext_from_y), (x2, y + (tick if y > ext_from_y else -tick))], fill=(185, 196, 214), width=1)
    draw.line([(x1, y), (x2, y)], fill=color, width=2)
    draw.line([(x1, y - tick), (x1, y + tick)], fill=color, width=2)
    draw.line([(x2, y - tick), (x2, y + tick)], fill=color, width=2)
    # arrowheads
    draw.polygon([(x1, y), (x1 + 7, y - 4), (x1 + 7, y + 4)], fill=color)
    draw.polygon([(x2, y), (x2 - 7, y - 4), (x2 - 7, y + 4)], fill=color)
    bbox = draw.textbbox((0, 0), label, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    cx = (x1 + x2) // 2
    tx, ty = cx - tw // 2, y + text_offset
    draw.rectangle([tx - 4, ty - 2, tx + tw + 4, ty + th + 2], fill=BG)
    draw.text((tx, ty), label, fill=color, font=font)


def draw_dim_v(
    draw: ImageDraw.ImageDraw,
    y1: int,
    y2: int,
    x: int,
    label: str,
    font: ImageFont.ImageFont,
    color=DIM_BLUE,
    tick: int = 8,
    side: str = "right",
    ext_from_x: int | None = None,
    text_y_override: int | None = None,
):
    if ext_from_x is not None:
        draw.line([(ext_from_x, y1), (x + (tick if x > ext_from_x else -tick), y1)], fill=(185, 196, 214), width=1)
        draw.line([(ext_from_x, y2), (x + (tick if x > ext_from_x else -tick), y2)], fill=(185, 196, 214), width=1)
    draw.line([(x, y1), (x, y2)], fill=color, width=2)
    draw.line([(x - tick, y1), (x + tick, y1)], fill=color, width=2)
    draw.line([(x - tick, y2), (x + tick, y2)], fill=color, width=2)
    draw.polygon([(x, y1), (x - 4, y1 + 7), (x + 4, y1 + 7)], fill=color)
    draw.polygon([(x, y2), (x - 4, y2 - 7), (x + 4, y2 - 7)], fill=color)
    bbox = draw.textbbox((0, 0), label, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    cy = text_y_override if text_y_override is not None else (y1 + y2) // 2
    tx = x + 10 if side == "right" else x - tw - 10
    ty = cy - th // 2
    draw.rectangle([tx - 3, ty - 2, tx + tw + 3, ty + th + 2], fill=BG)
    draw.text((tx, ty), label, fill=color, font=font)


def draw_dashed_rect(draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], color, width: int = 2, dash: int = 10):
    x1, y1, x2, y2 = box
    for x in range(x1, x2, dash * 2):
        draw.line([(x, y1), (min(x + dash, x2), y1)], fill=color, width=width)
        draw.line([(x, y2), (min(x + dash, x2), y2)], fill=color, width=width)
    for y in range(y1, y2, dash * 2):
        draw.line([(x1, y), (x1, min(y + dash, y2))], fill=color, width=width)
        draw.line([(x2, y), (x2, min(y + dash, y2))], fill=color, width=width)


def build_front_elevation():
    W, H = 1400, 980
    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)

    f_title = load_font(26, bold=True)
    f_sub = load_font(15)
    f_h = load_font(16, bold=True)
    f_lbl = load_font(14)
    f_sm = load_font(12)
    f_dim = load_font(13, bold=True)

    # Header bar
    draw.rectangle([0, 0, W, 82], fill=(238, 234, 224))
    draw.line([(0, 82), (W, 82)], fill=INK, width=2)
    draw.text((34, 16), "DIAGRAM TAMPAK DEPAN (FRONT ELEVATION) — ARSIP KERAJAAN (library)", fill=INK, font=f_title)
    draw.text(
        (34, 52),
        "Skematik teknis garis & kotak (bukan gambar konsep)  |  Skala proporsional: 100 px = 1.00 m  |  Kavling: 5.80 m (L) x 4.40 m (D) x maks. 6.50 m (T)",
        fill=MUTED,
        font=f_sub,
    )

    # Coordinate mapping: 100 px per meter
    S = 100.0
    cx = 490
    base_y = 815  # y = 0.00 m (ground)

    def px(xm: float) -> int:
        return int(round(cx + xm * S))

    def py(ym: float) -> int:
        return int(round(base_y - ym * S))

    # Subtle 0.5m engineering grid in drawing area
    for xm_i in range(-30, 31, 5):
        x = px(xm_i / 10.0)
        draw.line([(x, py(6.9)), (x, py(-0.2))], fill=GRID, width=1)
    for ym_i in range(0, 71, 5):
        y = py(ym_i / 10.0)
        draw.line([(px(-3.2), y), (px(3.2), y)], fill=GRID, width=1)

    # Ground line
    draw.line([(px(-3.45), base_y), (px(3.45), base_y)], fill=INK, width=3)
    draw.text((px(-3.4), base_y + 6), "y = 0.00 m (Muka Tanah)", fill=MUTED, font=f_sm)

    # Lot envelope (dashed red)
    draw_dashed_rect(draw, (px(-2.90), py(6.50), px(2.90), py(0.0)), RED_RULE, width=2, dash=12)
    draw.rectangle([px(-2.90), py(6.82), px(-0.62), py(6.58)], fill=BG)
    draw.text((px(-2.88), py(6.79)), "BATAS KAVLING: L 5.80 | T maks 6.50 m", fill=RED_RULE, font=f_sm)

    # Drum (behind pediment)
    drum_box = [px(-1.38), py(4.86), px(1.38), py(4.22)]
    draw.rectangle(drum_box, fill=IVORY_LIGHT, outline=INK, width=2)
    for sx in [-0.95, -0.45, 0.0, 0.45, 0.95]:
        draw.rectangle([px(sx - 0.06), py(4.74), px(sx + 0.06), py(4.36)], fill=(120, 128, 138), outline=INK, width=1)

    # Dome (patina bronze): center at y = 4.86, half-height = 1.06 -> peak at 5.92 m
    dome_full = [px(-1.42), py(4.86 + 1.06), px(1.42), py(4.86 - 1.06)]
    draw.pieslice(dome_full, start=180, end=360, fill=DOME_FILL, outline=INK, width=2)
    # Brass ribs
    for frac in [-0.72, -0.36, 0.0, 0.36, 0.72]:
        rib_rx = max(2, int(abs(frac) * 1.42 * S))
        if frac == 0.0:
            draw.line([(px(0.0), py(4.86)), (px(0.0), py(5.92))], fill=DOME_RIB, width=2)
        else:
            rib_box = [px(0.0) - rib_rx, py(4.86 + 1.06), px(0.0) + rib_rx, py(4.86 - 1.06)]
            if frac < 0:
                draw.arc(rib_box, start=180, end=270, fill=DOME_RIB, width=2)
            else:
                draw.arc(rib_box, start=270, end=360, fill=DOME_RIB, width=2)
    draw.line([(px(-1.45), py(4.86)), (px(1.45), py(4.86))], fill=INK, width=3)

    # Cupola + finial (5.92..6.48 m)
    draw.rectangle([px(-0.34), py(6.18), px(0.34), py(5.92)], fill=IVORY_LIGHT, outline=INK, width=2)
    draw.polygon([(px(-0.40), py(6.18)), (px(0.0), py(6.36)), (px(0.40), py(6.18))], fill=DOME_FILL, outline=INK)
    draw.line([(px(0.0), py(6.36)), (px(0.0), py(6.48))], fill=DOME_RIB, width=3)
    draw.ellipse([px(-0.05), py(6.50), px(0.05), py(6.40)], fill=(200, 162, 74), outline=INK)

    # Main ivory stone body (y = 0.42..3.88, width = 5.24 m)
    draw.rectangle([px(-2.62), py(3.88), px(2.62), py(0.42)], fill=IVORY_FILL, outline=INK, width=2)

    # Plinth cheeks (gap at center 2.08 m: -1.04..+1.04)
    draw.rectangle([px(-2.72), py(0.42), px(-1.04), py(0.0)], fill=(182, 174, 158), outline=INK, width=2)
    draw.rectangle([px(1.04), py(0.42), px(2.72), py(0.0)], fill=(182, 174, 158), outline=INK, width=2)
    # Stairs (3 steps, 2.16 m wide, y = 0.12..0.42)
    draw.rectangle([px(-1.08), py(0.22), px(1.08), py(0.12)], fill=(206, 200, 186), outline=INK, width=1)
    draw.rectangle([px(-1.08), py(0.32), px(1.08), py(0.22)], fill=(214, 208, 194), outline=INK, width=1)
    draw.rectangle([px(-1.08), py(0.42), px(1.08), py(0.32)], fill=(224, 218, 204), outline=INK, width=1)
    # Sidewalk base hint
    draw.rectangle([px(-2.90), py(0.12), px(-1.08), py(0.0)], fill=(166, 160, 150), outline=INK, width=1)
    draw.rectangle([px(1.08), py(0.12), px(2.90), py(0.0)], fill=(166, 160, 150), outline=INK, width=1)

    # 2 Tall arched leaded windows at x = -1.54 and +1.54 (0.64 x 2.15 m, y = 1.08..3.23)
    for wx in [-1.54, 1.54]:
        w_half = 0.32
        # Arch top r = 0.32 -> y_center = 3.23 - 0.32 = 2.91
        draw.rectangle([px(wx - w_half), py(2.91), px(wx + w_half), py(1.08)], fill=WINDOW_FILL, outline=INK, width=2)
        draw.pieslice([px(wx - w_half), py(3.23), px(wx + w_half), py(2.59)], start=180, end=360, fill=WINDOW_FILL, outline=INK, width=2)
        # Mullions
        draw.line([(px(wx), py(3.21)), (px(wx), py(1.08))], fill=INK, width=1)
        for wy in [1.62, 2.22, 2.86]:
            draw.line([(px(wx - w_half), py(wy)), (px(wx + w_half), py(wy))], fill=INK, width=1)

    # Door assembly (BuildingStandards.build_standard_door_assembly)
    # Frame jambs: 0.15 m each side around 1.24 m leaf -> total 1.54 m
    draw.rectangle([px(-0.77), py(2.36), px(0.77), py(0.42)], fill=IVORY_LIGHT, outline=INK, width=2)
    # Double mahogany leaf: 1.24 x 1.82 m (y = 0.42..2.24)
    draw.rectangle([px(-0.62), py(2.24), px(0.62), py(0.42)], fill=MAHOGANY, outline=INK, width=2)
    draw.line([(px(0.0), py(2.24)), (px(0.0), py(0.42))], fill=INK, width=2)
    # Iron straps & handles
    for sy in [0.92, 1.72]:
        draw.line([(px(-0.56), py(sy)), (px(0.56), py(sy))], fill=(40, 38, 42), width=3)
    draw.ellipse([px(-0.18), py(1.36), px(-0.10), py(1.28)], outline=(200, 162, 74), width=2)
    draw.ellipse([px(0.10), py(1.36), px(0.18), py(1.28)], outline=(200, 162, 74), width=2)
    # Arched transom above door (y = 2.24..2.86)
    draw.pieslice([px(-0.62), py(2.86), px(0.62), py(1.62)], start=180, end=360, fill=WINDOW_FILL, outline=INK, width=2)
    draw.line([(px(0.0), py(2.86)), (px(0.0), py(2.24))], fill=INK, width=1)
    # 2 small flanking wall lanterns
    for lx in [-0.79, 0.79]:
        draw.rectangle([px(lx - 0.06), py(1.88), px(lx + 0.06), py(1.64)], fill=AMBER_MARK, outline=INK, width=1)

    # 4 Fluted pillars: d = 0.28 m, y = 0.42..3.88 at x = -2.14, -0.94, +0.94, +2.14
    pillar_xs = [-2.14, -0.94, 0.94, 2.14]
    for pcx in pillar_xs:
        draw.rectangle([px(pcx - 0.17), py(0.54), px(pcx + 0.17), py(0.42)], fill=IVORY_LIGHT, outline=INK, width=1)
        draw.rectangle([px(pcx - 0.14), py(3.76), px(pcx + 0.14), py(0.54)], fill=IVORY_LIGHT, outline=INK, width=2)
        for fl in [-0.07, 0.0, 0.07]:
            draw.line([(px(pcx + fl), py(3.72)), (px(pcx + fl), py(0.58))], fill=(166, 158, 142), width=1)
        draw.rectangle([px(pcx - 0.18), py(3.88), px(pcx + 0.18), py(3.76)], fill=IVORY_LIGHT, outline=INK, width=1)

    # Entablature & Frieze (y = 3.88..4.22, w = 5.48 m)
    draw.rectangle([px(-2.74), py(4.22), px(2.74), py(3.88)], fill=IVORY_LIGHT, outline=INK, width=2)
    draw.line([(px(-2.74), py(4.06)), (px(2.74), py(4.06))], fill=MUTED, width=1)

    # Pediment triangle (y = 4.22..4.92, base = 5.56 m)
    ped_pts = [(px(-2.78), py(4.22)), (px(0.0), py(4.92)), (px(2.78), py(4.22))]
    draw.polygon(ped_pts, fill=IVORY_FILL, outline=INK)
    draw.line(ped_pts + [ped_pts[0]], fill=INK, width=2)
    # Inner tympanum
    inner_pts = [(px(-2.12), py(4.28)), (px(0.0), py(4.78)), (px(2.12), py(4.28))]
    draw.line(inner_pts + [inner_pts[0]], fill=MUTED, width=1)
    # Emblem placeholder: open book icon in pediment
    draw.rectangle([px(-0.28), py(4.62), px(-0.02), py(4.36)], fill=(244, 240, 228), outline=INK, width=2)
    draw.rectangle([px(0.02), py(4.62), px(0.28), py(4.36)], fill=(244, 240, 228), outline=INK, width=2)
    draw.line([(px(0.0), py(4.62)), (px(0.0), py(4.36))], fill=(200, 162, 74), width=2)

    # Door label marker (y = 3.55 m — clear of door & pediment)
    ly = py(3.55)
    draw.rectangle([px(-0.88), ly - 13, px(0.88), ly + 13], fill=(255, 250, 232), outline=AMBER_MARK, width=2)
    lbl_txt = "Label Pintu (y = 3.55 m)"
    tb = draw.textbbox((0, 0), lbl_txt, font=f_sm)
    draw.text((px(0.0) - (tb[2] - tb[0]) // 2, ly - (tb[3] - tb[1]) // 2 - 1), lbl_txt, fill=(132, 78, 16), font=f_sm)

    # Horizontal Dimensions (below ground line)
    draw_dim_h(draw, px(-2.14), px(-0.94), base_y + 42, "1.20 m", f_dim, ext_from_y=py(0.42), text_offset=10)
    draw_dim_h(draw, px(-0.94), px(0.94), base_y + 42, "1.88 m (Bay Pintu)", f_dim, ext_from_y=py(0.42), text_offset=10)
    draw_dim_h(draw, px(0.94), px(2.14), base_y + 42, "1.20 m", f_dim, ext_from_y=py(0.42), text_offset=10)

    draw_dim_h(draw, px(-2.72), px(2.72), base_y + 88, "Plinth = 5.44 m  |  Pedimen = 5.56 m", f_dim, ext_from_y=base_y, text_offset=10)
    draw_dim_h(draw, px(-2.90), px(2.90), base_y + 130, "Kavling Maks = 5.80 m", f_dim, color=RED_RULE, ext_from_y=base_y, text_offset=10)

    # Vertical Dimensions (left side & right side of building)
    draw_dim_v(draw, py(0.42), py(0.0), px(-3.16), "0.42 m", f_dim, side="left", ext_from_x=px(-2.72))
    draw_dim_v(draw, py(3.88), py(0.42), px(-3.16), "3.46 m", f_dim, side="left", ext_from_x=px(-2.62))
    draw_dim_v(draw, py(4.22), py(3.88), px(-3.16), "0.34 m", f_dim, side="left", ext_from_x=px(-2.74))
    draw_dim_v(draw, py(6.48), py(0.0), px(-3.82), "6.48 m", f_dim, color=GREEN_OK, side="left", ext_from_x=px(-0.05))
    draw.text((px(-4.52), py(3.55)), "(<= 6.50 m)", fill=GREEN_OK, font=f_sm)

    draw_dim_v(draw, py(2.24), py(0.42), px(3.16), "Pintu 1.82 m", f_dim, side="right", ext_from_x=px(0.62), text_y_override=py(0.75))
    draw_dim_v(draw, py(3.23), py(1.08), px(3.62), "Jendela 2.15 m", f_dim, side="right", ext_from_x=px(1.86), text_y_override=py(2.18))
    draw_dim_v(draw, py(4.92), py(4.22), px(3.16), "Pedimen 0.70 m", f_dim, side="right", ext_from_x=px(2.78))
    draw_dim_v(draw, py(5.92), py(4.86), px(3.16), "Kubah 1.06 m", f_dim, side="right", ext_from_x=px(1.42))
    draw_dim_v(draw, py(6.48), py(5.92), px(3.16), "Kupola 0.56 m", f_dim, side="right", ext_from_x=px(0.34))

    # Right-side Specification Callout Box
    panel_x = 960
    draw.rectangle([panel_x, 118, W - 32, H - 36], fill=(242, 239, 231), outline=INK, width=2)
    draw.text((panel_x + 20, 134), "RINGKASAN UKURAN EKSTERIOR", fill=INK, font=f_h)
    draw.line([(panel_x + 20, 160), (W - 52, 160)], fill=INK, width=1)

    lines = [
        ("Kavling", "5.80 m (L) x 4.40 m (D) | maks 6.50 m"),
        ("Posisi Kota", "x = 13.4, z_front = -12.6, door_z = -11.8"),
        ("Tapak Z", "Plinth 3.96 m + tangga 0.90 m"),
        (" ", "(masuk ceruk 0.46 m -> total 4.40 m)"),
        ("Tinggi Total", "6.48 m (finial) <= 6.50 m [OK]"),
        ("Pilar Depan", "4 buah beralur (O 0.28 m, t = 3.26 m)"),
        ("Posisi X Pilar", "-2.14, -0.94, +0.94, +2.14 m"),
        ("Jarak Pilar", "1.20 m | 1.88 m | 1.20 m (c-to-c)"),
        ("Jendela Lengkung", "2 buah, 0.64 x 2.15 m (x = +/-1.54)"),
        ("Pintu Ganda", "1.24 x 1.82 m + transom 0.62 m"),
        ("Metode Pintu", "build_standard_door_assembly()"),
        ("Kusen Pintu", "0.15 m/sisi -> 1.54 m <= celah 1.60 m"),
        ("DoorAnchor", "(0.0, 0.42, 0.34)"),
        ("ReturnAnchor", "(0.0, 0.0, 2.05)"),
        ("Label Pintu", "y = 3.55 m, z = -0.10 (bebas pintu)"),
        ("Lambang", "Buku terbuka & gulungan di pedimen"),
        ("Lampu Eksterior", "Maks 2 OmniLight3D tanpa bayangan"),
        (" ", "+ 2 lentera LayeredOrganicFlame"),
    ]
    cy_txt = 178
    for k, v in lines:
        if k.strip():
            draw.text((panel_x + 20, cy_txt), f"{k}:", fill=INK, font=load_font(13, bold=True))
            draw.text((panel_x + 150, cy_txt), v, fill=(58, 62, 72), font=load_font(13))
        else:
            draw.text((panel_x + 150, cy_txt), v, fill=MUTED, font=load_font(12))
        cy_txt += 26

    # Color swatch mini legend inside panel
    draw.line([(panel_x + 20, cy_txt + 12), (W - 52, cy_txt + 12)], fill=INK, width=1)
    draw.text((panel_x + 20, cy_txt + 24), "PALET WARNA UTAMA", fill=INK, font=f_h)
    swatches = [
        ("#D4CBB8", "Batu gading", (212, 203, 184)),
        ("#DFD7C4", "Pilar & lis (tint 0.76)", (223, 215, 196)),
        ("#4A6468", "Kubah perunggu patina", (74, 100, 104)),
        ("#7C6648", "Rusuk kuningan tua", (124, 102, 72)),
        ("#5E3824", "Pintu mahoni ganda", (94, 56, 36)),
        ("#C8A24A", "Finial kuningan", (200, 162, 74)),
    ]
    sy = cy_txt + 56
    for hex_c, desc, rgb in swatches:
        draw.rectangle([panel_x + 20, sy, panel_x + 54, sy + 20], fill=rgb, outline=INK, width=1)
        draw.text((panel_x + 64, sy + 1), f"{hex_c}  —  {desc}", fill=INK, font=load_font(13))
        sy += 30

    out_path = OUT_DIR / "library_front_elevation_diagram.png"
    img.save(out_path, "PNG")
    print(f"Saved: {out_path}")


def build_floorplan():
    W, H = 1480, 960
    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)

    f_title = load_font(26, bold=True)
    f_sub = load_font(15)
    f_h = load_font(16, bold=True)
    f_sm = load_font(12)
    f_smb = load_font(12, bold=True)
    f_dim = load_font(13, bold=True)

    # Header
    draw.rectangle([0, 0, W, 82], fill=(238, 234, 224))
    draw.line([(0, 82), (W, 82)], fill=INK, width=2)
    draw.text((34, 16), "DIAGRAM DENAH INTERIOR (FLOORPLAN) — ARSIP KERAJAAN (library)", fill=INK, font=f_title)
    draw.text(
        (34, 52),
        "Aula 11.20 m (X) x 8.40 m (Z) x 3.45 m (Y)  |  Skala: 76 px = 1.00 m  |  Utara (-Z) di atas, kamera game di Selatan (+Z)",
        fill=MUTED,
        font=f_sub,
    )

    S = 76.0
    cx = 520
    cz = 490

    def px(xm: float) -> int:
        return int(round(cx + xm * S))

    def pz(zm: float) -> int:
        return int(round(cz + zm * S))

    # Room floor background (x = -5.60..+5.60, z = -4.20..+4.20)
    draw.rectangle([px(-5.60), pz(-4.20), px(5.60), pz(4.20)], fill=WALK_FILL, outline=INK, width=4)

    # 1 m grid
    for xm in range(-5, 6):
        draw.line([(px(xm), pz(-4.20)), (px(xm), pz(4.20))], fill=(214, 224, 216), width=1)
    for zm in range(-4, 5):
        draw.line([(px(-5.60), pz(zm)), (px(5.60), pz(zm))], fill=(214, 224, 216), width=1)

    # Decorative 2nd-floor mezzanine (rear ONLY: z = -4.20..-2.85, y = 2.18 m)
    draw.rectangle([px(-5.40), pz(-4.20), px(5.40), pz(-2.85)], fill=MEZZ_FILL, outline=(122, 108, 92), width=2)
    draw_dashed_rect(draw, (px(-5.40), pz(-4.20), px(5.40), pz(-2.85)), (120, 88, 56), width=2, dash=8)
    draw.text((px(-5.20), pz(-3.26)), "MEZZANINE DEKORATIF LT. 2 (y = 2.18 m, hanya di belakang z <= -2.85)", fill=(90, 68, 46), font=f_smb)

    # Non-walkable stair + blocker at NE corner, left of east shelf (x = +3.80..+4.92, z = -2.85..-1.95)
    draw.rectangle([px(3.80), pz(-2.85), px(4.92), pz(-1.95)], fill=(232, 198, 194), outline=RED_RULE, width=2)
    for st in range(5):
        sx = px(3.80 + st * 0.224)
        draw.line([(sx, pz(-2.85)), (sx, pz(-1.95))], fill=RED_RULE, width=1)
    draw.text((px(3.87), pz(-2.72)), "Tangga", fill=RED_RULE, font=f_smb)
    draw.text((px(3.87), pz(-2.50)), "BLOKIR", fill=RED_RULE, font=f_smb)
    draw.text((px(3.87), pz(-2.28)), "(y = 0)", fill=RED_RULE, font=f_sm)

    # Central carpet runner (visual orientation)
    draw.rectangle([px(-0.90), pz(-2.85), px(0.90), pz(3.95)], fill=CARPET_FILL, outline=(128, 138, 174), width=1)

    # 4 Rear bookshelves (lower h = 2.10 + upper h = 1.25 = 8 total units)
    rear_xs = [-4.05, -1.65, 1.65, 4.05]
    for rx in rear_xs:
        draw.rectangle([px(rx - 0.925), pz(-4.16), px(rx + 0.925), pz(-3.71)], fill=OAK_FILL, outline=INK, width=2)
        draw.text((px(rx - 0.72), pz(-4.04)), "Rak Bwh+Atas", fill=(250, 244, 232), font=f_sm)
    # Center rear plaque / emblem
    draw.rectangle([px(-0.55), pz(-4.18), px(0.55), pz(-3.98)], fill=(200, 162, 74), outline=INK, width=2)
    draw.text((px(-0.46), pz(-3.92)), "Lambang Buku", fill=INK, font=f_sm)

    # 2 West side bookshelves (h = 2.95 m, ending z = +1.05 <= +1.20)
    for rz in [-1.85, 0.15]:
        draw.rectangle([px(-5.49), pz(rz - 0.90), px(-5.01), pz(rz + 0.90)], fill=OAK_FILL, outline=INK, width=2)
        draw.text((px(-5.44), pz(rz - 0.22)), "Rak", fill=(250, 244, 232), font=f_sm)
        draw.text((px(-5.44), pz(rz + 0.02)), "2.95m", fill=(250, 244, 232), font=f_sm)

    # 2 East side bookshelves (h = 2.95 m, ending z = +1.05 <= +1.20)
    for rz in [-1.85, 0.15]:
        draw.rectangle([px(5.01), pz(rz - 0.90), px(5.49), pz(rz + 0.90)], fill=OAK_FILL, outline=INK, width=2)
        draw.text((px(5.06), pz(rz - 0.22)), "Rak", fill=(250, 244, 232), font=f_sm)
        draw.text((px(5.06), pz(rz + 0.02)), "2.95m", fill=(250, 244, 232), font=f_sm)

    # Visual front shelf limit line z = +1.20
    draw.line([(px(-5.60), pz(1.20)), (px(5.60), pz(1.20))], fill=AMBER_MARK, width=2)
    draw.rectangle([px(-5.48), pz(1.24), px(-2.60), pz(1.48)], fill=WALK_FILL)
    draw.text((px(-5.44), pz(1.27)), "Batas akhir rak depan (z <= +1.20)", fill=(156, 94, 18), font=f_sm)

    # Central long reading table: 4.40 x 1.18 m at (0.0, 0.0, +0.25)
    draw.rectangle([px(-2.20), pz(-0.34), px(2.20), pz(0.84)], fill=OAK_LIGHT, outline=INK, width=3)
    draw.text((px(-1.42), pz(0.42)), "MEJA BACA PANJANG (4.40 x 1.18 m)", fill=INK, font=f_smb)
    # 3 Green banker lamps (along north-center spine of table)
    for lx in [-1.45, 0.0, 1.45]:
        draw.ellipse([px(lx - 0.16), pz(-0.14), px(lx + 0.16), pz(0.18)], fill=LAMP_GREEN, outline=INK, width=2)
    # 4 Reading chairs (slightly askew)
    chairs = [(-1.20, -0.82), (1.15, -0.82), (-1.10, 1.32), (1.25, 1.32)]
    for chx, chz in chairs:
        draw.rectangle([px(chx - 0.28), pz(chz - 0.22), px(chx + 0.28), pz(chz + 0.22)], fill=(158, 128, 96), outline=INK, width=2)

    # Lectern (rear center focal point)
    draw.rectangle([px(-0.42), pz(-2.42), px(0.42), pz(-1.90)], fill=(142, 102, 62), outline=INK, width=2)
    draw.text((px(-0.36), pz(-2.26)), "Podium", fill=(250, 244, 232), font=f_sm)

    # Rolling ladders (2)
    draw.rectangle([px(-4.98), pz(-1.45), px(-4.64), pz(-0.65)], fill=(214, 176, 118), outline=INK, width=1)
    draw.text((px(-4.96), pz(-0.56)), "Tangga geser", fill=INK, font=f_sm)
    draw.rectangle([px(-2.15), pz(-3.70), px(-1.15), pz(-3.40)], fill=(214, 176, 118), outline=INK, width=1)

    # Globe (west rear)
    draw.ellipse([px(-3.65), pz(-2.10), px(-3.05), pz(-1.50)], fill=(116, 168, 172), outline=INK, width=2)
    draw.text((px(-3.72), pz(-1.42)), "Bola Dunia", fill=INK, font=f_sm)

    # Catalog cabinet & Scroll rack (east)
    draw.rectangle([px(3.95), pz(-1.45), px(4.65), pz(-0.75)], fill=(138, 106, 78), outline=INK, width=2)
    draw.text((px(3.96), pz(-0.68)), "Katalog", fill=INK, font=f_sm)
    draw.rectangle([px(4.05), pz(0.55), px(4.70), pz(1.30)], fill=(176, 152, 114), outline=INK, width=2)
    draw.text((px(3.86), pz(1.36)), "Rak Gulungan", fill=INK, font=f_sm)

    # Scattered book stacks (asymmetric)
    for bx, bz, lbl in [(-4.15, 2.35, "Tumpukan Buku"), (3.75, 2.65, "Peti & Buku")]:
        draw.rectangle([px(bx - 0.42), pz(bz - 0.30), px(bx + 0.42), pz(bz + 0.30)], fill=(172, 146, 118), outline=INK, width=2)
        draw.text((px(bx - 0.56), pz(bz + 0.36)), lbl, fill=INK, font=f_sm)

    # Aurelia NPC anchor (-1.85, +2.05) — cleanly clear of reading chair
    draw.ellipse([px(-2.15), pz(1.75), px(-1.55), pz(2.35)], fill=NPC_BLUE, outline=INK, width=2)
    draw.text((px(-1.93), pz(1.94)), "A", fill=(255, 255, 255), font=f_smb)
    draw.text((px(-2.85), pz(2.44)), "Aurelia (-1.85, +2.05)", fill=NPC_BLUE, font=f_smb)

    # 3 OmniLight3D markers (shadowless ceiling lights, zero overlap with props)
    for li, (lx, lz) in enumerate([(0.0, -2.62), (0.0, -0.58), (0.0, 2.65)], start=1):
        draw.ellipse([px(lx - 0.14), pz(lz - 0.14), px(lx + 0.14), pz(lz + 0.14)], fill=(255, 212, 86), outline=AMBER_MARK, width=2)
        draw.text((px(lx + 0.18), pz(lz - 0.14)), f"L{li}", fill=(156, 94, 18), font=f_smb)

    # South low cutaway wall (0.44 m) with open 2.00 m doorway
    draw.rectangle([px(-5.60), pz(4.06), px(-1.00), pz(4.24)], fill=(148, 142, 132), outline=INK, width=2)
    draw.rectangle([px(1.00), pz(4.06), px(5.60), pz(4.24)], fill=(148, 142, 132), outline=INK, width=2)
    draw.rectangle([px(-1.00), pz(4.06), px(1.00), pz(4.26)], fill=(242, 232, 200), outline=GREEN_OK, width=2)
    draw.text((px(-0.82), pz(4.32)), "PINTU KELUAR (2.00 m)", fill=GREEN_OK, font=f_smb)
    draw.ellipse([px(-0.10), pz(3.82), px(0.10), pz(4.02)], fill=GREEN_OK, outline=INK, width=1)
    draw.text((px(0.18), pz(3.72)), "ExitAnchor (0.0, +3.92)", fill=GREEN_OK, font=f_sm)

    # Low south wall note
    draw.text((px(-5.45), pz(4.32)), "Dinding selatan rendah (0.44 m — cutaway)", fill=MUTED, font=f_sm)

    # Outer dimension arrows
    draw_dim_h(draw, px(-5.60), px(5.60), pz(-4.68), "Lebar Aula = 11.20 m", f_dim, ext_from_y=pz(-4.20), text_offset=-18)
    draw_dim_v(draw, pz(-4.20), pz(4.20), px(-6.12), "8.40 m", f_dim, side="left", ext_from_x=px(-5.60))

    # Walkway clearance callouts (green)
    draw_dim_h(draw, px(-5.01), px(-2.20), pz(0.25), "2.81 m", f_dim, color=GREEN_OK, text_offset=-18)
    draw_dim_h(draw, px(2.20), px(5.01), pz(0.25), "2.81 m", f_dim, color=GREEN_OK, text_offset=-18)
    draw_dim_v(draw, pz(-2.85), pz(-0.85), px(2.55), "2.00 m", f_dim, color=GREEN_OK, side="right")
    draw_dim_v(draw, pz(1.54), pz(4.06), px(2.32), "2.52 m", f_dim, color=GREEN_OK, side="right")

    # Right-side legend & checklist panel
    panel_x = 1020
    draw.rectangle([panel_x, 118, W - 32, H - 36], fill=(242, 239, 231), outline=INK, width=2)
    draw.text((panel_x + 20, 134), "LEGENDA & SPESIFIKASI INTERIOR", fill=INK, font=f_h)
    draw.line([(panel_x + 20, 160), (W - 52, 160)], fill=INK, width=1)

    legend_items = [
        (OAK_FILL, "Rak buku ek gelap (12 unit: 4 bwh + 4 atas + 4 samping)"),
        (MEZZ_FILL, "Mezzanine dekoratif lt. 2 (z <= -2.85, y = 2.18 m)"),
        ((232, 198, 194), "Tangga blokir (add_nonwalkable_stair_blocker)"),
        (OAK_LIGHT, "Meja baca tengah (4.40 x 0.80 x 1.18 m)"),
        (LAMP_GREEN, "3 lampu baca kap hijau zamrud (non-omni per lampu)"),
        (NPC_BLUE, "Aurelia — NPCAnchor (-1.85, 0.0, +2.05)"),
        ((255, 212, 86), "L1–L3: Maks 3 OmniLight3D tanpa bayangan"),
        (WALK_FILL, "Jalur keliling (loop) — semua >= 1.50 m"),
    ]
    ly = 172
    for rgb, txt in legend_items:
        draw.rectangle([panel_x + 20, ly, panel_x + 48, ly + 17], fill=rgb, outline=INK, width=1)
        draw.text((panel_x + 58, ly + 1), txt, fill=INK, font=load_font(12))
        ly += 27

    draw.line([(panel_x + 20, ly + 6), (W - 52, ly + 6)], fill=INK, width=1)
    draw.text((panel_x + 20, ly + 16), "DAFTAR PROP (10 + 1 NPC)", fill=INK, font=f_h)
    props = [
        "1. sign_library_open_book (buku terbuka)",
        "2. prop_library_bookshelf_tall (12 rak)",
        "3. prop_library_rolling_ladder (2 tangga)",
        "4. prop_library_green_lamp (3 lampu meja)",
        "5. prop_library_globe (bola dunia)",
        "6. prop_library_catalog_cabinet (katalog)",
        "7. prop_library_scroll_rack (rak gulungan)",
        "8. prop_library_lectern (podium buku)",
        "9. prop_library_book_stacks (tumpukan/peti)",
        "10. prop_library_chair (4 kursi baca)",
        "11. librarian_aurelia (sprite khusus)",
    ]
    py_t = ly + 44
    for p in props:
        draw.text((panel_x + 24, py_t), p, fill=(48, 52, 60), font=load_font(12))
        py_t += 21

    draw.line([(panel_x + 20, py_t + 8), (W - 52, py_t + 8)], fill=INK, width=1)
    draw.text((panel_x + 20, py_t + 18), "CEK ATURAN KAMERA & KEAMANAN", fill=INK, font=f_h)
    checks = [
        "[OK] Dinding depan rendah (0.44 m), pintu 2.00 m",
        "[OK] Tidak ada rak tinggi di z > +1.05",
        "[OK] Mezzanine hanya di utara (tidak tutup pemain)",
        "[OK] Tangga lantai 2 diblokir di y = 0.0",
        "[OK] Lorong keliling 2.00–2.81 m (>= 1.50 m)",
        "[OK] Emission dinding/lantai = OFF, specular = 0.0",
        "[OK] Maks 3 OmniLight3D tanpa bayangan",
    ]
    cy_c = py_t + 46
    for ch in checks:
        draw.text((panel_x + 24, cy_c), ch, fill=GREEN_OK, font=load_font(12, bold=True))
        cy_c += 22

    out_path = OUT_DIR / "library_floorplan_diagram.png"
    img.save(out_path, "PNG")
    print(f"Saved: {out_path}")


if __name__ == "__main__":
    build_front_elevation()
    build_floorplan()
