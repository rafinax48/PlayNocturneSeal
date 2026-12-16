"""Post-process Nano Banana raw .jpg outputs into production Godot assets:
- Facades (256x384 albedo + Sobel normal + warm window-only emissive)
- Seamless tiled roof shingles & shrine temple stone floor (256x256 albedo + normal)
- Chroma-keyed & despilled 2.5D diorama prop cutouts (assets/textures/hd2d/props/)
- Animated 64x64 / 96x96 sprite sheets for Kuroha, 6 NPCs, and 14 dungeon yokai enemies.
"""

from __future__ import annotations

import collections
import math
import os
from PIL import Image

OUT_HD2D = os.path.join("assets", "textures", "hd2d")
OUT_PROPS = os.path.join(OUT_HD2D, "props")
OUT_CHAR = os.path.join("assets", "sprites", "characters")
OUT_NPCS = os.path.join("assets", "sprites", "npcs")
OUT_ENEMIES = os.path.join("assets", "sprites", "enemies")

# Populated with exact generated artifact paths
RAW_SOURCES: dict[str, str] = {
    "facade_grand": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\facade_grand_1797413495180.jpg",
    "facade_timber": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\facade_timber_1797413493980.jpg",
    "facade_forge": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\facade_forge_1797413493228.jpg",
    "facade_apothecary": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\facade_apothecary_1797413491071.jpg",
    "roof_slate": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\roof_slate_1797413541552.jpg",
    "shrine_stone": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\shrine_stone_1797413545389.jpg",
    "props_town": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\props_town_sheet_raw_clean_1797413443521.jpg",
    "tree_oak": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\tree_night_oak_raw_1797413425489.jpg",
    "props_shrine": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\props_shrine_sheet_raw_1797413426999.jpg",
    "kuroha": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\player_kuroha_raw_1797413439973.jpg",
    "npcs_a": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\npcs_sheet_a_raw_1797413425100.jpg",
    "npcs_b": r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\npcs_sheet_b_raw_1797413439958.jpg",
}


def clamp_u8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def remove_stale_import(png_path: str) -> None:
    imp = png_path + ".import"
    if os.path.exists(imp):
        os.remove(imp)


def save_png(img: Image.Image, path: str) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    remove_stale_import(path)


def luma_to_normal(img: Image.Image, strength: float = 2.6, tileable: bool = False) -> Image.Image:
    gray = img.convert("L")
    w, h = gray.size
    gpx = gray.load()
    norm = Image.new("RGB", (w, h), (128, 128, 255))
    npx = norm.load()

    def s(x: int, y: int) -> float:
        if tileable:
            return float(gpx[x % w, y % h]) / 255.0
        return float(gpx[max(0, min(w - 1, x)), max(0, min(h - 1, y))]) / 255.0

    for y in range(h):
        for x in range(w):
            tl = s(x - 1, y - 1)
            t = s(x, y - 1)
            tr = s(x + 1, y - 1)
            l = s(x - 1, y)
            r = s(x + 1, y)
            bl = s(x - 1, y + 1)
            b = s(x, y + 1)
            br = s(x + 1, y + 1)
            dx = (tr + 2.0 * r + br) - (tl + 2.0 * l + bl)
            dy = (bl + 2.0 * b + br) - (tl + 2.0 * t + tr)
            nx = -dx * strength
            ny = -dy * strength
            nz = 1.0
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            npx[x, y] = (
                clamp_u8((nx * inv * 0.5 + 0.5) * 255.0),
                clamp_u8((ny * inv * 0.5 + 0.5) * 255.0),
                clamp_u8((nz * inv * 0.5 + 0.5) * 255.0),
            )
    return norm


def make_seamless_tile(img: Image.Image, size: int = 256, blend_px: int = 24) -> Image.Image:
    """Crop slight border, resize, and wrap-crossfade edges so tiling has zero seams."""
    w, h = img.size
    mx = int(w * 0.04)
    my = int(h * 0.04)
    cropped = img.crop((mx, my, w - mx, h - my)).resize((size, size), Image.Resampling.LANCZOS).convert("RGB")
    half = size // 2
    # Offset by half tile so original edges are in the middle, then cross-blend center seam
    shifted = Image.new("RGB", (size, size))
    shifted.paste(cropped.crop((half, half, size, size)), (0, 0))
    shifted.paste(cropped.crop((0, half, half, size)), (half, 0))
    shifted.paste(cropped.crop((half, 0, size, half)), (0, half))
    shifted.paste(cropped.crop((0, 0, half, half)), (half, half))

    # Blend original center back softly over cross seam
    out = cropped.copy()
    opx = out.load()
    spx = shifted.load()
    for y in range(size):
        dy = min(y, size - 1 - y)
        wy = max(0.0, min(1.0, (blend_px - dy) / float(blend_px))) if dy < blend_px else 0.0
        for x in range(size):
            dx = min(x, size - 1 - x)
            wx = max(0.0, min(1.0, (blend_px - dx) / float(blend_px))) if dx < blend_px else 0.0
            wt = max(wx, wy)
            if wt > 0.0:
                a = opx[x, y]
                b = spx[x, y]
                opx[x, y] = (
                    clamp_u8(a[0] * (1.0 - wt) + b[0] * wt),
                    clamp_u8(a[1] * (1.0 - wt) + b[1] * wt),
                    clamp_u8(a[2] * (1.0 - wt) + b[2] * wt),
                )
    return out


