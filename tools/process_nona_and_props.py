import pathlib
from collections import deque
import numpy as np
from PIL import Image, ImageFilter

ART_DIR = pathlib.Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
NONA_SRC = ART_DIR / "nona_sprite_octopath_1797493017028.jpg"
PROPS_SRC = ART_DIR / "botanical_props_spritesheet_v2_1797492998756.jpg"

NONA_OUT = pathlib.Path("assets/sprites/npcs/botanist_nona.png")
PROP_DIR = pathlib.Path("assets/buildings/props")
PREVIEW_OUT = ART_DIR / "pondok_botani_nona_and_props_preview.png"


def remove_white_bg_floodfill(im: Image.Image, white_thresh: int = 236) -> Image.Image:
    """Flood-fill from image corners/edges so bright interior highlights stay opaque."""
    rgba = np.array(im.convert("RGBA"))
    h, w, _ = rgba.shape
    r, g, b = rgba[:, :, 0].astype(np.int16), rgba[:, :, 1].astype(np.int16), rgba[:, :, 2].astype(np.int16)
    is_near_white = (r >= white_thresh) & (g >= white_thresh) & (b >= white_thresh) & (np.abs(r - g) < 18) & (np.abs(g - b) < 18)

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

    rgba[visited, 3] = 0

    # Strip 1px bright anti-aliased JPEG fringe directly adjacent to transparent background
    bg = visited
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
    if bbox is None:
        return im
    return im.crop(bbox)


def build_nona_sheet() -> Image.Image:
    raw = Image.open(NONA_SRC)
    clean = trim_alpha(remove_white_bg_floodfill(raw, white_thresh=232))

    # Match existing NPC sprites exact scale: height = 57 px, bottom at feet_y = 61 inside 64x64 frame
    target_h = 57
    aspect = clean.width / float(max(1, clean.height))
    target_w = max(16, int(round(target_h * aspect)))
    if target_w > 56:
        target_w = 56
        target_h = int(round(target_w / aspect))

    scaled = clean.resize((target_w, target_h), Image.Resampling.LANCZOS)
    # Crisp edge cleanup (hard alpha cutoff to prevent hazy translucent border halos)
    arr = np.array(scaled)
    alpha = arr[:, :, 3]
    arr[:, :, 3] = np.where(alpha >= 135, 255, 0)
    # Slightly darken dark outline boundary pixels where JPEG brightened them
    rgb = arr[:, :, :3].astype(np.float32)
    luma = rgb.mean(axis=2)
    arr[:, :, :3] = np.clip(np.where((luma[:, :, None] > 180) & (alpha[:, :, None] < 210), rgb * 0.65, rgb), 0, 255).astype(np.uint8)
    frame0_obj = Image.fromarray(arr, mode="RGBA")
    frame0_obj = frame0_obj.filter(ImageFilter.UnsharpMask(radius=0.6, percent=95, threshold=3))

    frame0 = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    px = (64 - target_w) // 2
    py = 62 - target_h  # feet land at y=61
    frame0.paste(frame0_obj, (px, py), frame0_obj)

    # Frame 1: subtle 1px idle breathing bob (upper body y=0..44 drops 1px while boots y=45..63 stay planted)
    f0_arr = np.array(frame0)
    f1_arr = np.zeros_like(f0_arr)
    f1_arr[45:64, :] = f0_arr[45:64, :]
    f1_arr[1:46, :] = f0_arr[0:45, :]
    frame1 = Image.fromarray(f1_arr, mode="RGBA")

    sheet = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    sheet.paste(frame0, (0, 0))
    sheet.paste(frame1, (64, 0))
    NONA_OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(NONA_OUT, format="PNG")
    print("WROTE_NONA:", NONA_OUT, sheet.size, f"sprite_size=({target_w},{target_h})")
    return sheet


def find_grid_cell_bounds(clean_sheet: Image.Image) -> list[list[Image.Image]]:
    """Split 2x5 prop sheet cleanly via row/column alpha projection gaps."""
    alpha = np.array(clean_sheet)[:, :, 3] > 20
    row_has = alpha.any(axis=1)

    def get_runs(mask: np.ndarray, min_len: int = 20) -> list[tuple[int, int]]:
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

    row_runs = get_runs(row_has, min_len=40)
    grid: list[list[Image.Image]] = []
    for y0, y1 in row_runs[:2]:
        col_has = alpha[y0:y1, :].any(axis=0)
        col_runs = get_runs(col_has, min_len=35)
        row_items: list[Image.Image] = []
        for x0, x1 in col_runs[:5]:
            sub = trim_alpha(clean_sheet.crop((x0, y0, x1, y1)))
            row_items.append(sub)
        grid.append(row_items)
    return grid


