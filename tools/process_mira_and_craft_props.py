import pathlib
from collections import deque
import numpy as np
from PIL import Image, ImageFilter

ART_DIR = pathlib.Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
MIRA_SRC = ART_DIR / "npc_mira_sprite_1797513027263.jpg"
PROPS_2X5_SRC = ART_DIR / "atelier_props_sheet_2x5_final_1797513110878.jpg"
PROPS_1X4_SRC = ART_DIR / "props_strip_kerajinan_4items_v2_1797513077332.jpg"

MIRA_OUT = pathlib.Path("assets/sprites/npcs/artisan_mira.png")
PROP_DIR = pathlib.Path("assets/buildings/props")
PREVIEW_OUT = ART_DIR / "rumah_kerajinan_mira_and_props_preview.png"


def remove_white_bg_floodfill(
    im: Image.Image,
    white_thresh: int = 236,
    punch_enclosed_white: bool = False,
) -> Image.Image:
    """Flood-fill pure white background from borders; optionally punch enclosed pure-white gaps (e.g. loom warp gaps)."""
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
        neutral_white_pocket = (luma_bg >= 234.0) & ((max_c - min_c) <= 16)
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


def build_mira_sheet() -> Image.Image:
    raw = Image.open(MIRA_SRC)
    clean = trim_alpha(remove_white_bg_floodfill(raw, white_thresh=232))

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
    MIRA_OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(MIRA_OUT, format="PNG")
    print("WROTE_MIRA:", MIRA_OUT, sheet.size, f"sprite_size=({target_w},{target_h})")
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
    clean_mask_img = remove_white_bg_floodfill(raw_rgb, white_thresh=232)
    alpha = np.array(clean_mask_img)[:, :, 3] > 20
    row_runs = _get_runs(alpha.any(axis=1), min_len=40)
    grid: list[list[tuple[int, int, int, int]]] = []
    for y0, y1 in row_runs[:expected_rows]:
        col_runs = _get_runs(alpha[y0:y1, :].any(axis=0), min_len=35)
        row_boxes: list[tuple[int, int, int, int]] = []
        for x0, x1 in col_runs[:expected_cols]:
            # Tight bbox inside cell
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
    punch_enclosed_white: bool = False,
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
    mira = build_mira_sheet()

    saved_props: list[tuple[str, Image.Image]] = []

    raw_2x5 = Image.open(PROPS_2X5_SRC).convert("RGB")
    grid_2x5 = find_grid_cells(raw_2x5, 2, 5)
    print(f"Detected 2x5 grid rows={len(grid_2x5)}, cols={[len(r) for r in grid_2x5]}")
    specs_2x5 = [
        [
            ("prop_craft_loom.png", (96, 96), "bottom", True),
            ("prop_craft_potter_wheel.png", (64, 64), "bottom", True),
            ("prop_craft_chisel_rack.png", (64, 48), "center", True),
            ("prop_craft_handsaw.png", (48, 64), "top", True),
            ("prop_craft_wood_tools.png", (64, 48), "bottom", True),
        ],
        [
            ("prop_craft_fabric_rolls.png", (64, 64), "bottom", True),
            ("prop_craft_fabric_basket.png", (48, 48), "bottom", True),
            ("prop_craft_jars_group.png", (64, 48), "bottom", True),
            ("prop_craft_water_bucket.png", (48, 48), "bottom", True),
            ("sign_atelier.png", (64, 48), "top", True),
        ],
    ]
    for r in range(min(len(grid_2x5), len(specs_2x5))):
        for c in range(min(len(grid_2x5[r]), len(specs_2x5[r]))):
            fname, sz, anch, punch = specs_2x5[r][c]
            cell_im = raw_2x5.crop(grid_2x5[r][c])
            out_im = fit_prop_canvas(cell_im, sz, anchor_mode=anch, punch_enclosed_white=punch)
            out_im.save(PROP_DIR / fname, format="PNG")
            saved_props.append((fname, out_im))
            print("WROTE_PROP:", PROP_DIR / fname, out_im.size)

    raw_1x4 = Image.open(PROPS_1X4_SRC).convert("RGB")
    grid_1x4 = find_grid_cells(raw_1x4, 1, 4)
    print(f"Detected 1x4 grid rows={len(grid_1x4)}, cols={[len(r) for r in grid_1x4]}")
    specs_1x4 = [
        ("prop_craft_stool.png", (48, 48), "bottom", True),
        ("prop_craft_porch_cloth_stool.png", (48, 48), "bottom", True),
        ("prop_craft_jars_tall.png", (64, 64), "bottom", True),
        ("prop_craft_lumber_barrel.png", (48, 64), "bottom", True),
    ]
    for c in range(min(len(grid_1x4[0]), len(specs_1x4))):
        fname, sz, anch, punch = specs_1x4[c]
        cell_im = raw_1x4.crop(grid_1x4[0][c])
        out_im = fit_prop_canvas(cell_im, sz, anchor_mode=anch, punch_enclosed_white=punch)
        out_im.save(PROP_DIR / fname, format="PNG")
        saved_props.append((fname, out_im))
        print("WROTE_PROP:", PROP_DIR / fname, out_im.size)

    # Checkerboard visual QA contact sheet
    prev = Image.new("RGBA", (660, 390), (24, 24, 34, 255))
    px_bg = prev.load()
    for y in range(prev.height):
        for x in range(prev.width):
            if ((x // 8) + (y // 8)) % 2 == 0:
                px_bg[x, y] = (36, 36, 48, 255)
            else:
                px_bg[x, y] = (26, 26, 36, 255)

    mira_zoom = mira.resize((256, 128), Image.Resampling.NEAREST)
    prev.paste(mira_zoom, (16, 16), mira_zoom)

    cx, cy = 290, 16
    row_max_h = 0
    for _fname, im in saved_props:
        disp = im.resize((im.width, im.height), Image.Resampling.NEAREST)
        if cx + disp.width > prev.width - 12:
            cx = 16
            cy += row_max_h + 14
            row_max_h = 0
        prev.paste(disp, (cx, cy), disp)
        cx += disp.width + 12
        row_max_h = max(row_max_h, disp.height)

    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
