import pathlib
import random
import numpy as np
from PIL import Image

TEX_OUT = pathlib.Path("assets/buildings/textures/stone_knight_exterior.png")
PREVIEW_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\house_se_stone_ext_3x3.png"
)
SIZE = 64


def build_stone_knight_exterior() -> Image.Image:
    """
    Crisp 64x64 (2.0m x 2.0m at 32 px/m) seamless warm taupe-gray running-bond ashlar masonry.
    8 staggered brick courses (8 px = 25cm high each), alternating widths (12-16 px), 1px dark mortar joints,
    1px subtle top bevel highlight, micro-cracks and faint moss/soot wear, zero blur.
    """
    rng = random.Random(6419)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)

    # Fill crisp dark charcoal-warm mortar base
    mortar = np.array([38, 35, 32], dtype=np.int16)
    arr[:, :] = mortar

    # 8 horizontal courses of height 8px cleanly wrapping mod 64
    course_h = 8
    row_patterns = [
        [16, 16, 16, 16],
        [12, 16, 16, 12, 8],
        [16, 14, 18, 16],
        [10, 16, 14, 16, 8],
        [18, 14, 16, 16],
        [14, 16, 12, 14, 8],
        [16, 16, 16, 16],
        [12, 14, 18, 12, 8],
    ]
    # Note: stagger starting X offsets per row so vertical mortar aligns never align cleanly
    row_offsets = [0, 7, 13, 5, 11, 3, 9, 15]

    for row_idx in range(8):
        y0 = row_idx * course_h
        y_face0 = y0 + 1
        y_face1 = y0 + course_h  # leave y0 as 1px dark mortar seam
        widths = row_patterns[row_idx]
        cur_x = row_offsets[row_idx]
        for w_brick in widths:
            x_start = cur_x + 1
            x_end = cur_x + w_brick  # 1px mortar seam at cur_x % SIZE
            cur_x += w_brick

            # Base warm taupe-gray stone shade per individual block
            tone = rng.randint(-12, 12)
            base_r = 122 + tone + rng.randint(-2, 3)
            base_g = 114 + tone + rng.randint(-2, 2)
            base_b = 101 + int(tone * 0.85) + rng.randint(-2, 2)

            for py in range(y_face0, y_face1):
                local_y = py - y_face0  # 0..6
                for px_raw in range(x_start, x_end):
                    px = px_raw % SIZE
                    # Crisp 1px top highlight bevel & bottom dark shadow edge
                    if local_y == 0:
                        dr, dg, db = 16, 15, 12
                    elif local_y == 6:
                        dr, dg, db = -18, -17, -15
                    elif px_raw == x_start:
                        dr, dg, db = 9, 8, 6
                    elif px_raw == x_end - 1:
                        dr, dg, db = -14, -13, -11
                    else:
                        grain = rng.randint(-4, 4)
                        dr, dg, db = grain, grain, int(grain * 0.9)

                    arr[py, px, 0] = max(24, min(200, base_r + dr))
                    arr[py, px, 1] = max(24, min(190, base_g + dg))
                    arr[py, px, 2] = max(22, min(172, base_b + db))

            # Subtle worn chipped corner or micro-crack on ~35% of stones
            if rng.random() < 0.35 and (x_end - x_start) >= 10:
                cx = (x_start + rng.randint(2, max(3, (x_end - x_start) - 3))) % SIZE
                cy = y_face0 + rng.randint(1, 5)
                arr[cy, cx] -= 18
                if rng.random() < 0.5:
                    arr[(cy + 1) % SIZE, (cx + 1) % SIZE] -= 14

            # Subtle organic moss/soot speck near mortar on ~25% of stones
            if rng.random() < 0.25:
                mx = (x_start + rng.randint(0, max(1, (x_end - x_start) - 2))) % SIZE
                arr[y_face0 + 5, mx, 0] -= 8
                arr[y_face0 + 5, mx, 1] += 4
                arr[y_face0 + 5, mx, 2] -= 10

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    pal = img.quantize(colors=24, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    return pal.convert("RGBA")


def main() -> None:
    TEX_OUT.parent.mkdir(parents=True, exist_ok=True)
    stone_ext = build_stone_knight_exterior()
    stone_ext.save(TEX_OUT, format="PNG")
    print("WROTE:", TEX_OUT, stone_ext.size)

    # Build 3x3 tiling test zoomed 2x Nearest for crystal-clear visual audit
    tile3 = Image.new("RGBA", (SIZE * 3, SIZE * 3))
    for gy in range(3):
        for gx in range(3):
            tile3.paste(stone_ext, (gx * SIZE, gy * SIZE))
    prev = tile3.resize((SIZE * 6, SIZE * 6), Image.Resampling.NEAREST)
    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT, prev.size)


if __name__ == "__main__":
    main()
