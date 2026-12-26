import pathlib
import random
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART_DIR = pathlib.Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
OTTO_SRC = ART_DIR / "otto_midnight_baker_sprite_1797584633887.jpg"
EXT_CONCEPT = pathlib.Path("assets/buildings/concepts/concept_cottage_se_exterior.png")

OTTO_OUT = pathlib.Path("assets/sprites/npcs/baker_otto.png")
PROP_DIR = pathlib.Path("assets/buildings/props")
PREVIEW_OUT = ART_DIR / "cottage_se_otto_and_props_preview.png"


def remove_white_bg_floodfill(
    im: Image.Image,
    white_thresh: int = 232,
    punch_enclosed_white: bool = False,
) -> Image.Image:
    rgba = np.array(im.convert("RGBA"))
    h, w, _ = rgba.shape
    r, g, b = rgba[:, :, 0].astype(np.int16), rgba[:, :, 1].astype(np.int16), rgba[:, :, 2].astype(np.int16)
    is_near_white = (r >= white_thresh) & (g >= white_thresh) & (b >= white_thresh) & (np.abs(r - g) < 16) & (np.abs(g - b) < 16)

    visited = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        if is_near_white[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if is_near_white[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(1, h - 1):
        if is_near_white[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if is_near_white[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and is_near_white[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    bg = visited.copy()
    if punch_enclosed_white:
        max_c = np.maximum(np.maximum(r, g), b)
        min_c = np.minimum(np.minimum(r, g), b)
        luma_bg = (r + g + b) / 3.0
        bg |= (luma_bg >= 238.0) & ((max_c - min_c) <= 14)

    rgba[bg, 3] = 0

    fringe = np.zeros_like(bg)
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        shifted = np.roll(np.roll(bg, dy, axis=0), dx, axis=1)
        fringe |= (~bg) & shifted
    luma = (r + g + b) / 3.0
    pale_fringe = fringe & (luma > 210) & (np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b) < 28)
    rgba[pale_fringe, 3] = 0
    return Image.fromarray(rgba, mode="RGBA")


def trim_alpha(im: Image.Image) -> Image.Image:
    bbox = im.getbbox()
    return im.crop(bbox) if bbox is not None else im


def build_otto_sheet() -> Image.Image:
    raw = Image.open(OTTO_SRC)
    # punch_enclosed_white=False so Otto's white baker hat and flour-stained apron stay 100% opaque!
    clean = trim_alpha(remove_white_bg_floodfill(raw, white_thresh=232, punch_enclosed_white=False))

    target_h = 57
    aspect = clean.width / float(max(1, clean.height))
    target_w = max(16, int(round(target_h * aspect)))
    if target_w > 56:
        target_w = 56
        target_h = int(round(target_w / aspect))

    scaled = clean.resize((target_w, target_h), Image.Resampling.LANCZOS)
    arr = np.array(scaled)
    alpha = arr[:, :, 3]
    arr[:, :, 3] = np.where(alpha >= 135, 255, 0)
    rgb = arr[:, :, :3].astype(np.float32)
    luma = rgb.mean(axis=2)
    arr[:, :, :3] = np.clip(np.where((luma[:, :, None] > 185) & (alpha[:, :, None] < 210), rgb * 0.65, rgb), 0, 255).astype(np.uint8)
    frame0_obj = Image.fromarray(arr, mode="RGBA").filter(ImageFilter.UnsharpMask(radius=0.6, percent=95, threshold=3))

    frame0 = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    px = (64 - target_w) // 2
    py = 62 - target_h
    frame0.paste(frame0_obj, (px, py), frame0_obj)

    f0_arr = np.array(frame0)
    f1_arr = np.zeros_like(f0_arr)
    f1_arr[45:64, :] = f0_arr[45:64, :]
    f1_arr[1:46, :] = f0_arr[0:45, :]
    frame1 = Image.fromarray(f1_arr, mode="RGBA")

    sheet = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    sheet.paste(frame0, (0, 0))
    sheet.paste(frame1, (64, 0))
    OTTO_OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OTTO_OUT, format="PNG")
    print("WROTE_OTTO:", OTTO_OUT, sheet.size, f"sprite_size=({target_w},{target_h})")
    return sheet


def add_outline(im: Image.Image, color: tuple[int, int, int, int] = (34, 22, 16, 255)) -> Image.Image:
    arr = np.array(im)
    alpha = arr[:, :, 3] > 128
    dilated = alpha.copy()
    h, w = alpha.shape
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        ys = slice(max(0, dy), h + min(0, dy))
        xs = slice(max(0, dx), w + min(0, dx))
        src_y = slice(max(0, -dy), h + min(0, -dy))
        src_x = slice(max(0, -dx), w + min(0, -dx))
        dilated[ys, xs] |= alpha[src_y, src_x]
    outline_mask = dilated & (~alpha)
    arr[outline_mask] = color
    return Image.fromarray(arr, mode="RGBA")


def draw_loaf_ellipse(arr: np.ndarray, cx: float, cy: float, rx: float, ry: float, rng: random.Random, tilt: float = 0.0, scores: int = 3) -> None:
    h, w, _ = arr.shape
    ct, st_sin = np.cos(tilt), np.sin(tilt)
    x0 = max(1, int(cx - max(rx, ry) - 2))
    x1 = min(w - 1, int(cx + max(rx, ry) + 3))
    y0 = max(1, int(cy - max(rx, ry) - 2))
    y1 = min(h - 1, int(cy + max(rx, ry) + 3))
    for y in range(y0, y1):
        for x in range(x0, x1):
            dx0 = x - cx
            dy0 = y - cy
            dx = dx0 * ct + dy0 * st_sin
            dy = -dx0 * st_sin + dy0 * ct
            d = (dx / rx) ** 2 + (dy / ry) ** 2
            if d > 1.05:
                continue
            if d >= 0.80:
                arr[y, x] = [68, 38, 18, 255]  # crisp toasted crust rim
                continue
            # Shading gradient: top-left highlight -> warm amber -> roasted bottom
            shade = -dy / ry * 0.55 - dx / rx * 0.25
            base = np.array([210, 146, 72], dtype=np.float32) + shade * np.array([42, 48, 34])
            # Diagonal artisan baker's scores across top
            if dy < ry * 0.25 and abs(dx) < rx * 0.72:
                pos = (dx + rx * 0.65) / (rx * 1.3 / max(1, scores))
                frac = pos - np.floor(pos)
                if 0.40 <= frac <= 0.56 and abs(dy + (frac - 0.48) * ry * 0.9) < 1.1:
                    base = np.array([248, 212, 140], dtype=np.float32)
            noise = rng.randint(-6, 6)
            col = np.clip(base + noise, 45, 252).astype(np.uint8)
            arr[y, x] = [col[0], col[1], col[2], 255]


def make_display_window_bread() -> Image.Image:
    """Crop the warm golden bread-shelf window pane cleanly from the approved exterior concept."""
    ext = Image.open(EXT_CONCEPT).convert("RGBA")
    crop = ext.crop((392, 513, 513, 641))
    resized = crop.resize((80, 56), Image.Resampling.LANCZOS).filter(
        ImageFilter.UnsharpMask(radius=0.7, percent=110, threshold=2)
    )
    arr = np.array(resized)
    arr[:, :, 3] = 255
    # Crisp 1px dark inner frame rim so it seats neatly inside window casement
    arr[0, :, :3] = [56, 36, 22]
    arr[-1, :, :3] = [44, 28, 18]
    arr[:, 0, :3] = [52, 34, 20]
    arr[:, -1, :3] = [44, 28, 18]
    return Image.fromarray(arr, mode="RGBA")


def make_wheat_bread_sign() -> Image.Image:
    """64x48 carved oak signboard with golden wheat loaf & crossed wheat stalks."""
    rng = random.Random(7201)
    im = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    arr = np.array(im)

    # Scalloped dark-oak plaque body (x=5..58, y=7..42)
    for y in range(7, 43):
        for x in range(5, 59):
            nx = abs(x - 31.5) / 27.0
            ny = abs(y - 24.5) / 18.0
            if nx * nx + ny * ny * 0.65 > 1.24:
                continue
            if nx > 0.92 or ny > 0.90 or nx * nx + ny * ny * 0.65 > 1.08:
                arr[y, x] = [148, 106, 54, 255]  # beveled brass/oak rim
            elif nx > 0.84 or ny > 0.82 or nx * nx + ny * ny * 0.65 > 0.94:
                arr[y, x] = [66, 40, 22, 255]  # recessed inner frame shadow
            else:
                plank = 1 if ((y // 7) % 2 == 0) else -1
                n = rng.randint(-5, 5) + plank * 6
                arr[y, x] = [max(50, 104 + n), max(32, 68 + int(n * 0.7)), max(18, 38 + int(n * 0.5)), 255]

    # Top hanging iron rings
    for rx in (16, 47):
        arr[3:7, rx - 1 : rx + 2] = [74, 80, 94, 255]
        arr[4:6, rx] = [152, 160, 180, 255]

    # Subtle radiating golden sunbeam lines behind center loaf
    for ang_deg in (-55, -25, 0, 25, 55):
        ang = np.deg2rad(ang_deg - 90)
        for rad in range(7, 15):
            rx = int(round(31.5 + np.cos(ang) * rad))
            ry = int(round(23.5 + np.sin(ang) * rad * 0.72))
            if 9 <= rx < 55 and 10 <= ry < 36:
                arr[ry, rx] = [196, 152, 68, 255]

    # Carved golden wheat stalks curving around bottom left & right with grain kernels
    for side in (-1, 1):
        for i in range(13):
            t = i / 12.0
            sx = int(round(31.5 + side * (5.5 + t * 15.5)))
            sy = int(round(35.5 - t * 11.0 + (t * t) * 2.5))
            if 0 <= sx < 64 and 0 <= sy < 48:
                arr[sy, sx] = [214, 168, 66, 255]
                arr[max(0, sy - 1), sx] = [244, 210, 108, 255]
                if i >= 4 and i % 2 == 0 and 1 <= sx < 62 and 1 <= sy < 46:
                    arr[sy - 1, sx - side] = [235, 194, 88, 255]
                    arr[sy + 1, sx + side] = [204, 156, 56, 255]

    # Center carved golden wheat loaf
    draw_loaf_ellipse(arr, 31.5, 22.5, 12.0, 6.8, rng, tilt=-0.04, scores=3)
    return add_outline(Image.fromarray(arr, mode="RGBA"), (32, 20, 14, 255))


def make_bread_basket() -> Image.Image:
    """56x56 overflowing woven wicker bread basket with baguettes & boules."""
    rng = random.Random(7202)
    arr = np.zeros((56, 56, 4), dtype=np.uint8)

    # Back protruding baguettes first
    draw_loaf_ellipse(arr, 19.0, 16.0, 4.5, 11.5, rng, tilt=-0.38, scores=3)
    draw_loaf_ellipse(arr, 28.0, 14.0, 4.5, 12.5, rng, tilt=0.04, scores=4)
    draw_loaf_ellipse(arr, 37.5, 16.5, 4.5, 11.0, rng, tilt=0.40, scores=3)
    # Front crusty round boules
    draw_loaf_ellipse(arr, 21.0, 22.5, 7.8, 5.8, rng, tilt=-0.10, scores=2)
    draw_loaf_ellipse(arr, 34.5, 23.0, 7.5, 5.6, rng, tilt=0.12, scores=2)

    # Woven wicker basket body (y = 24..51)
    for y in range(24, 52):
        t = (y - 24) / 27.0
        half_w = 19.5 - t * 4.8
        for x in range(8, 49):
            if abs(x - 27.5) > half_w:
                continue
            weave = ((x // 4 + y // 3) % 2) == 0
            shade = -int(t * 28) + (12 if weave else -10) + rng.randint(-4, 4)
            is_rim = y <= 28
            if is_rim:
                shade += 20
            r = max(55, min(215, 164 + shade))
            g = max(36, min(168, 114 + int(shade * 0.78)))
            b = max(18, min(108, 62 + int(shade * 0.48)))
            arr[y, x] = [r, g, b, 255]

    return add_outline(Image.fromarray(arr, mode="RGBA"))


def make_flour_sack_open() -> Image.Image:
    """64x56 slumped open burlap flour sack spilling white flour mound on floor."""
    rng = random.Random(7203)
    arr = np.zeros((56, 64, 4), dtype=np.uint8)

    # Pinched burlap sack bottom ears on left (x=5..11, y=22..28 & y=38..44)
    for ey in (23, 41):
        for y in range(ey - 4, ey + 5):
            for x in range(4, 12):
                if ((x - 8.0) / 4.2) ** 2 + ((y - ey) / 3.8) ** 2 <= 1.0:
                    arr[y, x] = [156, 128, 88, 255]

    # Slumped horizontal oval burlap sack body (x=8..38, y=18..47)
    for y in range(18, 48):
        for x in range(8, 39):
            nx = (x - 22.5) / 14.5
            ny = (y - 32.5) / 14.0
            wobble = 0.10 * np.sin(y * 0.45)
            if nx * nx + ny * ny + wobble > 1.0:
                continue
            weave = ((x + y) % 3 == 0)
            fold = -22 if (abs(x - 19 + (y - 32) * 0.3) < 1.5 or abs(y - 39) < 1.5) else 0
            hi = 18 if ny < -0.35 else (-20 if ny > 0.45 else 0)
            n = rng.randint(-4, 4) + (6 if weave else -5) + fold + hi
            r, g, b = max(65, min(220, 178 + n)), max(52, min(198, 148 + int(n * 0.85))), max(36, min(158, 102 + int(n * 0.65)))
            if x > 28 and rng.random() < 0.22:
                r, g, b = 232, 224, 210
            arr[y, x] = [r, g, b, 255]

    # Ruffled open sack collar & twine on right opening (x=31..39, y=24..44)
    for y in range(25, 45):
        for x in range(30, 40):
            if ((x - 34.5) / 4.6) ** 2 + ((y - 35.0) / 9.5) ** 2 <= 1.0:
                arr[y, x] = [118, 92, 62, 255] if x < 35 else [166, 138, 98, 255]

    # Fluffy spilled white flour mound spilling right (x=33..58, y=31..50)
    for y in range(30, 51):
        for x in range(33, 59):
            nx = (x - 45.0) / 13.0
            ny = (y - 43.0) / 8.0
            wobble = 0.14 * np.sin(x * 0.55)
            if nx * nx + ny * ny + wobble <= 1.0:
                shade = -20 if ny > 0.40 else (8 if ny < -0.25 else 0)
                n = rng.randint(-3, 3) + shade
                c = max(195, min(252, 240 + n))
                arr[y, x] = [c, c - 3, c - 10, 255]

    im = add_outline(Image.fromarray(arr, mode="RGBA"), (44, 32, 24, 255))
    arr2 = np.array(im)
    for fx, fy in [(48, 52), (55, 50), (60, 46), (40, 52), (52, 53)]:
        arr2[fy, fx] = [238, 232, 218, 220]
    return Image.fromarray(arr2, mode="RGBA")


def make_flour_sack_tied() -> Image.Image:
    """48x56 upright tied plump burlap flour sack with dusting of white flour."""
    rng = random.Random(7204)
    arr = np.zeros((56, 48, 4), dtype=np.uint8)

    # Plump lower body (x=9..38, y=16..51)
    for y in range(16, 52):
        t = (y - 16) / 35.0
        half_w = 11.0 + np.sin(t * 2.4) * 4.0
        if y < 21:
            half_w = 6.5 + (y - 16) * 0.9
        for x in range(8, 40):
            if abs(x - 23.5) > half_w:
                continue
            weave = ((x + y) % 3 == 0)
            hi = 14 if x < 21 else (-14 if x > 29 else 0)
            bot = -18 if y > 47 else 0
            n = rng.randint(-4, 4) + (5 if weave else -4) + hi + bot
            r = max(68, min(224, 178 + n))
            g = max(54, min(202, 150 + int(n * 0.85)))
            b = max(38, min(162, 106 + int(n * 0.65)))
            # Flour dust on shoulders
            if 18 <= y <= 28 and rng.random() < 0.25:
                r, g, b = 232, 225, 210
            arr[y, x] = [r, g, b, 255]

    # Flared ruffled mouth above twine (y=8..16)
    for y in range(8, 17):
        w_top = 8.0 - (y - 8) * 0.35
        for x in range(14, 34):
            if abs(x - 23.5) <= w_top:
                n = rng.randint(-8, 10)
                arr[y, x] = [184 + n, 156 + n, 114 + int(n * 0.7), 255]

    # Dark twine cord cinched at y=16..18
    arr[16:19, 17:31] = [88, 56, 32, 255]
    arr[17, 19:29] = [122, 82, 46, 255]

    return add_outline(Image.fromarray(arr, mode="RGBA"), (42, 30, 22, 255))


def make_cooling_rack() -> Image.Image:
    """64x80 4-tier dark-oak bread cooling rack stocked with golden loaves."""
    rng = random.Random(7205)
    arr = np.zeros((80, 64, 4), dtype=np.uint8)

    # Side wooden posts & top header (x=9..13, x=50..54, y=6..76)
    for px0 in (9, 50):
        for y in range(6, 77):
            for x in range(px0, px0 + 4):
                shade = 10 if x == px0 else (-12 if x == px0 + 3 else rng.randint(-4, 4))
                arr[y, x] = [98 + shade, 60 + shade, 36 + int(shade * 0.6), 255]

    # Top cornice & 4 shelves (at y = 18, 34, 50, 66)
    shelf_ys = [18, 34, 50, 66]
    arr[6:10, 8:56] = [108, 66, 38, 255]
    for sy in shelf_ys:
        # Loaves resting on each shelf
        for lx in (19, 32, 44):
            draw_loaf_ellipse(arr, float(lx), float(sy - 4), 5.6, 4.0, rng, tilt=-0.06, scores=2)
        # Wooden shelf slat
        for y in range(sy, sy + 4):
            for x in range(9, 55):
                shade = 14 if y == sy else (-14 if y == sy + 3 else 0)
                arr[y, x] = [116 + shade, 72 + int(shade * 0.7), 42 + int(shade * 0.5), 255]

    return add_outline(Image.fromarray(arr, mode="RGBA"))


def make_dough_tools() -> Image.Image:
    """80x48 tabletop dough-prep cluster: rising dough ball, wooden rolling pin, metal tin."""
    rng = random.Random(7206)
    arr = np.zeros((48, 80, 4), dtype=np.uint8)

    # Plump rising round dough mound (x=21, y=26) + small pinched roll (x=34, y=33)
    for cx, cy, rx, ry in [(21.0, 26.0, 10.5, 8.2), (34.0, 33.5, 5.2, 4.0)]:
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                if d <= 1.0:
                    shade = -(y - cy) / ry * 20 - (x - cx) / rx * 10
                    val = int(max(185, min(252, 238 + shade + rng.randint(-3, 3))))
                    arr[y, x] = [val, val - 7, val - 20, 255]

    # Diagonal turned wooden rolling pin clearly separated (center-top x=35..56, y=10..22)
    for t_step in range(38):
        t = t_step / 37.0
        px = 35.0 + t * 21.0
        py = 11.0 + t * 10.0
        is_handle = (t < 0.22 or t > 0.78)
        rad = 1.7 if is_handle else 3.2
        for dy in range(-4, 5):
            for dx in range(-4, 5):
                if dx * dx + dy * dy <= rad * rad:
                    ix, iy = int(round(px + dx)), int(round(py + dy))
                    if 1 <= ix < 79 and 1 <= iy < 47:
                        hi = 18 if dy < 0 else -14
                        base = (126, 76, 40) if is_handle else (194, 138, 80)
                        arr[iy, ix] = [max(45, min(240, base[0] + hi)), max(30, min(195, base[1] + hi)), max(18, min(130, base[2] + int(hi * 0.7))), 255]

    # Metal pewter baking tray (right x=48..75, y=24..41)
    for y in range(24, 42):
        for x in range(48, 76):
            is_rim = (x in (48, 49, 74, 75) or y in (24, 25, 40, 41))
            if is_rim:
                arr[y, x] = [152, 160, 174, 255]
            else:
                n = rng.randint(-5, 5)
                if rng.random() < 0.14:
                    arr[y, x] = [214, 210, 202, 255]
                else:
                    arr[y, x] = [88 + n, 94 + n, 106 + n, 255]

    return add_outline(Image.fromarray(arr, mode="RGBA"), (40, 28, 22, 255))


def make_baker_peel() -> Image.Image:
    """32x80 tall wooden baker's peel (sekop roti) with long shaft & beveled flat paddle."""
    rng = random.Random(7207)
    arr = np.zeros((80, 32, 4), dtype=np.uint8)

    # Long slender wooden handle (y=4..48, x=14..17)
    for y in range(4, 49):
        for x in range(14, 18):
            hi = 14 if x == 14 else (-12 if x == 17 else rng.randint(-4, 4))
            arr[y, x] = [148 + hi, 98 + int(hi * 0.8), 54 + int(hi * 0.5), 255]

    # Tapered wooden paddle blade (y=48..76, x=5..26)
    for y in range(48, 77):
        t = min(1.0, (y - 48) / 8.0)
        half_w = 2.0 + t * 8.5
        if y > 73:
            half_w -= (y - 73) * 1.4
        for x in range(4, 28):
            if abs(x - 15.5) > half_w:
                continue
            plank = -8 if (x in (11, 20)) else 0
            toasted = -18 if y > 68 else 0
            n = rng.randint(-4, 4) + plank + toasted
            r, g, b = max(65, 178 + n), max(45, 126 + int(n * 0.8)), max(28, 72 + int(n * 0.6))
            # Subtle flour dusting across upper paddle center
            if 54 <= y <= 67 and 9 <= x <= 21 and rng.random() < 0.22:
                r, g, b = 228, 220, 205
            arr[y, x] = [r, g, b, 255]

    return add_outline(Image.fromarray(arr, mode="RGBA"))


def make_firewood_stack() -> Image.Image:
    """64x48 neat pyramid stack of split oak firewood logs with rough bark and amber cut ends."""
    rng = random.Random(7208)
    arr = np.zeros((48, 64, 4), dtype=np.uint8)

    # Pyramid of log centers (bottom row 4, mid row 3, top row 2)
    logs = [
        (15, 38, 6.2), (26, 38, 6.0), (37, 38, 6.2), (48, 38, 6.0),
        (20, 28, 6.0), (31, 28, 6.2), (42, 28, 6.0),
        (26, 18, 5.8), (37, 18, 5.8),
    ]
    for cx, cy, rad in logs:
        # Bark body extending subtly backward/up
        for y in range(int(cy - rad - 3), int(cy + rad + 1)):
            for x in range(int(cx - rad), int(cx + rad + 1)):
                d_end = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                if d_end <= rad:
                    if d_end >= rad - 1.5:
                        arr[y, x] = [68, 42, 24, 255]  # dark bark ring
                    else:
                        ring = 14 if int(d_end) % 2 == 0 else -8
                        n = rng.randint(-5, 5) + ring
                        arr[y, x] = [max(100, min(238, 198 + n)), max(68, min(195, 146 + int(n * 0.8))), max(35, min(130, 82 + int(n * 0.5))), 255]
                elif y < cy and abs(x - cx) <= rad * 0.88 and ((x - cx) ** 2 + (y - cy + 2) ** 2) ** 0.5 <= rad:
                    arr[y, x] = [88, 54, 30, 255]

    return add_outline(Image.fromarray(arr, mode="RGBA"))


def make_tray_rolls() -> Image.Image:
    """64x48 metal baking tray (loyang) packed with warm golden croissants and braided dinner rolls."""
    rng = random.Random(7209)
    arr = np.zeros((48, 64, 4), dtype=np.uint8)

    # Angled dark pewter rectangular baking tray (x=7..56, y=13..40)
    for y in range(13, 41):
        for x in range(7, 57):
            is_rim = (x in (7, 8, 55, 56) or y in (13, 14, 39, 40))
            if is_rim:
                arr[y, x] = [148, 156, 170, 255] if y < 22 else [96, 102, 114, 255]
            else:
                arr[y, x] = [72, 76, 86, 255]

    # Top row: 3 plump scored golden dinner rolls
    for rx in (19.0, 32.0, 45.0):
        draw_loaf_ellipse(arr, rx, 22.0, 6.2, 4.6, rng, tilt=-0.05, scores=2)
    # Bottom row: 3 braided rolls / croissants
    for rx in (19.0, 32.0, 45.0):
        draw_loaf_ellipse(arr, rx, 32.5, 6.5, 4.8, rng, tilt=0.08, scores=3)

    return add_outline(Image.fromarray(arr, mode="RGBA"))


def main() -> None:
    PROP_DIR.mkdir(parents=True, exist_ok=True)
    otto = build_otto_sheet()

    props = [
        ("sign_bakery_wheat_bread.png", make_wheat_bread_sign()),
        ("prop_bakery_display_window_bread.png", make_display_window_bread()),
        ("prop_bakery_bread_basket.png", make_bread_basket()),
        ("prop_bakery_flour_sack_open.png", make_flour_sack_open()),
        ("prop_bakery_flour_sack_tied.png", make_flour_sack_tied()),
        ("prop_bakery_cooling_rack.png", make_cooling_rack()),
        ("prop_bakery_dough_tools.png", make_dough_tools()),
        ("prop_bakery_peel.png", make_baker_peel()),
        ("prop_bakery_firewood_stack.png", make_firewood_stack()),
        ("prop_bakery_tray_rolls.png", make_tray_rolls()),
    ]

    for fname, im in props:
        out_path = PROP_DIR / fname
        im.save(out_path, format="PNG")
        print(f"  WROTE {out_path} {im.size}")

    # Build dark checkerboard QA preview
    pw, ph = 1140, 460
    prev = Image.new("RGBA", (pw, ph), (28, 28, 36, 255))
    pa = np.array(prev)
    yy, xx = np.indices((ph, pw))
    checker = ((xx // 16 + yy // 16) % 2) == 0
    pa[checker] = [38, 36, 48, 255]
    pa[~checker] = [24, 22, 30, 255]
    prev = Image.fromarray(pa, mode="RGBA")

    oz = otto.resize((256, 128), Image.Resampling.NEAREST)
    prev.paste(oz, (16, 20), oz)

    for idx, (_fname, pim) in enumerate(props):
        col = idx % 5
        row = idx // 5
        scale_f = 2 if max(pim.size) <= 80 else 1
        pz = pim.resize((pim.width * scale_f, pim.height * scale_f), Image.Resampling.NEAREST)
        x = 292 + col * 168 + (160 - pz.width) // 2
        y = 18 + row * 218 + (200 - pz.height) // 2
        prev.paste(pz, (x, y), pz)

    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
