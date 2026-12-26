"""Generate seamless 64x64 (32 px/m) pixel-art textures for Tahap 9A: Royal Library (library) shell.

Textures created in assets/buildings/textures/:
1. stone_library_ivory.png       — Warm muted limestone/ivory ashlar blocks (night-safe, zero pure white)
2. stone_library_fluted.png      — Vertical fluted classical ivory stonework for pillars & pilasters
3. dome_library_patina.png       — Patina-bronze standing-seam dome sheets with verdigris & rivets
4. door_library_mahogany.png     — Deep coffered paneled mahogany double-door with brass edge trim
5. floor_library_stone_dark.png  — Dark aged warm-slate/limestone archive floor tiles (soft joints)
6. carpet_library_midnight.png   — Muted midnight-blue woven runner with antique-gold edge border

Also saves a 3x3 seamless QA sheet to the conversation artifact directory.
"""

from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "buildings" / "textures"
TEX_DIR.mkdir(parents=True, exist_ok=True)
QA_OUT = Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\library_textures_3x3_qa.png"
)
SIZE = 64


def clamp_rgb(r: int, g: int, b: int, lo: int = 12, hi: int = 212) -> list[int]:
    return [max(lo, min(hi, int(r))), max(lo, min(hi, int(g))), max(lo, min(hi, int(b)))]


