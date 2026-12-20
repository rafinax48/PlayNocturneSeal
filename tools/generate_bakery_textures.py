import pathlib
import random
import numpy as np
from PIL import Image

TEX_DIR = pathlib.Path("assets/buildings/textures")
PROP_DIR = pathlib.Path("assets/buildings/props")
PREVIEW_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\bakery_textures_3x3_qa.png"
)
SIZE = 64


def build_roof_bakery_brown_shingles() -> Image.Image:
    """
    Crisp 64x64 (2.0m x 2.0m at 32 px/m) seamless darker weathered chestnut-brown
    wood shingles with staggered courses, 1px dark underlap shadow, subtle grain,
    and distinct olive-moss patches (cokelat gelap berlumut).
    """
    rng = random.Random(7101)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    arr[:, :] = [28, 19, 14]  # dark underlap shadow seam

    course_h = 8
    row_patterns = [
        [8, 9, 7, 8, 9, 8, 7, 8],
        [9, 7, 8, 9, 8, 7, 8, 8],
        [7, 8, 9, 8, 7, 9, 8, 8],
        [8, 9, 8, 7, 8, 9, 7, 8],
        [9, 8, 7, 9, 8, 8, 7, 8],
        [8, 7, 9, 8, 9, 7, 8, 8],
        [7, 9, 8, 8, 7, 9, 8, 8],
        [9, 8, 8, 7, 9, 8, 7, 8],
    ]
    row_offsets = [0, 4, 1, 5, 2, 6, 3, 7]

    base_shingles = [
        (84, 52, 34),
        (74, 46, 30),
        (94, 60, 38),
        (66, 42, 27),
        (78, 49, 32),
    ]
    moss_tones = [
        (64, 82, 42),
        (52, 68, 36),
        (74, 92, 48),
    ]

    for row_idx in range(8):
        y0 = row_idx * course_h
        widths = row_patterns[row_idx]
        cur_x = row_offsets[row_idx]
        for w_tab in widths:
            br, bg, bb = rng.choice(base_shingles)
            chip_left = rng.random() < 0.35
            chip_right = rng.random() < 0.35
            tab_mossy = rng.random() < 0.24
            moss_side = rng.choice([0, 1])
            for ly in range(course_h - 1):
                py = (y0 + ly) % SIZE
                for lx in range(1, w_tab):
                    px = (cur_x + lx) % SIZE
                    if ly == course_h - 2 and ((lx == 1 and chip_left) or (lx == w_tab - 1 and chip_right)):
                        continue
                    dr = dg = db = 0
                    if ly == 0:
                        dr, dg, db = -14, -10, -8
                    elif ly == 1:
                        dr, dg, db = 8, 6, 4
                    elif ly == course_h - 2:
                        dr, dg, db = 10, 7, 4
                    else:
                        grain = rng.randint(-4, 4)
                        if ((lx * 3 + ly) % 7) == 0:
                            grain -= 6
                        dr, dg, db = grain, int(grain * 0.72), int(grain * 0.5)

                    # Olive-moss clusters along upper/tucked seams & weathered tabs
                    is_moss_edge = (ly in (1, 2) and rng.random() < 0.14)
                    is_moss_patch = tab_mossy and (ly in (1, 2, 3)) and ((lx <= 3) if moss_side == 0 else (lx >= w_tab - 3)) and rng.random() < 0.72
                    if is_moss_edge or is_moss_patch:
                        mr, mg, mb = rng.choice(moss_tones)
                        arr[py, px] = [mr + rng.randint(-4, 4), mg + rng.randint(-4, 4), mb + rng.randint(-3, 3)]
                    else:
                        arr[py, px, 0] = max(24, min(145, br + dr))
                        arr[py, px, 1] = max(18, min(104, bg + dg))
                        arr[py, px, 2] = max(14, min(72, bb + db))
            cur_x += w_tab

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return img.convert("RGBA")


