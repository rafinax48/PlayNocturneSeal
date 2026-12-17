import pathlib
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

STYLE_SHEET = pathlib.Path("assets/buildings/style_sheet/style_sheet_nocturne_hd2d.png")
OUT_DIR = pathlib.Path("assets/buildings/textures")
TEST_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\guild_hall_textures_v2_3x3.png"
)
TARGET_SIZE = 64

# Measured exact periodic crop boxes (y0, y1, x0, x1) from style_sheet_nocturne_hd2d.png (1344x756)
# Found via cross-boundary L1 error minimization so courses/shingles/mortar wrap cleanly.
PERIODIC_CROPS: dict[str, tuple[int, int, int, int]] = {
    "stone_foundation_dark.png": (338, 429, 281, 353),
    "plaster_aged_cream.png": (332, 414, 615, 703),
    "wood_floor_warm.png": (314, 429, 812, 908),
    "wood_dark_beams.png": (337, 431, 958, 1042),
    "brick_red_oven.png": (314, 429, 1158, 1249),
    "roof_slate_blue.png": (520, 646, 476, 568),
    # Framed 1:1 assets (window glass core & ornate bordered rug)
    "window_leaded_glass.png": (514, 628, 976, 1096),
    "carpet_guild_purple.png": (494, 646, 1150, 1302),
}


