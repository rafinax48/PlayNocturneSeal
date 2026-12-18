import pathlib
import random
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

STYLE_SHEET = pathlib.Path("assets/buildings/style_sheet/style_sheet_nocturne_hd2d.png")
TEX_DIR = pathlib.Path("assets/buildings/textures")
PREVIEW_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\armory_textures_3x3.png"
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


def build_stone_armory_ashlar(sheet: np.ndarray) -> Image.Image:
    """Dark fortified slate ashlar stone masonry from Row 1 Col 1 scaled tightly to 32 px/m."""
    unit = overlap_crossfade_tile(sheet, 338, 429, 281, 353, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")

    # Pack 2x2 cycles into 64x64 (~6 tight ashlar courses per 2.0m = realistic ~33cm fortress blocks!)
    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.70, percent=115, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.14)
    im = ImageEnhance.Brightness(im).enhance(0.84)

    arr = np.array(im, dtype=np.int16)
    rng = random.Random(4109)
    # Cool blue-slate shift & subtle stone block shading diversity
    arr[:, :, 0] -= 3
    arr[:, :, 2] += 5
    for _ in range(18):
        cx = rng.randrange(SIZE)
        cy = rng.randrange(SIZE)
        d = rng.randint(-7, 6)
        for dy in range(-5, 6):
            for dx in range(-7, 8):
                arr[(cy + dy) % SIZE, (cx + dx) % SIZE, :] += d
    res = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=22)


def build_floor_armory_flagstone(sheet: np.ndarray) -> Image.Image:
    """Matte dark charcoal-slate flagstone floor tiles from Row 1 Col 1 for fortified keep interior & parapet deck."""
    unit = overlap_crossfade_tile(sheet, 338, 429, 281, 353, blend_px=5)
    u_img = Image.fromarray(unit, mode="RGB")

    canvas = Image.new("RGB", (u_img.width * 2, u_img.height * 2))
    for gy in range(2):
        for gx in range(2):
            canvas.paste(u_img, (gx * u_img.width, gy * u_img.height))

    im = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.65, percent=108, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.10)
    im = ImageEnhance.Brightness(im).enhance(0.56)

    arr = np.array(im, dtype=np.int16)
    arr[:, :, 2] += 4
    res = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return quantize_crisp(res, n_colors=20)


def build_door_iron_studded(sheet: np.ndarray) -> Image.Image:
    """Studded dark charcoal iron double door panel extracted from style sheet Row 2 Col 4 iron plate."""
    # Crop inner riveted steel plate from Row 2 Col 4 (avoid outer border)
    patch = sheet[508:638, 796:942]
    im = Image.fromarray(patch, mode="RGB").resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(radius=0.70, percent=110, threshold=2))
    im = ImageEnhance.Contrast(im).enhance(1.12)
    im = ImageEnhance.Brightness(im).enhance(0.76)

    arr = np.array(im.convert("RGBA"), dtype=np.int16)
    iron_seam = np.array([18, 20, 26], dtype=np.int16)
    iron_band = np.array([34, 37, 46], dtype=np.int16)
    iron_hi = np.array([96, 102, 118], dtype=np.int16)
    stud_bright = np.array([136, 144, 164], dtype=np.int16)

    # Outer double-door border & crisp vertical center seam
    arr[:, 0:2, :3] = iron_seam
    arr[:, SIZE - 2 : SIZE, :3] = iron_seam
    arr[0:2, :, :3] = iron_seam
    arr[:, 30:34, :3] = iron_seam
    arr[:, 29, :3] = iron_hi
    arr[:, 34, :3] = np.clip(arr[:, 34, :3] - 12, 0, 255)

    # 3 heavy horizontal iron reinforcement straps across both leaves + bright iron rivets/studs
    for ry in (10, 30, 50):
        arr[ry : ry + 5, 2 : SIZE - 2, :3] = iron_band
        arr[ry, 2 : SIZE - 2, :3] = iron_hi
        arr[ry + 5, 2 : SIZE - 2, :3] = iron_seam
        for sx in (6, 14, 22, 41, 49, 57):
            arr[ry + 2 : ry + 4, sx : sx + 2, :3] = stud_bright

    # Stud rows along vertical door panel ribs
    for vy in (6, 18, 24, 38, 44, 57):
        for sx in (6, 24, 39, 57):
            arr[vy : vy + 2, sx : sx + 2, :3] = stud_bright

    # Wrought-iron ring handles on both leaves (centered around y=38..46)
    for cx in (25, 38):
        for dy in (-3, -2, -1, 0, 1, 2, 3):
            for dx in (-2, -1, 0, 1, 2):
                d2 = dx * dx + dy * dy
                if 2 <= d2 <= 5:
                    arr[41 + dy, cx + dx, :3] = iron_hi
                elif d2 <= 9:
                    arr[41 + dy, cx + dx, :3] = np.minimum(arr[41 + dy, cx + dx, :3], iron_seam + 6)
        arr[37:39, cx - 1 : cx + 1, :3] = stud_bright

    res = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")
    return quantize_crisp(res, n_colors=24)


def build_banner_armory_crimson(sheet: np.ndarray) -> Image.Image:
    """Muted royal crimson cloth pennant with antique-gold geometric trim from style sheet Row 2 Col 6."""
    crop = sheet[500:640, 1156:1296]
    im = Image.fromarray(crop, mode="RGB").resize((32, 64), Image.Resampling.LANCZOS)
    im = ImageEnhance.Brightness(im).enhance(0.76)
    im = ImageEnhance.Contrast(im).enhance(1.08)

    arr = np.array(im.convert("RGBA"), dtype=np.uint8)
    # Swallowtail bottom V notch cutout
    for y in range(52, 64):
        half_notch = int(((y - 52) / 12.0) * 12.0)
        for x in range(16 - half_notch, 16 + half_notch):
            if 0 <= x < 32:
                arr[y, x, 3] = 0
    return Image.fromarray(arr, mode="RGBA")


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    sheet = np.array(Image.open(STYLE_SHEET).convert("RGB"))

    stone = build_stone_armory_ashlar(sheet)
    floor = build_floor_armory_flagstone(sheet)
    door = build_door_iron_studded(sheet)
    banner = build_banner_armory_crimson(sheet)

    stone.save(TEX_DIR / "stone_armory_ashlar.png", format="PNG")
    floor.save(TEX_DIR / "floor_armory_flagstone.png", format="PNG")
    door.save(TEX_DIR / "door_iron_studded.png", format="PNG")
    banner.save(TEX_DIR / "banner_armory_crimson.png", format="PNG")
    print("WROTE_ARMORY_TEXTURES: stone, floor, door, banner")

    # 3x3 seamless test preview + 1:1 door & banner showcase
    prev = Image.new("RGBA", (SIZE * 9 + 64, SIZE * 3 + 96), (22, 22, 32, 255))
    for gy in range(3):
        for gx in range(3):
            prev.paste(stone, (16 + gx * SIZE, 16 + gy * SIZE))
            prev.paste(floor, (32 + SIZE * 3 + gx * SIZE, 16 + gy * SIZE))

    # Door preview 2x zoom + Banner preview 2x zoom
    door_z = door.resize((SIZE * 2, SIZE * 2), Image.Resampling.NEAREST)
    ban_z = banner.resize((64, 128), Image.Resampling.NEAREST)
    prev.paste(door_z, (48 + SIZE * 6, 32))
    prev.paste(ban_z, (48 + SIZE * 6 + 144, 32), ban_z)
    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
