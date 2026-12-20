import pathlib
import random
import numpy as np
from PIL import Image

TEX_DIR = pathlib.Path("assets/buildings/textures")
PREVIEW_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\market_textures_3x3_qa.png"
)
SIZE = 64


def build_tent_market_patchwork() -> Image.Image:
    """
    Crisp 64x64 (2.0m x 2.0m at 32 px/m) seamless muted stitched patchwork canvas
    combining olive-sage green, faded burgundy-maroon, and aged ochre-cream panels
    with stitch seams, small fabric patches, and subtle cloth creases.
    """
    rng = random.Random(8101)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)

    # Panel palette (muted, desaturated cozy night-market cloth)
    sage = (92, 108, 78)
    burgundy = (122, 62, 64)
    ochre = (158, 138, 98)

    # 3 vertical strips (x: 0..21, 21..43, 43..64) divided horizontally with staggered seams
    for y in range(SIZE):
        fold = int(round(6.0 * np.sin(y * 0.25) + 3.0 * np.cos(y * 0.6)))
        for x in range(SIZE):
            col_band = 0 if x < 21 else (1 if x < 43 else 2)
            row_split = 32 if col_band == 0 else (24 if col_band == 1 else 40)
            row_band = 0 if y < row_split else 1
            color_grid = [
                [ochre, sage, burgundy],
                [sage, burgundy, ochre],
            ]
            br, bg, bb = color_grid[row_band][col_band]

            # Stitched panel seams
            is_v_seam = (x in (0, 21, 43))
            is_h_seam = (y == row_split or y == 0)
            if is_v_seam or is_h_seam:
                # Alternating dark seam thread & muted tan stitch
                is_stitch = ((y % 4 == 1) if is_v_seam else (x % 4 == 1))
                if is_stitch:
                    arr[y, x] = [148, 130, 96]
                else:
                    arr[y, x] = [max(24, br - 36), max(20, bg - 32), max(18, bb - 28)]
                continue

            weave = 4 if ((x + y) % 2 == 0) else -4
            grain = rng.randint(-4, 4)
            delta = fold + weave + grain
            arr[y, x, 0] = max(34, min(195, br + delta))
            arr[y, x, 1] = max(28, min(176, bg + int(delta * 0.9)))
            arr[y, x, 2] = max(24, min(145, bb + int(delta * 0.8)))

    # Add two sewn repair patches (anti-slop lived-in detail)
    patches = [
        (7, 10, 8, 7, burgundy),
        (28, 38, 9, 8, sage),
        (49, 14, 8, 9, ochre),
    ]
    for px, py, pw, ph, pcol in patches:
        for dy in range(ph):
            for dx in range(pw):
                yy = (py + dy) % SIZE
                xx = (px + dx) % SIZE
                is_border = (dx in (0, pw - 1) or dy in (0, ph - 1))
                if is_border:
                    arr[yy, xx] = [166, 148, 114] if ((dx + dy) % 2 == 0) else [46, 36, 30]
                else:
                    n = rng.randint(-5, 5)
                    arr[yy, xx] = [
                        max(30, min(190, pcol[0] + n)),
                        max(26, min(172, pcol[1] + n)),
                        max(22, min(142, pcol[2] + n)),
                    ]

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_canopy_market_stripes() -> Image.Image:
    """
    Crisp 64x64 seamless muted 3-color cloth stripes (faded burgundy, dusty indigo-slate,
    muted ochre-gold) for interior stall canopies.
    """
    rng = random.Random(8102)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    colors = [
        (126, 58, 56),   # faded burgundy
        (76, 86, 108),   # dusty indigo-slate
        (158, 128, 76),  # muted ochre-gold
    ]
    # 6 stripes across 64px (widths sum cleanly to 64: 11,11,10,11,11,10)
    bounds = [0, 11, 22, 32, 43, 54, 64]

    for y in range(SIZE):
        weave_y = -4 if (y % 2 == 0) else 3
        fold_y = int(round(5.0 * np.sin(y * 0.2)))
        for x in range(SIZE):
            idx = 0
            in_seam = False
            for bi in range(6):
                if bounds[bi] <= x < bounds[bi + 1]:
                    idx = bi % 3
                    if x == bounds[bi] or x == bounds[bi + 1] - 1:
                        in_seam = True
                    break
            br, bg, bb = colors[idx]
            seam = -16 if in_seam else 0
            d = weave_y + fold_y + seam + rng.randint(-3, 3)
            arr[y, x, 0] = max(28, min(200, br + d))
            arr[y, x, 1] = max(26, min(182, bg + int(d * 0.9)))
            arr[y, x, 2] = max(24, min(152, bb + int(d * 0.85)))

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_door_market_double_gate() -> Image.Image:
    """
    Crisp 64x64 1:1 warm honey-oak studded double wooden market gates with dark center
    split, horizontal iron hinge straps, bright rivets, and twin wrought-iron pull rings.
    """
    rng = random.Random(8103)
    arr = np.zeros((SIZE, SIZE, 4), dtype=np.uint8)
    plank_shades = [
        (158, 108, 62),
        (170, 118, 68),
        (148, 100, 56),
        (164, 112, 65),
    ]

    for y in range(SIZE):
        for x in range(SIZE):
            # Crisp dark border + center split between left & right gate leaves
            if x <= 1 or x >= SIZE - 2 or y <= 1 or y >= SIZE - 2 or x in (31, 32):
                arr[y, x] = [38, 25, 17, 255]
                continue

            local_x = x if x < 31 else (x - 33)
            p_idx = (local_x // 8) % len(plank_shades)
            is_seam = (local_x % 8 == 0 and local_x > 0)
            if is_seam:
                arr[y, x] = [74, 46, 28, 255]
                continue

            br, bg, bb = plank_shades[p_idx]
            grain = rng.randint(-6, 6)
            if ((x * 5 + y // 3) % 9) == 0:
                grain -= 8
            wear = -14 if y > 55 else (8 if y < 6 else 0)
            arr[y, x] = [
                max(56, min(215, br + grain + wear)),
                max(36, min(162, bg + int(grain * 0.78) + wear)),
                max(22, min(110, bb + int(grain * 0.56) + wear)),
                255,
            ]

    # Top curved arch shadow cap for rounded gate silhouette
    for y in range(10):
        for x in range(SIZE):
            if abs(x - 31.5) > 22.0 + y * 1.1:
                arr[y, x] = [44, 29, 20, 255]

    # Twin horizontal wrought-iron hinge straps with bright iron studs
    for strap_y in (18, 46):
        for y in range(strap_y, strap_y + 5):
            for x in range(3, 61):
                if x in (30, 31, 32, 33):
                    continue
                if y == strap_y:
                    arr[y, x] = [76, 80, 92, 255]
                elif y == strap_y + 4:
                    arr[y, x] = [24, 26, 32, 255]
                else:
                    arr[y, x] = [42, 46, 56, 255]
        for sx in (7, 15, 24, 38, 47, 55):
            arr[strap_y + 1 : strap_y + 3, sx : sx + 2] = [176, 184, 204, 255]
            arr[strap_y + 3, sx : sx + 2] = [26, 28, 36, 255]

    # Twin wrought-iron pull rings near center split
    for cx in (25, 38):
        cy = 34
        arr[cy - 4 : cy - 1, cx - 1 : cx + 2] = [42, 46, 56, 255]
        for dy in range(-3, 5):
            for dx in range(-3, 4):
                d2 = dx * dx + dy * dy
                if 5 <= d2 <= 11:
                    arr[cy + 1 + dy, cx + dx] = [172, 180, 200, 255] if dy <= 0 else [88, 94, 110, 255]

    return Image.fromarray(arr, mode="RGBA")


def build_floor_market_cobble_worn() -> Image.Image:
    """
    Crisp 64x64 (2.0m x 2.0m at 32 px/m) seamless balanced neutral weathered market
    cobblestones with dark mortar joints and sparse golden grain/spice specks.
    """
    rng = random.Random(8104)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    arr[:, :] = [46, 44, 42]  # worn dark mortar

    course_h = 8
    row_patterns = [
        [10, 12, 10, 12, 10, 10],
        [12, 10, 10, 12, 10, 10],
        [10, 10, 12, 10, 12, 10],
        [12, 12, 10, 10, 10, 10],
        [10, 10, 10, 12, 12, 10],
        [12, 10, 12, 10, 10, 10],
        [10, 12, 10, 10, 12, 10],
        [10, 10, 12, 12, 10, 10],
    ]
    row_offsets = [0, 5, 2, 7, 4, 9, 1, 6]

    for row_idx in range(8):
        y0 = row_idx * course_h
        cur_x = row_offsets[row_idx]
        for w_stone in row_patterns[row_idx]:
            tone = rng.randint(-11, 11)
            br = 104 + tone + rng.randint(-3, 4)
            bg = 102 + tone + rng.randint(-2, 3)
            bb = 96 + int(tone * 0.9) + rng.randint(-2, 3)
            for ly in range(1, course_h):
                py = (y0 + ly) % SIZE
                for lx in range(1, w_stone):
                    px = (cur_x + lx) % SIZE
                    # Rounded stone corners
                    if ly in (1, course_h - 1) and lx in (1, w_stone - 1):
                        continue
                    bevel = 10 if ly == 1 else (-12 if ly == course_h - 1 else (6 if lx == 1 else (-8 if lx == w_stone - 1 else 0)))
                    n = rng.randint(-4, 4)
                    arr[py, px, 0] = max(42, min(168, br + bevel + n))
                    arr[py, px, 1] = max(40, min(162, bg + bevel + n))
                    arr[py, px, 2] = max(38, min(154, bb + bevel + n))
            cur_x += w_stone

    # Subtle golden grain/spice specks scattered in joints
    for _ in range(28):
        sx = rng.randint(0, SIZE - 1)
        sy = rng.randint(0, SIZE - 1)
        arr[sy, sx] = rng.choice([(168, 134, 68), (156, 118, 62), (176, 146, 84)])

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    tent = build_tent_market_patchwork()
    canopy = build_canopy_market_stripes()
    gate = build_door_market_double_gate()
    cobble = build_floor_market_cobble_worn()

    for path, im in [
        (TEX_DIR / "tent_market_patchwork.png", tent),
        (TEX_DIR / "canopy_market_stripes.png", canopy),
        (TEX_DIR / "door_market_double_gate.png", gate),
        (TEX_DIR / "floor_market_cobble_worn.png", cobble),
    ]:
        im.save(path, format="PNG")
        print("WROTE:", path, im.size)

    pw, ph = 860, 232
    prev = Image.new("RGBA", (pw, ph), (28, 26, 36, 255))

    def paste_3x3(tex: Image.Image, ox: int, oy: int) -> None:
        t3 = Image.new("RGBA", (SIZE * 3, SIZE * 3))
        for gy in range(3):
            for gx in range(3):
                t3.paste(tex, (gx * SIZE, gy * SIZE))
        prev.paste(t3, (ox, oy), t3)

    paste_3x3(tent, 16, 20)
    paste_3x3(canopy, 224, 20)
    paste_3x3(cobble, 432, 20)
    gz = gate.resize((192, 192), Image.Resampling.NEAREST)
    prev.paste(gz, (644, 20), gz)

    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
