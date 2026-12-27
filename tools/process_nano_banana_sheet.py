#!/usr/bin/env python3
"""End-to-end Nano Banana sheet & prop/texture processing pipeline for Nocturne Seal.

Pipeline stages:
  1. Character lock check: immediately rejects any target inside locked character folders
     (`assets/sprites/characters/`, `assets/sprites/npcs/`).
  2. Grid slicing: slices an input sheet by (--cols x --rows) into individual cells.
  3. Flat magenta chroma-key removal (#FF00FF) with configurable tolerance + 1-px border
     magenta-spill neutralization (despill) so no pink halo remains.
  4. Nearest-neighbor downscale & fit to exact manifest target WxH (Image.Resampling.NEAREST):
     - Prop/Sign/Decal mode: fits content cleanly with bottom/center anchor into exact target WxH.
     - Texture mode (`assets/buildings/textures/*.png`): direct Nearest resize to exact WxH.
  5. Palette quantization (`--colors`, default 36) without alpha dithering, keeping crisp pixel art.
  6. Integrated validation via `tools/validate_asset_pr.py`: verifies exact manifest size,
     edge luminance in [45, 100] (HARD FAIL < 35) for transparent props/signs/decals
     (N/A for opaque textures), and 0 magenta residue pixels (alpha>0, R>180, B>180, G<110).

SAFETY: By default outputs go to a staging directory (`--out-dir`) so existing files in `assets/`
are NEVER overwritten during tests unless `--write-to-assets` is explicitly passed.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

from PIL import Image

TOOLS_DIR = Path(__file__).resolve().parent
ROOT = TOOLS_DIR.parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import validate_asset_pr as validator  # noqa: E402


def slice_grid(img: Image.Image, cols: int, rows: int) -> list[Image.Image]:
    w, h = img.size
    cw = w / float(cols)
    ch = h / float(rows)
    cells: list[Image.Image] = []
    for r in range(rows):
        for c in range(cols):
            box = (int(round(c * cw)), int(round(r * ch)), int(round((c + 1) * cw)), int(round((r + 1) * ch)))
            cells.append(img.crop(box).convert("RGBA"))
    return cells


def remove_magenta_chroma_key(
    cell: Image.Image,
    tolerance: int = 75,
    despill: bool = True,
) -> Image.Image:
    """Remove flat #FF00FF magenta background, narrow crevice magenta, and edge spill.

    NOTE: Does NOT raise dark despill floor (48 -> 64) to avoid washed-out pale halos.
    """
    im = cell.convert("RGBA")
    w, h = im.size
    px = im.load()

    # Pass 1: Global chroma key (outer background + narrow interior crevices like prop legs/gaps)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            dist = abs(255 - r) + g + abs(255 - b)
            is_hard_magenta = (r > 175 and b > 175 and g < 115)
            is_magenta_dom = (r > 135 and b > 135 and g < min(r, b) - 42)
            # Crevice magenta darkened by JPEG/anti-aliasing between narrow gaps (e.g. bellows legs, coal chunks)
            is_crevice_pink = (r > 115 and b > 110 and g < min(r, b) - 42 and abs(r - b) < 55)
            if (
                is_hard_magenta
                or dist <= tolerance * 2
                or (is_magenta_dom and dist <= tolerance * 3 + 35)
                or is_crevice_pink
            ):
                px[x, y] = (0, 0, 0, 0)

    if not despill:
        return im

    # Pass 2: Two-iteration border & crevice spill cleanup without raising dark luminance floor
    for _pass in range(2):
        updates: list[tuple[int, int, tuple[int, int, int, int]]] = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a <= 128:
                    continue
                touches_alpha = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= w or ny >= h or px[nx, ny][3] <= 128:
                        touches_alpha = True
                        break
                # Strong residual pink/magenta anywhere (including tight 1-2 px crevices) -> key out
                if r > 155 and b > 150 and g < min(r, b) - 34 and abs(r - b) < 65:
                    updates.append((x, y, (0, 0, 0, 0)))
                elif touches_alpha and r > g + 18 and b > g + 18:
                    # Strongly magenta fringe touching alpha -> remove; mild edge spill -> keep original 48 floor (do NOT raise to 64)
                    if r > 145 and b > 140 and g < min(r, b) - 35:
                        updates.append((x, y, (0, 0, 0, 0)))
                    else:
                        avg_neutral = max(48, min(92, g + 10))
                        updates.append((x, y, (avg_neutral + 4, avg_neutral, avg_neutral - 2, 255)))
        if not updates:
            break
        for x, y, rgba in updates:
            px[x, y] = rgba
    return im


def scrub_residual_magenta_post_quant(img: Image.Image) -> Image.Image:
    """Final strict guard after palette quantization: zero pixels with R>175, B>175, G<115."""
    im = img.convert("RGBA")
    w, h = im.size
    px = im.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a <= 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            if (r > 175 and b > 175 and g < 115) or (r > 145 and b > 145 and g < min(r, b) - 38):
                # If touching transparency, remove cleanly; otherwise despill to neutral dark tone
                touches_alpha = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= w or ny >= h or px[nx, ny][3] <= 128:
                        touches_alpha = True
                        break
                if touches_alpha:
                    px[x, y] = (0, 0, 0, 0)
                else:
                    avg_neutral = max(48, min(92, g + 10))
                    px[x, y] = (avg_neutral + 4, avg_neutral, avg_neutral - 2, 255)
    return im


def quantize_rgba_nearest(img: Image.Image, max_colors: int = 36) -> Image.Image:
    """Quantize RGB colors using Pillow fast octree while keeping crisp binary alpha."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    alpha = rgba.getchannel("A")
    bg = Image.new("RGB", (w, h), (38, 36, 44))
    bg.paste(rgba.convert("RGB"), mask=alpha)
    quant = bg.quantize(colors=max(8, min(256, max_colors)), method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    out = quant.convert("RGBA")
    apx = alpha.load()
    opx = out.load()
    for y in range(h):
        for x in range(w):
            if apx[x, y] <= 128:
                opx[x, y] = (0, 0, 0, 0)
            else:
                r, g, b, _ = opx[x, y]
                opx[x, y] = (r, g, b, 255)
    return out


def fit_prop_to_target(cell: Image.Image, target_w: int, target_h: int, anchor: str = "bottom") -> Image.Image:
    """Downscale cropped prop with Nearest into exact target WxH preserving aspect ratio."""
    bbox = cell.getbbox()
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    if not bbox:
        return canvas
    cropped = cell.crop(bbox)
    cw, ch = cropped.size
    pad = 2
    avail_w = max(4, target_w - pad * 2)
    avail_h = max(4, target_h - pad * 2)
    scale = min(avail_w / float(cw), avail_h / float(ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.NEAREST)
    ox = (target_w - nw) // 2
    oy = (target_h - pad - nh) if anchor == "bottom" else (target_h - nh) // 2
    canvas.paste(resized, (ox, max(0, oy)), resized)
    return canvas


def process_single_cell(
    cell: Image.Image,
    target_rel: str,
    manifest_entry: dict[str, Any],
    chroma_tol: int,
    max_colors: int,
) -> Image.Image:
    tw, th = manifest_entry["width"], manifest_entry["height"]
    is_texture = target_rel.startswith("assets/buildings/textures/")

    if is_texture:
        resized = cell.convert("RGB").resize((tw, th), Image.Resampling.NEAREST)
        quant = resized.quantize(colors=max(8, min(256, max_colors)), method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
        return quant.convert("RGBA")

    keyed = remove_magenta_chroma_key(cell, tolerance=chroma_tol, despill=True)
    anchor = "center" if Path(target_rel).name.startswith(("sign_", "decal_")) else "bottom"
    fitted = fit_prop_to_target(keyed, tw, th, anchor=anchor)
    cleaned = remove_magenta_chroma_key(fitted, tolerance=50, despill=True)
    quantized = quantize_rgba_nearest(cleaned, max_colors=max_colors)
    return scrub_residual_magenta_post_quant(quantized)


def validate_output_file(
    staged_file: Path,
    target_rel: str,
    manifest: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    """Run validate_asset_pr.py metrics against a staged or live PNG file."""
    entry = manifest[target_rel]
    is_texture = target_rel.startswith("assets/buildings/textures/")
    metrics = validator.compute_sprite_metrics(staged_file)
    issues: list[str] = []

    dim_ok = (metrics["width"] == entry["width"] and metrics["height"] == entry["height"])
    if not dim_ok:
        issues.append(f"Ukuran {metrics['width']}x{metrics['height']} != manifest {entry['width']}x{entry['height']}")

    is_emissive_flame = Path(target_rel).name.startswith("flame_")
    if is_texture and not metrics["has_transparency"]:
        el_ok = True
        el_status = "N/A (tekstur opak)"
    elif is_emissive_flame:
        el = metrics["edge_luma"]
        if el < validator.EDGE_LUMA_HARD_FAIL:
            el_ok = False
            el_status = f"{el:.1f} (GAGAL KERAS; hitam pekat < 35)"
            issues.append(f"GAGAL KERAS: luma tepi api {el:.1f} < 35.0")
        elif el < validator.EDGE_LUMA_MIN:
            el_ok = False
            el_status = f"{el:.1f} (FAIL; api emisif >= 45)"
            issues.append(f"Luma tepi api emisif {el:.1f} < 45.0")
        else:
            el_ok = True
            el_status = f"{el:.1f} (PASS; api emisif >= 45)"
    else:
        el = metrics["edge_luma"]
        if el < validator.EDGE_LUMA_HARD_FAIL:
            el_ok = False
            el_status = f"{el:.1f} (GAGAL KERAS; hitam pekat < 35)"
            issues.append(f"GAGAL KERAS: luma tepi aset {el:.1f} < 35.0 (hitam pekat)")
        elif el < validator.EDGE_LUMA_MIN or el > validator.EDGE_LUMA_MAX:
            el_ok = False
            el_status = f"{el:.1f} (FAIL; target 45-100)"
            issues.append(f"Luma tepi aset {el:.1f} di luar 45.0-100.0")
        else:
            el_ok = True
            el_status = f"{el:.1f} (PASS; target 45-100)"

    mag_cnt = int(metrics["magenta_px_count"])
    mag_ok = mag_cnt == 0
    mag_status = "0 px (PASS)" if mag_ok else f"{mag_cnt} px (FAIL; R>180,B>180,G<110)"
    if not mag_ok:
        issues.append(f"Sisa magenta terdeteksi: {mag_cnt} piksel (alpha>0, R>180, B>180, G<110)")

    return {
        "target_rel": target_rel,
        "staged_file": str(staged_file),
        "building": entry["building"],
        "branch": entry["branch"],
        "size_actual": f"{metrics['width']}x{metrics['height']}",
        "size_expected": f"{entry['width']}x{entry['height']}",
        "size_ok": dim_ok,
        "edge_luma": metrics["edge_luma"],
        "edge_luma_status": el_status,
        "edge_luma_ok": el_ok,
        "magenta_px_count": mag_cnt,
        "magenta_status": mag_status,
        "magenta_ok": mag_ok,
        "ok": len(issues) == 0,
        "issues": issues,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Process Nano Banana grid/single sheets into Nocturne Seal building assets.")
    ap.add_argument("--input", required=True, help="Path to source PNG image/sheet from Nano Banana.")
    ap.add_argument("--cols", type=int, default=1, help="Grid columns to slice (default: 1).")
    ap.add_argument("--rows", type=int, default=1, help="Grid rows to slice (default: 1).")
    ap.add_argument("--targets", nargs="+", required=True, help="Target manifest paths in row-major order.")
    ap.add_argument("--out-dir", default=None, help="Staging output folder (safe default: never overwrites assets/).")
    ap.add_argument("--write-to-assets", action="store_true", help="Write directly to repo assets/ paths (use on asset branch).")
    ap.add_argument("--chroma-tol", type=int, default=75, help="Magenta chroma-key tolerance (default: 75).")
    ap.add_argument("--colors", type=int, default=36, help="Max quantized palette colors (default: 36).")
    ap.add_argument("--json-out", default=None, help="Optional JSON summary output path.")
    args = ap.parse_args()

    if not args.write_to_assets and not args.out_dir:
        print("ERROR: Specify --out-dir <staging_dir> for safe testing OR --write-to-assets to write live assets.", file=sys.stderr)
        return 2

    manifest = validator.parse_manifest(validator.MANIFEST_PATH)

    src_path = Path(args.input)
    if not src_path.exists():
        print(f"ERROR: Input not found: {src_path}", file=sys.stderr)
        return 2

    with Image.open(src_path) as raw:
        cells = slice_grid(raw, args.cols, args.rows)

    if len(args.targets) > len(cells):
        print(f"ERROR: {len(args.targets)} targets > {len(cells)} sliced grid cells ({args.cols}x{args.rows}).", file=sys.stderr)
        return 2

    reports: list[dict[str, Any]] = []
    for idx, target_rel in enumerate(args.targets):
        norm_rel = validator.normalize_rel_path(target_rel)
        if validator.is_locked_character_path(norm_rel):
            print(
                f"ERROR: Target '{norm_rel}' berada di folder KARAKTER TERKUNCI "
                f"({', '.join(validator.LOCKED_CHARACTER_FOLDERS)}) — ditolak!",
                file=sys.stderr,
            )
            return 2
        if norm_rel not in manifest:
            print(f"ERROR: Target '{norm_rel}' is NOT listed in docs/asset_manifest.md!", file=sys.stderr)
            return 2
        entry = manifest[norm_rel]
        processed = process_single_cell(
            cells[idx],
            norm_rel,
            entry,
            chroma_tol=args.chroma_tol,
            max_colors=args.colors,
        )
        if args.write_to_assets:
            out_path = ROOT / norm_rel
        else:
            out_path = Path(args.out_dir) / Path(norm_rel).name
        out_path.parent.mkdir(parents=True, exist_ok=True)
        processed.save(out_path, format="PNG")
        rep = validate_output_file(out_path, norm_rel, manifest)
        reports.append(rep)

    print("=" * 78)
    print(f"NANO BANANA SHEET PROCESSOR — input={src_path.name} ({args.cols}x{args.rows}, colors={args.colors})")
    print("=" * 78)
    for rep in reports:
        st = "PASS" if rep["ok"] else "FAIL"
        print(f"[{st}] {rep['target_rel']} -> {rep['staged_file']}")
        print(f"       Size      : {rep['size_actual']} vs {rep['size_expected']} ({'OK' if rep['size_ok'] else 'FAIL'})")
        print(f"       Edge Luma : {rep['edge_luma_status']}")
        print(f"       Magenta   : {rep['magenta_status']}")
        for iss in rep["issues"]:
            print(f"       -> ISSUE: {iss}")
    all_ok = all(r["ok"] for r in reports)
    print("=" * 78)
    print(f"PIPELINE VERDICT: {'PASS' if all_ok else 'FAIL'} ({sum(1 for r in reports if r['ok'])}/{len(reports)} passed)")

    if args.json_out:
        Path(args.json_out).write_text(json.dumps({
            "input": str(src_path),
            "grid": [args.cols, args.rows],
            "colors": args.colors,
            "all_ok": all_ok,
            "reports": reports,
        }, indent=2), encoding="utf-8")

    return 0 if all_ok else 1


if __name__ == "__main__":
    sys.exit(main())