def fit_prop_canvas(item: Image.Image, target_size: tuple[int, int], anchor_bottom: bool = True, anchor_top: bool = False) -> Image.Image:
    tw, th = target_size
    max_w = tw - 2
    max_h = th - 2
    scale = min(max_w / float(max(1, item.width)), max_h / float(max(1, item.height)))
    nw = max(4, int(round(item.width * scale)))
    nh = max(4, int(round(item.height * scale)))
    scaled = item.resize((nw, nh), Image.Resampling.LANCZOS)
    arr = np.array(scaled)
    arr[:, :, 3] = np.where(arr[:, :, 3] >= 120, 255, 0)
    crisp = Image.fromarray(arr, mode="RGBA")

    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    ox = (tw - nw) // 2
    if anchor_top:
        oy = 1
    elif anchor_bottom:
        oy = th - nh - 1
    else:
        oy = (th - nh) // 2
    canvas.paste(crisp, (ox, oy), crisp)
    return canvas


def build_botanical_props() -> dict[str, Image.Image]:
    raw = Image.open(PROPS_SRC)
    clean_sheet = remove_white_bg_floodfill(raw, white_thresh=232)
    grid = find_grid_cell_bounds(clean_sheet)
    assert len(grid) == 2 and len(grid[0]) == 5 and len(grid[1]) == 5, f"Unexpected prop grid shape: {[len(r) for r in grid]}"

    specs: list[tuple[int, int, str, tuple[int, int], bool, bool]] = [
        (0, 0, "prop_pot_herb.png", (32, 32), True, False),
        (0, 1, "prop_pot_moonflower.png", (32, 32), True, False),
        (0, 2, "prop_pot_fern.png", (32, 32), True, False),
        (0, 3, "prop_bush_planter.png", (48, 32), True, False),
        (0, 4, "prop_seedling_tray.png", (48, 32), True, False),
        (1, 0, "prop_hanging_herbs.png", (48, 32), False, True),
        (1, 1, "prop_bottle_green.png", (24, 32), True, False),
        (1, 2, "prop_bottle_purple.png", (24, 32), True, False),
        (1, 3, "prop_jar_herbs.png", (24, 32), True, False),
        (1, 4, "prop_ivy_cluster.png", (32, 32), False, True),
    ]

    PROP_DIR.mkdir(parents=True, exist_ok=True)
    out_props: dict[str, Image.Image] = {}
    for r, c, fname, size, ab, at in specs:
        im = fit_prop_canvas(grid[r][c], size, anchor_bottom=ab, anchor_top=at)
        if fname in ("prop_bush_planter.png", "prop_hanging_herbs.png", "prop_ivy_cluster.png", "prop_pot_herb.png"):
            # Clear pure-white trapped holes inside foliage gaps
            pa = np.array(im)
            white_hole = (pa[:, :, 0] > 236) & (pa[:, :, 1] > 236) & (pa[:, :, 2] > 236) & (pa[:, :, 3] > 0)
            pa[white_hole, 3] = 0
            im = Image.fromarray(pa, mode="RGBA")
        im.save(PROP_DIR / fname, format="PNG")
        out_props[fname] = im
        print("WROTE_PROP:", PROP_DIR / fname, im.size)
    return out_props


def main() -> None:
    nona_sheet = build_nona_sheet()
    props = build_botanical_props()

    # Build clean checkerboard preview sheet so transparency & sharpness are verifiable
    canvas = Image.new("RGBA", (660, 240), (34, 30, 46, 255))
    # Left side: Nona scaled 2x + alchemist scaled 2x for direct proportion check
    nona_f0 = nona_sheet.crop((0, 0, 64, 64)).resize((128, 128), Image.Resampling.NEAREST)
    alch_f0 = Image.open("assets/sprites/npcs/alchemist.png").crop((0, 0, 64, 64)).resize((128, 128), Image.Resampling.NEAREST)
    canvas.paste(nona_f0, (14, 16), nona_f0)
    canvas.paste(alch_f0, (150, 16), alch_f0)

    # Right side: 10 props scaled 2x on checkerboard dark slate
    names = list(props.keys())
    for idx, fname in enumerate(names):
        im2 = props[fname].resize((props[fname].width * 2, props[fname].height * 2), Image.Resampling.NEAREST)
        col = idx % 5
        row = idx // 5
        canvas.paste(im2, (300 + col * 72, 24 + row * 92), im2)

    canvas.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT, canvas.size)


if __name__ == "__main__":
    main()
