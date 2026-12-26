import math
import pathlib
import random
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

STYLE_SHEET = pathlib.Path("assets/buildings/style_sheet/style_sheet_nocturne_hd2d.png")
TEX_DIR = pathlib.Path("assets/buildings/textures")
PROP_DIR = pathlib.Path("assets/buildings/props")
TEST_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\pondok_botani_textures_3x3.png"
)
SIZE = 64


def overlap_crossfade_tile(sheet: np.ndarray, y0: int, y1: int, x0: int, x1: int, blend_px: int = 6) -> np.ndarray:
    h = y1 - y0
    w = x1 - x0
    core = sheet[y0:y1, x0:x1].astype(np.float32).copy()

    bx = min(blend_px, w // 5)
    right_ext = sheet[y0:y1, x1 : min(sheet.shape[1], x1 + bx)].astype(np.float32)
    if right_ext.shape[1] == bx:
        for i in range(bx):
            t = 1.0 - (i / float(bx))
            core[:, i, :] = core[:, i, :] * (1.0 - 0.8 * t) + right_ext[:, i, :] * (0.8 * t)

    by = min(blend_px, h // 5)
    bottom_ext = sheet[y1 : min(sheet.shape[0], y1 + by), x0:x1].astype(np.float32)
    if bottom_ext.shape[0] == by:
        for i in range(by):
            t = 1.0 - (i / float(by))
            core[i, :, :] = core[i, :, :] * (1.0 - 0.8 * t) + bottom_ext[i, :, :] * (0.8 * t)

    return np.clip(np.round(core), 0, 255).astype(np.uint8)


def quantize_crisp(img: Image.Image, n_colors: int = 24) -> Image.Image:
    pal = img.convert("RGB").quantize(colors=n_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    return pal.convert("RGBA")


def build_roof_wood_mossy(sheet: np.ndarray) -> Image.Image:
    # Wood shingles from style sheet Row 2 Col 1 (y=494..594, x=298..393)
    patch = overlap_crossfade_tile(sheet, 494, 594, 298, 393, blend_px=5)
    im = Image.fromarray(patch, mode="RGB").resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.75, percent=110, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.10)
    im = ImageEnhance.Brightness(im).enhance(0.92)

    arr = np.array(im.convert("RGBA"))
    rng = random.Random(2026)
    moss_dark = (54, 78, 46, 255)
    moss_mid = (76, 106, 62, 255)
    moss_hi = (98, 128, 74, 255)

    # Organic 2x2 / 3x3 moss tufts settling naturally along wood shingle laps
    clusters = [(10, 16), (42, 12), (24, 34), (50, 44), (14, 52), (34, 58)]
    moss_tuft = (64, 96, 54, 255)
    for cx, cy in clusters:
        for _ in range(10):
            bx = (cx + rng.randint(-4, 4)) % SIZE
            by = (cy + rng.randint(-3, 3)) % SIZE
            for dy in (0, 1):
                for dx in (0, 1):
                    px_x = (bx + dx) % SIZE
                    px_y = (by + dy) % SIZE
                    r = rng.random()
                    arr[px_y, px_x] = moss_dark if r < 0.35 else (moss_tuft if r < 0.72 else (moss_mid if r < 0.90 else moss_hi))
    return quantize_crisp(Image.fromarray(arr, mode="RGBA"), n_colors=26)


def build_floor_cobble_mossy(sheet: np.ndarray) -> Image.Image:
    # Darker, varied 128x128 seamless mossy stone floor directly from style sheet Row 1 Col 2 (zero quadrant seams)
    patch = overlap_crossfade_tile(sheet, 337, 451, 466, 553, blend_px=10)
    mosaic = Image.fromarray(patch, mode="RGB").resize((SIZE * 2, SIZE * 2), Image.Resampling.LANCZOS)
    mosaic = mosaic.filter(ImageFilter.UnsharpMask(radius=0.75, percent=110, threshold=2))

    # Darken significantly toward moody charcoal-slate & inject localized moss/stone color shifts
    mosaic = ImageEnhance.Contrast(mosaic).enhance(1.18)
    mosaic = ImageEnhance.Brightness(mosaic).enhance(0.56)
    arr = np.array(mosaic.convert("RGBA"), dtype=np.int16)

    rng = random.Random(4211)
    # Apply subtle mottled stone stain & organic moss patches across the 128x128 tile
    for _ in range(28):
        cx = rng.randrange(SIZE * 2)
        cy = rng.randrange(SIZE * 2)
        rad = rng.randint(6, 13)
        mode = rng.choice(["warm", "cool", "dark", "moss"])
        for dy in range(-rad, rad + 1):
            for dx in range(-rad, rad + 1):
                if dx * dx + dy * dy > rad * rad:
                    continue
                px_x = (cx + dx) % (SIZE * 2)
                px_y = (cy + dy) % (SIZE * 2)
                luma = (arr[px_y, px_x, 0] + arr[px_y, px_x, 1] + arr[px_y, px_x, 2]) // 3
                if mode == "moss" and luma < 72 and rng.random() < 0.42:
                    arr[px_y, px_x, 0] = max(24, arr[px_y, px_x, 0] - 8)
                    arr[px_y, px_x, 1] = min(98, arr[px_y, px_x, 1] + 14)
                    arr[px_y, px_x, 2] = max(24, arr[px_y, px_x, 2] - 10)
                elif mode == "warm":
                    arr[px_y, px_x, 0] += 5
                    arr[px_y, px_x, 2] -= 5
                elif mode == "cool":
                    arr[px_y, px_x, 0] -= 5
                    arr[px_y, px_x, 2] += 7
                elif mode == "dark":
                    arr[px_y, px_x, :3] -= 8

    res = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")
    return quantize_crisp(res, n_colors=28)


def build_mat_rush_woven() -> Image.Image:
    # Matte braided straw/rush doormat (64x64) in dark earth-brown tones (zero bright glow)
    im = Image.new("RGBA", (SIZE, SIZE), (62, 46, 31, 255))
    px = im.load()
    border_dark = (36, 25, 17, 255)
    trim = (76, 57, 38, 255)
    base = (68, 50, 34, 255)
    weave_hi = (88, 66, 44, 255)
    weave_sh = (50, 36, 24, 255)
    rng = random.Random(904)
    for y in range(SIZE):
        for x in range(SIZE):
            if x < 3 or x >= SIZE - 3 or y < 3 or y >= SIZE - 3:
                px[x, y] = border_dark
            elif x < 6 or x >= SIZE - 6 or y < 6 or y >= SIZE - 6:
                px[x, y] = trim if (x + y) % 2 == 0 else border_dark
            else:
                cell_x = (x // 4) % 2
                cell_y = (y // 4) % 2
                if (cell_x + cell_y) % 2 == 0:
                    c = weave_hi if (x % 4) in (1, 2) else base
                else:
                    c = weave_sh if (y % 4) in (0, 3) else base
                d = rng.randint(-4, 4)
                px[x, y] = (max(0, min(255, c[0] + d)), max(0, min(255, c[1] + d)), max(0, min(255, c[2] + d)), 255)
    return im


def build_sign_botany_leaf() -> Image.Image:
    # Transparent 64x64 pixel-art hanging oak shop sign with dark iron chains and stylized leaf emblem
    im = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    px = im.load()

    iron_dark = (32, 34, 44, 255)
    iron_hi = (78, 84, 102, 255)
    wood_border = (48, 32, 22, 255)
    wood_dark = (74, 50, 34, 255)
    wood_mid = (104, 72, 46, 255)
    wood_hi = (132, 92, 60, 255)
    leaf_outline = (28, 46, 26, 255)
    leaf_dark = (58, 92, 48, 255)
    leaf_mid = (84, 126, 66, 255)
    leaf_hi = (118, 162, 88, 255)
    stem = (72, 54, 34, 255)

    # Top horizontal iron rod & two hanging chains
    for x in range(8, 56):
        px[x, 6] = iron_dark
        px[x, 7] = iron_hi if x % 4 == 0 else iron_dark
    for cx in (18, 45):
        for y in range(7, 17):
            px[cx, y] = iron_hi if y % 3 == 0 else iron_dark
            px[cx - 1, y] = iron_dark

    # Signboard plaque (x: 10..54, y: 16..54)
    x0, x1, y0, y1 = 10, 54, 16, 54
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if (x in (x0, x1) and y in (y0, y1)):
                continue
            if x in (x0, x1) or y in (y0, y1):
                px[x, y] = wood_border
            elif x in (x0 + 1, x1 - 1) or y in (y0 + 1, y1 - 1):
                px[x, y] = wood_dark
            elif x == x0 + 2 or y == y0 + 2:
                px[x, y] = wood_hi
            elif x == x1 - 2 or y == y1 - 2:
                px[x, y] = wood_dark
            else:
                plank = ((y - y0) // 7) % 2
                c = wood_mid if plank == 0 else wood_dark
                if (y - y0) % 7 == 0:
                    c = wood_border
                px[x, y] = c

    # Centered clean diagonal botanical leaf icon (no garbled letters!)
    cx, cy = 32.0, 35.0
    for y in range(22, 49):
        for x in range(18, 47):
            # Rotate local coordinates by -40 deg so leaf points gently up-right
            dx = x - cx
            dy = y - cy
            ang = math.radians(-40.0)
            u = dx * math.cos(ang) - dy * math.sin(ang)
            v = dx * math.sin(ang) + dy * math.cos(ang)
            # Almond leaf curve: |u| <= 12, |v| <= 7.2 * (1 - (u/12)^2)
            if abs(u) <= 12.2:
                half_w = 7.4 * max(0.0, 1.0 - (u / 12.2) ** 2)
                if abs(v) <= half_w + 1.1:
                    if abs(v) >= half_w - 0.15 or abs(u) >= 11.1:
                        px[x, y] = leaf_outline
                    elif abs(v) < 0.7:
                        px[x, y] = leaf_hi
                    elif v < 0:
                        px[x, y] = leaf_mid
                    else:
                        px[x, y] = leaf_dark
            # Bottom-left tiny stem with crisp highlight
            if -16.0 <= u <= -11.5 and abs(v) <= 1.2:
                px[x, y] = leaf_hi if v >= 0 else stem
    return im


def tile_3x3(img: Image.Image) -> Image.Image:
    out = Image.new("RGBA", (SIZE * 3, SIZE * 3))
    for gy in range(3):
        for gx in range(3):
            out.paste(img, (gx * SIZE, gy * SIZE))
    return out


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    PROP_DIR.mkdir(parents=True, exist_ok=True)
    sheet = np.array(Image.open(STYLE_SHEET).convert("RGB"))

    roof = build_roof_wood_mossy(sheet)
    cobble = build_floor_cobble_mossy(sheet)
    rush_mat = build_mat_rush_woven()
    sign = build_sign_botany_leaf()

    roof.save(TEX_DIR / "roof_wood_mossy.png", format="PNG")
    cobble.save(TEX_DIR / "floor_cobble_mossy.png", format="PNG")
    rush_mat.save(TEX_DIR / "mat_rush_woven.png", format="PNG")
    sign.save(PROP_DIR / "sign_botany_leaf.png", format="PNG")

    pad = 12
    bw = SIZE * 3
    board = Image.new("RGBA", (bw * 4 + pad * 5, bw + pad * 2), (20, 18, 28, 255))
    board.paste(tile_3x3(roof), (pad, pad))
    board.paste(cobble.resize((bw, bw), Image.Resampling.NEAREST), (pad * 2 + bw, pad))
    board.paste(tile_3x3(rush_mat), (pad * 3 + bw * 2, pad))
    board.paste(sign.resize((bw, bw), Image.Resampling.NEAREST), (pad * 4 + bw * 3, pad))
    board = board.resize((board.width * 2, board.height * 2), Image.Resampling.NEAREST)
    board.save(TEST_OUT, format="PNG")
    print("WROTE:", TEX_DIR / "roof_wood_mossy.png")
    print("WROTE:", TEX_DIR / "floor_cobble_mossy.png", cobble.size)
    print("WROTE:", TEX_DIR / "mat_rush_woven.png", rush_mat.size)
    print("WROTE:", PROP_DIR / "sign_botany_leaf.png")
    print("WROTE_3X3:", TEST_OUT, board.size)


if __name__ == "__main__":
    main()
