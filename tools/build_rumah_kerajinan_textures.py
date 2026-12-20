import math
import pathlib
import random
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

STYLE_SHEET = pathlib.Path("assets/buildings/style_sheet/style_sheet_nocturne_hd2d.png")
TEX_DIR = pathlib.Path("assets/buildings/textures")
PROP_DIR = pathlib.Path("assets/buildings/props")
PREVIEW_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\rumah_kerajinan_textures_3x3.png"
)
SIZE = 64


def overlap_crossfade_tile(sheet: np.ndarray, y0: int, y1: int, x0: int, x1: int, blend_px: int = 5) -> np.ndarray:
    h = y1 - y0
    w = x1 - x0
    core = sheet[y0:y1, x0:x1].astype(np.float32).copy()

    bx = min(blend_px, w // 5)
    right_ext = sheet[y0:y1, x1 : min(sheet.shape[1], x1 + bx)].astype(np.float32)
    if right_ext.shape[1] == bx and bx > 0:
        for i in range(bx):
            t = 1.0 - (i / float(bx))
            core[:, i, :] = core[:, i, :] * (1.0 - 0.78 * t) + right_ext[:, i, :] * (0.78 * t)

    by = min(blend_px, h // 5)
    bottom_ext = sheet[y1 : min(sheet.shape[0], y1 + by), x0:x1].astype(np.float32)
    if bottom_ext.shape[0] == by and by > 0:
        for i in range(by):
            t = 1.0 - (i / float(by))
            core[i, :, :] = core[i, :, :] * (1.0 - 0.78 * t) + bottom_ext[i, :, :] * (0.78 * t)

    return np.clip(np.round(core), 0, 255).astype(np.uint8)


def quantize_crisp(img: Image.Image, n_colors: int = 24) -> Image.Image:
    pal = img.convert("RGB").quantize(colors=n_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    return pal.convert("RGBA")


def build_roof_clay_terracotta(sheet: np.ndarray) -> Image.Image:
    """Dense 32 px/m red-brown clay barrel tiles extracted from style sheet Row 2 Col 3."""
    # Exact periodic crop covering 4 clay barrel columns (dx=120) x 3 tile courses (dy=115)
    unit = overlap_crossfade_tile(sheet, 498, 613, 606, 726, blend_px=6)
    u_img = Image.fromarray(unit, mode="RGB")

    # Pack 2x2 units -> 8 barrel columns x 6 courses inside 64x64 (each tile ~8x10 px = ~25x30 cm at 32 px/m!)
    canvas = Image.new("RGB", (unit.shape[1] * 2, unit.shape[0] * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * unit.shape[1], gy * unit.shape[0]))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.65, percent=115, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.12)
    im = ImageEnhance.Brightness(im).enhance(0.90)

    # Subtle per-block weathering variance across tiles so 3x3 tiling looks handcrafted
    arr = np.array(im, dtype=np.int16)
    rng = random.Random(3081)
    for gy in range(6):
        for gx in range(8):
            x0, x1 = gx * 8, (gx + 1) * 8
            y0, y1 = gy * (SIZE // 6), SIZE if gy == 5 else (gy + 1) * (SIZE // 6)
            shift = rng.randint(-9, 8)
            arr[y0:y1, x0:x1, 0] += shift
            arr[y0:y1, x0:x1, 1] += int(shift * 0.5)
            arr[y0:y1, x0:x1, 2] += int(shift * 0.4)

    res = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=24)


def build_wood_siding_vertical(sheet: np.ndarray) -> Image.Image:
    """Seamless vertical dark oak board siding derived from Row 1 Col 5."""
    horiz = overlap_crossfade_tile(sheet, 337, 431, 958, 1042, blend_px=5)
    vert = np.rot90(horiz, k=1)  # vertical planks (~4 boards wide)
    v_img = Image.fromarray(vert, mode="RGB")

    # Tile 2 columns horizontally so 64x64 has 8 crisp vertical workshop planks (~25 cm wide at 32 px/m)
    double_w = Image.new("RGB", (v_img.width * 2, v_img.height))
    double_w.paste(v_img, (0, 0))
    double_w.paste(v_img, (v_img.width, 0))

    im = double_w.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.70, percent=108, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.10)
    im = ImageEnhance.Brightness(im).enhance(0.86)

    arr = np.array(im, dtype=np.int16)
    rng = random.Random(7124)
    for b in range(8):
        bx0 = b * 8
        shift = rng.randint(-8, 7)
        arr[:, bx0 : bx0 + 8, :] += shift
        # Subtle iron nail pair near middle horizontal joint
        ny = (18 + b * 23) % SIZE
        arr[ny : min(SIZE, ny + 2), bx0 + 2, :] -= 18
        arr[ny : min(SIZE, ny + 2), bx0 + 6, :] -= 18

    res = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=22)


