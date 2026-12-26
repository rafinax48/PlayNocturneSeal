"""Generate 6 seamless 64x64 (32 px/m) pixel-art shell textures for Tahap 11A: blacksmith.

Strict working-smithy palette: soot-black (#262424), iron-ash gray (#56534F), scorched brick (#5C3428),
tarnished copper/bronze (#8C6239), weathered/charred oak (#5E4530 / #6E4E34).
NO blue, NO ivory, NO burgundy.
"""

from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "buildings" / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)
QA_OUT = Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\blacksmith_textures_3x3_qa.png"
)
SIZE = 64


def clamp_rgb(r: int, g: int, b: int, lo: int = 16, hi: int = 175) -> list[int]:
    return [max(lo, min(hi, int(r))), max(lo, min(hi, int(g))), max(lo, min(hi, int(b)))]


def build_stone_forge_soot() -> Image.Image:
    """Soot-stained iron-ash stone ashlar (~0.44-0.56m staggered blocks, thin soft mortar, zero blue/olive)."""
    rng = random.Random(11101)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    course_h = 16
    row_widths = [
        [16, 18, 14, 16],
        [14, 16, 18, 16],
        [18, 14, 16, 16],
        [16, 16, 14, 18],
    ]
    row_offs = [0, 10, 22, 6]
    mortar = (58, 55, 52)

    row_bounds = []
    block_cols = {}
    for row in range(4):
        b = [0]
        for w in row_widths[row]:
            b.append(b[-1] + w)
        row_bounds.append(b)
        for col in range(4):
            v = rng.randint(-9, 10)
            warm = rng.randint(1, 5)
            # Neutral-warm iron-ash stone (#56534F -> ~86, 83, 79)
            block_cols[(row, col)] = (
                max(70, min(108, 89 + v + warm)),
                max(67, min(102, 84 + v + warm // 2)),
                max(63, min(96, 79 + v)),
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
                mn = rng.randint(-2, 2)
                arr[y, x] = clamp_rgb(mortar[0] + mn, mortar[1] + mn, mortar[2] + mn, 36, 68)
                continue
            br, bg, bb = block_cols[(row, col)]
            bevel = 4 if (ly == 1 or lx == 1) else (-5 if (ly == course_h - 1 or lx == bw - 1) else 0)
            grain = rng.randint(-4, 4)
            soot = -6 if rng.random() < 0.04 else 0
            d = bevel + grain + soot
            arr[y, x] = clamp_rgb(br + d, bg + d, bb + d, 46, 124)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_brick_forge_scorched() -> Image.Image:
    """Heat-darkened scorched fire-brick (#5C3428 / #4A2B22, soft ash mortar, soot streaks)."""
    rng = random.Random(11102)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    bh = 8
    bw = 16
    mortar = (52, 46, 42)

    b_cols = {}
    for r in range(8):
        for c in range(4):
            scorch = rng.randint(-12, 12)
            # Keep rich scorched earth-brick, NEVER bright red/orange
            b_cols[(r, c)] = (
                max(58, min(114, 90 + scorch)),
                max(36, min(68, 52 + int(scorch * 0.6))),
                max(28, min(56, 40 + int(scorch * 0.5))),
            )

    for y in range(SIZE):
        r = y // bh
        ly = y % bh
        off = 8 if (r % 2 == 1) else 0
        for x in range(SIZE):
            xx = (x + off) % SIZE
            c = xx // bw
            lx = xx % bw
            if ly == 0 or lx == 0:
                mn = rng.randint(-3, 3)
                arr[y, x] = clamp_rgb(mortar[0] + mn, mortar[1] + mn, mortar[2] + mn, 32, 70)
                continue
            br, bg, bb = b_cols[(r, c)]
            bevel = 4 if ly == 1 else (-5 if ly == bh - 1 else 0)
            n = rng.randint(-4, 4)
            arr[y, x] = clamp_rgb(br + bevel + n, bg + int((bevel + n) * 0.7), bb + int((bevel + n) * 0.6))

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_roof_forge_soot_dark() -> Image.Image:
    """Soot-darkened overlapping timber-and-iron smithy roof shakes (NO blue! tarnished bronze rivets)."""
    rng = random.Random(11103)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    sh_h = 8
    sh_w = 16

    for y in range(SIZE):
        r = y // sh_h
        ly = y % sh_h
        off = 8 if (r % 2 == 1) else 0
        for x in range(SIZE):
            xx = (x + off) % SIZE
            c = xx // sh_w
            lx = xx % sh_w
            var = ((r * 5 + c * 9) % 7) * 2 - 6
            # Warm charcoal-soot (#2E2B29..#3E3A36), zero blue bias
            base_r, base_g, base_b = 54 + var, 49 + var, 46 + var
            n = rng.randint(-3, 3)
            if ly == sh_h - 1:
                arr[y, x] = clamp_rgb(28, 25, 23)
            elif lx == 0:
                arr[y, x] = clamp_rgb(34, 31, 29)
            elif ly == 0:
                arr[y, x] = clamp_rgb(base_r + 10 + n, base_g + 9 + n, base_b + 8 + n)
            else:
                arr[y, x] = clamp_rgb(base_r + n, base_g + n, base_b + n)
            if ly == 2 and lx in (4, 12):
                arr[y, x] = clamp_rgb(138, 98, 58)  # subtle tarnished bronze rivet

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_wood_forge_charred() -> Image.Image:
    """Heavy weathered & heat-charred dark oak beams/planks (fully seamless across 3x3)."""
    rng = random.Random(11104)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    plank_bias = [0, -5, 3, -3]
    for y in range(SIZE):
        plank_idx = y // 16
        ly = y % 16
        is_seam = (ly == 0)
        pb = plank_bias[plank_idx]
        for x in range(SIZE):
            wave = np.sin((x / SIZE) * 2.0 * np.pi * 2.0 + plank_idx * 1.4)
            grain = int(round(3.5 * wave)) + rng.randint(-3, 3)
            edge_hi = 3 if ly == 1 else (-3 if ly == 15 else 0)
            if is_seam:
                arr[y, x] = clamp_rgb(36, 27, 21)
            else:
                d = pb + grain + edge_hi
                arr[y, x] = clamp_rgb(78 + d, 56 + int(d * 0.8), 39 + int(d * 0.6))
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_door_forge_dutch_oak() -> Image.Image:
    """Thick weathered neutral-cool oak Dutch door (pintu setengah) with zero orange saturation."""
    rng = random.Random(11105)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)

    for y in range(SIZE):
        for x in range(SIZE):
            is_plank = (x % 9 == 0)
            grain = int(round(3.0 * np.sin(y * 0.18 + x * 0.85))) + rng.randint(-3, 3)
            # Authentic cool-neutral weathered oak (#685541 -> 104, 85, 65), crisp against night stone, NOT orange!
            if is_plank:
                arr[y, x] = clamp_rgb(48, 37, 28)
            else:
                plank_var = ((x // 9) % 3 - 1) * 4
                g = grain + plank_var
                arr[y, x] = clamp_rgb(104 + g, 85 + int(g * 0.9), 65 + int(g * 0.82), 42, 138)

    # Outer dark walnut oak frame stiles
    for i in range(SIZE):
        for b in (0, 1, 2, 61, 62, 63):
            arr[i, b] = clamp_rgb(56, 44, 34)
            arr[b, i] = clamp_rgb(56, 44, 34)

    # Prominent horizontal DUTCH-DOOR split seam & ledge sill across middle (y = 30..33)
    for x in range(SIZE):
        arr[29, x] = clamp_rgb(122, 102, 80)  # upper half bottom edge highlight
        arr[30, x] = clamp_rgb(30, 24, 19)    # deep split shadow
        arr[31, x] = clamp_rgb(24, 19, 15)    # deep split gap
        arr[32, x] = clamp_rgb(114, 94, 73)   # lower Dutch-door shelf top
        arr[33, x] = clamp_rgb(58, 46, 35)

    # Diagonal lower walnut wooden brace (characteristic rustic smithy Dutch door!)
    for t in range(4, 58):
        x = t
        y = 35 + int((t - 4) * 24 / 54)
        for dy in (0, 1, 2, 3):
            if 34 <= y + dy < 61:
                arr[y + dy, x] = clamp_rgb(72, 57, 44)

    # Upper panel recessed window-hatch frame (small iron-barred look, cool smoky interior glass)
    for y in range(9, 24):
        for x in range(18, 46):
            if y in (9, 23) or x in (18, 45):
                arr[y, x] = clamp_rgb(40, 38, 37)
            elif x in (27, 36):
                arr[y, x] = clamp_rgb(34, 33, 33)
            else:
                arr[y, x] = clamp_rgb(66, 62, 56)

    # Heavy dark-charcoal iron strap hinges & muted brass studs
    for sy in (14, 25, 40, 54):
        for x in range(3, 28):
            arr[sy, x] = clamp_rgb(32, 32, 33)
            arr[sy + 1, x] = clamp_rgb(52, 51, 50)
        arr[sy, 10] = clamp_rgb(132, 114, 80)
        arr[sy, 22] = clamp_rgb(132, 114, 80)

    # Muted brass half-door latch & ring pull on right edge
    for y in range(34, 42):
        for x in range(48, 56):
            if y in (34, 41) or x in (48, 55):
                arr[y, x] = clamp_rgb(154, 134, 92)
    for y in range(21, 27):
        arr[y, 52] = clamp_rgb(162, 142, 98)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_floor_forge_flagstone() -> Image.Image:
    """Dark ash-dusted staggered workshop flagstones (~0.44-0.56m, soft thin mortar, no thick black grid)."""
    rng = random.Random(11106)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    course_h = 16
    row_widths = [
        [22, 20, 22],
        [18, 26, 20],
        [24, 18, 22],
        [20, 24, 20],
    ]
    row_offs = [0, 12, 28, 8]
    mortar = (54, 50, 48)

    row_bounds = []
    block_cols = {}
    for row in range(4):
        b = [0]
        for w in row_widths[row]:
            b.append(b[-1] + w)
        row_bounds.append(b)
        for col in range(3):
            v = rng.randint(-7, 8)
            warm = rng.randint(1, 5)
            block_cols[(row, col)] = (
                max(58, min(86, 70 + v + warm)),
                max(54, min(79, 66 + v + warm // 2)),
                max(50, min(74, 62 + v)),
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
            for ci in range(3):
                if bounds[ci] <= xx < bounds[ci + 1]:
                    col = ci
                    lx = xx - bounds[ci]
                    break
            bw = bounds[col + 1] - bounds[col]
            if ly == 0 or lx == 0:
                jn = rng.randint(-2, 2)
                arr[y, x] = clamp_rgb(mortar[0] + jn, mortar[1] + jn, mortar[2] + jn, 38, 66)
                continue
            br, bg, bb = block_cols[(row, col)]
            bevel = 2 if (ly == 1 or lx == 1) else (-2 if (ly == course_h - 1 or lx == bw - 1) else 0)
            grain = rng.randint(-3, 3)
            ash = 5 if rng.random() < 0.03 else 0
            d = bevel + grain + ash
            arr[y, x] = clamp_rgb(br + d, bg + d, bb + d, 46, 98)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_qa_sheet(tex_map: dict[str, Image.Image]) -> None:
    tile_disp = 64
    grid_px = tile_disp * 3
    pad = 24
    header_h = 34
    cols, rows = 3, 2
    W = cols * grid_px + (cols + 1) * pad
    H = rows * (grid_px + header_h) + (rows + 1) * pad + 42

    sheet = Image.new("RGB", (W, H), (26, 24, 24))
    draw = ImageDraw.Draw(sheet)
    draw.text((pad, 14), "Tahap 11A - Blacksmith Forge (blacksmith) Seamless Texture QA (64x64 @ 32 px/m)", fill=(226, 214, 198))

    for idx, (name, img) in enumerate(tex_map.items()):
        c = idx % cols
        r = idx // cols
        ox = pad + c * (grid_px + pad)
        oy = 42 + pad + r * (grid_px + header_h + pad)
        rgb = img.convert("RGB")
        if name == "door_forge_dutch_oak.png":
            draw.text((ox, oy), f"{name} (1x1 panel)", fill=(210, 198, 180))
            big = rgb.resize((grid_px, grid_px), Image.Resampling.NEAREST)
            sheet.paste(big, (ox, oy + header_h))
        else:
            draw.text((ox, oy), name, fill=(210, 198, 180))
            for gy in range(3):
                for gx in range(3):
                    sheet.paste(rgb, (ox + gx * tile_disp, oy + header_h + gy * tile_disp))
        draw.rectangle([ox - 1, oy + header_h - 1, ox + grid_px, oy + header_h + grid_px], outline=(98, 92, 88), width=1)

    sheet.save(QA_OUT, "PNG")
    print(f"Saved QA sheet: {QA_OUT}")


def main() -> None:
    builders = {
        "stone_forge_soot.png": build_stone_forge_soot,
        "brick_forge_scorched.png": build_brick_forge_scorched,
        "roof_forge_soot_dark.png": build_roof_forge_soot_dark,
        "wood_forge_charred.png": build_wood_forge_charred,
        "door_forge_dutch_oak.png": build_door_forge_dutch_oak,
        "floor_forge_flagstone.png": build_floor_forge_flagstone,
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
