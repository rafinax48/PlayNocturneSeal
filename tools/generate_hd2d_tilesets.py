"""Generate high-detail 64x64 Octopath-Traveler-inspired 2D tilesets and matching
Sobel tangent-space normal maps into assets/tiles/:
- kingdom_tileset.png (512x320, 8x5) + kingdom_tileset_normal.png
- interior_tileset.png (512x256, 8x4) + interior_tileset_normal.png

Deterministic Python + Pillow generator; preserves all existing (col, row) tile
semantic coordinates used by stages/kingdom_map.gd and stages/building_interior.gd.
"""

from __future__ import annotations

import math
import os
import random
from PIL import Image, ImageDraw

OUT_DIR = os.path.join("assets", "tiles")
T = 64  # High-detail 64x64 pixels per tile


def clamp_u8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def blend_rgb(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        clamp_u8(a[0] + (b[0] - a[0]) * t),
        clamp_u8(a[1] + (b[1] - a[1]) * t),
        clamp_u8(a[2] + (b[2] - a[2]) * t),
    )


def heightfield_to_normal(height: list[list[float]], strength: float = 3.0) -> Image.Image:
    h = len(height)
    w = len(height[0])
    img = Image.new("RGB", (w, h), (128, 128, 255))
    px = img.load()

    def sample(x: int, y: int) -> float:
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
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            nx *= inv
            ny *= inv
            nz *= inv
            px[x, y] = (
                clamp_u8((nx * 0.5 + 0.5) * 255.0),
                clamp_u8((ny * 0.5 + 0.5) * 255.0),
                clamp_u8((nz * 0.5 + 0.5) * 255.0),
            )
    return img


def set_tile_h(hgrid: list[list[float]], col: int, row: int, lx: int, ly: int, val: float) -> None:
    gx = col * T + lx
    gy = row * T + ly
    if 0 <= gy < len(hgrid) and 0 <= gx < len(hgrid[0]):
        hgrid[gy][gx] = max(0.0, min(1.0, val))


def fill_tile_h(hgrid: list[list[float]], col: int, row: int, val: float) -> None:
    for ly in range(T):
        for lx in range(T):
            set_tile_h(hgrid, col, row, lx, ly, val)


def tile_origin(col: int, row: int) -> tuple[int, int]:
    return col * T, row * T


def draw_voronoi_cobble(
    img: Image.Image,
    hgrid: list[list[float]],
    col: int,
    row: int,
    palette: list[tuple[int, int, int]],
    mortar: tuple[int, int, int],
    seed: int,
    grid_n: int = 4,
    moss: bool = False,
) -> None:
    ox, oy = tile_origin(col, row)
    px = img.load()
    rng = random.Random(seed)
    cell_sz = T / grid_n
    pts = []
    for gy in range(grid_n):
        row_p = []
        shift = 0.5 * cell_sz if (gy % 2 == 1) else 0.0
        for gx in range(grid_n):
            cx = (gx * cell_sz + shift + rng.uniform(-2.2, 2.2)) % T
            cy = (gy * cell_sz + rng.uniform(-2.0, 2.0)) % T
            base = palette[rng.randrange(len(palette))]
            t_j = rng.uniform(-8, 10)
            scol = (clamp_u8(base[0] + t_j), clamp_u8(base[1] + t_j), clamp_u8(base[2] + t_j * 0.8))
            sh = rng.uniform(0.76, 1.0)
            rad = rng.uniform(0.88, 1.12)
            row_p.append((cx, cy, scol, sh, rad))
        pts.append(row_p)

    for ly in range(T):
        gy = int(ly / cell_sz) % grid_n
        for lx in range(T):
            gx = int(lx / cell_sz) % grid_n
            d1 = 1e9
            d2 = 1e9
            best_c = mortar
            best_h = 0.7
            for dy in (-1, 0, 1):
                ny = (gy + dy) % grid_n
                for dx in (-1, 0, 1):
                    nx = (gx + dx) % grid_n
                    cx, cy, scol, sh, rad = pts[ny][nx]
                    oxx = lx - cx
                    oyy = ly - cy
                    if oxx > T * 0.5:
                        oxx -= T
                    elif oxx < -T * 0.5:
                        oxx += T
                    if oyy > T * 0.5:
                        oyy -= T
                    elif oyy < -T * 0.5:
                        oyy += T
                    d = math.sqrt((oxx * 0.94) ** 2 + (oyy * 1.1) ** 2) * rad
                    if d < d1:
                        d2 = d1
                        d1 = d
                        best_c = scol
                        best_h = sh
                    elif d < d2:
                        d2 = d
            edge = d2 - d1
            grain = math.sin((ox + lx) * 0.45 + (oy + ly) * 0.25) * 0.04 + math.cos((ox + lx) * 0.2 - (oy + ly) * 0.5) * 0.04
            if edge < 1.6:
                t = max(0.0, edge / 1.6)
                c = blend_rgb(mortar, best_c, t * 0.4)
                hv = 0.1 + t * 0.24
            elif edge < 3.6:
                t = (edge - 1.6) / 2.0
                bev = math.sin(t * math.pi * 0.5)
                c = blend_rgb((36, 33, 38), best_c, 0.45 + 0.55 * bev)
                hv = (0.35 + 0.52 * bev) * best_h + grain
            else:
                dome = min(1.0, (edge - 3.6) / 6.0)
                lit = 1.0 + grain * 1.15 + dome * 0.09
                c = (clamp_u8(best_c[0] * lit), clamp_u8(best_c[1] * lit), clamp_u8(best_c[2] * lit))
                hv = (0.86 + 0.14 * dome) * best_h + grain
            px[ox + lx, oy + ly] = (*c, 255)
            set_tile_h(hgrid, col, row, lx, ly, hv)

    if moss:
        for _ in range(36):
            mx = rng.randrange(T)
            my = rng.randrange(T)
            if hgrid[oy + my][ox + mx] < 0.36:
                px[ox + mx, oy + my] = (46, 72, 42, 255)