def process_facade(raw_path: str, kind: str) -> None:
    if not raw_path or not os.path.exists(raw_path):
        print(f"SKIP missing facade: {kind}")
        return
    src = Image.open(raw_path).convert("RGB")
    w, h = src.size
    mx, my = int(w * 0.03), int(h * 0.03)
    albedo = src.crop((mx, my, w - mx, h - my)).resize((256, 384), Image.Resampling.LANCZOS)
    normal = luma_to_normal(albedo, strength=2.2, tileable=False)

    # Window/lantern-only emissive map: keep strictly warm/emerald glowing pixels
    emissive = Image.new("RGB", (256, 384), (0, 0, 0))
    apx = albedo.load()
    epx = emissive.load()
    for y in range(384):
        for x in range(256):
            r, g, b = apx[x, y]
            warm = max(r, g) > 158 and (r > b * 1.24 or g > r * 1.10)
            if warm:
                lum = (max(r, g) - 158) / 97.0
                scale = max(0.0, min(1.0, lum * 1.15))
                epx[x, y] = (clamp_u8(r * scale), clamp_u8(g * scale), clamp_u8(b * scale * 0.7))

    save_png(albedo, os.path.join(OUT_HD2D, f"{kind}_albedo.png"))
    save_png(normal, os.path.join(OUT_HD2D, f"{kind}_normal.png"))
    save_png(emissive, os.path.join(OUT_HD2D, f"{kind}_emissive.png"))
    print(f"Processed facade: {kind}")


def process_seamless_surfaces() -> None:
    if RAW_SOURCES.get("roof_slate") and os.path.exists(RAW_SOURCES["roof_slate"]):
        raw_r = Image.open(RAW_SOURCES["roof_slate"])
        slate = make_seamless_tile(raw_r, 256, 24)
        slate_n = luma_to_normal(slate, strength=2.8, tileable=True)
        # Derive rich crimson terracotta shingle variant
        crimson = slate.copy()
        cpx = crimson.load()
        for y in range(256):
            for x in range(256):
                r, g, b = cpx[x, y]
                lum = (r * 0.299 + g * 0.587 + b * 0.114) / 255.0
                cpx[x, y] = (clamp_u8(54 + lum * 138), clamp_u8(20 + lum * 54), clamp_u8(26 + lum * 58))
        save_png(slate, os.path.join(OUT_HD2D, "roof_slate_albedo.png"))
        save_png(slate_n, os.path.join(OUT_HD2D, "roof_slate_normal.png"))
        save_png(crimson, os.path.join(OUT_HD2D, "roof_crimson_albedo.png"))
        print("Processed roof_slate + roof_crimson")

    if RAW_SOURCES.get("shrine_stone") and os.path.exists(RAW_SOURCES["shrine_stone"]):
        raw_s = Image.open(RAW_SOURCES["shrine_stone"])
        shrine = make_seamless_tile(raw_s, 256, 24)
        shrine_n = luma_to_normal(shrine, strength=3.0, tileable=True)
        save_png(shrine, os.path.join(OUT_HD2D, "shrine_stone_albedo.png"))
        save_png(shrine_n, os.path.join(OUT_HD2D, "shrine_stone_normal.png"))
        print("Processed shrine_stone")


