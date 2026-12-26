import pathlib
import random
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

STYLE_SHEET = pathlib.Path("assets/buildings/style_sheet/style_sheet_nocturne_hd2d.png")
TEX_DIR = pathlib.Path("assets/buildings/textures")
PREVIEW_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\house_se_textures_3x3.png"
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


def build_stone_knight_warm_gray(sheet: np.ndarray) -> Image.Image:
    """Warm weathered taupe-limestone ashlar wall stone (distinct from blue Armory & green Apothecary)."""
    unit = overlap_crossfade_tile(sheet, 338, 429, 281, 353, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")
    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.75, percent=115, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.16)
    im = ImageEnhance.Brightness(im).enhance(1.06)

    arr = np.array(im, dtype=np.float32)
    gray = 0.34 * arr[:, :, 0] + 0.43 * arr[:, :, 1] + 0.23 * arr[:, :, 2]
    arr[:, :, 0] = np.clip(gray * 1.08 + 5.0, 12.0, 198.0)
    arr[:, :, 1] = np.clip(gray * 1.01 + 2.0, 12.0, 186.0)
    arr[:, :, 2] = np.clip(gray * 0.90, 10.0, 165.0)
    out = arr.astype(np.int16)

    rng = random.Random(6401)
    for _ in range(14):
        cx, cy = rng.randrange(SIZE), rng.randrange(SIZE)
        rad = rng.randint(3, 6)
        shift = rng.randint(-9, 7)
        for dy in range(-rad, rad + 1):
            for dx in range(-rad, rad + 1):
                if dx * dx + dy * dy <= rad * rad and rng.random() < 0.55:
                    py, px_i = (cy + dy) % SIZE, (cx + dx) % SIZE
                    out[py, px_i, :] += shift
    res = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=24)


def build_roof_knight_slate(sheet: np.ndarray) -> Image.Image:
    """Charcoal-slate scalloped roof shingles (32 px/m, distinct from purple/terracotta/green/Guild blue)."""
    unit = overlap_crossfade_tile(sheet, 520, 646, 476, 568, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")
    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.72, percent=118, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.20)
    im = ImageEnhance.Brightness(im).enhance(0.90)

    arr = np.array(im, dtype=np.float32)
    gray = 0.30 * arr[:, :, 0] + 0.52 * arr[:, :, 1] + 0.18 * arr[:, :, 2]
    arr[:, :, 0] = np.clip(gray * 0.86 + 3.0, 14.0, 142.0)
    arr[:, :, 1] = np.clip(gray * 0.91 + 4.0, 16.0, 148.0)
    arr[:, :, 2] = np.clip(gray * 0.98 + 6.0, 20.0, 160.0)
    out = arr.astype(np.int16)

    rng = random.Random(6402)
    for gy in range(8):
        for gx in range(8):
            shift = rng.randint(-7, 8)
            y0, x0 = gy * 8, gx * 8
            out[y0 : y0 + 8, x0 : x0 + 8, :] += shift
    res = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=24)


def build_floor_knight_stone(sheet: np.ndarray) -> Image.Image:
    """Matte dark warm-gray ashlar pavers for knight hall center aisle & training yard."""
    unit = overlap_crossfade_tile(sheet, 338, 429, 281, 353, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")
    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = ImageEnhance.Contrast(im).enhance(1.12)
    im = ImageEnhance.Brightness(im).enhance(0.64)

    arr = np.array(im, dtype=np.float32)
    gray = 0.34 * arr[:, :, 0] + 0.43 * arr[:, :, 1] + 0.23 * arr[:, :, 2]
    arr[:, :, 0] = np.clip(gray * 1.06 + 2.0, 10.0, 128.0)
    arr[:, :, 1] = np.clip(gray * 1.00 + 1.0, 10.0, 120.0)
    arr[:, :, 2] = np.clip(gray * 0.90, 8.0, 108.0)
    res = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=20)


def build_wood_knight_planks(sheet: np.ndarray) -> Image.Image:
    """Matte weathered dark oak planks with subtle training-yard scuff marks."""
    unit = overlap_crossfade_tile(sheet, 314, 429, 812, 908, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")
    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.65, percent=108, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.12)
    im = ImageEnhance.Brightness(im).enhance(0.56)

    arr = np.array(im, dtype=np.float32)
    # Desaturate red/orange slightly toward aged walnut/oak barracks planks
    arr[:, :, 0] *= 0.92
    arr[:, :, 1] *= 0.95
    arr[:, :, 2] *= 1.02
    out = arr.astype(np.int16)

    rng = random.Random(6404)
    for _ in range(10):
        sx = rng.randint(4, SIZE - 12)
        sy = rng.randint(2, SIZE - 4)
        length = rng.randint(5, 10)
        for k in range(length):
            out[(sy + k // 4) % SIZE, (sx + k) % SIZE, :] -= 10
    res = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=22)


def build_window_knight_diamond(sheet: np.ndarray) -> Image.Image:
    """Warm amber diamond-lattice leaded window trimmed with charcoal iron bezel."""
    crop = sheet[514:628, 976:1096]
    im = Image.fromarray(crop, mode="RGB").resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.65, percent=110, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.08)
    im = ImageEnhance.Brightness(im).enhance(0.94)
    return quantize_crisp(im, n_colors=22)


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    sheet = np.array(Image.open(STYLE_SHEET).convert("RGB"))

    stone = build_stone_knight_warm_gray(sheet)
    roof = build_roof_knight_slate(sheet)
    floor = build_floor_knight_stone(sheet)
    wood = build_wood_knight_planks(sheet)
    win = build_window_knight_diamond(sheet)

    stone.save(TEX_DIR / "stone_knight_warm_gray.png", format="PNG")
    roof.save(TEX_DIR / "roof_knight_slate.png", format="PNG")
    floor.save(TEX_DIR / "floor_knight_stone.png", format="PNG")
    wood.save(TEX_DIR / "wood_knight_planks.png", format="PNG")
    win.save(TEX_DIR / "window_knight_diamond.png", format="PNG")
    print("WROTE_HOUSE_SE_TEX: stone_knight_warm_gray, roof_knight_slate, floor_knight_stone, wood_knight_planks, window_knight_diamond")

    prev = Image.new("RGBA", (SIZE * 12 + 128, SIZE * 3 + 32), (24, 22, 32, 255))
    tiles = [stone, roof, floor, wood]
    for tidx, tile in enumerate(tiles):
        ox = 16 + tidx * (SIZE * 3 + 16)
        for gy in range(3):
            for gx in range(3):
                prev.paste(tile, (ox + gx * SIZE, 16 + gy * SIZE))
    win_z = win.resize((96, 96), Image.Resampling.NEAREST)
    prev.paste(win_z, (16 + 4 * (SIZE * 3 + 16), 48), win_z)
    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
