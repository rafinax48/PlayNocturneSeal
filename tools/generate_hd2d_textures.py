"""Generate Octopath Traveler-inspired HD-2D PBR textures, Sobel normal maps,
and night window emission maps into assets/textures/hd2d/.

Includes medieval capital surfaces, 4 townhouses, awnings, plus carved dark
temple stone (`shrine_stone_*`) for the 3D dungeon battle arena.
"""

from __future__ import annotations

import math
import os
import random
from PIL import Image, ImageDraw

OUT_DIR = os.path.join("assets", "textures", "hd2d")


def clamp_u8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def blend_rgb(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        clamp_u8(a[0] + (b[0] - a[0]) * t),
        clamp_u8(a[1] + (b[1] - a[1]) * t),
        clamp_u8(a[2] + (b[2] - a[2]) * t),
    )


def heightfield_to_normal(height: list[list[float]], strength: float = 3.2, tileable: bool = True) -> Image.Image:
    h = len(height)
    w = len(height[0])
    img = Image.new("RGB", (w, h))
    px = img.load()

    def sample(x: int, y: int) -> float:
        if tileable:
            return height[y % h][x % w]
        return height[max(0, min(h - 1, y))][max(0, min(w - 1, x))]

    for y in range(h):
        for x in range(w):
            tl = sample(x - 1, y - 1)
            t = sample(x, y - 1)
            tr = sample(x + 1, y - 1)
            l = sample(x - 1, y)
            r = sample(x + 1, y)
            bl = sample(x - 1, y + 1)
            b = sample(x, y + 1)
            br = sample(x + 1, y + 1)

            dx = (tr + 2.0 * r + br) - (tl + 2.0 * l + bl)
            dy = (bl + 2.0 * b + br) - (tl + 2.0 * t + tr)

            nx = -dx * strength
            ny = -dy * strength
            nz = 1.0
            inv_len = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            nx *= inv_len
            ny *= inv_len
            nz *= inv_len

            px[x, y] = (
                clamp_u8((nx * 0.5 + 0.5) * 255.0),
                clamp_u8((ny * 0.5 + 0.5) * 255.0),
                clamp_u8((nz * 0.5 + 0.5) * 255.0),
            )
    return img


def make_cobblestone() -> None:
    w, h = 256, 256
    rng = random.Random(4201)
    albedo = Image.new("RGB", (w, h))
    apx = albedo.load()
    height = [[0.0] * w for _ in range(h)]

    cols, rows = 12, 16
    cell_w = w / cols
    cell_h = h / rows
    centers: list[list[tuple[float, float, float, tuple[int, int, int], float]]] = []
    palette = [
        (78, 72, 68),
        (92, 84, 76),
        (68, 66, 72),
        (104, 92, 80),
        (84, 76, 70),
        (62, 60, 66),
    ]

    for ry in range(rows):
        row_pts = []
        shift = 0.5 * cell_w if (ry % 2 == 1) else 0.0
        for cx in range(cols):
            px_c = (cx * cell_w + shift + rng.uniform(-3.0, 3.0)) % w
            py_c = (ry * cell_h + rng.uniform(-2.2, 2.2)) % h
            col = palette[rng.randrange(len(palette))]
            tint = rng.uniform(-8, 10)
            stone_col = (clamp_u8(col[0] + tint), clamp_u8(col[1] + tint), clamp_u8(col[2] + tint * 0.8))
            stone_h = rng.uniform(0.72, 1.0)
            rad = rng.uniform(0.85, 1.15)
            row_pts.append((px_c, py_c, rad, stone_col, stone_h))
        centers.append(row_pts)

    mortar_col = (26, 23, 25)
    for y in range(h):
        gy = int(y / cell_h) % rows
        for x in range(w):
            gx = int(x / cell_w) % cols
            d1 = 1e9
            d2 = 1e9
            best_col = mortar_col
            best_h = 0.7

            for dy in (-1, 0, 1):
                ny = (gy + dy) % rows
                for dx in (-1, 0, 1):
                    nx = (gx + dx) % cols
                    cx_p, cy_p, rad, scol, sh = centers[ny][nx]
                    ox = x - cx_p
                    oy = y - cy_p
                    if ox > w * 0.5:
                        ox -= w
                    elif ox < -w * 0.5:
                        ox += w
                    if oy > h * 0.5:
                        oy -= h
                    elif oy < -h * 0.5:
                        oy += h
                    dist = math.sqrt((ox * 0.92) ** 2 + (oy * 1.12) ** 2) * rad
                    if dist < d1:
                        d2 = d1
                        d1 = dist
                        best_col = scol
                        best_h = sh
                    elif dist < d2:
                        d2 = dist

            edge = d2 - d1
            grain = math.sin(x * 0.45 + y * 0.25) * 0.04 + math.cos(x * 0.23 - y * 0.52) * 0.04
            if edge < 1.8:
                t = max(0.0, edge / 1.8)
                h_val = 0.08 + t * 0.28
                c = blend_rgb(mortar_col, best_col, t * 0.45)
            elif edge < 4.5:
                t = (edge - 1.8) / 2.7
                bevel = math.sin(t * math.pi * 0.5)
                h_val = (0.36 + bevel * 0.54) * best_h + grain
                c = blend_rgb((44, 40, 42), best_col, 0.4 + 0.6 * bevel)
            else:
                dome = min(1.0, (edge - 4.5) / 10.0)
                h_val = (0.86 + 0.14 * dome) * best_h + grain
                highlight = 1.0 + grain * 1.2 + dome * 0.08
                c = (
                    clamp_u8(best_col[0] * highlight),
                    clamp_u8(best_col[1] * highlight),
                    clamp_u8(best_col[2] * highlight),
                )

            apx[x, y] = c
            height[y][x] = max(0.0, min(1.0, h_val))

    for _ in range(420):
        sx = rng.randrange(w)
        sy = rng.randrange(h)
        if height[sy][sx] < 0.35:
            apx[sx, sy] = (34, 42, 30)

    normal = heightfield_to_normal(height, strength=3.6, tileable=True)
    albedo.save(os.path.join(OUT_DIR, "cobblestone_albedo.png"))
    normal.save(os.path.join(OUT_DIR, "cobblestone_normal.png"))


