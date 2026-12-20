"""Generate 6 seamless 64x64 (32 px/m) pixel-art shell textures for Tahap 10A: noble_manor.

Strict palette: warm dark charcoal-umber stone (#524B47), ebony (#2E2320), steep graphite-slate (#2D323D),
deep wine burgundy (#461B24), reddish-black Gothic door (#34191D), tarnished gold (#8A7244).
NO ivory and NO emerald green (those belong to library).
"""

from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "buildings" / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)
QA_OUT = Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\manor_textures_3x3_qa.png"
)
SIZE = 64


def clamp_rgb(r: int, g: int, b: int, lo: int = 12, hi: int = 185) -> list[int]:
    return [max(lo, min(hi, int(r))), max(lo, min(hi, int(g))), max(lo, min(hi, int(b)))]


def build_stone_manor_dark_warm() -> Image.Image:
    """Warm dark charcoal-umber Gothic ashlar (~0.44-0.56m staggered blocks, thin soft mortar, subtle wear)."""
    rng = random.Random(10101)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    course_h = 16
    row_widths = [
        [16, 18, 14, 16],
        [14, 16, 18, 16],
        [18, 14, 16, 16],
        [16, 16, 14, 18],
    ]
    row_offs = [0, 10, 22, 6]
    mortar = (52, 46, 44)  # soft warm dark-brown mortar

    row_bounds = []
    block_cols = {}
    for row in range(4):
        b = [0]
        for w in row_widths[row]:
            b.append(b[-1] + w)
        row_bounds.append(b)
        for col in range(4):
            v = rng.randint(-9, 10)
            warm = rng.randint(2, 7)  # keep strictly warm charcoal-umber, NEVER olive!
            block_cols[(row, col)] = (
                max(72, min(110, 88 + v + warm)),
                max(65, min(98, 79 + v)),
                max(62, min(92, 74 + v - warm // 3)),
            )

    for y in range(SIZE):
        row = y // course_h
        ly = y % course_h
        off = row_offs[row]
        bounds = row_bounds[row]
        for x in range(SIZE):
            xx = (x + off) % SIZE
            col = 0
            lx = xx
            for ci in range(4):
                if bounds[ci] <= xx < bounds[ci + 1]:
                    col = ci
                    lx = xx - bounds[ci]
                    break
            bw = bounds[col + 1] - bounds[col]

            if ly == 0 or lx == 0:
                mn = rng.randint(-3, 3)
                arr[y, x] = clamp_rgb(mortar[0] + mn, mortar[1] + mn, mortar[2] + mn, 34, 70)
                continue

            br, bg, bb = block_cols[(row, col)]
            bevel = 5 if (ly == 1 or lx == 1) else (-6 if (ly == course_h - 1 or lx == bw - 1) else 0)
            grain = rng.randint(-4, 4)
            fleck = -8 if rng.random() < 0.04 else (5 if rng.random() < 0.025 else 0)
            d = bevel + grain + fleck
            arr[y, x] = clamp_rgb(br + d, bg + d, bb + d, 42, 128)

    # Subtle weathered damp patches (anti-slop)
    for px, py in [(12, 54), (48, 22)]:
        for dy in (-1, 0, 1):
            for dx in (-2, -1, 0, 1, 2):
                if abs(dx) + abs(dy) <= 2:
                    yy, xx = (py + dy) % SIZE, (px + dx) % SIZE
                    arr[yy, xx] = clamp_rgb(arr[yy, xx, 0] - 8, arr[yy, xx, 1] - 7, arr[yy, xx, 2] - 6)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_roof_manor_slate_steep() -> Image.Image:
    """Steep dark graphite-slate diamond/scalloped Gothic roof shingles with subtle lichen wear."""
    rng = random.Random(10102)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    sh_h = 8
    sh_w = 16

    for y in range(SIZE):
        row = y // sh_h
        ly = y % sh_h
        off = 8 if (row % 2 == 1) else 0
        for x in range(SIZE):
            xx = (x + off) % SIZE
            col = xx // sh_w
            lx = xx % sh_w
            # Slight diamond/pointed Gothic bottom tip per shingle
            dist_c = abs(lx - 7.5)
            is_lip = (ly == sh_h - 1 and dist_c < 6.0) or (ly == sh_h - 2 and dist_c >= 5.5)
            is_joint = (lx == 0)

            var = ((row * 7 + col * 11) % 7) * 3 - 9
            base_r, base_g, base_b = 48 + var, 53 + var, 65 + var
            grain = rng.randint(-3, 3)

            if is_lip:
                arr[y, x] = clamp_rgb(28, 32, 42)
            elif is_joint:
                arr[y, x] = clamp_rgb(34, 38, 48)
            elif ly == 0:
                arr[y, x] = clamp_rgb(base_r + 10 + grain, base_g + 10 + grain, base_b + 12 + grain)
            else:
                # Subtle diagonal sheen & warm aged dust fleck
                lichen = rng.random() < 0.025
                if lichen:
                    arr[y, x] = clamp_rgb(base_r + 8, base_g + 9, base_b + 2)
                else:
                    arr[y, x] = clamp_rgb(base_r + grain, base_g + grain, base_b + grain)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_wood_manor_ebony_panel() -> Image.Image:
    """Dark ebony Gothic linenfold wainscoting wood panels (4 vertical panels per 64px)."""
    rng = random.Random(10103)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    panel_w = 16

    for y in range(SIZE):
        for x in range(SIZE):
            lx = x % panel_w
            grain = int(round(3.0 * np.sin(y * 0.25 + x * 0.7))) + rng.randint(-2, 2)
            base_r, base_g, base_b = 50, 38, 34  # #322622 rich warm ebony

            # Top & bottom horizontal rails
            if y < 6 or y >= 58:
                bevel = 7 if (y == 6 - 1 or y == 58) else (-5 if (y == 0 or y == 63) else 0)
                arr[y, x] = clamp_rgb(base_r + bevel + grain, base_g + bevel + grain, base_b + bevel + grain)
                continue

            # Vertical framing stiles
            if lx in (0, 1, 14, 15):
                b = -8 if lx in (0, 15) else 5
                arr[y, x] = clamp_rgb(base_r + b + grain, base_g + b + grain, base_b + b + grain)
                continue

            # Carved Gothic linenfold vertical ridges inside panel
            fold_prof = [0, 0, -6, 8, 12, 4, -8, -8, 4, 12, 8, -6, 0, 0, 0, 0][lx]
            # Slight subtle trim near top/bottom inside panel
            if y in (7, 56):
                fold_prof -= 6
            arr[y, x] = clamp_rgb(base_r + fold_prof + grain, base_g + int(fold_prof * 0.85) + grain, base_b + int(fold_prof * 0.8) + grain, 20, 102)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_door_manor_gothic_ebony() -> Image.Image:
    """Pointed-arch Gothic double-door in deep wine-burgundy (#56222D), iron tracery & gleaming antique-brass handles."""
    rng = random.Random(10104)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)

    for y in range(SIZE):
        for x in range(SIZE):
            is_plank = (x % 8 == 0)
            grain = int(round(3.0 * np.sin(y * 0.14 + x * 0.9))) + rng.randint(-3, 3)
            # Clear readable deep wine-burgundy (#56222D -> 86, 34, 45), NOT black hole, NOT orange!
            if is_plank:
                arr[y, x] = clamp_rgb(44, 18, 24)
            else:
                arr[y, x] = clamp_rgb(86 + grain, 34 + int(grain * 0.6), 45 + int(grain * 0.6), 34, 142)

    # Center double-door seam
    for y in range(SIZE):
        arr[y, 31] = clamp_rgb(32, 12, 16)
        arr[y, 32] = clamp_rgb(42, 16, 22)

    # Gothic raised lancet panel reliefs per leaf with lighter #7A3442 highlight bevel
    for lx0 in (5, 37):
        x1 = lx0 + 21
        for y0, y1 in ((7, 29), (34, 56)):
            for y in range(y0, y1 + 1):
                for x in range(lx0, x1 + 1):
                    if x in (lx0, x1) or y in (y0, y1):
                        arr[y, x] = clamp_rgb(44, 18, 24)
                    elif x == lx0 + 1 or y == y0 + 1:
                        arr[y, x] = clamp_rgb(122, 52, 66)  # #7A3442
                    elif x == x1 - 1 or y == y1 - 1:
                        arr[y, x] = clamp_rgb(62, 24, 32)

    # Wrought-iron Gothic strap hinges with fleur-like tips
    for sy in (16, 46):
        for x in range(2, 24):
            arr[sy, x] = clamp_rgb(36, 38, 46)
            arr[sy + 1, x] = clamp_rgb(62, 64, 74)
        for x in range(40, 62):
            arr[sy, x] = clamp_rgb(36, 38, 46)
            arr[sy + 1, x] = clamp_rgb(62, 64, 74)

    # Brighter tarnished-brass border studs (#D6B464)
    for y in range(6, 60, 8):
        for sx in (3, 60):
            arr[y, sx] = clamp_rgb(214, 180, 100)

    # Twin gleaming antique-brass Gothic ring knockers (#D6B464)
    for kx in (26, 37):
        for dy in (-3, -2, -1, 0, 1, 2, 3):
            for dx in (-2, -1, 0, 1, 2):
                dist = abs(dx) + abs(dy)
                if dist == 2 or (dy == 0 and abs(dx) == 2):
                    arr[33 + dy, kx + dx] = clamp_rgb(214, 180, 100)
        arr[31, kx] = clamp_rgb(232, 200, 120)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_floor_manor_stone_dark() -> Image.Image:
    """Dark warm-charcoal staggered hall stone slabs (~0.44-0.56m, thin soft mortar, no thick black grid)."""
    rng = random.Random(10105)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    course_h = 16
    row_widths = [
        [16, 18, 14, 16],
        [14, 16, 18, 16],
        [18, 14, 16, 16],
        [16, 16, 14, 18],
    ]
    row_offs = [0, 10, 22, 6]
    joint = (46, 41, 41)

    row_bounds = []
    block_cols = {}
    for row in range(4):
        b = [0]
        for w in row_widths[row]:
            b.append(b[-1] + w)
        row_bounds.append(b)
        for col in range(4):
            v = rng.randint(-6, 7)
            warm = rng.randint(1, 5)
            block_cols[(row, col)] = (
                max(56, min(80, 66 + v + warm)),
                max(52, min(72, 60 + v)),
                max(51, min(71, 59 + v - warm // 3)),
            )

    for y in range(SIZE):
        row = y // course_h
        ly = y % course_h
        off = row_offs[row]
        bounds = row_bounds[row]
        for x in range(SIZE):
            xx = (x + off) % SIZE
            col = 0
            lx = xx
            for ci in range(4):
                if bounds[ci] <= xx < bounds[ci + 1]:
                    col = ci
                    lx = xx - bounds[ci]
                    break
            bw = bounds[col + 1] - bounds[col]

            if ly == 0 or lx == 0:
                jn = rng.randint(-2, 2)
                arr[y, x] = clamp_rgb(joint[0] + jn, joint[1] + jn, joint[2] + jn, 36, 62)
                continue

            br, bg, bb = block_cols[(row, col)]
            bevel = 2 if (ly == 1 or lx == 1) else (-2 if (ly == course_h - 1 or lx == bw - 1) else 0)
            grain = rng.randint(-3, 3)
            d = bevel + grain
            arr[y, x] = clamp_rgb(br + d, bg + d, bb + d, 42, 88)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_carpet_manor_burgundy() -> Image.Image:
    """Readable dark wine-burgundy runner (#4E1E28) with crisp 1px Gothic diamond filigree (#783240) & antique-gold border (#AC9056)."""
    rng = random.Random(10106)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)

    for y in range(SIZE):
        for x in range(SIZE):
            weave = 2 if ((x + y) % 2 == 0) else -2
            grain = rng.randint(-2, 2)
            # Outer selvedge & clearly visible tarnished-gold border (#AC9056 -> 172, 144, 86)
            if x in (0, 1, 62, 63):
                arr[y, x] = clamp_rgb(38, 16, 22)
            elif x in (2, 61):
                arr[y, x] = clamp_rgb(98 + grain, 78 + grain, 48 + grain)
            elif x in (4, 5, 58, 59):
                arr[y, x] = clamp_rgb(172 + grain, 144 + grain, 86 + grain)
            elif x in (7, 56):
                arr[y, x] = clamp_rgb(116 + grain, 94 + grain, 58 + grain)
            else:
                cx = abs(x - 31.5)
                cy = abs((y % 16) - 7.5)
                manh = cx + cy
                # Crisp readable 1px Gothic diamond filigree (#783240 -> 120, 50, 64)
                is_fil = (abs(manh - 6.8) < 0.72) or (abs(cx - 12.5) < 0.6 and (y % 4 == 0))
                is_dot = (abs(cx - 0.5) < 0.7 and (y % 16 == 8)) or (abs(cx - 12.5) < 0.6 and (y % 16 == 0))
                if is_dot:
                    arr[y, x] = clamp_rgb(168 + grain, 138 + grain, 84 + grain)
                elif is_fil:
                    arr[y, x] = clamp_rgb(120 + weave, 50 + weave, 64 + weave)
                else:
                    band = 2 if (y % 8 < 4) else 0
                    arr[y, x] = clamp_rgb(
                        78 + band + weave + grain,
                        30 + band + weave + grain,
                        40 + band + weave + grain,
                        24,
                        108,
                    )

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_qa_sheet(tex_map: dict[str, Image.Image]) -> None:
    tile_disp = 64
    grid_px = tile_disp * 3
    pad = 24
    header_h = 34
    cols, rows = 3, 2
    W = cols * grid_px + (cols + 1) * pad
    H = rows * (grid_px + header_h) + (rows + 1) * pad + 42

    sheet = Image.new("RGB", (W, H), (26, 24, 30))
    draw = ImageDraw.Draw(sheet)
    draw.text((pad, 14), "Tahap 10A — Noble Manor (noble_manor) 3x3 Seamless Texture QA (64x64 @ 32 px/m)", fill=(224, 214, 198))

    for idx, (name, img) in enumerate(tex_map.items()):
        c = idx % cols
        r = idx // cols
        ox = pad + c * (grid_px + pad)
        oy = 42 + pad + r * (grid_px + header_h + pad)
        draw.text((ox, oy), name, fill=(208, 196, 178))
        rgb = img.convert("RGB")
        for gy in range(3):
            for gx in range(3):
                sheet.paste(rgb, (ox + gx * tile_disp, oy + header_h + gy * tile_disp))
        draw.rectangle([ox - 1, oy + header_h - 1, ox + grid_px, oy + header_h + grid_px], outline=(98, 92, 102), width=1)

    sheet.save(QA_OUT, "PNG")
    print(f"Saved QA sheet: {QA_OUT}")


def main() -> None:
    builders = {
        "stone_manor_dark_warm.png": build_stone_manor_dark_warm,
        "roof_manor_slate_steep.png": build_roof_manor_slate_steep,
        "wood_manor_ebony_panel.png": build_wood_manor_ebony_panel,
        "door_manor_gothic_ebony.png": build_door_manor_gothic_ebony,
        "floor_manor_stone_dark.png": build_floor_manor_stone_dark,
        "carpet_manor_burgundy.png": build_carpet_manor_burgundy,
    }
    generated = {}
    for fname, fn in builders.items():
        img = fn()
        out = TEX_DIR / fname
        img.save(out, "PNG")
        generated[fname] = img
        print(f"Saved texture: {out} ({img.size})")
    build_qa_sheet(generated)


if __name__ == "__main__":
    main()
