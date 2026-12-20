import pathlib
from collections import deque
import numpy as np
from PIL import Image, ImageFilter

ART_DIR = pathlib.Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
ROWAN_SRC = ART_DIR / "sir_rowan_sprite_1797576472861.jpg"
PROPS_2X5_SRC = ART_DIR / "props_knight_barracks_sheet_v2_1797576525003.jpg"

ROWAN_OUT = pathlib.Path("assets/sprites/npcs/knight_rowan.png")
PROP_DIR = pathlib.Path("assets/buildings/props")
PREVIEW_OUT = ART_DIR / "house_se_rowan_and_props_preview.png"


def remove_white_bg_floodfill(
    im: Image.Image,
    white_thresh: int = 236,
    punch_enclosed_white: bool = True,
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
        neutral_white_pocket = (luma_bg >= 238.0) & ((max_c - min_c) <= 14)
        bg |= neutral_white_pocket

    rgba[bg, 3] = 0

    fringe = np.zeros_like(bg)
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        shifted = np.roll(np.roll(bg, dy, axis=0), dx, axis=1)
        fringe |= (~bg) & shifted
    luma = (r + g + b) / 3.0
    pale_fringe = fringe & (luma > 205) & (np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b) < 28)
    rgba[pale_fringe, 3] = 0
    return Image.fromarray(rgba, mode="RGBA")


def trim_alpha(im: Image.Image) -> Image.Image:
    bbox = im.getbbox()
    return im.crop(bbox) if bbox is not None else im


def build_rowan_sheet() -> Image.Image:
    raw = Image.open(ROWAN_SRC)
    clean = trim_alpha(remove_white_bg_floodfill(raw, white_thresh=232, punch_enclosed_white=True))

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
    arr[:, :, :3] = np.clip(np.where((luma[:, :, None] > 180) & (alpha[:, :, None] < 210), rgb * 0.65, rgb), 0, 255).astype(np.uint8)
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
    ROWAN_OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(ROWAN_OUT, format="PNG")
    print("WROTE_ROWAN:", ROWAN_OUT, sheet.size, f"sprite_size=({target_w},{target_h})")
    return sheet


def _get_runs(mask: np.ndarray, min_len: int = 20) -> list[tuple[int, int]]:
    runs: list[tuple[int, int]] = []
    start = None
    for i, v in enumerate(mask):
        if v and start is None:
            start = i
        elif not v and start is not None:
            if i - start >= min_len:
                runs.append((start, i))
            start = None
    if start is not None and len(mask) - start >= min_len:
        runs.append((start, len(mask)))
    return runs


def find_grid_cells(raw_rgb: Image.Image, expected_rows: int, expected_cols: int) -> list[list[tuple[int, int, int, int]]]:
    clean_mask_img = remove_white_bg_floodfill(raw_rgb, white_thresh=232, punch_enclosed_white=False)
    alpha = np.array(clean_mask_img)[:, :, 3] > 20
    row_runs = _get_runs(alpha.any(axis=1), min_len=40)
    grid: list[list[tuple[int, int, int, int]]] = []
    for y0, y1 in row_runs[:expected_rows]:
        col_runs = _get_runs(alpha[y0:y1, :].any(axis=0), min_len=30)
        row_boxes: list[tuple[int, int, int, int]] = []
        for x0, x1 in col_runs[:expected_cols]:
            sub_a = alpha[y0:y1, x0:x1]
            ys, xs = np.where(sub_a)
            bx0 = x0 + int(xs.min())
            bx1 = x0 + int(xs.max()) + 1
            by0 = y0 + int(ys.min())
            by1 = y0 + int(ys.max()) + 1
            row_boxes.append((max(0, bx0 - 4), max(0, by0 - 4), min(raw_rgb.width, bx1 + 4), min(raw_rgb.height, by1 + 4)))
        grid.append(row_boxes)
    return grid