def build_plaster_bakery_peeling() -> Image.Image:
    """
    Crisp 64x64 (2.0m x 2.0m at 32 px/m) seamless aged warm parchment-ochre plaster
    with rich mottling and clearly visible umber hairline cracks (never blows out white).
    """
    rng = random.Random(7102)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    arr[:, :] = [156, 140, 114]

    for _ in range(38):
        cx = rng.randint(0, SIZE - 1)
        cy = rng.randint(0, SIZE - 1)
        rw = rng.randint(4, 10)
        rh = rng.randint(3, 8)
        tone = rng.choice([-14, -10, 8, 13])
        for dy in range(-rh, rh + 1):
            for dx in range(-rw, rw + 1):
                if (dx * dx) / float(rw * rw) + (dy * dy) / float(rh * rh) <= 1.0:
                    py = (cy + dy) % SIZE
                    px = (cx + dx) % SIZE
                    arr[py, px, 0] += tone
                    arr[py, px, 1] += int(tone * 0.90)
                    arr[py, px, 2] += int(tone * 0.78)

    for y in range(SIZE):
        for x in range(SIZE):
            n = rng.randint(-5, 5)
            arr[y, x, 0] = max(112, min(184, arr[y, x, 0] + n))
            arr[y, x, 1] = max(98, min(168, arr[y, x, 1] + n))
            arr[y, x, 2] = max(78, min(140, arr[y, x, 2] + n))

    cracks = [(14, 12, 10), (42, 28, 12), (26, 48, 9), (52, 10, 8)]
    for sx, sy, length in cracks:
        cx, cy = sx, sy
        for _step in range(length):
            arr[cy % SIZE, cx % SIZE] = [92, 76, 58]
            arr[(cy + 1) % SIZE, cx % SIZE] = [114, 98, 76]
            cx += rng.choice([-1, 0, 1, 1])
            cy += rng.choice([0, 1, 1])

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return img.convert("RGBA")


def build_awning_bakery_stripes() -> Image.Image:
    """
    Crisp 64x64 seamless burgundy-red and warm-cream cloth stripes for bakery shop awning.
    """
    rng = random.Random(7103)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    stripe_w = 8  # 8 stripes across 64px

    for y in range(SIZE):
        shade_y = -20 if y >= 56 else (-8 if y >= 48 else (8 if y <= 5 else 0))
        weave_y = -4 if (y % 2 == 0) else 3
        for x in range(SIZE):
            stripe_idx = x // stripe_w
            in_stripe_x = x % stripe_w
            is_red = (stripe_idx % 2) == 0
            if is_red:
                br, bg, bb = 144, 58, 54
            else:
                br, bg, bb = 228, 210, 176

            seam = -14 if in_stripe_x in (0, stripe_w - 1) else 0
            noise = rng.randint(-3, 3)
            delta = shade_y + weave_y + seam + noise
            arr[y, x, 0] = max(40, min(244, br + delta))
            arr[y, x, 1] = max(24, min(230, bg + int(delta * 0.85)))
            arr[y, x, 2] = max(22, min(204, bb + int(delta * 0.78)))

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return img.convert("RGBA")