def overlap_crossfade_tile(sheet: np.ndarray, y0: int, y1: int, x0: int, x1: int, blend_px: int = 5) -> np.ndarray:
    """
    Create a seamless tile by smoothly cross-fading a narrow strip just outside (x1, y1)
    onto the start edge (x0, y0) — preserves 100% authentic artist pixel-art strokes with zero mirror ghosting.
    """
    h = y1 - y0
    w = x1 - x0
    core = sheet[y0:y1, x0:x1].astype(np.float32).copy()

    # Horizontal wrap blend using pixel strip immediately to the right of x1 blended onto x0..x0+blend_px
    b = min(blend_px, w // 6)
    right_ext = sheet[y0:y1, x1 : x1 + b].astype(np.float32)
    if right_ext.shape[1] == b:
        for i in range(b):
            t = 1.0 - (i / float(b))  # 1.0 at x=0 -> 0.0 at x=b
            core[:, i, :] = core[:, i, :] * (1.0 - 0.7 * t) + right_ext[:, i, :] * (0.7 * t)

    # Vertical wrap blend using pixel strip immediately below y1 blended onto y0..y0+blend_px
    b_y = min(blend_px, h // 6)
    bottom_ext = sheet[y1 : y1 + b_y, x0:x1].astype(np.float32)
    if bottom_ext.shape[0] == b_y:
        for i in range(b_y):
            t = 1.0 - (i / float(b_y))
            core[i, :, :] = core[i, :, :] * (1.0 - 0.7 * t) + bottom_ext[i, :, :] * (0.7 * t)

    return np.clip(np.round(core), 0, 255).astype(np.uint8)


def quantize_crisp(img: Image.Image, n_colors: int = 24) -> Image.Image:
    pal = img.convert("RGB").quantize(colors=n_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    return pal.convert("RGBA")


def build_from_sheet(
    sheet: np.ndarray,
    fname: str,
    seamless: bool = True,
    n_colors: int = 22,
    brightness: float = 1.0,
    contrast: float = 1.08,
) -> Image.Image:
    y0, y1, x0, x1 = PERIODIC_CROPS[fname]
    if seamless:
        patch = overlap_crossfade_tile(sheet, y0, y1, x0, x1, blend_px=4)
    else:
        patch = sheet[y0:y1, x0:x1].copy()

    im = Image.fromarray(patch, mode="RGB")
    im = im.resize((TARGET_SIZE, TARGET_SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.75, percent=110, threshold=2))
    if contrast != 1.0:
        im = ImageEnhance.Contrast(im).enhance(contrast)
    if brightness != 1.0:
        im = ImageEnhance.Brightness(im).enhance(brightness)

    return quantize_crisp(im, n_colors=n_colors)


def recolor_rug_muted_purple(img: Image.Image) -> Image.Image:
    """Shift crimson rug tones to muted deep twilight purple (#4A365A) while preserving antique-gold trim."""
    arr = np.array(img.convert("RGBA"), dtype=np.float32)
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    is_gold = (r > 125) & (g > 100) & ((r - g) < 55) & (b < 115)
    is_red_cloth = (~is_gold) & (r > b + 6.0) & (r > g + 8.0)

    luma = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
    pr = np.clip(luma * 142.0 + 14.0, 24.0, 108.0)
    pg = np.clip(luma * 98.0 + 10.0, 16.0, 76.0)
    pb = np.clip(luma * 178.0 + 24.0, 36.0, 136.0)

    r_out = np.where(is_red_cloth, pr, np.where(is_gold, r * 0.84, r * 0.68))
    g_out = np.where(is_red_cloth, pg, np.where(is_gold, g * 0.82, g * 0.64))
    b_out = np.where(is_red_cloth, pb, np.where(is_gold, b * 0.78, np.minimum(255.0, b * 0.88 + 8.0)))

    out = np.stack([r_out, g_out, b_out, a], axis=2)
    res = Image.fromarray(np.clip(np.round(out), 0, 255).astype(np.uint8), mode="RGBA")
    return quantize_crisp(res, n_colors=24)


def tile_3x3(img: Image.Image) -> Image.Image:
    out = Image.new("RGBA", (TARGET_SIZE * 3, TARGET_SIZE * 3))
    for gy in range(3):
        for gx in range(3):
            out.paste(img, (gx * TARGET_SIZE, gy * TARGET_SIZE))
    return out


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    sheet = np.array(Image.open(STYLE_SHEET).convert("RGB"))

    tiles: dict[str, Image.Image] = {
        "stone_foundation_dark.png": build_from_sheet(sheet, "stone_foundation_dark.png", seamless=True, n_colors=22, brightness=0.96, contrast=1.10),
        "plaster_aged_cream.png": build_from_sheet(sheet, "plaster_aged_cream.png", seamless=True, n_colors=18, brightness=0.95, contrast=1.08),
        # Revision 7: dark oak wooden floor
        "wood_floor_warm.png": build_from_sheet(sheet, "wood_floor_warm.png", seamless=True, n_colors=20, brightness=0.68, contrast=1.12),
        "wood_dark_beams.png": build_from_sheet(sheet, "wood_dark_beams.png", seamless=True, n_colors=18, brightness=0.94, contrast=1.10),
        "brick_red_oven.png": build_from_sheet(sheet, "brick_red_oven.png", seamless=True, n_colors=22, brightness=0.94, contrast=1.10),
        "roof_slate_blue.png": build_from_sheet(sheet, "roof_slate_blue.png", seamless=True, n_colors=22, brightness=0.96, contrast=1.12),
        "window_leaded_glass.png": build_from_sheet(sheet, "window_leaded_glass.png", seamless=False, n_colors=22, brightness=0.98, contrast=1.08),
        "carpet_guild_purple.png": recolor_rug_muted_purple(
            build_from_sheet(sheet, "carpet_guild_purple.png", seamless=False, n_colors=24, brightness=0.86, contrast=1.06)
        ),
    }

    for fname, im in tiles.items():
        im.save(OUT_DIR / fname, format="PNG")
        print("WROTE:", OUT_DIR / fname, im.size)

    names = [
        "stone_foundation_dark.png",
        "plaster_aged_cream.png",
        "wood_floor_warm.png",
        "wood_dark_beams.png",
        "brick_red_oven.png",
        "roof_slate_blue.png",
        "window_leaded_glass.png",
        "carpet_guild_purple.png",
    ]
    bw = TARGET_SIZE * 3
    bh = TARGET_SIZE * 3
    pad = 12
    sheet_out = Image.new("RGBA", (bw * 4 + pad * 5, bh * 2 + pad * 3), (18, 16, 26, 255))
    for idx, fname in enumerate(names):
        col = idx % 4
        row = idx // 4
        if fname in ("window_leaded_glass.png", "carpet_guild_purple.png"):
            # Show as 1:1 framed asset centered inside 3x3 slot
            tile_view = tiles[fname].resize((bw, bh), Image.Resampling.NEAREST)
        else:
            tile_view = tile_3x3(tiles[fname])
        sheet_out.paste(tile_view, (pad + col * (bw + pad), pad + row * (bh + pad)))

    sheet_out = sheet_out.resize((sheet_out.width * 2, sheet_out.height * 2), Image.Resampling.NEAREST)
    sheet_out.save(TEST_OUT, format="PNG")
    print("WROTE_3X3_V2:", TEST_OUT, sheet_out.size)


if __name__ == "__main__":
    main()
