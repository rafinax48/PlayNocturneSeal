"""Generate 6 seamless 64x64 (32 px/m) pixel-art shell textures for Tahap 12A: tavern (The Moonlit Tankard).

Strict tavern palette: dimmed warm plaster (#8A7C6A, NO white/ivory blowout), dark oak timber (#3D2E22),
warm medium oak double door (#7B5434) w/ glowing crescent-moon panes (#E6C25A), muted teal-green accents (#3E625C),
aged dark cedar shingles (#4A3A30), warm river-stone cobble (~0.50m, thin soft mortar).
"""

from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "buildings" / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)
QA_OUT = Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\tavern_textures_3x3_qa.png"
)
SIZE = 64


def clamp_rgb(r: int, g: int, b: int, lo: int = 16, hi: int = 190) -> list[int]:
    return [max(lo, min(hi, int(r))), max(lo, min(hi, int(g))), max(lo, min(hi, int(b)))]


def build_plaster_tavern_warm_muted() -> Image.Image:
    """Dimmed warm taupe-ochre medieval wattle-and-daub plaster (#8A7C6A) with subtle trowel grain & fine wear."""
    rng = random.Random(12101)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    for y in range(SIZE):
        for x in range(SIZE):
            w1 = np.sin((x / SIZE) * 2.0 * np.pi) * np.cos((y / SIZE) * 2.0 * np.pi)
            w2 = np.sin(((x + y) / SIZE) * 4.0 * np.pi)
            trowel = int(round(w1 * 5.0 + w2 * 3.0)) + rng.randint(-4, 4)
            # Strictly muted warm plaster (~132, 118, 99), NEVER bright white/ivory!
            arr[y, x] = clamp_rgb(132 + trowel, 118 + int(trowel * 0.9), 99 + int(trowel * 0.8), 96, 152)

    # Subtle hairline aged plaster weathering marks (seamless wrapped)
    for cx, cy, length in [(12, 18, 9), (44, 48, 8)]:
        for i in range(length):
            xx = (cx + i) % SIZE
            yy = (cy + (i // 3)) % SIZE
            arr[yy, xx] = clamp_rgb(arr[yy, xx, 0] - 18, arr[yy, xx, 1] - 16, arr[yy, xx, 2] - 14)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_stone_tavern_hearth_cobble() -> Image.Image:
    """Warm river-stone foundation & inglenook hearth blocks (~0.45-0.55m staggered, thin soft mortar)."""
    rng = random.Random(12102)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    course_h = 16
    row_widths = [
        [20, 24, 20],
        [24, 18, 22],
        [18, 22, 24],
        [22, 22, 20],
    ]
    row_offs = [0, 12, 26, 8]
    mortar = (62, 56, 49)

    row_bounds = []
    block_cols = {}
    for row in range(4):
        b = [0]
        for w in row_widths[row]:
            b.append(b[-1] + w)
        row_bounds.append(b)
        for col in range(3):
            v = rng.randint(-10, 10)
            warm = rng.randint(2, 7)
            block_cols[(row, col)] = (
                max(76, min(118, 96 + v + warm)),
                max(70, min(110, 88 + v + warm // 2)),
                max(60, min(98, 76 + v)),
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
                mn = rng.randint(-2, 2)
                arr[y, x] = clamp_rgb(mortar[0] + mn, mortar[1] + mn, mortar[2] + mn, 44, 78)
                continue
            br, bg, bb = block_cols[(row, col)]
            bevel = 4 if (ly == 1 or lx == 1) else (-4 if (ly == course_h - 1 or lx == bw - 1) else 0)
            grain = rng.randint(-4, 4)
            d = bevel + grain
            arr[y, x] = clamp_rgb(br + d, bg + d, bb + d, 50, 128)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_roof_tavern_cedar_shingle() -> Image.Image:
    """Aged warm dark umber-cedar wooden roof shingles (#4A3A30) w/ subtle weathered moss flecks (no blue/slate)."""
    rng = random.Random(12103)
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
            var = ((r * 7 + c * 11) % 7) * 3 - 9
            base_r, base_g, base_b = 76 + var, 58 + int(var * 0.8), 46 + int(var * 0.65)
            n = rng.randint(-3, 3)
            if ly == sh_h - 1:
                arr[y, x] = clamp_rgb(36, 27, 21)
            elif lx == 0:
                arr[y, x] = clamp_rgb(44, 34, 27)
            elif ly == 0:
                arr[y, x] = clamp_rgb(base_r + 12 + n, base_g + 10 + n, base_b + 8 + n)
            else:
                # Occasional subtle olive-moss weather fleck on shingle lap
                if ly == sh_h - 2 and rng.random() < 0.06:
                    arr[y, x] = clamp_rgb(56, 68, 52)
                else:
                    arr[y, x] = clamp_rgb(base_r + n, base_g + n, base_b + n)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_wood_tavern_oak_dark() -> Image.Image:
    """Heavy dark oak half-timber framing beams (#3D2E22), fully seamless."""
    rng = random.Random(12104)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    plank_bias = [0, -4, 3, -2]
    for y in range(SIZE):
        p = y // 16
        ly = y % 16
        pb = plank_bias[p]
        for x in range(SIZE):
            wave = np.sin((x / SIZE) * 2.0 * np.pi * 2.0 + p * 1.3)
            grain = int(round(3.0 * wave)) + rng.randint(-2, 2)
            if ly == 0:
                arr[y, x] = clamp_rgb(34, 25, 18)
            else:
                d = pb + grain + (3 if ly == 1 else (-3 if ly == 15 else 0))
                arr[y, x] = clamp_rgb(66 + d, 49 + int(d * 0.82), 36 + int(d * 0.7))
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_floor_tavern_oak_planks() -> Image.Image:
    """Desaturated weathered dark-walnut/oak tavern floorboards (varied dark boards, subtle stains, ZERO orange!)."""
    rng = random.Random(12105)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    plank_h = 16
    joint_x = [18, 46, 10, 36]
    # Stronger varied darker & lighter weathered oak tones (zero saturated orange!)
    plank_tone = [-8, 6, -12, 4]

    for y in range(SIZE):
        row = y // plank_h
        ly = y % plank_h
        jx = joint_x[row]
        pt = plank_tone[row]
        for x in range(SIZE):
            wave = np.sin((x / SIZE) * 2.0 * np.pi * 3.0 + row * 1.7)
            grain = int(round(3.0 * wave)) + rng.randint(-3, 3)
            if ly == 0 or x == jx:
                arr[y, x] = clamp_rgb(38, 33, 29)
            else:
                edge = 3 if ly == 1 else (-3 if ly == plank_h - 1 else 0)
                d = pt + grain + edge
                # Muted weathered driftwood-walnut oak (~68, 59, 51), zero orange cast!
                arr[y, x] = clamp_rgb(68 + d, 59 + int(d * 0.90), 51 + int(d * 0.84), 34, 96)

    # Subtle dark wear smudge across one plank edge (anti-slop)
    for dy in range(-2, 3):
        for dx in range(-4, 5):
            if abs(dx) + abs(dy) * 2 <= 5:
                yy, xx = (24 + dy) % SIZE, (30 + dx) % SIZE
                arr[yy, xx] = clamp_rgb(arr[yy, xx, 0] - 9, arr[yy, xx, 1] - 8, arr[yy, xx, 2] - 7, 28, 96)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_door_tavern_moon_oak() -> Image.Image:
    """Warm medium-oak wide-plank DOUBLE DOOR (#7B5434) with twin glowing crescent-moon windows & iron straps."""
    rng = random.Random(12106)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)

    for y in range(SIZE):
        for x in range(SIZE):
            is_seam = (x in (11, 21, 31, 32, 42, 52))
            grain = int(round(3.5 * np.sin(y * 0.17 + x * 0.7))) + rng.randint(-3, 3)
            if is_seam:
                arr[y, x] = clamp_rgb(56, 38, 24)
            else:
                # Warm inviting medium oak (#7B5434 -> 124, 84, 52) — clearly reads as oak door!
                arr[y, x] = clamp_rgb(124 + grain, 85 + int(grain * 0.85), 54 + int(grain * 0.72), 52, 162)

    # Dark oak outer frame & strong center double-leaf mullion
    for i in range(SIZE):
        for b in (0, 1, 2, 61, 62, 63):
            arr[i, b] = clamp_rgb(66, 46, 30)
            arr[b, i] = clamp_rgb(66, 46, 30)
    for y in range(SIZE):
        arr[y, 31] = clamp_rgb(44, 30, 20)
        arr[y, 32] = clamp_rgb(44, 30, 20)

    # Bold dark-charcoal wrought-iron horizontal strap bands & rivets across BOTH leaves (strong wall contrast!)
    for sy in (28, 54):
        for x in range(3, 61):
            arr[sy, x] = clamp_rgb(28, 27, 28)
            arr[sy + 1, x] = clamp_rgb(44, 42, 44)
            arr[sy + 2, x] = clamp_rgb(24, 23, 24)
        for rx in (7, 17, 26, 37, 46, 56):
            arr[sy + 1, rx] = clamp_rgb(164, 134, 72)

    # Twin glowing CRESCENT-MOON top window panes (left leaf cx=17, right leaf cx=47, cy=16)
    for cx in (17, 47):
        for y in range(8, 25):
            for x in range(cx - 8, cx + 9):
                dist = np.hypot(x - cx, y - 16)
                if dist <= 7.8:
                    if dist >= 6.4:
                        arr[y, x] = clamp_rgb(38, 66, 62)  # muted teal trim ring!
                    else:
                        # Crescent moon cutout: lit moon-yellow vs dark night glass
                        d_cut = np.hypot(x - (cx + 2.4), y - 14.8)
                        if d_cut > 4.6:
                            arr[y, x] = clamp_rgb(232, 194, 92, 0, 245)  # moon-yellow crescent!
                        else:
                            arr[y, x] = clamp_rgb(44, 52, 52)

    # Heavy dark-iron outer corner hinge straps + brass ring pulls near center
    for sy in (12, 43):
        for x in range(3, 14):
            arr[sy, x] = clamp_rgb(26, 25, 26)
            arr[sy + 1, x] = clamp_rgb(48, 46, 48)
            arr[sy + 2, x] = clamp_rgb(24, 23, 24)
        for x in range(50, 61):
            arr[sy, x] = clamp_rgb(26, 25, 26)
            arr[sy + 1, x] = clamp_rgb(48, 46, 48)
            arr[sy + 2, x] = clamp_rgb(24, 23, 24)

    for rx in (25, 36):
        for y in range(35, 42):
            for x in range(rx, rx + 4):
                if y in (35, 41) or x in (rx, rx + 3):
                    arr[y, x] = clamp_rgb(206, 168, 82, 0, 230)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_qa_sheet(tex_map: dict[str, Image.Image]) -> None:
    tile_disp = 64
    grid_px = tile_disp * 3
    pad = 24
    header_h = 34
    cols, rows = 3, 2
    W = cols * grid_px + (cols + 1) * pad
    H = rows * (grid_px + header_h) + (rows + 1) * pad + 42

    sheet = Image.new("RGB", (W, H), (28, 25, 23))
    draw = ImageDraw.Draw(sheet)
    draw.text((pad, 14), "Tahap 12A - The Moonlit Tankard (tavern) Seamless Texture QA (64x64 @ 32 px/m)", fill=(232, 218, 196))

    for idx, (name, img) in enumerate(tex_map.items()):
        c = idx % cols
        r = idx // cols
        ox = pad + c * (grid_px + pad)
        oy = 42 + pad + r * (grid_px + header_h + pad)
        rgb = img.convert("RGB")
        if name == "door_tavern_moon_oak.png":
            draw.text((ox, oy), f"{name} (1x1 double door)", fill=(216, 202, 182))
            big = rgb.resize((grid_px, grid_px), Image.Resampling.NEAREST)
            sheet.paste(big, (ox, oy + header_h))
        else:
            draw.text((ox, oy), name, fill=(216, 202, 182))
            for gy in range(3):
                for gx in range(3):
                    sheet.paste(rgb, (ox + gx * tile_disp, oy + header_h + gy * tile_disp))
        draw.rectangle([ox - 1, oy + header_h - 1, ox + grid_px, oy + header_h + grid_px], outline=(98, 92, 86), width=1)

    sheet.save(QA_OUT, "PNG")
    print(f"Saved QA sheet: {QA_OUT}")


def main() -> None:
    builders = {
        "plaster_tavern_warm_muted.png": build_plaster_tavern_warm_muted,
        "stone_tavern_hearth_cobble.png": build_stone_tavern_hearth_cobble,
        "roof_tavern_cedar_shingle.png": build_roof_tavern_cedar_shingle,
        "wood_tavern_oak_dark.png": build_wood_tavern_oak_dark,
        "floor_tavern_oak_planks.png": build_floor_tavern_oak_planks,
        "door_tavern_moon_oak.png": build_door_tavern_moon_oak,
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