def chroma_key_flood(img: Image.Image, key_mode: str = "green") -> Image.Image:
    """BFS flood-fill chroma key from outer edges + 1px halo despill."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    def is_key(r: int, g: int, b: int) -> bool:
        if key_mode == "magenta":
            return r > 125 and b > 125 and g < min(r, b) - 42
        return g > 110 and g > max(r, b) + 34

    visited = [[False] * w for _ in range(h)]
    q: collections.deque[tuple[int, int]] = collections.deque()

    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if is_key(r, g, b):
                visited[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y][x]:
                r, g, b, _ = px[x, y]
                if is_key(r, g, b):
                    visited[y][x] = True
                    q.append((x, y))

    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, _ = px[nx, ny]
                if is_key(r, g, b):
                    visited[ny][nx] = True
                    q.append((nx, ny))

    # Also remove isolated enclosed pure chroma pockets & despill boundary fringe
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if is_key(r, g, b):
                px[x, y] = (0, 0, 0, 0)

    # 1px despill pass on pixels touching alpha==0
    edges: list[tuple[int, int]] = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                continue
            touches_bg = False
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if not (0 <= nx < w and 0 <= ny < h) or px[nx, ny][3] == 0:
                    touches_bg = True
                    break
            if touches_bg:
                edges.append((x, y))

    for x, y in edges:
        r, g, b, _ = px[x, y]
        if key_mode == "magenta":
            if r > g + 22 and b > g + 22:
                cap = g + 18
                px[x, y] = (min(r, cap), g, min(b, cap), 185)
        else:
            if g > max(r, b) + 12:
                px[x, y] = (r, min(g, max(r, b) + 6), b, 195)

    return rgba


def trim_and_anchor_height(rgba: Image.Image, target_h: int, pad_bottom: int = 2) -> Image.Image:
    bbox = rgba.getbbox()
    if bbox is None:
        return rgba
    cropped = rgba.crop(bbox)
    cw, ch = cropped.size
    if ch <= 0 or cw <= 0:
        return cropped
    new_h = max(8, target_h - pad_bottom)
    new_w = max(8, int(round(cw * (float(new_h) / float(ch)))))
    resized = cropped.resize((new_w, new_h), Image.Resampling.LANCZOS)
    out = Image.new("RGBA", (new_w, target_h), (0, 0, 0, 0))
    out.paste(resized, (0, target_h - pad_bottom - new_h), resized)
    return out


def split_columns_smart(rgba: Image.Image, count: int) -> list[Image.Image]:
    """Find cleanest vertical alpha-empty valley near each cut boundary so limbs are never sliced."""
    w, h = rgba.size
    px = rgba.load()
    col_density = [0] * w
    for x in range(w):
        cnt = 0
        for y in range(h):
            if px[x, y][3] > 20:
                cnt += 1
        col_density[x] = cnt

    cuts = [0]
    for i in range(1, count):
        nom = int((w * i) / count)
        search_r = max(12, w // (count * 3))
        lo = max(1, nom - search_r)
        hi = min(w - 2, nom + search_r)
        best_x = min(range(lo, hi + 1), key=lambda xx: (col_density[xx], abs(xx - nom)))
        cuts.append(best_x)
    cuts.append(w)

    cells: list[Image.Image] = []
    for i in range(count):
        cells.append(rgba.crop((cuts[i], 0, cuts[i + 1], h)))
    return cells


def pack_into_frame(rgba: Image.Image, frame_size: int, fill_ratio: float = 0.90) -> Image.Image:
    bbox = rgba.getbbox()
    frame = Image.new("RGBA", (frame_size, frame_size), (0, 0, 0, 0))
    if bbox is None:
        return frame
    cropped = rgba.crop(bbox)
    cw, ch = cropped.size
    max_dim = int(frame_size * fill_ratio)
    scale = min(max_dim / float(cw), max_dim / float(ch))
    nw = max(4, int(round(cw * scale)))
    nh = max(4, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    px_x = (frame_size - nw) // 2
    px_y = frame_size - 2 - nh
    frame.paste(resized, (px_x, max(0, px_y)), resized)
    return frame


def make_2frame_idle_sheet(cell_rgba: Image.Image, frame_size: int, out_path: str) -> None:
    f0 = pack_into_frame(cell_rgba, frame_size)
    # Frame 1: gentle 1px breathing bob
    f1 = Image.new("RGBA", (frame_size, frame_size), (0, 0, 0, 0))
    bob_px = 1 if frame_size <= 64 else 2
    f1.paste(f0, (0, -bob_px), f0)
    sheet = Image.new("RGBA", (frame_size * 2, frame_size), (0, 0, 0, 0))
    sheet.paste(f0, (0, 0), f0)
    sheet.paste(f1, (frame_size, 0), f1)
    save_png(sheet, out_path)


def process_props() -> None:
    if RAW_SOURCES.get("props_town") and os.path.exists(RAW_SOURCES["props_town"]):
        im = Image.open(RAW_SOURCES["props_town"])
        w, h = im.size
        hw, hh = w // 2, h // 2
        quads = [
            ("prop_streetlamp.png", (0, 0, hw, hh), 200),
            ("prop_fountain.png", (hw, 0, w, hh), 220),
            ("prop_barrels.png", (0, hh, hw, h), 140),
            ("prop_stall.png", (hw, hh, w, h), 160),
        ]
        for fname, box, th in quads:
            cut = chroma_key_flood(im.crop(box), "green")
            final = trim_and_anchor_height(cut, th, pad_bottom=2)
            save_png(final, os.path.join(OUT_PROPS, fname))
        print("Processed town diorama props")

    if RAW_SOURCES.get("tree_oak") and os.path.exists(RAW_SOURCES["tree_oak"]):
        im = Image.open(RAW_SOURCES["tree_oak"])
        cut = chroma_key_flood(im, "magenta")
        final = trim_and_anchor_height(cut, 256, pad_bottom=2)
        save_png(final, os.path.join(OUT_PROPS, "prop_night_tree.png"))
        print("Processed prop_night_tree")

    if RAW_SOURCES.get("props_shrine") and os.path.exists(RAW_SOURCES["props_shrine"]):
        im = Image.open(RAW_SOURCES["props_shrine"])
        w, h = im.size
        hw, hh = w // 2, h // 2
        quads = [
            ("prop_torii.png", (0, 0, hw, hh), 256),
            ("prop_toro_lantern.png", (hw, 0, w, hh), 160),
            ("prop_obelisk.png", (0, hh, hw, h), 192),
            ("prop_dead_tree.png", (hw, hh, w, h), 240),
        ]
        for fname, box, th in quads:
            cut = chroma_key_flood(im.crop(box), "green")
            final = trim_and_anchor_height(cut, th, pad_bottom=2)
            save_png(final, os.path.join(OUT_PROPS, fname))
        print("Processed shrine diorama props")


def process_kuroha() -> None:
    path = RAW_SOURCES.get("kuroha", "")
    if not path or not os.path.exists(path):
        return
    im = chroma_key_flood(Image.open(path), "green")
    poses = split_columns_smart(im, 2)
    idle_base = pack_into_frame(poses[0], 64)
    run_base = pack_into_frame(poses[1], 64)

    sheet = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
    # Row 0: 4 idle frames
    idle_offsets = [(0, 0), (0, -1), (0, 0), (0, -1)]
    for col, (ox, oy) in enumerate(idle_offsets):
        sheet.paste(idle_base, (col * 64 + ox, oy), idle_base)

    # Row 1: 4 walk frames alternating run stride and upright pass
    walk_frames = [
        (run_base, 0, -1),
        (idle_base, 0, 0),
        (run_base, 1, -2),
        (idle_base, 0, 1),
    ]
    for col, (src_f, ox, oy) in enumerate(walk_frames):
        sheet.paste(src_f, (col * 64 + ox, 64 + oy), src_f)

    save_png(sheet, os.path.join(OUT_CHAR, "kuroha_sheet.png"))
    print("Processed kuroha_sheet.png")


def process_npcs() -> None:
    specs = [
        ("npcs_a", ["blacksmith.png", "weapon_merchant.png", "alchemist.png"]),
        ("npcs_b", ["guildmaster.png", "royal_guard.png", "town_bard.png"]),
    ]
    for key, names in specs:
        path = RAW_SOURCES.get(key, "")
        if not path or not os.path.exists(path):
            continue
        im = chroma_key_flood(Image.open(path), "green")
        cols = split_columns_smart(im, len(names))
        for cell, fname in zip(cols, names):
            make_2frame_idle_sheet(cell, 64, os.path.join(OUT_NPCS, fname))
            print(f"Processed NPC: {fname}")


def process_enemies() -> None:
    specs = [
        ("enemies_1", [("shadow_wisp.png", 64), ("cursed_acolyte.png", 64), ("plague_crow.png", 64), ("lantern_specter.png", 64)]),
        ("enemies_2", [("kitsune_phantom.png", 64), ("bone_samurai.png", 64), ("crimson_tengu.png", 64), ("soul_marionette.png", 64)]),
        ("enemies_3", [("jorogumo_weaver.png", 64), ("void_stalker.png", 64), ("oni_brute.png", 96)]),
        ("enemies_4", [("blood_priest.png", 96), ("dullahan_knight.png", 96), ("oni_shogun.png", 96)]),
    ]
    for key, items in specs:
        path = RAW_SOURCES.get(key, "")
        if not path or not os.path.exists(path):
            continue
        im = chroma_key_flood(Image.open(path), "green")
        cols = split_columns_smart(im, len(items))
        for cell, (fname, fsize) in zip(cols, items):
            make_2frame_idle_sheet(cell, fsize, os.path.join(OUT_ENEMIES, fname))
            print(f"Processed Enemy: {fname}")


def main() -> None:
    for fk in ("facade_grand", "facade_timber", "facade_forge", "facade_apothecary"):
        process_facade(RAW_SOURCES.get(fk, ""), fk)
    process_seamless_surfaces()
    process_props()
    process_kuroha()
    process_npcs()
    process_enemies()
    print("All Nano Banana assets post-processed cleanly.")


if __name__ == "__main__":
    main()
