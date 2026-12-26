import math
import pathlib
import random
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

STYLE_SHEET = pathlib.Path("assets/buildings/style_sheet/style_sheet_nocturne_hd2d.png")
TEX_DIR = pathlib.Path("assets/buildings/textures")
PREVIEW_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\apothecary_textures_3x3.png"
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


def build_roof_purple_scales(sheet: np.ndarray) -> Image.Image:
    """Dense 32 px/m scalloped dark-purple roof tiles derived from Row 2 Col 2 & recolored to style-sheet purples (#2D1B46/#5E4570)."""
    unit = overlap_crossfade_tile(sheet, 520, 646, 476, 568, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")

    # Pack 2x2 cycles into 64x64 -> crisp ~8x8 px scalloped tiles (~25cm per scale at 32 px/m)
    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.70, percent=115, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.16)

    arr = np.array(im, dtype=np.float32)
    luma = (0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]) / 255.0
    # Remap neutral slate luminance strictly to deep twilight purple (#2D1B46 .. #5E4570)
    r = np.clip(luma * 136.0 + 18.0, 22.0, 108.0)
    g = np.clip(luma * 94.0 + 12.0, 14.0, 76.0)
    b = np.clip(luma * 176.0 + 28.0, 36.0, 138.0)
    out = np.stack([r, g, b], axis=2).astype(np.int16)

    # Subtle weathered shingle variance + small moss/soot anti-slop chips
    rng = random.Random(6207)
    for gy in range(8):
        for gx in range(8):
            shift = rng.randint(-8, 9)
            y0, x0 = gy * 8, gx * 8
            out[y0 : y0 + 8, x0 : x0 + 8, :] += shift
    res = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=24)


def build_stone_apothecary_tower(sheet: np.ndarray) -> Image.Image:
    """Weathered neutral charcoal-gray ashlar tower stone (zero blue cast!) with moss & soot wear."""
    unit = overlap_crossfade_tile(sheet, 338, 429, 281, 353, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")
    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.70, percent=112, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.14)
    im = ImageEnhance.Brightness(im).enhance(0.84)

    # Neutralize cool blue bias toward aged ash-stone + organic moss/soot mottling
    arr = np.array(im, dtype=np.float32)
    gray = 0.34 * arr[:, :, 0] + 0.44 * arr[:, :, 1] + 0.22 * arr[:, :, 2]
    arr[:, :, 0] = gray * 0.99
    arr[:, :, 1] = gray * 1.00
    arr[:, :, 2] = gray * 0.97
    out = arr.astype(np.int16)

    rng = random.Random(8411)
    for _ in range(16):
        cx, cy = rng.randrange(SIZE), rng.randrange(SIZE)
        rad = rng.randint(4, 7)
        is_moss = rng.random() < 0.35
        for dy in range(-rad, rad + 1):
            for dx in range(-rad, rad + 1):
                if dx * dx + dy * dy <= rad * rad and rng.random() < 0.55:
                    py, px_i = (cy + dy) % SIZE, (cx + dx) % SIZE
                    if is_moss and out[py, px_i, 1] < 85:
                        out[py, px_i, 0] -= 6
                        out[py, px_i, 1] += 8
                        out[py, px_i, 2] -= 7
                    else:
                        out[py, px_i, :] -= 7
    res = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=24)


def build_floor_apothecary_octagon(sheet: np.ndarray) -> Image.Image:
    """Matte dark weathered charcoal floor flagstones (32 px/m, zero blue tint, zero glare)."""
    unit = overlap_crossfade_tile(sheet, 338, 429, 281, 353, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")
    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = ImageEnhance.Contrast(im).enhance(1.10)
    im = ImageEnhance.Brightness(im).enhance(0.56)

    arr = np.array(im, dtype=np.float32)
    gray = 0.35 * arr[:, :, 0] + 0.43 * arr[:, :, 1] + 0.22 * arr[:, :, 2]
    arr[:, :, 0] = gray * 1.00
    arr[:, :, 1] = gray * 0.99
    arr[:, :, 2] = gray * 0.95
    res = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=20)


def build_window_round_alchemy() -> Image.Image:
    """Transparent-corner 64x64 circular stone/iron porthole window glowing warm amber with green flask silhouettes."""
    im = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    px = im.load()
    cx = cy = (SIZE - 1) * 0.5
    rng = random.Random(305)
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x - cx, y - cy
            r = math.sqrt(dx * dx + dy * dy)
            if r > 30.2:
                continue
            if r > 28.4:
                px[x, y] = (24, 24, 28, 255)  # 1px dark outer outline
            elif r > 24.4:
                n = rng.randint(-6, 6)
                px[x, y] = (68 + n, 72 + n, 76 + n, 255)  # stone casing ring
            elif r > 21.8:
                px[x, y] = (34, 36, 42, 255)  # iron bezel
            else:
                # Cross muntins
                if abs(dx) < 1.6 or abs(dy) < 1.6:
                    px[x, y] = (32, 30, 34, 255)
                    continue
                # Potion flask silhouette near bottom panes
                in_green_flask = ((dx + 7.5) ** 2 + (dy - 10.5) ** 2 < 24.0) or (abs(dx + 7.5) < 2.1 and 2.5 < dy < 11.0)
                in_amber_flask = ((dx - 8.0) ** 2 + (dy - 12.0) ** 2 < 17.0) or (abs(dx - 8.0) < 1.8 and 4.5 < dy < 12.0)
                falloff = max(0.35, 1.0 - (r / 24.0) * 0.58)
                if in_green_flask:
                    px[x, y] = (int(82 * falloff), int(186 * falloff), int(124 * falloff), 255)
                elif in_amber_flask:
                    px[x, y] = (int(218 * falloff), int(122 * falloff), int(58 * falloff), 255)
                else:
                    px[x, y] = (int(238 * falloff), int(172 * falloff), int(84 * falloff), 255)
    return im


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    sheet = np.array(Image.open(STYLE_SHEET).convert("RGB"))

    roof = build_roof_purple_scales(sheet)
    stone = build_stone_apothecary_tower(sheet)
    floor = build_floor_apothecary_octagon(sheet)
    win = build_window_round_alchemy()

    roof.save(TEX_DIR / "roof_purple_scales.png", format="PNG")
    stone.save(TEX_DIR / "stone_apothecary_tower.png", format="PNG")
    floor.save(TEX_DIR / "floor_apothecary_octagon.png", format="PNG")
    win.save(TEX_DIR / "window_round_alchemy.png", format="PNG")
    print("WROTE_APOTHECARY_TEX: roof_purple_scales, stone_apothecary_tower, floor_apothecary_octagon, window_round_alchemy")

    prev = Image.new("RGBA", (SIZE * 9 + 112, SIZE * 3 + 32), (24, 22, 32, 255))
    for gy in range(3):
        for gx in range(3):
            prev.paste(roof, (16 + gx * SIZE, 16 + gy * SIZE))
            prev.paste(stone, (32 + SIZE * 3 + gx * SIZE, 16 + gy * SIZE))
            prev.paste(floor, (48 + SIZE * 6 + gx * SIZE, 16 + gy * SIZE))
    win_z = win.resize((96, 96), Image.Resampling.NEAREST)
    prev.paste(win_z, (64 + SIZE * 9, 48), win_z)
    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