def make_shrine_stone() -> None:
    """Carved dark obsidian/slate temple paving slabs for the 3D dungeon arena."""
    w, h = 256, 256
    rng = random.Random(6109)
    albedo = Image.new("RGB", (w, h))
    apx = albedo.load()
    height = [[0.0] * w for _ in range(h)]

    cols, rows = 4, 4
    sw = w // cols
    sh = h // rows
    tones = [(56, 54, 72), (66, 62, 82), (48, 46, 64), (74, 68, 88)]

    for ry in range(rows):
        for cx in range(cols):
            base = tones[(ry * 3 + cx) % len(tones)]
            shift = rng.randint(-5, 6)
            col = (clamp_u8(base[0] + shift), clamp_u8(base[1] + shift), clamp_u8(base[2] + shift))
            x0 = cx * sw
            y0 = ry * sh
            for y in range(sh):
                for x in range(sw):
                    wx = (x0 + x + (sw // 2 if ry % 2 else 0)) % w
                    wy = y0 + y
                    ed = min(x, sw - 1 - x, y, sh - 1 - y)
                    grain = math.sin(wx * 0.25 + wy * 0.35) * 0.04 + rng.uniform(-0.02, 0.02)
                    in_groove = (12 <= x <= sw - 13 and 12 <= y <= sh - 13) and (min(x - 12, sw - 13 - x, y - 12, sh - 13 - y) < 2)
                    if ed < 2:
                        apx[wx, wy] = (18, 16, 26)
                        height[wy][wx] = 0.1
                    elif ed < 5:
                        t = (ed - 2) / 3.0
                        apx[wx, wy] = blend_rgb((30, 28, 42), col, 0.4 + 0.6 * t)
                        height[wy][wx] = 0.32 + 0.50 * t + grain
                    elif in_groove:
                        apx[wx, wy] = (clamp_u8(col[0] * 0.72), clamp_u8(col[1] * 0.72), clamp_u8(col[2] * 0.78))
                        height[wy][wx] = 0.45
                    else:
                        apx[wx, wy] = (clamp_u8(col[0] * (1.0 + grain)), clamp_u8(col[1] * (1.0 + grain)), clamp_u8(col[2] * (1.0 + grain)))
                        height[wy][wx] = 0.86 + grain

    for _ in range(320):
        sx = rng.randrange(w)
        sy = rng.randrange(h)
        if height[sy][sx] < 0.35:
            apx[sx, sy] = (32, 44, 36)

    normal = heightfield_to_normal(height, strength=3.4, tileable=True)
    albedo.save(os.path.join(OUT_DIR, "shrine_stone_albedo.png"))
    normal.save(os.path.join(OUT_DIR, "shrine_stone_normal.png"))


def make_sidewalk() -> None:
    w, h = 256, 256
    rng = random.Random(7712)
    albedo = Image.new("RGB", (w, h))
    apx = albedo.load()
    height = [[0.0] * w for _ in range(h)]

    cols, rows = 4, 4
    sw = w // cols
    sh = h // rows
    slab_tones = [(86, 82, 86), (96, 90, 92), (78, 76, 82), (90, 86, 84)]

    for ry in range(rows):
        for cx in range(cols):
            base = slab_tones[(ry * 3 + cx) % len(slab_tones)]
            shift = rng.randint(-5, 6)
            col = (clamp_u8(base[0] + shift), clamp_u8(base[1] + shift), clamp_u8(base[2] + shift))
            x0 = cx * sw
            y0 = ry * sh
            for y in range(sh):
                for x in range(sw):
                    wx = (x0 + x + (sw // 2 if ry % 2 else 0)) % w
                    wy = y0 + y
                    dist_edge = min(x, sw - 1 - x, y, sh - 1 - y)
                    noise = math.sin(wx * 0.31 + wy * 0.19) * 0.03 + rng.uniform(-0.02, 0.02)
                    if dist_edge < 2:
                        apx[wx, wy] = (28, 26, 30)
                        height[wy][wx] = 0.12
                    elif dist_edge < 5:
                        t = (dist_edge - 2) / 3.0
                        apx[wx, wy] = blend_rgb((46, 44, 48), col, 0.4 + 0.6 * t)
                        height[wy][wx] = 0.35 + 0.45 * t + noise
                    else:
                        apx[wx, wy] = (
                            clamp_u8(col[0] * (1.0 + noise)),
                            clamp_u8(col[1] * (1.0 + noise)),
                            clamp_u8(col[2] * (1.0 + noise)),
                        )
                        height[wy][wx] = 0.85 + noise

    normal = heightfield_to_normal(height, strength=3.0, tileable=True)
    albedo.save(os.path.join(OUT_DIR, "sidewalk_albedo.png"))
    normal.save(os.path.join(OUT_DIR, "sidewalk_normal.png"))


def make_castle_stone() -> None:
    w, h = 256, 256
    rng = random.Random(9001)
    albedo = Image.new("RGB", (w, h))
    apx = albedo.load()
    height = [[0.0] * w for _ in range(h)]

    rows = 8
    bh = h // rows
    bw = 64
    stone_cols = [(72, 70, 78), (82, 78, 84), (64, 62, 70), (90, 84, 86)]

    for r in range(rows):
        y0 = r * bh
        offset = (bw // 2) if (r % 2 == 1) else 0
        for b in range(4):
            base = stone_cols[(r * 5 + b) % len(stone_cols)]
            jitter = rng.randint(-6, 6)
            col = (clamp_u8(base[0] + jitter), clamp_u8(base[1] + jitter), clamp_u8(base[2] + jitter))
            x0 = (b * bw + offset) % w
            for ly in range(bh):
                for lx in range(bw):
                    px_x = (x0 + lx) % w
                    px_y = y0 + ly
                    ed = min(lx, bw - 1 - lx, ly, bh - 1 - ly)
                    tex_n = math.sin(px_x * 0.27 + px_y * 0.41) * 0.05 + math.cos(px_x * 0.55 - px_y * 0.17) * 0.04
                    if ed < 2:
                        apx[px_x, px_y] = (24, 22, 28)
                        height[px_y][px_x] = 0.1
                    elif ed < 5:
                        t = (ed - 2) / 3.0
                        apx[px_x, px_y] = blend_rgb((42, 40, 48), col, 0.35 + 0.65 * t)
                        height[px_y][px_x] = 0.3 + 0.5 * t + tex_n
                    else:
                        apx[px_x, px_y] = (
                            clamp_u8(col[0] * (1.0 + tex_n)),
                            clamp_u8(col[1] * (1.0 + tex_n)),
                            clamp_u8(col[2] * (1.0 + tex_n)),
                        )
                        height[px_y][px_x] = 0.84 + tex_n

    normal = heightfield_to_normal(height, strength=3.4, tileable=True)
    albedo.save(os.path.join(OUT_DIR, "castle_stone_albedo.png"))
    normal.save(os.path.join(OUT_DIR, "castle_stone_normal.png"))


def make_roof_shingles(filename_prefix: str, base_palette: list[tuple[int, int, int]], with_normal: bool) -> None:
    w, h = 256, 256
    rng = random.Random(331 if "slate" in filename_prefix else 552)
    albedo = Image.new("RGB", (w, h))
    apx = albedo.load()
    height = [[0.0] * w for _ in range(h)]

    rows = 12
    cols = 12
    rh = h / rows
    rw = w / cols

    for y in range(h):
        r = int(y / rh)
        local_y = (y - r * rh) / rh
        shift = 0.5 if (r % 2 == 1) else 0.0
        for x in range(w):
            fx = (x / rw + shift) % cols
            c = int(fx)
            local_x = fx - c
            idx = (r * 7 + c * 3) % len(base_palette)
            base = base_palette[idx]
            seed_j = ((r * 31 + c * 17) % 13) - 6
            col = (clamp_u8(base[0] + seed_j), clamp_u8(base[1] + seed_j), clamp_u8(base[2] + seed_j))

            if local_y > 0.88 or local_x < 0.06 or local_x > 0.94:
                apx[x, y] = (clamp_u8(col[0] * 0.42), clamp_u8(col[1] * 0.42), clamp_u8(col[2] * 0.42))
                height[y][x] = 0.15
            else:
                slope = 0.45 + local_y * 0.5
                grain = math.sin(y * 0.5 + x * 0.18) * 0.04 + rng.uniform(-0.02, 0.02)
                apx[x, y] = (
                    clamp_u8(col[0] * (0.85 + 0.25 * local_y + grain)),
                    clamp_u8(col[1] * (0.85 + 0.25 * local_y + grain)),
                    clamp_u8(col[2] * (0.85 + 0.25 * local_y + grain)),
                )
                height[y][x] = max(0.0, min(1.0, slope + grain))

    albedo.save(os.path.join(OUT_DIR, f"{filename_prefix}_albedo.png"))
    if with_normal:
        normal = heightfield_to_normal(height, strength=3.2, tileable=True)
        normal.save(os.path.join(OUT_DIR, f"{filename_prefix}_normal.png"))


def make_wood_planks() -> None:
    w, h = 128, 128
    rng = random.Random(1019)
    img = Image.new("RGB", (w, h))
    px = img.load()
    planks = 6
    pw = w // planks
    base_cols = [(94, 62, 40), (82, 54, 34), (104, 68, 44), (74, 48, 30)]

    for y in range(h):
        for x in range(w):
            p = x // pw
            lx = x % pw
            base = base_cols[p % len(base_cols)]
            grain = math.sin(y * 0.35 + p * 2.1 + math.sin(x * 0.4) * 0.5) * 9.0
            if lx == 0 or lx == pw - 1:
                px[x, y] = (28, 18, 12)
            elif (y in (8, 9, h // 2, h // 2 + 1, h - 10, h - 9)) and (lx in (4, pw - 5)):
                px[x, y] = (46, 48, 56)
            else:
                px[x, y] = (
                    clamp_u8(base[0] + grain + rng.uniform(-3, 3)),
                    clamp_u8(base[1] + grain * 0.75 + rng.uniform(-3, 3)),
                    clamp_u8(base[2] + grain * 0.5 + rng.uniform(-2, 2)),
                )
    img.save(os.path.join(OUT_DIR, "wood_planks_albedo.png"))


def draw_arched_door(
    adraw: ImageDraw.ImageDraw,
    edraw: ImageDraw.ImageDraw,
    hgrid: list[list[float]],
    cx: int,
    bottom_y: int,
    dw: int,
    dh: int,
    door_col: tuple[int, int, int],
    trim_col: tuple[int, int, int],
    transom_glow: tuple[int, int, int],
) -> None:
    x0 = cx - dw // 2
    x1 = cx + dw // 2
    y0 = bottom_y - dh
    arch_r = dw // 2
    adraw.rectangle([x0 - 6, y0 + arch_r, x1 + 6, bottom_y], fill=trim_col, outline=(36, 32, 34))
    adraw.pieslice([x0 - 6, y0 - 6, x1 + 6, y0 + dw + 6], 180, 360, fill=trim_col, outline=(36, 32, 34))

    adraw.rectangle([x0, y0 + arch_r, x1, bottom_y], fill=door_col, outline=(22, 26, 32))
    adraw.pieslice([x0, y0, x1, y0 + dw], 180, 360, fill=door_col, outline=(22, 26, 32))

    panel_dark = (max(0, door_col[0] - 22), max(0, door_col[1] - 22), max(0, door_col[2] - 20))
    panel_hi = (min(255, door_col[0] + 24), min(255, door_col[1] + 28), min(255, door_col[2] + 24))
    pad = 6
    adraw.rectangle([x0 + pad, y0 + arch_r + 6, cx - 2, bottom_y - 8], fill=panel_dark, outline=panel_hi)
    adraw.rectangle([cx + 2, y0 + arch_r + 6, x1 - pad, bottom_y - 8], fill=panel_dark, outline=panel_hi)
    adraw.line([cx, y0 + arch_r, cx, bottom_y], fill=(18, 20, 24), width=2)
    adraw.rectangle([cx - 5, bottom_y - dh // 2, cx - 2, bottom_y - dh // 2 + 5], fill=(225, 185, 92))
    adraw.rectangle([cx + 2, bottom_y - dh // 2, cx + 5, bottom_y - dh // 2 + 5], fill=(225, 185, 92))

    adraw.pieslice([x0 + 4, y0 + 4, x1 - 4, y0 + dw - 4], 185, 355, fill=transom_glow)
    edraw.pieslice([x0 + 5, y0 + 5, x1 - 5, y0 + dw - 5], 185, 355, fill=transom_glow)
    adraw.line([cx, y0 + 4, cx, y0 + arch_r], fill=(32, 28, 30), width=2)

    for yy in range(max(0, y0 - 6), min(len(hgrid), bottom_y)):
        for xx in range(max(0, x0 - 6), min(len(hgrid[0]), x1 + 6)):
            if xx >= x0 and xx <= x1 and yy >= y0 + 4:
                hgrid[yy][xx] = 0.25
            else:
                hgrid[yy][xx] = 0.92


def draw_paned_window(
    adraw: ImageDraw.ImageDraw,
    edraw: ImageDraw.ImageDraw,
    hgrid: list[list[float]],
    cx: int,
    cy: int,
    ww: int,
    wh: int,
    frame_col: tuple[int, int, int],
    sill_col: tuple[int, int, int],
    glow_col: tuple[int, int, int],
    drape_col: tuple[int, int, int] | None = None,
    has_flowerbox: bool = False,
    arched: bool = False,
) -> None:
    x0 = cx - ww // 2
    x1 = cx + ww // 2
    y0 = cy - wh // 2
    y1 = cy + wh // 2

    adraw.rectangle([x0 - 4, y0 - 4, x1 + 4, y1 + 4], fill=frame_col, outline=(24, 22, 26))
    if arched:
        adraw.pieslice([x0 - 4, y0 - ww // 2, x1 + 4, y0 + ww // 2 + 4], 180, 360, fill=frame_col, outline=(24, 22, 26))

    inner_glow = (min(255, glow_col[0] + 25), min(255, glow_col[1] + 22), min(255, glow_col[2] + 15))
    adraw.rectangle([x0, y0, x1, y1], fill=glow_col)
    adraw.rectangle([x0 + 4, y0 + 4, x1 - 4, y1 - 4], fill=inner_glow)
    edraw.rectangle([x0 + 1, y0 + 1, x1 - 1, y1 - 1], fill=glow_col)
    edraw.rectangle([x0 + 5, y0 + 5, x1 - 5, y1 - 5], fill=inner_glow)

    if arched:
        adraw.pieslice([x0, y0 - ww // 2 + 4, x1, y0 + ww // 2], 180, 360, fill=glow_col)
        edraw.pieslice([x0 + 1, y0 - ww // 2 + 5, x1 - 1, y0 + ww // 2 - 1], 180, 360, fill=glow_col)

    if drape_col is not None:
        adraw.polygon([(x0, y0), (x0 + 10, y0), (x0 + 4, y1 - 6), (x0, y1 - 2)], fill=drape_col)
        adraw.polygon([(x1, y0), (x1 - 10, y0), (x1 - 4, y1 - 6), (x1, y1 - 2)], fill=drape_col)
        edraw.polygon([(x0, y0), (x0 + 10, y0), (x0 + 4, y1 - 6), (x0, y1 - 2)], fill=(0, 0, 0))
        edraw.polygon([(x1, y0), (x1 - 10, y0), (x1 - 4, y1 - 6), (x1, y1 - 2)], fill=(0, 0, 0))

    adraw.line([cx, y0 - (ww // 2 - 4 if arched else 0), cx, y1], fill=frame_col, width=3)
    adraw.line([x0, cy, x1, cy], fill=frame_col, width=3)
    edraw.line([cx, y0 - (ww // 2 - 4 if arched else 0), cx, y1], fill=(0, 0, 0), width=3)
    edraw.line([x0, cy, x1, cy], fill=(0, 0, 0), width=3)

    adraw.rectangle([x0 - 6, y1 + 2, x1 + 6, y1 + 8], fill=sill_col, outline=(30, 28, 32))

    if has_flowerbox:
        adraw.rectangle([x0 - 4, y1 + 5, x1 + 4, y1 + 14], fill=(88, 56, 36), outline=(28, 18, 12))
        rng = random.Random(cx * 17 + cy)
        for fx in range(x0 - 2, x1 + 1, 5):
            adraw.ellipse([fx, y1 + 1, fx + 6, y1 + 7], fill=(48, 92, 44))
            if rng.random() > 0.35:
                fcol = rng.choice([(232, 92, 110), (244, 198, 78), (235, 224, 210), (196, 108, 212)])
                adraw.rectangle([fx + 1, y1 + 1, fx + 4, y1 + 4], fill=fcol)

    for yy in range(max(0, y0 - 4), min(len(hgrid), y1 + 10)):
        for xx in range(max(0, x0 - 6), min(len(hgrid[0]), x1 + 6)):
            if x0 <= xx <= x1 and y0 <= yy <= y1:
                hgrid[yy][xx] = 0.22
            else:
                hgrid[yy][xx] = 0.90


def make_facade(kind: str) -> None:
    w, h = 256, 384
    rng = random.Random(hash(kind) & 0xFFFF)
    albedo = Image.new("RGB", (w, h))
    emissive = Image.new("RGB", (w, h), (0, 0, 0))
    adraw = ImageDraw.Draw(albedo)
    edraw = ImageDraw.Draw(emissive)
    hgrid = [[0.65] * w for _ in range(h)]

    if kind == "facade_grand":
        wall_upper = (176, 164, 146)
        wall_lower = (58, 62, 74)
        trim = (146, 134, 116)
        adraw.rectangle([0, 0, w, 250], fill=wall_upper)
        adraw.rectangle([0, 250, w, h], fill=wall_lower)
        for y in range(0, 250, 16):
            adraw.line([0, y, w, y], fill=(148, 138, 122), width=1)
        for y in range(250, h, 20):
            adraw.line([0, y, w, y], fill=(42, 45, 54), width=1)
        for px_c in (14, 92, 164, 242):
            adraw.rectangle([px_c - 8, 8, px_c + 8, 248], fill=trim, outline=(90, 82, 72))
            for y in range(8, 248):
                for x in range(px_c - 8, px_c + 8):
                    hgrid[y][x] = 0.85
        for cy in (10, 132, 246):
            adraw.rectangle([0, cy - 6, w, cy + 6], fill=(192, 178, 156), outline=(74, 68, 58))
            for y in range(cy - 6, cy + 6):
                for x in range(w):
                    hgrid[y][x] = 0.95

        for bx in (52, 128, 204):
            draw_paned_window(
                adraw, edraw, hgrid, bx, 68, 36, 54,
                (76, 62, 52), (196, 182, 160), (255, 198, 96),
                drape_col=(142, 34, 48), has_flowerbox=True, arched=True,
            )
            if bx == 128:
                adraw.ellipse([bx - 22, 166, bx + 22, 210], fill=(182, 170, 148), outline=(70, 64, 56), width=2)
                adraw.ellipse([bx - 12, 176, bx + 12, 200], fill=(64, 68, 78), outline=(212, 178, 92), width=2)
            else:
                draw_paned_window(
                    adraw, edraw, hgrid, bx, 188, 34, 48,
                    (78, 66, 56), (186, 174, 154), (255, 186, 86),
                    drape_col=(132, 32, 44), has_flowerbox=False, arched=False,
                )

        draw_paned_window(adraw, edraw, hgrid, 48, 322, 42, 60, (42, 46, 54), (112, 108, 114), (252, 192, 90))
        draw_paned_window(adraw, edraw, hgrid, 208, 322, 42, 60, (42, 46, 54), (112, 108, 114), (252, 192, 90))
        adraw.rectangle([90, 260, 166, 286], fill=(166, 128, 56), outline=(58, 42, 20), width=2)
        adraw.rectangle([95, 265, 161, 281], fill=(42, 34, 28))
        adraw.line([104, 273, 152, 273], fill=(238, 198, 98), width=2)
        draw_arched_door(adraw, edraw, hgrid, 128, 384, 54, 92, (48, 124, 134), (168, 158, 140), (255, 216, 120))
        for sx in (88, 168):
            adraw.rectangle([sx - 4, 314, sx + 4, 330], fill=(255, 224, 138), outline=(44, 38, 34))
            edraw.rectangle([sx - 3, 315, sx + 3, 329], fill=(255, 210, 110))

    elif kind == "facade_timber":
        wall_plaster = (152, 138, 118)
        wall_base = (82, 74, 70)
        beam = (54, 36, 24)
        adraw.rectangle([0, 0, w, 256], fill=wall_plaster)
        adraw.rectangle([0, 256, w, h], fill=wall_base)
        for y in range(256, h, 18):
            adraw.line([0, y, w, y], fill=(42, 38, 38), width=1)
        beams_v = [6, 86, 170, 248]
        beams_h = [6, 126, 250]
        for bx in beams_v:
            adraw.rectangle([bx - 6, 0, bx + 6, 254], fill=beam, outline=(28, 18, 12))
            for y in range(254):
                for x in range(max(0, bx - 6), min(w, bx + 6)):
                    hgrid[y][x] = 0.88
        for by in beams_h:
            adraw.rectangle([0, by - 6, w, by + 6], fill=beam, outline=(28, 18, 12))
            for y in range(max(0, by - 6), min(h, by + 6)):
                for x in range(w):
                    hgrid[y][x] = 0.90
        adraw.line([12, 126, 42, 70], fill=beam, width=7)
        adraw.line([244, 126, 214, 70], fill=beam, width=7)

        for row_y, has_fb in ((66, False), (188, True)):
            for bx in (46, 128, 210):
                draw_paned_window(
                    adraw, edraw, hgrid, bx, row_y, 34, 48,
                    beam, (124, 112, 98), (255, 190, 88),
                    has_flowerbox=has_fb, arched=False,
                )

        draw_arched_door(adraw, edraw, hgrid, 64, 384, 52, 92, (46, 112, 124), (132, 122, 112), (255, 206, 110))
        draw_paned_window(adraw, edraw, hgrid, 176, 322, 78, 56, beam, (118, 108, 98), (255, 184, 78), has_flowerbox=True)

    elif kind == "facade_forge":
        adraw.rectangle([0, 0, w, h], fill=(64, 60, 68))
        for y in range(0, h, 22):
            adraw.line([0, y, w, y], fill=(34, 32, 38), width=2)
            off = 24 if ((y // 22) % 2) else 0
            for x in range(off, w, 48):
                adraw.line([x, y, x, min(h, y + 22)], fill=(34, 32, 38), width=1)
        for cy in (10, 134, 250):
            adraw.rectangle([0, cy - 6, w, cy + 6], fill=(42, 42, 50), outline=(22, 20, 26))
            for rx in range(12, w, 24):
                adraw.rectangle([rx - 2, cy - 2, rx + 2, cy + 2], fill=(116, 110, 116))
            for y in range(cy - 6, cy + 6):
                for x in range(w):
                    hgrid[y][x] = 0.92
        adraw.rectangle([104, 0, 152, 246], fill=(92, 54, 48), outline=(44, 24, 22))
        for row_y in (68, 188):
            for bx in (52, 204):
                draw_paned_window(adraw, edraw, hgrid, bx, row_y, 38, 48, (36, 34, 40), (88, 84, 90), (255, 148, 52), arched=True)
        draw_arched_door(adraw, edraw, hgrid, 72, 384, 54, 92, (86, 56, 36), (104, 98, 106), (255, 164, 62))
        draw_paned_window(adraw, edraw, hgrid, 184, 324, 72, 62, (32, 30, 36), (86, 82, 88), (255, 128, 36), arched=True)

    else:
        adraw.rectangle([0, 0, w, 252], fill=(122, 136, 128))
        adraw.rectangle([0, 252, w, h], fill=(64, 72, 70))
        beam = (48, 44, 38)
        for bx in (10, 128, 246):
            adraw.rectangle([bx - 5, 0, bx + 5, 252], fill=beam)
        for cy in (10, 130, 250):
            adraw.rectangle([0, cy - 5, w, cy + 5], fill=(94, 102, 98), outline=(36, 40, 38))
            for y in range(cy - 5, cy + 5):
                for x in range(w):
                    hgrid[y][x] = 0.90
        for row_y in (66, 186):
            for bx in (64, 192):
                draw_paned_window(
                    adraw, edraw, hgrid, bx, row_y, 44, 48,
                    beam, (112, 118, 110), (144, 244, 192) if row_y == 186 else (246, 204, 108),
                    has_flowerbox=True, arched=True,
                )
        for _ in range(90):
            vx = rng.choice([rng.randint(8, 28), rng.randint(226, 248)])
            vy = rng.randint(20, 245)
            adraw.ellipse([vx, vy, vx + 6, vy + 5], fill=(42, 94, 52))
        draw_arched_door(adraw, edraw, hgrid, 190, 384, 52, 90, (54, 98, 86), (126, 134, 124), (164, 252, 206))
        draw_paned_window(adraw, edraw, hgrid, 76, 322, 82, 58, beam, (110, 116, 108), (156, 248, 198), has_flowerbox=True)

    apx = albedo.load()
    epx = emissive.load()
    for y in range(h):
        for x in range(w):
            if epx[x, y] == (0, 0, 0):
                n = math.sin(x * 0.29 + y * 0.37) * 4.5 + rng.uniform(-3.0, 3.0)
                r, g, b = apx[x, y]
                apx[x, y] = (clamp_u8(r + n), clamp_u8(g + n), clamp_u8(b + n))

    normal = heightfield_to_normal(hgrid, strength=2.6, tileable=False)
    albedo.save(os.path.join(OUT_DIR, f"{kind}_albedo.png"))
    emissive.save(os.path.join(OUT_DIR, f"{kind}_emissive.png"))
    normal.save(os.path.join(OUT_DIR, f"{kind}_normal.png"))


def make_awning(name: str, stripe_a: tuple[int, int, int], stripe_b: tuple[int, int, int]) -> None:
    w, h = 128, 64
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    stripe_w = 16
    for y in range(h):
        for x in range(w):
            col = stripe_a if ((x // stripe_w) % 2 == 0) else stripe_b
            local_x = (x % stripe_w) / stripe_w - 0.5
            scallop_y = h - 7 + int(math.cos(local_x * math.pi) * 6)
            if y > scallop_y:
                continue
            shade = 1.0 - (y / h) * 0.25
            if y > h - 14:
                shade *= 0.84
            px[x, y] = (clamp_u8(col[0] * shade), clamp_u8(col[1] * shade), clamp_u8(col[2] * shade), 255)
    img.save(os.path.join(OUT_DIR, f"{name}_albedo.png"))


def make_soft_glow() -> None:
    size = 64
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    half = size * 0.5
    for y in range(size):
        for x in range(size):
            dx = (x + 0.5 - half) / half
            dy = (y + 0.5 - half) / half
            d = math.sqrt(dx * dx + dy * dy)
            a = max(0.0, 1.0 - d) ** 2.2
            px[x, y] = (255, 232, 168, clamp_u8(a * 255.0))
    img.save(os.path.join(OUT_DIR, "soft_glow.png"))


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    make_cobblestone()
    make_shrine_stone()
    make_sidewalk()
    make_castle_stone()
    make_roof_shingles("roof_slate", [(36, 40, 56), (44, 48, 66), (32, 34, 48), (50, 54, 72)], True)
    make_roof_shingles("roof_crimson", [(94, 38, 42), (108, 44, 48), (82, 34, 38), (114, 50, 52)], False)
    make_wood_planks()
    for kind in ("facade_grand", "facade_timber", "facade_forge", "facade_apothecary"):
        make_facade(kind)
    make_awning("awning_green", (36, 102, 58), (218, 210, 186))
    make_awning("awning_crimson", (128, 34, 44), (222, 206, 178))
    make_awning("awning_gold", (164, 114, 40), (54, 38, 30))
    make_soft_glow()
    print(f"Generated HD-2D textures in {OUT_DIR}")


if __name__ == "__main__":
    main()