def build_door_bakery_arched() -> Image.Image:
    """
    Crisp 64x64 1:1 warm honey-oak bakery door leaf with arched top frame silhouette,
    warm amber glowing arched glass upper window with mullion cross, and wrought-iron handle.
    """
    rng = random.Random(7104)
    arr = np.zeros((SIZE, SIZE, 4), dtype=np.uint8)
    plank_bounds = [0, 13, 26, 39, 52, 64]
    plank_shades = [
        (146, 94, 54),
        (158, 104, 62),
        (136, 86, 48),
        (152, 98, 57),
        (142, 90, 51),
    ]

    for y in range(SIZE):
        for x in range(SIZE):
            # Subtle arched wood border shadow on top corners
            dx = (x - 31.5) / 31.0
            arch_edge_y = 14.0 * (dx * dx)
            is_border = (x <= 2 or x >= SIZE - 3 or y <= 2 or y >= SIZE - 2 or y <= arch_edge_y + 2.0)
            if is_border:
                arr[y, x] = [68, 42, 26, 255]
                continue

            # Identify vertical plank
            p_idx = 0
            is_seam = False
            for idx in range(len(plank_bounds) - 1):
                if plank_bounds[idx] <= x < plank_bounds[idx + 1]:
                    p_idx = idx
                    if x == plank_bounds[idx] and idx > 0:
                        is_seam = True
                    break

            if is_seam or y in (34, 35, 58):
                arr[y, x] = [78, 48, 29, 255]
                continue

            br, bg, bb = plank_shades[p_idx]
            grain = rng.randint(-6, 6)
            if ((x * 5 + y // 3) % 9) == 0:
                grain -= 8
            wear = -12 if y > 56 else 0
            r = max(56, min(215, br + grain + wear))
            g = max(36, min(158, bg + int(grain * 0.78) + wear))
            b = max(22, min(105, bb + int(grain * 0.56) + wear))
            arr[y, x] = [r, g, b, 255]

    # Glowing arched upper windowpane (x = 18..45, y = 10..29)
    wcx, wcy = 31.5, 19.0
    for y in range(9, 31):
        for x in range(17, 47):
            inside_rect = (18 <= x <= 45 and 18 <= y <= 29)
            dist_top = ((x - wcx) ** 2 + (y - 18.5) ** 2) ** 0.5
            inside_arch = (y < 18 and dist_top <= 13.5)
            if not (inside_rect or inside_arch):
                continue
            on_rim = (
                x in (18, 45)
                or y == 29
                or (y < 18 and dist_top >= 11.8)
            )
            on_mullion = (x in (31, 32) or y in (20, 21))
            if on_rim:
                arr[y, x] = [56, 36, 23, 255]
            elif on_mullion:
                arr[y, x] = [44, 30, 24, 255]
            else:
                glow_d = ((x - 31.5) ** 2 + (y - 20.0) ** 2) ** 0.5
                t = max(0.0, 1.0 - glow_d / 16.0)
                arr[y, x] = [
                    int(238 + 17 * t),
                    int(176 + 64 * t),
                    int(78 + 92 * t),
                    255,
                ]

    # Iron hinge straps on left, bright perimeter iron studs (paku besi), and latch handle on right
    for hy in (16, 46):
        arr[hy : hy + 4, 3:18] = [36, 38, 46, 255]
        arr[hy + 1 : hy + 3, 6:8] = [176, 184, 202, 255]
        arr[hy + 1 : hy + 3, 13:15] = [176, 184, 202, 255]

    stud_pts = [
        (7, 22), (7, 36), (7, 55),
        (55, 16), (55, 28), (55, 48), (55, 55),
        (19, 36), (31, 36), (43, 36),
        (19, 55), (31, 55), (43, 55),
    ]
    for sx, sy in stud_pts:
        arr[sy : sy + 2, sx : sx + 2] = [176, 184, 202, 255]
        arr[sy + 2, sx : sx + 2] = [34, 36, 44, 255]

    arr[36:43, 50:54] = [44, 46, 54, 255]
    arr[38:40, 46:52] = [176, 184, 202, 255]

    return Image.fromarray(arr, mode="RGBA")


def build_decal_peeling_brick() -> Image.Image:
    """
    64x64 transparent RGBA organic ragged patch of exposed red bricks with peeling plaster edge.
    """
    rng = random.Random(7105)
    brick_img = Image.open(TEX_DIR / "brick_red_oven.png").convert("RGB")
    brick_arr = np.array(brick_img)
    bh, bw, _ = brick_arr.shape

    out = np.zeros((SIZE, SIZE, 4), dtype=np.uint8)
    cx, cy = 32.0, 32.0
    for y in range(6, 58):
        for x in range(6, 58):
            nx = (x - cx) / 21.0
            ny = (y - cy) / 18.0
            wobble = 0.24 * np.sin(x * 0.42 + y * 0.18) + 0.16 * np.cos(y * 0.51 - x * 0.22)
            d = (nx * nx + ny * ny) ** 0.5 + wobble
            if d <= 0.72:
                col = brick_arr[y % bh, x % bw]
                out[y, x] = [int(col[0]), int(col[1]), int(col[2]), 255]
            elif d <= 0.84:
                # Inner dark cast shadow under broken plaster lip
                col = brick_arr[y % bh, x % bw]
                out[y, x] = [max(20, int(col[0] * 0.52)), max(15, int(col[1] * 0.52)), max(12, int(col[2] * 0.52)), 255]
            elif d <= 0.96:
                # Curled aged plaster flake rim
                v = rng.randint(-6, 8)
                out[y, x] = [min(210, 166 + v), min(195, 148 + v), min(168, 122 + v), 235]

    return Image.fromarray(out, mode="RGBA")


def build_decal_flour_footprints() -> Image.Image:
    """
    64x128 transparent RGBA scattered white flour dust + bakery boot footprints trail.
    """
    rng = random.Random(7106)
    w, h = 64, 128
    out = np.zeros((h, w, 4), dtype=np.uint8)

    # Dusty flour smudges around base
    for _ in range(95):
        fx = rng.randint(10, 54)
        fy = rng.randint(6, 122)
        alpha = rng.randint(45, 130)
        out[fy, fx] = [240, 234, 222, alpha]

    steps = [
        (22, 108, -1),
        (38, 92, 1),
        (24, 72, -1),
        (39, 54, 1),
        (23, 34, -1),
        (38, 16, 1),
    ]
    for sx, sy, side in steps:
        # Boot sole silhouette (4x7 front + 3x4 heel)
        for dy in range(-4, 5):
            for dx in range(-2, 3):
                if dy == 1 and abs(dx) >= 2:
                    continue
                if abs(dx) == 2 and abs(dy) >= 3:
                    continue
                px = sx + dx + side * (1 if dy < 0 else 0)
                py = sy + dy
                if 0 <= px < w and 0 <= py < h:
                    shade = rng.randint(226, 248)
                    out[py, px] = [shade, shade - 5, shade - 12, rng.randint(175, 225)]

    return Image.fromarray(out, mode="RGBA")


def build_decal_soot_smudge() -> Image.Image:
    """
    64x64 transparent RGBA organic pixelated charcoal soot stain rising upward from oven arch.
    """
    rng = random.Random(7107)
    out = np.zeros((SIZE, SIZE, 4), dtype=np.uint8)
    for y in range(6, 62):
        for x in range(8, 56):
            nx = (x - 31.5) / 18.0
            ny = (y - 46.0) / 34.0
            # Taper plume upward
            if y < 46:
                nx *= 1.0 + (46.0 - y) * 0.024
            d = (nx * nx + (ny * 0.72) ** 2) ** 0.5 + 0.16 * np.sin(x * 0.45 + y * 0.35)
            if d < 0.85:
                alpha = int(max(0.0, min(200.0, (0.85 - d) * 260.0)) + rng.randint(-18, 18))
                alpha = max(0, min(210, alpha))
                if alpha > 24:
                    c = rng.randint(22, 42)
                    out[y, x] = [c, c - 3, c - 4, alpha]
    return Image.fromarray(out, mode="RGBA")


def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    PROP_DIR.mkdir(parents=True, exist_ok=True)

    roof = build_roof_bakery_brown_shingles()
    plaster = build_plaster_bakery_peeling()
    awning = build_awning_bakery_stripes()
    door = build_door_bakery_arched()

    peeling = build_decal_peeling_brick()
    flour = build_decal_flour_footprints()
    soot = build_decal_soot_smudge()

    outputs = [
        (TEX_DIR / "roof_bakery_brown_shingles.png", roof),
        (TEX_DIR / "plaster_bakery_peeling.png", plaster),
        (TEX_DIR / "awning_bakery_stripes.png", awning),
        (TEX_DIR / "door_bakery_arched.png", door),
        (PROP_DIR / "decal_peeling_brick.png", peeling),
        (PROP_DIR / "decal_flour_footprints.png", flour),
        (PROP_DIR / "decal_soot_smudge.png", soot),
    ]
    for path, im in outputs:
        im.save(path, format="PNG")
        print("WROTE:", path, im.size)

    # 3x3 seamless check sheet for roof, plaster, awning + door & decals preview
    pw, ph = 860, 440
    prev = Image.new("RGBA", (pw, ph), (28, 26, 36, 255))

    def paste_3x3(tex: Image.Image, ox: int, oy: int) -> None:
        t3 = Image.new("RGBA", (SIZE * 3, SIZE * 3))
        for gy in range(3):
            for gx in range(3):
                t3.paste(tex, (gx * SIZE, gy * SIZE))
        prev.paste(t3, (ox, oy), t3)

    paste_3x3(roof, 16, 16)
    paste_3x3(plaster, 224, 16)
    paste_3x3(awning, 432, 16)

    dz = door.resize((192, 192), Image.Resampling.NEAREST)
    prev.paste(dz, (644, 16), dz)

    pz = peeling.resize((128, 128), Image.Resampling.NEAREST)
    prev.paste(pz, (16, 240), pz)
    fz = flour.resize((96, 192), Image.Resampling.NEAREST)
    prev.paste(fz, (176, 224), fz)
    sz = soot.resize((128, 128), Image.Resampling.NEAREST)
    prev.paste(sz, (304, 240), sz)

    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