def build_wood_floor_workshop(sheet: np.ndarray) -> Image.Image:
    """Dark matte weathered workshop plank floor derived from Row 1 Col 4."""
    unit = overlap_crossfade_tile(sheet, 314, 429, 812, 908, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")

    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.65, percent=105, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.14)
    im = ImageEnhance.Brightness(im).enhance(0.46)
    return quantize_crisp(im, n_colors=22)


def build_carpet_artisan_crimson(sheet: np.ndarray) -> Image.Image:
    """Matte woven crimson & gold rug directly from Row 2 Col 6 (zero glare)."""
    crop = sheet[494:646, 1150:1302]
    im = Image.fromarray(crop, mode="RGB").resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.70, percent=105, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.06)
    im = ImageEnhance.Brightness(im).enhance(0.76)
    return quantize_crisp(im, n_colors=24)


def _paint_organic_flame_frame(
    frame_idx: int,
    width: int,
    height: int,
    layer_kind: str,
) -> Image.Image:
    """
    Paint one organic, non-triangular curving pixel-art flame tongue frame.
    Uses curved S-wave centers, bulbous ember base, narrow licking tendrils, and detached rising sparks.
    """
    img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    px = img.load()
    phase = (frame_idx / 4.0) * math.tau

    if layer_kind == "outer":
        pal = [
            (138, 22, 14, 255),  # edge dark crimson
            (196, 44, 16, 255),  # mid red-orange
            (234, 82, 22, 255),  # inner bright red-orange
        ]
        # Bulbous licking tongues with curved spines + separated wisps
        tongues = [
            (width * 0.50, 0.90, width * 0.36, 0.55, 0.0, 2.2),
            (width * 0.28, 0.72, width * 0.22, 0.65, 1.4, 1.8),
            (width * 0.72, 0.75, width * 0.22, 0.70, 3.1, -1.8),
            (width * 0.42, 0.80, width * 0.16, 0.85, 4.6, 1.4),
        ]
    elif layer_kind == "mid":
        pal = [
            (218, 72, 18, 255),  # burnt orange edge
            (248, 124, 28, 255), # bright orange
            (255, 168, 44, 255), # amber inner
        ]
        tongues = [
            (width * 0.50, 0.78, width * 0.27, 0.72, 1.0, -2.0),
            (width * 0.34, 0.62, width * 0.16, 0.80, 2.6, 1.6),
            (width * 0.66, 0.64, width * 0.16, 0.75, 4.1, -1.5),
        ]
    else:  # core
        pal = [
            (252, 160, 36, 255), # deep gold edge
            (255, 212, 76, 255), # warm yellow
            (255, 242, 160, 255),# white-gold heart
        ]
        tongues = [
            (width * 0.50, 0.54, width * 0.19, 0.78, 2.1, 1.5),
            (width * 0.39, 0.44, width * 0.11, 0.88, 0.7, -1.2),
            (width * 0.61, 0.46, width * 0.11, 0.85, 3.9, 1.2),
        ]

    field = np.zeros((height, width), dtype=np.float32)
    base_y = height - 2.5

    for y in range(height):
        # t_up: 0 at base_y -> 1 near top
        t_up = max(0.0, (base_y - y) / float(max(1, height - 3)))
        if y > height - 2:
            continue
        for x in range(width):
            val = 0.0
            for cx, h_frac, half_w, freq, ph_off, amp in tongues:
                # Curved flame spine bends organically with sin along height
                spine_x = cx + math.sin(t_up * 4.4 + phase + ph_off) * amp + math.cos(t_up * 2.1 - phase) * (amp * 0.55)
                h_mod = h_frac * (0.90 + 0.11 * math.sin(phase + ph_off))
                if t_up > h_mod:
                    continue
                norm_h = t_up / h_mod
                # Bulbous base swelling around norm_h ~ 0.18, tapering smoothly into curved tip (NOT linear triangle!)
                envelope = math.sin(math.pi * (0.10 + 0.88 * norm_h)) * (1.0 - norm_h * 0.48)
                cur_w = max(0.8, half_w * envelope)
                dx = abs(x - spine_x)
                if dx < cur_w:
                    contrib = 1.0 - (dx / cur_w) ** 1.75
                    val = max(val, contrib * (1.08 - norm_h * 0.42))
            field[y, x] = val

    for y in range(height):
        for x in range(width):
            v = field[y, x]
            if v >= 0.62:
                px[x, y] = pal[2]
            elif v >= 0.34:
                px[x, y] = pal[1]
            elif v >= 0.16:
                px[x, y] = pal[0]

    # Detached rising curly flame wisp / embers near top of tongues
    spark_specs = [
        (width * 0.38, 0.78, 0.2),
        (width * 0.62, 0.72, 2.3),
        (width * 0.50, 0.84, 4.1),
    ]
    for si, (sx_base, sy_frac, sp_ph) in enumerate(spark_specs):
        if layer_kind == "core" and si > 0:
            continue
        travel = ((frame_idx / 4.0) + si * 0.33) % 1.0
        sx = int(round(sx_base + math.sin(phase + sp_ph) * 2.5))
        sy = int(round(height * (1.0 - sy_frac) - travel * 6.0))
        if 1 <= sx < width - 1 and 1 <= sy < height - 4:
            col = pal[2] if layer_kind != "outer" else pal[1]
            px[sx, sy] = col
            if layer_kind == "outer" and sy + 1 < height - 3:
                px[sx, sy + 1] = pal[0]

    return img