def draw_ashlar_slabs(
    img: Image.Image,
    hgrid: list[list[float]],
    col: int,
    row: int,
    slab_tones: list[tuple[int, int, int]],
    mortar: tuple[int, int, int],
    rows_n: int = 2,
    cols_n: int = 2,
    stagger: bool = False,
    seed: int = 101,
) -> None:
    ox, oy = tile_origin(col, row)
    px = img.load()
    rng = random.Random(seed)
    sw = T // cols_n
    sh = T // rows_n
    for r in range(rows_n):
        off = (sw // 2) if (stagger and r % 2 == 1) else 0
        for c in range(cols_n):
            base = slab_tones[(r * 3 + c) % len(slab_tones)]
            j = rng.randint(-5, 6)
            scol = (clamp_u8(base[0] + j), clamp_u8(base[1] + j), clamp_u8(base[2] + j))
            for ly in range(sh):
                for lx in range(sw):
                    tx = (c * sw + lx + off) % T
                    ty = r * sh + ly
                    ed = min(lx, sw - 1 - lx, ly, sh - 1 - ly)
                    n = math.sin((ox + tx) * 0.31 + (oy + ty) * 0.19) * 0.04 + rng.uniform(-0.02, 0.02)
                    if ed < 1:
                        px[ox + tx, oy + ty] = (*mortar, 255)
                        set_tile_h(hgrid, col, row, tx, ty, 0.12)
                    elif ed < 3:
                        t = (ed - 1) / 2.0
                        col_b = blend_rgb(mortar, scol, 0.45 + 0.55 * t)
                        px[ox + tx, oy + ty] = (*col_b, 255)
                        set_tile_h(hgrid, col, row, tx, ty, 0.38 + 0.44 * t + n)
                    else:
                        col_f = (clamp_u8(scol[0] * (1.0 + n)), clamp_u8(scol[1] * (1.0 + n)), clamp_u8(scol[2] * (1.0 + n)))
                        px[ox + tx, oy + ty] = (*col_f, 255)
                        set_tile_h(hgrid, col, row, tx, ty, 0.85 + n)


def draw_shingles(
    img: Image.Image,
    hgrid: list[list[float]],
    col: int,
    row: int,
    palette: list[tuple[int, int, int]],
    seed: int,
) -> None:
    ox, oy = tile_origin(col, row)
    px = img.load()
    rng = random.Random(seed)
    rows_n, cols_n = 6, 6
    rh = T / rows_n
    rw = T / cols_n
    for ly in range(T):
        r = int(ly / rh)
        loc_y = (ly - r * rh) / rh
        sh = 0.5 if (r % 2 == 1) else 0.0
        for lx in range(T):
            fx = (lx / rw + sh) % cols_n
            c = int(fx)
            loc_x = fx - c
            base = palette[(r * 5 + c * 3) % len(palette)]
            jit = ((r * 29 + c * 17) % 11) - 5
            sc = (clamp_u8(base[0] + jit), clamp_u8(base[1] + jit), clamp_u8(base[2] + jit))
            if loc_y > 0.86 or loc_x < 0.07 or loc_x > 0.93:
                px[ox + lx, oy + ly] = (clamp_u8(sc[0] * 0.42), clamp_u8(sc[1] * 0.42), clamp_u8(sc[2] * 0.42), 255)
                set_tile_h(hgrid, col, row, lx, ly, 0.16)
            else:
                g = math.sin(ly * 0.5 + lx * 0.2) * 0.04 + rng.uniform(-0.02, 0.02)
                shade = 0.84 + 0.26 * loc_y + g
                px[ox + lx, oy + ly] = (clamp_u8(sc[0] * shade), clamp_u8(sc[1] * shade), clamp_u8(sc[2] * shade), 255)
                set_tile_h(hgrid, col, row, lx, ly, 0.48 + loc_y * 0.45 + g)


def draw_window_tile(
    draw: ImageDraw.ImageDraw,
    hgrid: list[list[float]],
    col: int,
    row: int,
    wall_col: tuple[int, int, int],
    beam_col: tuple[int, int, int],
    glow_col: tuple[int, int, int],
    drapes: tuple[int, int, int] | None = (138, 30, 44),
    flowerbox: bool = True,
) -> None:
    ox, oy = tile_origin(col, row)
    # Plaster + timber frame wall
    draw.rectangle([ox, oy, ox + T - 1, oy + T - 1], fill=(*wall_col, 255))
    draw.rectangle([ox, oy, ox + T - 1, oy + 5], fill=(*beam_col, 255))
    draw.rectangle([ox, oy + T - 5, ox + T - 1, oy + T - 1], fill=(102, 92, 82, 255))
    draw.rectangle([ox, oy, ox + 5, oy + T - 1], fill=(*beam_col, 255))
    draw.rectangle([ox + T - 6, oy, ox + T - 1, oy + T - 1], fill=(*beam_col, 255))
    fill_tile_h(hgrid, col, row, 0.65)
    for lx in range(T):
        for ly in range(6):
            set_tile_h(hgrid, col, row, lx, ly, 0.88)
            set_tile_h(hgrid, col, row, lx, T - 1 - ly, 0.90)

    # Recessed arched glowing window
    wx0, wy0, wx1, wy1 = ox + 14, oy + 11, ox + 49, oy + 46
    draw.rectangle([wx0 - 3, wy0 - 3, wx1 + 3, wy1 + 3], fill=(44, 34, 28, 255))
    draw.rectangle([wx0, wy0, wx1, wy1], fill=(*glow_col, 255))
    inner = (min(255, glow_col[0] + 24), min(255, glow_col[1] + 22), min(255, glow_col[2] + 18))
    draw.rectangle([wx0 + 4, wy0 + 4, wx1 - 4, wy1 - 4], fill=(*inner, 255))
    if drapes is not None:
        draw.polygon([(wx0, wy0), (wx0 + 8, wy0), (wx0 + 4, wy1 - 4), (wx0, wy1 - 1)], fill=(*drapes, 255))
        draw.polygon([(wx1, wy0), (wx1 - 8, wy0), (wx1 - 4, wy1 - 4), (wx1, wy1 - 1)], fill=(*drapes, 255))
    # Mullions
    draw.rectangle([ox + 31, wy0, ox + 32, wy1], fill=(38, 28, 22, 255))
    draw.rectangle([wx0, oy + 28, wx1, oy + 29], fill=(38, 28, 22, 255))
    # Sill & Flowerbox
    draw.rectangle([wx0 - 4, wy1 + 1, wx1 + 4, wy1 + 5], fill=(138, 128, 114, 255))
    if flowerbox:
        draw.rectangle([wx0 - 2, wy1 + 4, wx1 + 2, wy1 + 11], fill=(86, 52, 32, 255), outline=(30, 18, 12, 255))
        rng = random.Random(col * 31 + row * 7)
        for fx in range(wx0, wx1 - 1, 5):
            draw.ellipse([fx, wy1 + 1, fx + 5, wy1 + 6], fill=(42, 92, 42, 255))
            if rng.random() > 0.3:
                fc = rng.choice([(236, 88, 108), (246, 202, 76), (240, 232, 220), (196, 106, 218)])
                draw.rectangle([fx + 1, wy1 + 1, fx + 3, wy1 + 3], fill=(*fc, 255))
    for ly in range(11, 47):
        for lx in range(14, 50):
            set_tile_h(hgrid, col, row, lx, ly, 0.22)


def draw_awning_tile(
    draw: ImageDraw.ImageDraw,
    hgrid: list[list[float]],
    col: int,
    row: int,
    stripe_a: tuple[int, int, int],
    stripe_b: tuple[int, int, int],
    win_glow: tuple[int, int, int],
) -> None:
    ox, oy = tile_origin(col, row)
    # Dark storefront wall underneath
    draw.rectangle([ox, oy, ox + T - 1, oy + T - 1], fill=(54, 56, 66, 255))
    draw.rectangle([ox + 10, oy + 32, ox + 53, oy + 58], fill=(32, 34, 40, 255))
    draw.rectangle([ox + 13, oy + 35, ox + 50, oy + 55], fill=(*win_glow, 255))
    draw.rectangle([ox + 31, oy + 35, ox + 32, oy + 55], fill=(32, 34, 40, 255))
    draw.rectangle([ox + 8, oy + 56, ox + 55, oy + 61], fill=(116, 110, 106, 255))
    fill_tile_h(hgrid, col, row, 0.55)

    # Scalloped striped cloth awning upper half
    sw = 8
    for lx in range(T):
        c_col = stripe_a if ((lx // sw) % 2 == 0) else stripe_b
        loc_x = (lx % sw) / sw - 0.5
        bottom = 30 + int(math.cos(loc_x * math.pi) * 4)
        for ly in range(2, bottom):
            sh = 1.0 - (ly / 34.0) * 0.24
            if ly >= bottom - 4:
                sh *= 0.80
            draw.point((ox + lx, oy + ly), fill=(clamp_u8(c_col[0] * sh), clamp_u8(c_col[1] * sh), clamp_u8(c_col[2] * sh), 255))
            set_tile_h(hgrid, col, row, lx, ly, 0.85 + 0.1 * math.cos(loc_x * math.pi))


def build_kingdom_tileset() -> None:
    w, h = 8 * T, 5 * T
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    hgrid = [[0.5] * w for _ in range(h)]

    # --- ROW 0: GROUND ---
    draw_voronoi_cobble(img, hgrid, 0, 0, [(72, 66, 66), (86, 78, 74), (62, 58, 64), (94, 84, 76)], (24, 21, 24), 11, 4, moss=True)
    draw_voronoi_cobble(img, hgrid, 1, 0, [(106, 94, 80), (118, 104, 86), (92, 82, 72), (126, 112, 92)], (34, 29, 28), 22, 4, moss=False)
    draw_ashlar_slabs(img, hgrid, 2, 0, [(92, 88, 98), (104, 98, 108), (82, 80, 90), (98, 94, 102)], (30, 28, 36), 2, 2, False, 33)

    # (3,0) Vertical Royal Carpet
    draw_ashlar_slabs(img, hgrid, 3, 0, [(86, 82, 92), (96, 90, 100)], (28, 26, 34), 2, 2, False, 34)
    draw.rectangle([3 * T + 8, 0, 3 * T + 55, T - 1], fill=(122, 24, 38, 255))
    draw.rectangle([3 * T + 10, 0, 3 * T + 12, T - 1], fill=(216, 174, 72, 255))
    draw.rectangle([3 * T + 51, 0, 3 * T + 53, T - 1], fill=(216, 174, 72, 255))
    for gy in range(4, T, 16):
        draw.polygon([(3 * T + 32, gy), (3 * T + 38, gy + 6), (3 * T + 32, gy + 12), (3 * T + 26, gy + 6)], fill=(178, 128, 46, 255))
    fill_tile_h(hgrid, 3, 0, 0.72)

    # (4,0) Horizontal Royal Carpet
    draw_ashlar_slabs(img, hgrid, 4, 0, [(86, 82, 92), (96, 90, 100)], (28, 26, 34), 2, 2, False, 35)
    draw.rectangle([4 * T, 8, 4 * T + T - 1, 55], fill=(122, 24, 38, 255))
    draw.rectangle([4 * T, 10, 4 * T + T - 1, 12], fill=(216, 174, 72, 255))
    draw.rectangle([4 * T, 51, 4 * T + T - 1, 53], fill=(216, 174, 72, 255))
    for gx in range(4, T, 16):
        draw.polygon([(4 * T + gx + 6, 26), (4 * T + gx + 12, 32), (4 * T + gx + 6, 38), (4 * T + gx, 32)], fill=(178, 128, 46, 255))
    fill_tile_h(hgrid, 4, 0, 0.72)

    # (5,0) Royal Medallion Paver
    draw_ashlar_slabs(img, hgrid, 5, 0, [(106, 30, 44), (118, 34, 48)], (42, 16, 22), 2, 2, False, 36)
    cx, cy = 5 * T + 32, 32
    draw.polygon([(cx, cy - 18), (cx + 18, cy), (cx, cy + 18), (cx - 18, cy)], outline=(228, 186, 82, 255), fill=(92, 22, 34, 255))
    draw.rectangle([cx - 5, cy - 5, cx + 5, cy + 5], fill=(238, 198, 92, 255))

    # (6,0) Lush Nocturnal Grass & Clover
    ox, oy = tile_origin(6, 0)
    rng_g = random.Random(606)
    px = img.load()
    for ly in range(T):
        for lx in range(T):
            v = math.sin(lx * 0.25 + ly * 0.35) * 6 + rng_g.uniform(-5, 5)
            px[ox + lx, oy + ly] = (clamp_u8(28 + v), clamp_u8(54 + v), clamp_u8(36 + v * 0.7), 255)
            set_tile_h(hgrid, 6, 0, lx, ly, 0.45 + v * 0.02)
    for _ in range(42):
        gx, gy = rng_g.randint(2, T - 4), rng_g.randint(3, T - 3)
        draw.line([ox + gx, oy + gy, ox + gx + rng_g.randint(-2, 2), oy + gy - 4], fill=(56, 98, 52, 255), width=2)

    # (7,0) Raised Sidewalk Curb Slab
    draw_ashlar_slabs(img, hgrid, 7, 0, [(112, 108, 114), (124, 118, 122)], (34, 32, 38), 2, 2, False, 70)
    ox, oy = tile_origin(7, 0)
    draw.rectangle([ox, oy, ox + T - 1, oy + 4], fill=(154, 148, 146, 255))
    draw.rectangle([ox, oy + T - 6, ox + T - 1, oy + T - 1], fill=(56, 52, 58, 255))
    draw.rectangle([ox, oy + T - 2, ox + T - 1, oy + T - 1], fill=(22, 20, 26, 255))

    # --- ROW 1: ROOFS & CASTLE ---
    draw_shingles(img, hgrid, 0, 1, [(40, 44, 64), (48, 52, 74), (34, 38, 54)], 101)
    draw_shingles(img, hgrid, 1, 1, [(104, 38, 44), (118, 44, 50), (88, 32, 38)], 102)
    draw_shingles(img, hgrid, 2, 1, [(44, 78, 76), (52, 90, 86), (38, 66, 66)], 103)
    draw_shingles(img, hgrid, 3, 1, [(46, 44, 52), (56, 52, 62), (38, 36, 44)], 104)

    # (4,1) Dormer Roof Tile (shingles + glowing attic dormer window!)
    draw_shingles(img, hgrid, 4, 1, [(42, 46, 66), (50, 54, 76), (36, 40, 56)], 105)
    ox, oy = tile_origin(4, 1)
    draw.rectangle([ox + 12, oy + 14, ox + 51, oy + 54], fill=(138, 128, 114, 255), outline=(36, 32, 36, 255))
    draw.polygon([(ox + 9, oy + 16), (ox + 32, oy + 2), (ox + 54, oy + 16)], fill=(122, 42, 48, 255), outline=(32, 24, 26, 255))
    draw.rectangle([ox + 20, oy + 22, ox + 43, oy + 48], fill=(255, 200, 96, 255), outline=(42, 32, 26, 255))
    draw.line([ox + 32, oy + 22, ox + 32, oy + 48], fill=(42, 32, 26, 255), width=2)
    draw.line([ox + 20, oy + 35, ox + 43, oy + 35], fill=(42, 32, 26, 255), width=2)
    for ly in range(14, 55):
        for lx in range(12, 52):
            set_tile_h(hgrid, 4, 1, lx, ly, 0.92 if not (20 <= lx <= 43 and 22 <= ly <= 48) else 0.3)

    # (5,1) Castle Battlement Merlons
    draw_ashlar_slabs(img, hgrid, 5, 1, [(72, 70, 82), (82, 78, 90)], (26, 24, 32), 3, 2, True, 151)
    ox, oy = tile_origin(5, 1)
    draw.rectangle([ox, oy, ox + T - 1, oy + 10], fill=(20, 18, 28, 255))
    for mx in (4, 36):
        draw.rectangle([ox + mx, oy + 2, ox + mx + 22, oy + 18], fill=(116, 112, 122, 255), outline=(32, 30, 38, 255))
        draw.rectangle([ox + mx - 2, oy + 2, ox + mx + 24, oy + 6], fill=(144, 138, 146, 255))

    # (6,1) Castle Wall with glowing torch slit
    draw_ashlar_slabs(img, hgrid, 6, 1, [(66, 64, 76), (76, 72, 84)], (24, 22, 30), 4, 2, True, 161)
    ox, oy = tile_origin(6, 1)
    draw.rectangle([ox + 26, oy + 16, ox + 37, oy + 48], fill=(32, 26, 30, 255), outline=(108, 102, 112, 255))
    draw.rectangle([ox + 29, oy + 20, ox + 34, oy + 42], fill=(255, 192, 86, 255))

    # (7,1) Royal Banner on Stone
    draw_ashlar_slabs(img, hgrid, 7, 1, [(66, 64, 76), (76, 72, 84)], (24, 22, 30), 4, 2, True, 171)
    ox, oy = tile_origin(7, 1)
    draw.rectangle([ox + 12, oy + 8, ox + 51, oy + 12], fill=(214, 174, 72, 255))
    draw.polygon([(ox + 16, oy + 12), (ox + 47, oy + 12), (ox + 47, oy + 46), (ox + 32, oy + 58), (ox + 16, oy + 46)], fill=(138, 24, 38, 255), outline=(64, 12, 20, 255))
    draw.polygon([(ox + 32, oy + 20), (ox + 40, oy + 32), (ox + 32, oy + 44), (ox + 24, oy + 32)], fill=(232, 188, 82, 255))

    # --- ROW 2: TOWNHOUSE FACADES ---
    # (0,2) Half-timber cream/sandstone wall
    ox, oy = tile_origin(0, 2)
    draw.rectangle([ox, oy, ox + T - 1, oy + T - 1], fill=(162, 148, 126, 255))
    draw.rectangle([ox, oy, ox + T - 1, oy + 6], fill=(54, 36, 24, 255))
    draw.rectangle([ox, oy + T - 7, ox + T - 1, oy + T - 1], fill=(134, 124, 110, 255))
    draw.rectangle([ox, oy, ox + 6, oy + T - 1], fill=(54, 36, 24, 255))
    draw.rectangle([ox + 29, oy, ox + 34, oy + T - 1], fill=(54, 36, 24, 255))
    draw.rectangle([ox + T - 7, oy, ox + T - 1, oy + T - 1], fill=(54, 36, 24, 255))
    draw.line([ox + 6, oy + 30, ox + 29, oy + 6], fill=(54, 36, 24, 255), width=4)
    draw.line([ox + 57, oy + 30, ox + 34, oy + 6], fill=(54, 36, 24, 255), width=4)
    fill_tile_h(hgrid, 0, 2, 0.72)

    # (1,2) Golden draped window with flowerbox
    draw_window_tile(draw, hgrid, 1, 2, (162, 148, 126), (54, 36, 24), (255, 194, 88), (138, 30, 44), True)

    # (2,2) Dark slate storefront ashlar masonry
    draw_ashlar_slabs(img, hgrid, 2, 2, [(64, 68, 78), (74, 76, 86), (56, 60, 70)], (28, 30, 36), 3, 2, True, 222)
    ox, oy = tile_origin(2, 2)
    draw.rectangle([ox, oy, ox + T - 1, oy + 5], fill=(134, 126, 114, 255))

    # (3,2) Ornate Arched Carved Teal Double Shop Door + Twin Sconces
    draw_ashlar_slabs(img, hgrid, 3, 2, [(64, 68, 78), (74, 76, 86)], (28, 30, 36), 3, 2, True, 232)
    ox, oy = tile_origin(3, 2)
    # Stone archway surround
    draw.rectangle([ox + 12, oy + 20, ox + 51, oy + T - 1], fill=(166, 156, 140, 255), outline=(36, 32, 34, 255))
    draw.pieslice([ox + 12, oy + 4, ox + 51, oy + 36], 180, 360, fill=(166, 156, 140, 255), outline=(36, 32, 34, 255))
    # Teal double doors
    draw.rectangle([ox + 16, oy + 22, ox + 47, oy + T - 1], fill=(46, 122, 132, 255), outline=(22, 26, 32, 255))
    draw.pieslice([ox + 16, oy + 8, ox + 47, oy + 36], 180, 360, fill=(255, 214, 116, 255), outline=(24, 28, 34, 255))
    draw.rectangle([ox + 31, oy + 8, ox + 32, oy + T - 1], fill=(20, 22, 26, 255))
    draw.rectangle([ox + 20, oy + 26, ox + 28, oy + 56], fill=(34, 96, 106, 255), outline=(72, 152, 162, 255))
    draw.rectangle([ox + 35, oy + 26, ox + 43, oy + 56], fill=(34, 96, 106, 255), outline=(72, 152, 162, 255))
    draw.rectangle([ox + 28, oy + 40, ox + 30, oy + 44], fill=(238, 198, 92, 255))
    draw.rectangle([ox + 33, oy + 40, ox + 35, oy + 44], fill=(238, 198, 92, 255))
    # Twin wall sconces
    for sx in (5, 55):
        draw.rectangle([ox + sx, oy + 24, ox + sx + 4, oy + 34], fill=(255, 218, 122, 255), outline=(42, 34, 28, 255))

    # (4,2) Crimson Awning Shopfront, (5,2) Emerald Awning Shopfront, (6,2) Gold Guild Awning
    draw_awning_tile(draw, hgrid, 4, 2, (138, 34, 44), (226, 214, 188), (255, 194, 86))
    draw_awning_tile(draw, hgrid, 5, 2, (36, 108, 62), (222, 216, 190), (154, 248, 196))
    draw_awning_tile(draw, hgrid, 6, 2, (168, 120, 44), (54, 42, 48), (255, 216, 114))
    # Add stone balcony balustrade detail on top edge of (6,2)
    ox, oy = tile_origin(6, 2)
    draw.rectangle([ox, oy, ox + T - 1, oy + 8], fill=(168, 156, 138, 255), outline=(46, 40, 36, 255))

    # (7,2) Blacksmith Blazing Hearth Arch
    draw_ashlar_slabs(img, hgrid, 7, 2, [(58, 56, 64), (68, 64, 72)], (22, 20, 26), 3, 2, True, 272)
    ox, oy = tile_origin(7, 2)
    draw.pieslice([ox + 10, oy + 12, ox + 53, oy + 56], 180, 360, fill=(102, 96, 106, 255), outline=(28, 26, 30, 255))
    draw.rectangle([ox + 10, oy + 34, ox + 53, oy + 60], fill=(102, 96, 106, 255), outline=(28, 26, 30, 255))
    draw.pieslice([ox + 16, oy + 18, ox + 47, oy + 54], 180, 360, fill=(255, 128, 34, 255))
    draw.rectangle([ox + 16, oy + 36, ox + 47, oy + 56], fill=(255, 154, 46, 255))
    draw.ellipse([ox + 22, oy + 32, ox + 41, oy + 52], fill=(255, 224, 112, 255))

    # --- ROW 3: STREET PROPS (ALPHA CUTOUT) ---
    # (0,3) Wrought-iron streetlamp
    ox, oy = tile_origin(0, 3)
    draw.ellipse([ox + 20, oy + 52, ox + 44, oy + 61], fill=(16, 14, 22, 130))
    draw.rectangle([ox + 26, oy + 52, ox + 37, oy + 58], fill=(42, 42, 50, 255))
    draw.rectangle([ox + 29, oy + 22, ox + 34, oy + 54], fill=(32, 32, 40, 255))
    draw.rectangle([ox + 23, oy + 6, ox + 40, oy + 24], fill=(46, 46, 56, 255))
    draw.rectangle([ox + 25, oy + 9, ox + 38, oy + 22], fill=(255, 226, 132, 255))
    draw.polygon([(ox + 20, oy + 7), (ox + 32, oy + 1), (ox + 43, oy + 7)], fill=(28, 28, 36, 255))

    # (1,3) Painterly Moonlit Oak Tree
    ox, oy = tile_origin(1, 3)
    draw.ellipse([ox + 12, oy + 48, ox + 52, oy + 61], fill=(14, 14, 22, 135))
    draw.rectangle([ox + 26, oy + 36, ox + 37, oy + 56], fill=(82, 52, 34, 255), outline=(42, 26, 18, 255))
    for cx_o, cy_o, rr, cc in [(32, 24, 18, (30, 74, 52)), (22, 28, 12, (36, 86, 60)), (42, 28, 12, (26, 66, 46)), (32, 18, 14, (48, 108, 72))]:
        draw.ellipse([ox + cx_o - rr, oy + cy_o - rr, ox + cx_o + rr, oy + cy_o + rr], fill=(*cc, 255))

    # (2,3) Flower Planter
    ox, oy = tile_origin(2, 3)
    draw.ellipse([ox + 10, oy + 46, ox + 54, oy + 58], fill=(16, 14, 22, 125))
    draw.rectangle([ox + 12, oy + 32, ox + 51, oy + 52], fill=(116, 110, 116, 255), outline=(44, 42, 48, 255))
    draw.ellipse([ox + 14, oy + 18, ox + 49, oy + 36], fill=(42, 92, 48, 255))
    for fx, fy, fc in [(20, 24, (238, 86, 114)), (32, 20, (248, 204, 82)), (42, 26, (216, 112, 228)), (28, 30, (242, 232, 222))]:
        draw.ellipse([ox + fx - 3, oy + fy - 3, ox + fx + 3, oy + fy + 3], fill=(*fc, 255))

    # (3,3) Stacked Barrels & Cargo Crate
    ox, oy = tile_origin(3, 3)
    draw.ellipse([ox + 6, oy + 46, ox + 58, oy + 59], fill=(16, 14, 22, 130))
    # Barrel left
    draw.ellipse([ox + 8, oy + 20, ox + 30, oy + 54], fill=(112, 72, 44, 255), outline=(38, 24, 16, 255))
    draw.line([ox + 9, oy + 29, ox + 29, oy + 29], fill=(56, 58, 68, 255), width=2)
    draw.line([ox + 9, oy + 45, ox + 29, oy + 45], fill=(56, 58, 68, 255), width=2)
    # Crate right
    draw.rectangle([ox + 32, oy + 28, ox + 56, oy + 54], fill=(124, 82, 48, 255), outline=(42, 26, 16, 255))
    draw.line([ox + 32, oy + 28, ox + 56, oy + 54], fill=(78, 48, 28, 255), width=3)

    # (4,3) Carved Oak & Iron Bench
    ox, oy = tile_origin(4, 3)
    draw.ellipse([ox + 8, oy + 46, ox + 56, oy + 58], fill=(16, 14, 22, 120))
    draw.rectangle([ox + 10, oy + 22, ox + 53, oy + 32], fill=(128, 84, 48, 255), outline=(42, 26, 16, 255))
    draw.rectangle([ox + 8, oy + 34, ox + 55, oy + 42], fill=(144, 96, 54, 255), outline=(42, 26, 16, 255))
    draw.rectangle([ox + 12, oy + 42, ox + 17, oy + 53], fill=(42, 42, 48, 255))
    draw.rectangle([ox + 46, oy + 42, ox + 51, oy + 53], fill=(42, 42, 48, 255))

    # (5,3) Weapon Rack
    ox, oy = tile_origin(5, 3)
    draw.ellipse([ox + 10, oy + 48, ox + 54, oy + 59], fill=(16, 14, 22, 125))
    draw.rectangle([ox + 10, oy + 14, ox + 53, oy + 52], fill=(96, 62, 38, 255), outline=(36, 22, 14, 255))
    draw.rectangle([ox + 18, oy + 8, ox + 22, oy + 44], fill=(208, 220, 236, 255))
    draw.rectangle([ox + 14, oy + 34, ox + 26, oy + 38], fill=(224, 182, 74, 255))
    draw.ellipse([ox + 30, oy + 20, ox + 50, oy + 42], fill=(148, 28, 42, 255), outline=(228, 186, 82, 255), width=2)

    # (6,3) Alchemist Potion Stall
    ox, oy = tile_origin(6, 3)
    draw.ellipse([ox + 8, oy + 46, ox + 56, oy + 58], fill=(16, 14, 22, 125))
    draw.rectangle([ox + 10, oy + 32, ox + 53, oy + 54], fill=(104, 68, 42, 255), outline=(38, 24, 16, 255))
    for bx, bc in [(16, (255, 82, 118)), (29, (86, 246, 198)), (42, (164, 108, 255))]:
        draw.rectangle([ox + bx, oy + 18, ox + bx + 8, oy + 32], fill=(*bc, 255), outline=(32, 28, 38, 255))
        draw.rectangle([ox + bx + 2, oy + 14, ox + bx + 6, oy + 18], fill=(214, 186, 132, 255))

    # (7,3) Hanging Shop Signpost
    ox, oy = tile_origin(7, 3)
    draw.ellipse([ox + 14, oy + 50, ox + 32, oy + 59], fill=(16, 14, 22, 120))
    draw.rectangle([ox + 18, oy + 10, ox + 24, oy + 56], fill=(44, 44, 52, 255))
    draw.rectangle([ox + 18, oy + 12, ox + 52, oy + 16], fill=(44, 44, 52, 255))
    draw.rectangle([ox + 28, oy + 20, ox + 52, oy + 38], fill=(128, 36, 46, 255), outline=(224, 182, 82, 255), width=2)

    # --- ROW 4: LANDMARKS ---
    # (0..3, 4) Seamless 2x2 Royal Moonlit Fountain (cols 0-3 mapped as 2x2: (0,4),(1,4),(2,4),(3,4))
    # Note: kingdom_map.gd places: (0,4)=TL, (1,4)=TR, (2,4)=BL, (3,4)=BR!
    fcanvas = Image.new("RGBA", (2 * T, 2 * T), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fcanvas)
    fc = T
    fd.ellipse([6, 6, 2 * T - 6, 2 * T - 6], fill=(142, 136, 146, 255), outline=(38, 36, 44, 255), width=3)
    fd.ellipse([16, 16, 2 * T - 16, 2 * T - 16], fill=(38, 102, 152, 255), outline=(92, 88, 98, 255), width=2)
    fd.ellipse([24, 24, 2 * T - 24, 2 * T - 24], fill=(56, 144, 198, 255))
    fd.arc([28, 28, 2 * T - 28, 2 * T - 28], 20, 140, fill=(146, 224, 255, 255), width=2)
    fd.arc([34, 34, 2 * T - 34, 2 * T - 34], 200, 320, fill=(146, 224, 255, 255), width=2)
    fd.ellipse([fc - 16, fc - 16, fc + 16, fc + 16], fill=(164, 158, 166, 255), outline=(44, 42, 50, 255), width=2)
    fd.ellipse([fc - 8, fc - 8, fc + 8, fc + 8], fill=(176, 234, 255, 255))
    img.paste(fcanvas.crop((0, 0, T, T)), (0 * T, 4 * T))
    img.paste(fcanvas.crop((T, 0, 2 * T, T)), (1 * T, 4 * T))
    img.paste(fcanvas.crop((0, T, T, 2 * T)), (2 * T, 4 * T))
    img.paste(fcanvas.crop((T, T, 2 * T, 2 * T)), (3 * T, 4 * T))

    # (4,4) Glowing Occult Rune Portal
    draw_ashlar_slabs(img, hgrid, 4, 4, [(36, 28, 48), (44, 34, 58)], (20, 16, 28), 2, 2, False, 444)
    ox, oy = tile_origin(4, 4)
    draw.ellipse([ox + 8, oy + 8, ox + 56, oy + 56], outline=(238, 84, 178, 255), width=3)
    draw.ellipse([ox + 16, oy + 16, ox + 48, oy + 48], outline=(112, 220, 255, 255), width=2)
    draw.rectangle([ox + 26, oy + 26, ox + 38, oy + 38], fill=(246, 138, 212, 255))

    # (5,4) Guild Quest Notice Board
    ox, oy = tile_origin(5, 4)
    draw.ellipse([ox + 8, oy + 48, ox + 56, oy + 59], fill=(16, 14, 22, 125))
    draw.rectangle([ox + 12, oy + 14, ox + 17, oy + 54], fill=(82, 52, 32, 255))
    draw.rectangle([ox + 46, oy + 14, ox + 51, oy + 54], fill=(82, 52, 32, 255))
    draw.rectangle([ox + 8, oy + 12, ox + 55, oy + 40], fill=(116, 76, 44, 255), outline=(42, 26, 16, 255))
    draw.polygon([(ox + 6, oy + 14), (ox + 32, oy + 4), (ox + 57, oy + 14)], fill=(96, 36, 42, 255))
    draw.rectangle([ox + 14, oy + 18, ox + 28, oy + 34], fill=(236, 224, 192, 255))
    draw.rectangle([ox + 34, oy + 20, ox + 48, oy + 35], fill=(236, 224, 192, 255))
    draw.rectangle([ox + 20, oy + 19, ox + 23, oy + 22], fill=(196, 36, 52, 255))

    # (6,4) Blacksmith Anvil
    ox, oy = tile_origin(6, 4)
    draw.ellipse([ox + 10, oy + 48, ox + 54, oy + 59], fill=(16, 14, 22, 130))
    draw.rectangle([ox + 18, oy + 34, ox + 45, oy + 54], fill=(92, 58, 36, 255), outline=(38, 24, 16, 255))
    draw.polygon([(ox + 10, oy + 24), (ox + 54, oy + 24), (ox + 44, oy + 36), (ox + 20, oy + 36)], fill=(104, 110, 124, 255), outline=(28, 30, 38, 255))
    draw.rectangle([ox + 22, oy + 20, ox + 40, oy + 24], fill=(255, 164, 52, 255))

    # (7,4) Night Market Curio Stall
    ox, oy = tile_origin(7, 4)
    draw.ellipse([ox + 6, oy + 48, ox + 58, oy + 59], fill=(16, 14, 22, 130))
    draw.rectangle([ox + 8, oy + 30, ox + 55, oy + 54], fill=(116, 76, 46, 255), outline=(42, 26, 16, 255))
    for cx_o, cc in [(12, (226, 78, 92)), (27, (238, 194, 72)), (42, (74, 198, 152))]:
        draw.rectangle([ox + cx_o, oy + 20, ox + cx_o + 11, oy + 30], fill=(*cc, 255), outline=(38, 30, 28, 255))

    normal = heightfield_to_normal(hgrid, strength=3.0)
    img.save(os.path.join(OUT_DIR, "kingdom_tileset.png"))
    normal.save(os.path.join(OUT_DIR, "kingdom_tileset_normal.png"))


def build_interior_tileset() -> None:
    w, h = 8 * T, 4 * T
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    hgrid = [[0.5] * w for _ in range(h)]
    rng = random.Random(8842)

    # --- ROW 0: FLOORS & RUGS ---
    # (0,0) Warm oak wood planks
    px = img.load()
    plank_h = 16
    plank_cols = [(98, 66, 42), (86, 58, 36), (108, 72, 46), (80, 52, 34)]
    for ly in range(T):
        p = ly // plank_h
        ry = ly % plank_h
        base = plank_cols[p % len(plank_cols)]
        for lx in range(T):
            grain = math.sin(lx * 0.28 + p * 1.9) * 7 + rng.uniform(-2, 2)
            if ry == 0 or ry == plank_h - 1 or (lx == (32 if p % 2 else 16)):
                px[lx, ly] = (32, 20, 14, 255)
                set_tile_h(hgrid, 0, 0, lx, ly, 0.16)
            else:
                px[lx, ly] = (clamp_u8(base[0] + grain), clamp_u8(base[1] + grain * 0.8), clamp_u8(base[2] + grain * 0.5), 255)
                set_tile_h(hgrid, 0, 0, lx, ly, 0.78 + grain * 0.01)

    # (1,0) Stone slabs, (2,0) Noble checkered floor
    draw_ashlar_slabs(img, hgrid, 1, 0, [(58, 56, 68), (68, 64, 76)], (22, 20, 28), 2, 2, False, 501)
    draw_ashlar_slabs(img, hgrid, 2, 0, [(84, 78, 94), (58, 54, 72), (58, 54, 72), (84, 78, 94)], (24, 22, 32), 2, 2, False, 502)

    # (3,0), (4,0), (5,0) Woven Carpets (Crimson, Emerald, Indigo)
    for col, main_c, trim_c in [(3, (124, 28, 42), (222, 182, 78)), (4, (32, 98, 76), (206, 178, 92)), (5, (38, 46, 108), (214, 180, 82))]:
        ox, oy = tile_origin(col, 0)
        draw.rectangle([ox, oy, ox + T - 1, oy + T - 1], fill=(*main_c, 255))
        draw.rectangle([ox + 4, oy + 4, ox + T - 5, oy + T - 5], outline=(*trim_c, 255), width=2)
        draw.polygon([(ox + 32, oy + 16), (ox + 48, oy + 32), (ox + 32, oy + 48), (ox + 16, oy + 32)], outline=(*trim_c, 255), width=2)
        fill_tile_h(hgrid, col, 0, 0.74)

    # (6,0) Exit Welcome Mat on oak planks
    img.paste(img.crop((0, 0, T, T)), (6 * T, 0))
    ox, oy = tile_origin(6, 0)
    draw.rectangle([ox + 8, oy + 14, ox + 55, oy + 52], fill=(138, 34, 48, 255), outline=(222, 182, 82, 255), width=2)
    draw.polygon([(ox + 22, oy + 24), (ox + 41, oy + 24), (ox + 32, oy + 42)], fill=(236, 198, 86, 255))

    # (7,0) Shadowed outer void
    draw.rectangle([7 * T, 0, 8 * T - 1, T - 1], fill=(22, 20, 30, 255), outline=(44, 40, 56, 255))

    # --- ROW 1: WALLS & WALL DECOR ---
    # (0,1) Plaster & Timber interior wall
    ox, oy = tile_origin(0, 1)
    draw.rectangle([ox, oy, ox + T - 1, oy + T - 1], fill=(154, 140, 120, 255))
    draw.rectangle([ox, oy, ox + T - 1, oy + 7], fill=(56, 38, 24, 255))
    draw.rectangle([ox, oy + T - 9, ox + T - 1, oy + T - 1], fill=(72, 48, 30, 255))
    draw.rectangle([ox + 29, oy, ox + 34, oy + T - 1], fill=(56, 38, 24, 255))
    fill_tile_h(hgrid, 0, 1, 0.75)

    # (1,1) Moonlit Night Window
    draw_window_tile(draw, hgrid, 1, 1, (154, 140, 120), (56, 38, 24), (24, 34, 78), None, False)
    ox, oy = tile_origin(1, 1)
    draw.ellipse([ox + 34, oy + 14, ox + 44, oy + 24], fill=(244, 232, 178, 255))

    # (2,1) Dark walnut paneled library wall
    ox, oy = tile_origin(2, 1)
    draw.rectangle([ox, oy, ox + T - 1, oy + T - 1], fill=(76, 50, 32, 255))
    for lx in range(0, T, 16):
        draw.line([ox + lx, oy, ox + lx, oy + T - 1], fill=(38, 24, 14, 255), width=2)
    fill_tile_h(hgrid, 2, 1, 0.78)

    # (3,1) Stone Hearth Fireplace
    draw_ashlar_slabs(img, hgrid, 3, 1, [(68, 66, 76), (78, 74, 84)], (24, 22, 30), 3, 2, True, 531)
    ox, oy = tile_origin(3, 1)
    draw.rectangle([ox + 10, oy + 18, ox + 53, oy + T - 1], fill=(36, 26, 26, 255), outline=(116, 108, 114, 255), width=2)
    draw.ellipse([ox + 16, oy + 26, ox + 47, oy + 62], fill=(255, 134, 34, 255))
    draw.ellipse([ox + 22, oy + 36, ox + 41, oy + 60], fill=(255, 222, 98, 255))

    # (4,1) Wall Torch Sconce
    img.paste(img.crop((0, T, T, 2 * T)), (4 * T, T))
    ox, oy = tile_origin(4, 1)
    draw.rectangle([ox + 28, oy + 28, ox + 35, oy + 46], fill=(42, 42, 50, 255))
    draw.ellipse([ox + 25, oy + 14, ox + 38, oy + 32], fill=(255, 168, 52, 255))
    draw.ellipse([ox + 28, oy + 18, ox + 35, oy + 29], fill=(255, 232, 128, 255))

    # (5,1) Royal Tapestry
    img.paste(img.crop((2 * T, T, 3 * T, 2 * T)), (5 * T, T))
    ox, oy = tile_origin(5, 1)
    draw.rectangle([ox + 14, oy + 10, ox + 49, oy + 52], fill=(138, 26, 40, 255), outline=(224, 182, 76, 255), width=2)
    draw.rectangle([ox + 26, oy + 22, ox + 37, oy + 38], fill=(236, 194, 84, 255))

    # (6,1) Solid Interior Stone Wall
    draw_ashlar_slabs(img, hgrid, 6, 1, [(52, 50, 64), (60, 58, 72)], (20, 18, 26), 3, 2, True, 561)

    # (7,1) Potion Shelf on wood wall
    img.paste(img.crop((2 * T, T, 3 * T, 2 * T)), (7 * T, T))
    ox, oy = tile_origin(7, 1)
    draw.rectangle([ox + 6, oy + 36, ox + 57, oy + 42], fill=(108, 70, 42, 255), outline=(38, 24, 14, 255))
    for px_o, pc in [(12, (74, 238, 198)), (27, (244, 78, 114)), (42, (244, 198, 78))]:
        draw.rectangle([ox + px_o, oy + 20, ox + px_o + 10, oy + 36], fill=(*pc, 255), outline=(32, 28, 36, 255))

    # --- ROW 2 & 3: FURNITURE ---
    # (0,2), (1,2) Shop Counters
    for cc in (0, 1):
        ox, oy = tile_origin(cc, 2)
        draw.rectangle([ox, oy + 10, ox + T - 1, oy + 56], fill=(96, 62, 36, 255), outline=(34, 22, 14, 255))
        draw.rectangle([ox, oy + 10, ox + T - 1, oy + 26], fill=(134, 88, 50, 255), outline=(48, 30, 18, 255))
        draw.rectangle([ox + 8, oy + 32, ox + 55, oy + 48], outline=(68, 42, 24, 255), width=2)

    # (2,2) Library Bookshelf
    ox, oy = tile_origin(2, 2)
    draw.rectangle([ox + 6, oy + 4, ox + 57, oy + 60], fill=(74, 46, 28, 255), outline=(28, 18, 12, 255))
    bcols = [(186, 46, 58), (52, 118, 196), (62, 164, 98), (218, 168, 56), (144, 76, 188)]
    for sy in (10, 26, 42):
        draw.rectangle([ox + 10, oy + sy, ox + 53, oy + sy + 12], fill=(32, 20, 14, 255))
        for bi in range(6):
            draw.rectangle([ox + 11 + bi * 7, oy + sy + 1, ox + 16 + bi * 7, oy + sy + 11], fill=(*bcols[(sy + bi) % len(bcols)], 255))

    # (3,2) Candlelit Table
    ox, oy = tile_origin(3, 2)
    draw.rectangle([ox + 10, oy + 22, ox + 53, oy + 42], fill=(124, 80, 46, 255), outline=(38, 24, 14, 255))
    draw.rectangle([ox + 14, oy + 42, ox + 20, oy + 56], fill=(78, 48, 28, 255))
    draw.rectangle([ox + 43, oy + 42, ox + 49, oy + 56], fill=(78, 48, 28, 255))
    draw.rectangle([ox + 22, oy + 14, ox + 27, oy + 24], fill=(242, 232, 198, 255))
    draw.ellipse([ox + 22, oy + 8, ox + 27, oy + 15], fill=(255, 208, 86, 255))

    # (4,2) Stool
    ox, oy = tile_origin(4, 2)
    draw.rectangle([ox + 18, oy + 26, ox + 45, oy + 36], fill=(128, 84, 48, 255), outline=(38, 24, 14, 255))
    draw.rectangle([ox + 20, oy + 36, ox + 25, oy + 52], fill=(82, 52, 30, 255))
    draw.rectangle([ox + 38, oy + 36, ox + 43, oy + 52], fill=(82, 52, 30, 255))

    # (5,2) Bed
    ox, oy = tile_origin(5, 2)
    draw.rectangle([ox + 12, oy + 8, ox + 51, oy + 58], fill=(92, 58, 34, 255), outline=(36, 22, 14, 255))
    draw.rectangle([ox + 16, oy + 12, ox + 47, oy + 22], fill=(234, 226, 212, 255))
    draw.rectangle([ox + 14, oy + 24, ox + 49, oy + 54], fill=(144, 28, 44, 255))
    draw.rectangle([ox + 14, oy + 24, ox + 49, oy + 27], fill=(224, 182, 76, 255))

    # (6,2) Potion Table & (7,2) Forge Furnace -> reuse high-res versions
    img.paste(img.crop((6 * T, 3 * T, 7 * T, 4 * T)), (6 * T, 2 * T))  # Not yet drawn on outdoor; draw directly:
    ox, oy = tile_origin(6, 2)
    draw.rectangle([ox + 10, oy + 30, ox + 53, oy + 54], fill=(104, 68, 42, 255), outline=(38, 24, 16, 255))
    for bx, bc in [(16, (74, 238, 198)), (29, (186, 108, 255)), (42, (255, 84, 118))]:
        draw.rectangle([ox + bx, oy + 16, ox + bx + 8, oy + 30], fill=(*bc, 255), outline=(32, 28, 38, 255))

    draw_ashlar_slabs(img, hgrid, 7, 2, [(58, 56, 64), (68, 64, 72)], (22, 20, 26), 3, 2, True, 772)
    ox, oy = tile_origin(7, 2)
    draw.ellipse([ox + 14, oy + 14, ox + 49, oy + 52], fill=(255, 118, 28, 255))
    draw.ellipse([ox + 22, oy + 22, ox + 41, oy + 46], fill=(255, 224, 104, 255))

    # Row 3 interior props: copy anvil/weapon rack/quest board from kingdom sprites or draw crisp interior ones
    # (0,3) Anvil
    ox, oy = tile_origin(0, 3)
    draw.rectangle([ox + 18, oy + 34, ox + 45, oy + 54], fill=(92, 58, 36, 255), outline=(38, 24, 16, 255))
    draw.polygon([(ox + 10, oy + 24), (ox + 54, oy + 24), (ox + 44, oy + 36), (ox + 20, oy + 36)], fill=(104, 110, 124, 255), outline=(28, 30, 38, 255))
    draw.rectangle([ox + 22, oy + 20, ox + 40, oy + 24], fill=(255, 164, 52, 255))
    # (1,3) Weapon Rack
    ox, oy = tile_origin(1, 3)
    draw.rectangle([ox + 10, oy + 14, ox + 53, oy + 52], fill=(96, 62, 38, 255), outline=(36, 22, 14, 255))
    draw.rectangle([ox + 18, oy + 8, ox + 22, oy + 44], fill=(208, 220, 236, 255))
    draw.ellipse([ox + 30, oy + 20, ox + 50, oy + 42], fill=(148, 28, 42, 255), outline=(228, 186, 82, 255), width=2)
    # (2,3) Quest Board
    ox, oy = tile_origin(2, 3)
    draw.rectangle([ox + 8, oy + 14, ox + 55, oy + 46], fill=(116, 76, 44, 255), outline=(42, 26, 16, 255))
    draw.rectangle([ox + 14, oy + 20, ox + 28, oy + 38], fill=(236, 224, 192, 255))
    draw.rectangle([ox + 34, oy + 22, ox + 48, oy + 40], fill=(236, 224, 192, 255))
    # (3,3) Twin Barrels
    ox, oy = tile_origin(3, 3)
    for bx in (10, 34):
        draw.ellipse([ox + bx, oy + 18, ox + bx + 20, oy + 54], fill=(112, 72, 44, 255), outline=(38, 24, 16, 255))
        draw.line([ox + bx + 1, oy + 28, ox + bx + 19, oy + 28], fill=(56, 58, 68, 255), width=2)
        draw.line([ox + bx + 1, oy + 44, ox + bx + 19, oy + 44], fill=(56, 58, 68, 255), width=2)
    # (4,3) Treasure Chest
    ox, oy = tile_origin(4, 3)
    draw.rectangle([ox + 12, oy + 24, ox + 51, oy + 52], fill=(124, 78, 42, 255), outline=(38, 24, 14, 255))
    draw.rectangle([ox + 12, oy + 32, ox + 51, oy + 37], fill=(224, 182, 72, 255))
    draw.rectangle([ox + 28, oy + 30, ox + 35, oy + 40], fill=(246, 208, 92, 255))
    # (5,3) Potted Plant
    ox, oy = tile_origin(5, 3)
    draw.polygon([(ox + 22, oy + 38), (ox + 41, oy + 38), (ox + 37, oy + 56), (ox + 26, oy + 56)], fill=(138, 72, 48, 255))
    draw.ellipse([ox + 14, oy + 12, ox + 49, oy + 42], fill=(38, 96, 56, 255))
    draw.ellipse([ox + 20, oy + 16, ox + 44, oy + 34], fill=(54, 124, 74, 255))
    # (6,3) Golden Candelabra
    ox, oy = tile_origin(6, 3)
    draw.rectangle([ox + 29, oy + 24, ox + 34, oy + 56], fill=(218, 178, 72, 255))
    draw.rectangle([ox + 16, oy + 24, ox + 47, oy + 28], fill=(218, 178, 72, 255))
    for cx_o in (16, 30, 44):
        draw.rectangle([ox + cx_o, oy + 16, ox + cx_o + 3, oy + 24], fill=(244, 234, 204, 255))
        draw.ellipse([ox + cx_o - 1, oy + 8, ox + cx_o + 4, oy + 17], fill=(255, 212, 82, 255))
    # (7,3) Wooden Crates
    ox, oy = tile_origin(7, 3)
    draw.rectangle([ox + 8, oy + 22, ox + 34, oy + 50], fill=(124, 82, 48, 255), outline=(42, 26, 16, 255))
    draw.rectangle([ox + 30, oy + 30, ox + 56, oy + 54], fill=(108, 68, 40, 255), outline=(42, 26, 16, 255))

    normal = heightfield_to_normal(hgrid, strength=2.6)
    img.save(os.path.join(OUT_DIR, "interior_tileset.png"))
    normal.save(os.path.join(OUT_DIR, "interior_tileset_normal.png"))


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    build_kingdom_tileset()
    build_interior_tileset()
    print("Generated 64x64 HD-2D tilesets and normal maps in assets/tiles/")


if __name__ == "__main__":
    main()