def build_stone_library_ivory() -> Image.Image:
    """Warm muted ashlar ivory blocks (#B8AF9C base, #968D7B shadow, #6B6459 soft mortar)."""
    rng = random.Random(9101)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)

    # 4 horizontal courses of 16 px height each
    course_h = 16
    row_offsets = [0, 16, 8, 24]
    block_w = 32
    mortar = (107, 100, 89)  # #6B6459

    # Precompute subtle per-block warm value shifts so ashlar stays cohesive warm ivory (no greenish blocks)
    block_shift = {}
    for row in range(4):
        for col in range(3):
            v = rng.randint(-12, 11)
            warm = rng.randint(-2, 4)
            block_shift[(row, col)] = (v + warm, v, v - max(0, warm // 2))

    for y in range(SIZE):
        row = y // course_h
        ly = y % course_h
        off = row_offsets[row]
        for x in range(SIZE):
            xx = (x + off) % SIZE
            col = xx // block_w
            lx = xx % block_w

            # Seamless 1px mortar lines
            if ly == 0 or lx == 0:
                mn = rng.randint(-5, 5)
                arr[y, x] = clamp_rgb(mortar[0] + mn, mortar[1] + mn, mortar[2] + mn, 40, 150)
                continue

            sr, sg, sb = block_shift[(row, col % 2)]
            base_r, base_g, base_b = 184 + sr, 175 + sg, 156 + sb

            # Top highlight bevel & bottom subtle shadow inside each ashlar block
            if ly == 1 or lx == 1:
                bevel = 11
            elif ly == course_h - 1 or lx == block_w - 1:
                bevel = -18
            elif ly == course_h - 2:
                bevel = -8
            else:
                bevel = 0

            # Fine limestone grain & occasional dark weathering fleck
            grain = rng.randint(-5, 5)
            fleck = -14 if rng.random() < 0.045 else 0
            # Subtle warm-cool variation wave (periodic over 64px so strictly seamless)
            wave = int(round(4.0 * np.sin(x * 2 * np.pi / SIZE) * np.cos(y * 2 * np.pi / SIZE)))
            d = bevel + grain + fleck + wave
            arr[y, x] = clamp_rgb(base_r + d, base_g + int(d * 0.96), base_b + int(d * 0.88), 90, 206)

    # Subtle limestone pitting (tiny 1-2px specks, never a repeating curved chip)
    for cx, cy in [(14, 24), (47, 54), (27, 9), (56, 37)]:
        arr[cy % SIZE, cx % SIZE] = clamp_rgb(142, 134, 118)
        arr[cy % SIZE, (cx + 1) % SIZE] = clamp_rgb(156, 148, 132)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_stone_library_fluted() -> Image.Image:
    """Seamless vertical fluted classical ivory stonework (8 flutes per 64px)."""
    rng = random.Random(9102)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    flute_w = 8  # 64 / 8 = 8 flutes

    for y in range(SIZE):
        # Soft horizontal drum seam every 32px
        is_seam = (y % 32 == 0)
        is_seam_hi = (y % 32 == 1)
        is_seam_sh = (y % 32 == 31)
        for x in range(SIZE):
            lx = x % flute_w
            # Classical concave flute profile: bright arris edges, shaded concave center
            profile = [14, 4, -14, -22, -20, -10, 6, 16][lx]
            base_r, base_g, base_b = 188, 179, 161
            grain = rng.randint(-4, 4)
            v_band = int(round(3.0 * np.sin(y * 2 * np.pi / SIZE)))
            if is_seam:
                d = -42 + grain
            elif is_seam_hi:
                d = profile + 8 + grain
            elif is_seam_sh:
                d = profile - 12 + grain
            else:
                d = profile + grain + v_band
            arr[y, x] = clamp_rgb(base_r + d, base_g + int(d * 0.96), base_b + int(d * 0.90), 82, 210)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_dome_library_patina() -> Image.Image:
    """Seamless patina-bronze standing-seam dome sheets (#476266 base, verdigris, rivets)."""
    rng = random.Random(9103)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    panel_w = 16

    for y in range(SIZE):
        is_h_lap = (y % 32 == 0)
        is_h_sh = (y % 32 == 1)
        # Subtle vertical verdigris streak variation (periodic)
        for x in range(SIZE):
            lx = x % panel_w
            px = x // panel_w
            base_r, base_g, base_b = 71, 98, 102  # #476266

            # Per-sheet patina variation
            sheet_var = [-5, 4, -2, 6][px % 4]
            # Verdigris drip near top seam
            ly_mod = y % 32
            verdigris = 10 if (ly_mod < 7 and ((x * 7 + y * 3) % 11 < 4)) else 0
            streak = int(round(5.0 * np.sin((x + px * 5) * 2 * np.pi / panel_w)))

            if lx == 0:
                # Raised standing seam dark edge
                arr[y, x] = clamp_rgb(49, 67, 71)  # #314347
            elif lx == 1:
                # Highlight lip along seam
                arr[y, x] = clamp_rgb(98 + sheet_var, 128 + verdigris, 128)
            elif lx == panel_w - 1:
                arr[y, x] = clamp_rgb(56, 76, 80)
            elif is_h_lap:
                arr[y, x] = clamp_rgb(46, 62, 66)
            elif is_h_sh:
                arr[y, x] = clamp_rgb(92, 122, 122)
            else:
                n = rng.randint(-4, 4)
                arr[y, x] = clamp_rgb(
                    base_r + sheet_var + streak // 2 + n,
                    base_g + sheet_var + verdigris + streak + n,
                    base_b + sheet_var + verdigris // 2 + streak // 2 + n,
                    36,
                    158,
                )

            # Subtle antique brass rivets near horizontal lap seam
            if (y % 32 == 3) and (lx in (4, 8, 12)):
                arr[y, x] = clamp_rgb(154, 128, 78)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_door_library_mahogany() -> Image.Image:
    """Deep coffered paneled mahogany double-door (non-repeating per leaf 64x64)."""
    rng = random.Random(9104)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)

    # Rich dark mahogany base (#5A3420)
    for y in range(SIZE):
        for x in range(SIZE):
            # Subtle vertical wood grain
            grain = int(round(5.0 * np.sin(x * 0.8 + y * 0.08))) + rng.randint(-4, 4)
            arr[y, x] = clamp_rgb(90 + grain, 52 + int(grain * 0.7), 32 + int(grain * 0.5), 22, 150)

    # Double-door center seam
    for y in range(SIZE):
        arr[y, 31] = clamp_rgb(30, 16, 10)
        arr[y, 32] = clamp_rgb(42, 23, 14)

    # Coffered panels (2 columns x 3 rows per leaf) with dark recesses and brass inner lip
    panel_rects = []
    for lx0 in (4, 36):
        panel_rects.append((lx0, 5, lx0 + 22, 20))
        panel_rects.append((lx0, 24, lx0 + 22, 41))
        panel_rects.append((lx0, 45, lx0 + 22, 58))

    for x0, y0, x1, y1 in panel_rects:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if x in (x0, x1) or y in (y0, y1):
                    # Outer shadow bevel
                    arr[y, x] = clamp_rgb(38, 20, 12)
                elif x in (x0 + 1, x1 - 1) or y in (y0 + 1, y1 - 1):
                    # Subtle brass-gold inlay lip
                    arr[y, x] = clamp_rgb(138, 108, 62)
                elif x == x0 + 2 or y == y0 + 2:
                    # Inner highlight edge
                    arr[y, x] = clamp_rgb(112, 68, 42)
                else:
                    n = rng.randint(-3, 3)
                    arr[y, x] = clamp_rgb(76 + n, 43 + n, 26 + n, 20, 130)

    # Outer frame border trim
    for i in range(SIZE):
        for b in (0, 1):
            arr[i, b] = clamp_rgb(48, 27, 16)
            arr[i, SIZE - 1 - b] = clamp_rgb(48, 27, 16)
            arr[b, i] = clamp_rgb(48, 27, 16)
            arr[SIZE - 1 - b, i] = clamp_rgb(48, 27, 16)

    # Twin small brass knockers / pull rings near center
    for kx in (27, 36):
        for dy in (-2, -1, 0, 1, 2):
            for dx in (-1, 0, 1):
                if abs(dy) == 2 or abs(dx) == 1:
                    arr[33 + dy, kx + dx] = clamp_rgb(184, 148, 74)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_floor_library_stone_dark() -> Image.Image:
    """Dark aged warm-slate/limestone archive floor blocks (~0.44–0.56m staggered, thin soft mortar)."""
    rng = random.Random(9105)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)
    course_h = 16  # 0.50 m tall at 32 px/m
    row_widths = [
        [16, 18, 14, 16],
        [14, 16, 18, 16],
        [18, 14, 16, 16],
        [16, 16, 14, 18],
    ]
    row_offs = [0, 10, 22, 6]
    joint = (54, 51, 52)  # soft thin warm-slate mortar (NO thick dark black grid)

    # Precompute cumulative boundaries per row + varied warm/cool limestone block colors
    row_bounds = []
    block_cols = {}
    for row in range(4):
        b = [0]
        for w in row_widths[row]:
            b.append(b[-1] + w)
        row_bounds.append(b)
        for col in range(4):
            v = rng.randint(-7, 8)
            warm = rng.randint(-3, 4)
            # Range ~ (62..78, 59..74, 60..73)
            br = max(62, min(78, 69 + v + warm))
            bg = max(59, min(74, 66 + v))
            bb = max(60, min(73, 66 + v - max(0, warm // 2)))
            block_cols[(row, col)] = (br, bg, bb)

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
                arr[y, x] = clamp_rgb(joint[0] + jn, joint[1] + jn, joint[2] + jn, 44, 66)
                continue

            br, bg, bb = block_cols[(row, col)]
            bevel = 2 if (ly == 1 or lx == 1) else (-2 if (ly == course_h - 1 or lx == bw - 1) else 0)
            grain = rng.randint(-3, 3)
            fleck = -5 if rng.random() < 0.035 else (4 if rng.random() < 0.025 else 0)
            d = bevel + grain + fleck
            arr[y, x] = clamp_rgb(br + d, bg + d, bb + d, 50, 88)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_carpet_library_midnight() -> Image.Image:
    """Dark desaturated midnight-navy runner (#1D2336–#242B40) with fine 1px woven filigree & antique-bronze edge."""
    rng = random.Random(9106)
    arr = np.zeros((SIZE, SIZE, 3), dtype=np.int16)

    for y in range(SIZE):
        for x in range(SIZE):
            weave = 2 if ((x + y) % 2 == 0) else -2
            grain = rng.randint(-2, 2)
            # Outer selvedge & fine antique-bronze borders (#736444 = 115, 100, 68)
            if x in (0, 1, 62, 63):
                arr[y, x] = clamp_rgb(20, 24, 36)
            elif x in (2, 61):
                arr[y, x] = clamp_rgb(68 + grain, 60 + grain, 44 + grain)
            elif x in (4, 59):
                arr[y, x] = clamp_rgb(115 + grain, 100 + grain, 68 + grain)
            elif x in (6, 57):
                arr[y, x] = clamp_rgb(76 + grain, 68 + grain, 52 + grain)
            elif x in (8, 55) and (y % 4 != 0):
                arr[y, x] = clamp_rgb(48 + weave, 52 + weave, 70 + weave)
            else:
                # Subtle fine 1px diamond filigree repeating cleanly at 32px intervals
                cx = abs(x - 31.5)
                cy = abs((y % 16) - 7.5)
                manh = cx + cy
                # Outer fine lattice lines
                is_fine_filigree = (
                    (abs(manh - 7.0) < 0.65)
                    or (abs(cx - 12.0) < 0.55 and (y % 4 == 0))
                    or (abs(cx - 0.5) < 0.6 and (y % 8 in (0, 1, 7)))
                )
                is_micro_dot = (abs(cx - 0.5) < 0.6 and (y % 16 == 8)) or (abs(cx - 12.0) < 0.55 and (y % 16 == 0))
                if is_micro_dot:
                    arr[y, x] = clamp_rgb(104 + grain, 92 + grain, 66 + grain)
                elif is_fine_filigree:
                    arr[y, x] = clamp_rgb(44 + weave, 50 + weave, 70 + weave)
                else:
                    # Deep midnight navy-charcoal base (#1D2336..#242B40)
                    band = 2 if (y % 8 < 4) else 0
                    arr[y, x] = clamp_rgb(
                        31 + band + weave + grain,
                        37 + band + weave + grain,
                        56 + band + weave + grain,
                        24,
                        72,
                    )

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").convert("RGBA")


def build_qa_sheet(tex_map: dict[str, Image.Image]) -> None:
    cell_scale = 2  # 64px -> 128px per tile -> 3x3 = 384px -> draw at 1x (=192px) for compact overview
    tile_disp = 64
    grid_px = tile_disp * 3  # 192px
    pad = 24
    header_h = 34
    cols, rows = 3, 2
    W = cols * grid_px + (cols + 1) * pad
    H = rows * (grid_px + header_h) + (rows + 1) * pad + 42

    sheet = Image.new("RGB", (W, H), (28, 30, 38))
    draw = ImageDraw.Draw(sheet)
    draw.text((pad, 14), "Tahap 9A — Royal Library (library) 3x3 Seamless Texture QA (64x64 @ 32 px/m)", fill=(232, 224, 206))

    for idx, (name, img) in enumerate(tex_map.items()):
        c = idx % cols
        r = idx // cols
        ox = pad + c * (grid_px + pad)
        oy = 42 + pad + r * (grid_px + header_h + pad)
        draw.text((ox, oy), name, fill=(214, 202, 178))
        rgb = img.convert("RGB")
        for gy in range(3):
            for gx in range(3):
                sheet.paste(rgb, (ox + gx * tile_disp, oy + header_h + gy * tile_disp))
        draw.rectangle([ox - 1, oy + header_h - 1, ox + grid_px, oy + header_h + grid_px], outline=(104, 108, 120), width=1)

    QA_OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(QA_OUT, "PNG")
    print(f"Saved QA sheet: {QA_OUT}")


def main() -> None:
    builders = {
        "stone_library_ivory.png": build_stone_library_ivory,
        "stone_library_fluted.png": build_stone_library_fluted,
        "dome_library_patina.png": build_dome_library_patina,
        "door_library_mahogany.png": build_door_library_mahogany,
        "floor_library_stone_dark.png": build_floor_library_stone_dark,
        "carpet_library_midnight.png": build_carpet_library_midnight,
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