def build_flame_sheets() -> dict[str, Image.Image]:
    outputs: dict[str, Image.Image] = {}
    fw, fh = 32, 32
    for kind, fname in [
        ("outer", "flame_organic_outer.png"),
        ("mid", "flame_organic_mid.png"),
        ("core", "flame_organic_core.png"),
    ]:
        strip = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
        for fi in range(4):
            frame = _paint_organic_flame_frame(fi, fw, fh, kind)
            strip.paste(frame, (fi * fw, 0))
        strip.save(PROP_DIR / fname, format="PNG")
        outputs[fname] = strip

    # Pixel-art glowing ember & ash charcoal bed (64x32 transparent)
    eb = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    px = eb.load()
    rng = random.Random(519)
    ash_dark = (34, 22, 20, 255)
    char_mid = (72, 24, 16, 255)
    ember_red = (188, 44, 16, 255)
    ember_org = (242, 108, 24, 255)
    ember_gold = (255, 194, 62, 255)
    for y in range(18, 31):
        for x in range(4, 60):
            dx = abs(x - 32) / 28.0
            dy = abs(y - 24) / 7.0
            if dx * dx + dy * dy <= 1.05:
                r = rng.random()
                core_bias = max(0.0, 1.0 - (dx * dx + dy * dy))
                if r < 0.24 * core_bias:
                    px[x, y] = ember_gold
                elif r < 0.56 * core_bias:
                    px[x, y] = ember_org
                elif r < 0.80 * core_bias + 0.15:
                    px[x, y] = ember_red
                elif r < 0.88:
                    px[x, y] = char_mid
                else:
                    px[x, y] = ash_dark
    eb.save(PROP_DIR / "flame_ember_bed.png", format="PNG")
    outputs["flame_ember_bed.png"] = eb
    return outputs


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    PROP_DIR.mkdir(parents=True, exist_ok=True)
    sheet = np.array(Image.open(STYLE_SHEET).convert("RGB"))

    tiles = {
        "roof_clay_terracotta.png": build_roof_clay_terracotta(sheet),
        "wood_siding_vertical.png": build_wood_siding_vertical(sheet),
        "wood_floor_workshop.png": build_wood_floor_workshop(sheet),
        "carpet_artisan_crimson.png": build_carpet_artisan_crimson(sheet),
    }
    for name, img in tiles.items():
        img.save(TEX_DIR / name, format="PNG")
        print("WROTE_TEX:", TEX_DIR / name, img.size)

    flames = build_flame_sheets()
    for name, img in flames.items():
        print("WROTE_FLAME:", PROP_DIR / name, img.size)

    # 3x3 seamless test preview + organic flame showcase
    prev = Image.new("RGBA", (SIZE * 9 + 64, SIZE * 3 + 120), (24, 24, 34, 255))
    seamless_names = ["roof_clay_terracotta.png", "wood_siding_vertical.png", "wood_floor_workshop.png"]
    for idx, nm in enumerate(seamless_names):
        tile = tiles[nm]
        ox = 16 + idx * (SIZE * 3 + 16)
        for gy in range(3):
            for gx in range(3):
                prev.paste(tile, (ox + gx * SIZE, 16 + gy * SIZE))

    # Composite flame strip preview along bottom
    y_fl = SIZE * 3 + 32
    for fi in range(4):
        fx = 32 + fi * 96
        comp = Image.new("RGBA", (64, 64), (18, 16, 24, 255))
        eb = flames["flame_ember_bed.png"].resize((64, 32), Image.Resampling.NEAREST)
        comp.paste(eb, (0, 32), eb)
        for fname in ["flame_organic_outer.png", "flame_organic_mid.png", "flame_organic_core.png"]:
            fr = flames[fname].crop((fi * 32, 0, (fi + 1) * 32, 32)).resize((64, 64), Image.Resampling.NEAREST)
            comp.paste(fr, (0, 0), fr)
        prev.paste(comp, (fx, y_fl))
    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