def fit_prop_canvas(
    raw_cell: Image.Image,
    target_size: tuple[int, int],
    anchor_mode: str = "bottom",
    punch_enclosed_white: bool = True,
) -> Image.Image:
    clean = trim_alpha(remove_white_bg_floodfill(raw_cell, white_thresh=232, punch_enclosed_white=punch_enclosed_white))
    tw, th = target_size
    max_w = tw - 2
    max_h = th - 2
    scale = min(max_w / float(max(1, clean.width)), max_h / float(max(1, clean.height)))
    nw = max(4, int(round(clean.width * scale)))
    nh = max(4, int(round(clean.height * scale)))
    scaled = clean.resize((nw, nh), Image.Resampling.LANCZOS)
    arr = np.array(scaled)
    arr[:, :, 3] = np.where(arr[:, :, 3] >= 120, 255, 0)
    crisp = Image.fromarray(arr, mode="RGBA")

    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    ox = (tw - nw) // 2
    if anchor_mode == "top":
        oy = 1
    elif anchor_mode == "center":
        oy = (th - nh) // 2
    else:
        oy = th - nh - 1
    canvas.paste(crisp, (ox, oy), crisp)
    return canvas


def main() -> None:
    PROP_DIR.mkdir(parents=True, exist_ok=True)
    rowan = build_rowan_sheet()

    saved_props: list[tuple[str, Image.Image]] = []

    raw_2x5 = Image.open(PROPS_2X5_SRC).convert("RGB")
    grid_2x5 = find_grid_cells(raw_2x5, 2, 5)
    print(f"Detected 2x5 grid rows={len(grid_2x5)}, cols={[len(r) for r in grid_2x5]}")
    specs_2x5 = [
        [
            ("banner_knight_winged_shield.png", (48, 64), "top", True),
            ("banner_knight_winged_frayed.png", (48, 64), "top", True),
            ("prop_knight_dummy.png", (56, 64), "bottom", True),
            ("prop_knight_sword_rack.png", (64, 56), "bottom", True),
            ("prop_knight_armor_full.png", (56, 64), "bottom", True),
        ],
        [
            ("prop_knight_armor_shield.png", (56, 64), "bottom", True),
            ("prop_knight_chest.png", (64, 56), "bottom", True),
            ("prop_knight_strategy_map.png", (80, 64), "center", False),
            ("prop_knight_bunk_front.png", (64, 80), "bottom", True),
            ("prop_knight_bunk_side.png", (80, 80), "bottom", True),
        ],
    ]
    for r_idx, row_specs in enumerate(specs_2x5):
        for c_idx, (fname, size_xy, anchor, punch_white) in enumerate(row_specs):
            box = grid_2x5[r_idx][c_idx]
            cell = raw_2x5.crop(box)
            out_img = fit_prop_canvas(cell, size_xy, anchor, punch_enclosed_white=punch_white)
            out_path = PROP_DIR / fname
            out_img.save(out_path, format="PNG")
            saved_props.append((fname, out_img))
            print(f"  WROTE {out_path} {out_img.size} from crop {box}")

    # Build dark checkerboard QA preview
    pw, ph = 920, 440
    prev = Image.new("RGBA", (pw, ph), (28, 28, 36, 255))
    pa = np.array(prev)
    yy, xx = np.indices((ph, pw))
    checker = ((xx // 16 + yy // 16) % 2) == 0
    pa[checker] = [38, 36, 48, 255]
    pa[~checker] = [24, 22, 30, 255]
    prev = Image.fromarray(pa, mode="RGBA")

    rz = rowan.resize((256, 128), Image.Resampling.NEAREST)
    prev.paste(rz, (16, 20), rz)

    for idx, (_fname, pim) in enumerate(saved_props):
        col = idx % 5
        row = idx // 5
        scale_f = 2 if max(pim.size) <= 64 else 1
        pz = pim.resize((pim.width * scale_f, pim.height * scale_f), Image.Resampling.NEAREST)
        x = 296 + col * 124 + (120 - pz.width) // 2
        y = 18 + row * 210 + (190 - pz.height) // 2
        prev.paste(pz, (x, y), pz)

    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
