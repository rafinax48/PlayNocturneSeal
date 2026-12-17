import math
import pathlib
import random
from PIL import Image

OUT_DIR = pathlib.Path("assets/buildings/textures")
TEST_OUT = pathlib.Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\guild_hall_textures_3x3.png")
W, H = 64, 64


def clamp(v: float, lo: int = 0, hi: int = 255) -> int:
    return max(lo, min(hi, int(round(v))))


def lerp_col(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return (
        clamp(a[0] + (b[0] - a[0]) * t),
        clamp(a[1] + (b[1] - a[1]) * t),
        clamp(a[2] + (b[2] - a[2]) * t),
    )


def add_noise(c: tuple[int, int, int], delta: int) -> tuple[int, int, int]:
    return (clamp(c[0] + delta), clamp(c[1] + delta), clamp(c[2] + delta))


def p_hash(x: int, y: int, seed: int) -> float:
    # Deterministic periodic hash (exact wrap mod 64)
    wx = x % W
    wy = y % H
    n = (wx * 374761393 + wy * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def build_stone_foundation_dark() -> Image.Image:
    # Palette from style sheet: mortar #1C2029, base #3B414D, highlight #545D6B, bevel shadow #2A2F39
    mortar = (28, 32, 41)
    shadow = (42, 47, 57)
    base = (59, 65, 77)
    hi = (86, 95, 108)

    img = Image.new("RGBA", (W, H), (*mortar, 255))
    px = img.load()

    rows = 4  # 16px tall per course
    cols = 2  # 32px wide per block
    row_h = H // rows
    col_w = W // cols

    for y in range(H):
        course = y // row_h
        ly = y % row_h
        offset = (col_w // 2) if (course % 2 == 1) else 0
        for x in range(W):
            sx = (x + offset) % W
            block_id = sx // col_w
            lx = sx % col_w

            # Clean 1px mortar seam on top (ly==0) and left (lx==0), plus rounded corners
            is_mortar = (ly == 0) or (lx == 0) or (ly == 1 and (lx == 1 or lx == col_w - 1)) or (ly == row_h - 1 and (lx == 1 or lx == col_w - 1))
            if is_mortar:
                c = add_noise(mortar, -2 if p_hash(x, y, 11) < 0.4 else 2)
            elif ly == 1 or lx == 1:
                c = hi
            elif ly == row_h - 1 or lx == col_w - 1:
                c = shadow
            else:
                n = p_hash(x, y, 17 + course * 5 + block_id)
                tone = (p_hash(block_id, course, 99) - 0.5) * 12
                c = add_noise(base, int(tone + (n - 0.5) * 10))
                # Subtle stone pit pixel
                if n < 0.08:
                    c = shadow
                elif n > 0.94:
                    c = hi
            px[x, y] = (*c, 255)
    return img


def build_brick_red_oven() -> Image.Image:
    # Style sheet red brick & mortar: mortar #2B2428, dark #6B2A26, mid #964137, light #B45747
    mortar = (43, 36, 40)
    shadow = (107, 42, 38)
    base = (150, 65, 55)
    hi = (180, 87, 71)

    img = Image.new("RGBA", (W, H), (*mortar, 255))
    px = img.load()

    rows = 8  # 8px tall per brick row
    cols = 4  # 16px wide per brick
    row_h = H // rows
    col_w = W // cols

    for y in range(H):
        course = y // row_h
        ly = y % row_h
        offset = (col_w // 2) if (course % 2 == 1) else 0
        for x in range(W):
            sx = (x + offset) % W
            bid = sx // col_w
            lx = sx % col_w
            if ly == 0 or lx == 0:
                c = add_noise(mortar, 2 if p_hash(x, y, 21) > 0.5 else -2)
            elif ly == 1 or lx == 1:
                c = lerp_col(base, hi, 0.75)
            elif ly == row_h - 1 or lx == col_w - 1:
                c = shadow
            else:
                bvar = (p_hash(bid, course, 43) - 0.5) * 18
                n = (p_hash(x, y, 31) - 0.5) * 8
                c = add_noise(base, int(bvar + n))
            px[x, y] = (*c, 255)
    return img


def build_plaster_aged_cream() -> Image.Image:
    # Style sheet weathered cream plaster: #D9CCAE base, #ECE1C6 highlight, #B8A788 shadow, #8F7C60 cracks
    base = (217, 204, 174)
    hi = (232, 221, 196)
    sh = (184, 167, 136)
    crack = (140, 121, 95)

    img = Image.new("RGBA", (W, H), (*base, 255))
    px = img.load()

    # Periodic subtle mottled patches using seamless trig harmonics
    for y in range(H):
        vy = y * 2.0 * math.pi / H
        for x in range(W):
            vx = x * 2.0 * math.pi / W
            wave = (
                math.sin(vx * 2.0 + math.cos(vy * 2.0)) * 0.4
                + math.cos(vy * 3.0 - vx) * 0.35
                + math.sin((vx + vy) * 2.0) * 0.25
            )
            n = p_hash(x, y, 55)
            if wave > 0.38:
                c = lerp_col(base, hi, 0.6)
            elif wave < -0.35:
                c = lerp_col(base, sh, 0.55)
            else:
                c = base
            c = add_noise(c, int((n - 0.5) * 8))
            px[x, y] = (*c, 255)

    # Periodic hairline cracks (mod 64 wrapped!)
    rng = random.Random(707)
    for _ in range(4):
        cx = rng.randrange(W)
        cy = rng.randrange(H)
        for step in range(9):
            px[cx % W, cy % H] = (*crack, 255)
            cx += rng.choice([-1, 0, 1, 1])
            cy += rng.choice([0, 1])
    return img


def build_wood_dark_beams() -> Image.Image:
    # Dark oak timber from style sheet: #3D2B1F dark, #573E2C mid, #6E513A hi, #2A1C14 seam
    seam = (42, 28, 20)
    dark = (61, 43, 31)
    mid = (87, 62, 44)
    hi = (110, 81, 58)

    img = Image.new("RGBA", (W, H), (*mid, 255))
    px = img.load()
    plank_h = 16
    for y in range(H):
        ly = y % plank_h
        p_idx = y // plank_h
        for x in range(W):
            if ly == 0:
                c = seam
            elif ly == 1:
                c = hi
            elif ly == plank_h - 1:
                c = dark
            else:
                grain = math.sin((y * 0.9 + math.sin(x * 2.0 * math.pi / W) * 1.4 + p_idx * 2.1))
                n = p_hash(x, y, 81 + p_idx)
                if grain > 0.45:
                    c = lerp_col(mid, hi, 0.45)
                elif grain < -0.5:
                    c = lerp_col(mid, dark, 0.55)
                else:
                    c = mid
                c = add_noise(c, int((n - 0.5) * 6))
            px[x, y] = (*c, 255)
    return img


def build_wood_floor_warm() -> Image.Image:
    # Warm wooden floorboards from style sheet: seam #472E1D, dark #6B492D, base #8F633E, hi #AC7A4F
    seam = (69, 45, 29)
    dark = (107, 73, 45)
    base = (143, 99, 62)
    hi = (172, 122, 79)

    img = Image.new("RGBA", (W, H), (*base, 255))
    px = img.load()

    rows = 8  # 8px tall planks
    plank_w = 32
    for y in range(H):
        row = y // rows
        ly = y % rows
        offset = (row * 19) % plank_w
        for x in range(W):
            sx = (x + offset) % W
            bid = sx // plank_w
            lx = sx % plank_w
            if ly == 0 or lx == 0:
                c = seam
            elif ly == 1:
                c = lerp_col(base, hi, 0.6)
            elif ly == rows - 1:
                c = dark
            else:
                bvar = (p_hash(bid, row, 105) - 0.5) * 14
                grain = (p_hash(x // 3, y, 111) - 0.5) * 10
                c = add_noise(base, int(bvar + grain))
                # Nail dots near board ends
                if lx in (2, plank_w - 2) and ly in (2, rows - 2):
                    c = seam
            px[x, y] = (*c, 255)
    return img


def build_roof_slate_blue() -> Image.Image:
    # Overlapping blue-slate roof shingles from style sheet: shadow #262E3D, dark #3E4A5E, base #56657D, hi #70829C
    edge = (38, 46, 61)
    dark = (62, 74, 94)
    base = (86, 101, 125)
    hi = (112, 130, 156)

    img = Image.new("RGBA", (W, H), (*base, 255))
    px = img.load()

    rows = 4  # 16px per shingle row
    cols = 4  # 16px wide per shingle
    row_h = H // rows
    col_w = W // cols

    for y in range(H):
        row = y // row_h
        ly = y % row_h
        offset = (col_w // 2) if (row % 2 == 1) else 0
        for x in range(W):
            sx = (x + offset) % W
            cid = sx // col_w
            lx = sx % col_w
            # Rounded bottom tip of overlapping shingle
            tip_cut = row_h - 1 - (1 if lx in (0, col_w - 1) else 0)
            if lx == 0 or ly == tip_cut:
                c = edge
            elif ly == tip_cut - 1:
                c = dark
            elif ly == 0:
                c = edge
            elif ly == 1:
                c = hi
            else:
                svar = (p_hash(cid, row, 141) - 0.5) * 14
                n = (p_hash(x, y, 149) - 0.5) * 8
                c = add_noise(base, int(svar + n))
            px[x, y] = (*c, 255)
    return img


def build_carpet_guild_purple() -> Image.Image:
    # Muted dusty purple cloth with antique-gold woven border motif (zero neon)
    deep_p = (45, 27, 70)    # #2D1B46
    muted_p = (94, 69, 112)  # #5E4570
    soft_p = (118, 89, 134)
    gold = (176, 145, 76)

    img = Image.new("RGBA", (W, H), (*muted_p, 255))
    px = img.load()
    for y in range(H):
        for x in range(W):
            if x in (0, W - 1) or y in (0, H - 1):
                c = deep_p
            elif x in (3, W - 4) or y in (3, H - 4):
                c = gold if ((x + y) % 2 == 0) else deep_p
            elif x in (5, W - 6) or y in (5, H - 6):
                c = deep_p
            else:
                # Subtle diagonal diamond weave
                dx = abs((x % 16) - 8)
                dy = abs((y % 16) - 8)
                if dx + dy == 6:
                    c = soft_p
                elif dx + dy == 0:
                    c = gold
                else:
                    c = add_noise(muted_p, int((p_hash(x, y, 201) - 0.5) * 10))
            px[x, y] = (*c, 255)
    return img


def build_window_leaded_glass() -> Image.Image:
    # Diamond-leaded glass window pane with warm amber glow center and muted edge falloff
    lead = (38, 32, 42)
    amber_outer = (178, 108, 44)
    amber_mid = (224, 152, 66)
    amber_core = (242, 198, 108)

    img = Image.new("RGBA", (W, H), (*lead, 255))
    px = img.load()
    cx, cy = W * 0.5, H * 0.5
    for y in range(H):
        for x in range(W):
            if x < 2 or x >= W - 2 or y < 2 or y >= H - 2:
                c = lead
            else:
                # Diamond lattice lines every 16px
                d1 = abs((x + y) % 16 - 8)
                d2 = abs((x - y) % 16 - 8)
                if d1 == 0 or d2 == 0:
                    c = lead
                else:
                    dist = math.hypot((x - cx) / (W * 0.55), (y - cy) / (H * 0.55))
                    t = max(0.0, min(1.0, 1.0 - dist))
                    c = lerp_col(amber_outer, amber_mid, min(1.0, t * 1.3))
                    if t > 0.55:
                        c = lerp_col(c, amber_core, (t - 0.55) / 0.45)
                    c = add_noise(c, int((p_hash(x, y, 233) - 0.5) * 8))
            px[x, y] = (*c, 255)
    return img


def tile_3x3(img: Image.Image) -> Image.Image:
    out = Image.new("RGBA", (W * 3, H * 3))
    for gy in range(3):
        for gx in range(3):
            out.paste(img, (gx * W, gy * H))
    return out


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    builders = {
        "stone_foundation_dark.png": build_stone_foundation_dark,
        "brick_red_oven.png": build_brick_red_oven,
        "plaster_aged_cream.png": build_plaster_aged_cream,
        "wood_dark_beams.png": build_wood_dark_beams,
        "wood_floor_warm.png": build_wood_floor_warm,
        "roof_slate_blue.png": build_roof_slate_blue,
        "carpet_guild_purple.png": build_carpet_guild_purple,
        "window_leaded_glass.png": build_window_leaded_glass,
    }
    generated = {}
    for fname, fn in builders.items():
        im = fn()
        im.save(OUT_DIR / fname, format="PNG")
        generated[fname] = im
        print("WROTE:", OUT_DIR / fname, im.size)

    # Save 3x3 tiling verification sheet for wall, brick, floor, roof
    grid = Image.new("RGBA", (W * 6 + 24, H * 6 + 24), (20, 18, 28, 255))
    grid.paste(tile_3x3(generated["stone_foundation_dark.png"]), (0, 0))
    grid.paste(tile_3x3(generated["brick_red_oven.png"]), (W * 3 + 24, 0))
    grid.paste(tile_3x3(generated["wood_floor_warm.png"]), (0, H * 3 + 24))
    grid.paste(tile_3x3(generated["roof_slate_blue.png"]), (W * 3 + 24, H * 3 + 24))
    grid = grid.resize((grid.width * 2, grid.height * 2), Image.Resampling.NEAREST)
    grid.save(TEST_OUT, format="PNG")
    print("WROTE_3X3_TEST:", TEST_OUT, grid.size)


if __name__ == "__main__":
    main()
