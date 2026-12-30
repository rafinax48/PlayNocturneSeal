#!/usr/bin/env python3
"""End-to-end Nano Banana sheet & battle_pose processing pipeline for Nocturne Seal.

Modes:
  --mode prop (default):
    Slices building prop/texture sheets against docs/asset_manifest.md, removes #FF00FF magenta
    with 2-pass despill, downscales Nearest, quantizes palette, and validates.
  --mode battle_pose:
    Processes 1 batch (8 cells -> 4x2 256x128 or 1x8 512x64) OR merges 2 batches x 8 cells
    (--input-a + --input-b -> 4x4 256x256 16-frame grid) into 64x64 cells with:
      - #FF00FF chroma-key removal + crevice despill (0 magenta residue)
      - Uniform nearest-neighbor scaling to target height (default 57 px, preserving crouch deltas)
      - Auto-aligned horizontal center (cx=32) and foot anchor (foot_y=61)
      - Crisp palette quantization (NO fake palette-replacement cheating so QA stays honest)
      - Automatic QA check via validate_asset_pr.validate_battle_pose_sheet()

SAFETY: Never overwrites locked files in assets/sprites/characters/ (outside battle_v2/) or npcs/.
"""
from __future__ import annotations

import argparse
import json
import statistics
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
    """Remove flat #FF00FF magenta background, narrow crevice magenta, and edge spill."""
    im = cell.convert("RGBA")
    w, h = im.size
    px = im.load()

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            dist = abs(255 - r) + g + abs(255 - b)
            is_hard_magenta = (r > 175 and b > 175 and g < 115)
            is_magenta_dom = (r > 135 and b > 135 and g < min(r, b) - 42)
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
                if r > 155 and b > 150 and g < min(r, b) - 34 and abs(r - b) < 65:
                    updates.append((x, y, (0, 0, 0, 0)))
                elif touches_alpha and r > g + 18 and b > g + 18:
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


def fit_battle_pose_cells(
    raw_cells: list[Image.Image],
    chroma_tol: int = 75,
    target_height: int = 57,
    foot_y: int = 61,
    max_colors: int = 40,
    allow_crouch_leap: bool = False,
    scale_ref: str = "upright",
) -> list[Image.Image]:
    """Process raw cells -> 64x64 battle_pose cells with centered torso & foot_y=60..61."""
    keyed_cells: list[Image.Image] = []
    bboxes: list[tuple[int, int, int, int] | None] = []
    raw_heights: list[int] = []

    for cell in raw_cells:
        keyed = remove_magenta_chroma_key(cell, tolerance=chroma_tol, despill=True)
        bbox = keyed.getbbox()
        keyed_cells.append(keyed)
        bboxes.append(bbox)
        if bbox:
            raw_heights.append(bbox[3] - bbox[1])

    h_min = validator.POSE_HEIGHT_MIN - (validator.POSE_HEIGHT_CROUCH_TOL if allow_crouch_leap else 0)
    h_max = validator.POSE_HEIGHT_MAX + (validator.POSE_HEIGHT_CROUCH_TOL if allow_crouch_leap else 0)
    max_raw_h = float(max(raw_heights)) if raw_heights else 64.0
    min_raw_h = float(min(raw_heights)) if raw_heights else 64.0
    med_raw_h = float(statistics.median(raw_heights)) if raw_heights else 64.0

    if scale_ref == "upright":
        base_scale = float(target_height) / max(1.0, max_raw_h)
    else:
        base_scale = float(target_height) / max(1.0, med_raw_h)

    min_est_h = int(round(min_raw_h * base_scale))

    out_cells: list[Image.Image] = []
    for keyed, bbox in zip(keyed_cells, bboxes):
        canvas = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        if not bbox:
            out_cells.append(canvas)
            continue
        cropped = keyed.crop(bbox)
        cw, ch = cropped.size

        if scale_ref == "upright":
            if allow_crouch_leap and max_raw_h > min_raw_h and min_est_h < h_min:
                # Preserve relative crouch depth monotonically across [h_min .. target_height]
                t = (float(ch) - min_raw_h) / (max_raw_h - min_raw_h)
                desired_h = int(round(h_min + t * float(target_height - h_min)))
                scale = desired_h / float(ch)
            else:
                est_h = int(round(ch * base_scale))
                clamped_h = max(h_min, min(target_height, est_h))
                scale = clamped_h / float(ch)
        else:
            est_h = int(round(ch * base_scale))
            if est_h < h_min or est_h > h_max:
                clamped_h = max(h_min, min(h_max, est_h))
                scale = clamped_h / float(ch)
            else:
                scale = base_scale

        # Prevent horizontal overflow past 62 px width inside 64x64 cell
        if cw * scale > 62.0:
            scale = 62.0 / float(cw)

        nw = max(1, int(round(cw * scale)))
        nh = max(1, int(round(ch * scale)))
        resized = cropped.resize((nw, nh), Image.Resampling.NEAREST)
        cleaned = remove_magenta_chroma_key(resized, tolerance=50, despill=True)

        cb = cleaned.getbbox()
        if cb:
            cleaned = cleaned.crop(cb)
            nw, nh = cleaned.size

        ox = (64 - nw) // 2
        oy = max(0, (foot_y + 1) - nh)
        canvas.paste(cleaned, (ox, oy), cleaned)
        quant = quantize_rgba_nearest(canvas, max_colors=max_colors)
        final_cell = scrub_residual_magenta_post_quant(quant)
        out_cells.append(final_cell)
    return out_cells


def stitch_cells_grid(cells: list[Image.Image], out_cols: int, out_rows: int, cell_size: int = 64) -> Image.Image:
    sheet = Image.new("RGBA", (out_cols * cell_size, out_rows * cell_size), (0, 0, 0, 0))
    for idx, cell in enumerate(cells[: out_cols * out_rows]):
        c = idx % out_cols
        r = idx // out_cols
        sheet.paste(cell, (c * cell_size, r * cell_size), cell)
    return sheet


def run_battle_pose_mode(args: argparse.Namespace) -> int:
    if not args.out:
        print("ERROR: --mode battle_pose requires --out <output_png_path>", file=sys.stderr)
        return 2

    out_path = Path(args.out)
    try:
        rel_out = validator.normalize_rel_path(str(out_path.resolve().relative_to(ROOT.resolve())))
        if validator.is_locked_character_path(rel_out):
            print(f"ERROR: Output '{rel_out}' berada di folder KARAKTER TERKUNCI — ditolak!", file=sys.stderr)
            return 2
    except ValueError:
        pass

    raw_cells: list[Image.Image] = []
    if args.input_a and args.input_b:
        for p_str in (args.input_a, args.input_b):
            p = Path(p_str)
            if not p.exists():
                print(f"ERROR: Input batch not found: {p}", file=sys.stderr)
                return 2
            with Image.open(p) as im:
                raw_cells.extend(slice_grid(im, args.cols, args.rows))
        out_cols, out_rows = (4, 4)
    elif args.input:
        p = Path(args.input)
        if not p.exists():
            print(f"ERROR: Input not found: {p}", file=sys.stderr)
            return 2
        with Image.open(p) as im:
            raw_cells = slice_grid(im, args.cols, args.rows)
        if args.out_grid == "1x8":
            out_cols, out_rows = (8, 1)
        elif args.out_grid == "1x6":
            out_cols, out_rows = (6, 1)
        elif args.out_grid == "4x3":
            out_cols, out_rows = (4, 3)
        elif args.out_grid == "4x4":
            out_cols, out_rows = (4, 4)
        else:
            out_cols, out_rows = (4, 2)
    else:
        print("ERROR: Specify --input <batch.png> OR --input-a <a.png> --input-b <b.png>", file=sys.stderr)
        return 2

    processed_cells = fit_battle_pose_cells(
        raw_cells,
        chroma_tol=args.chroma_tol,
        target_height=args.target_height,
        foot_y=args.foot_y,
        max_colors=args.colors,
        allow_crouch_leap=args.allow_crouch_leap,
        scale_ref=args.scale_ref,
    )
    sheet = stitch_cells_grid(processed_cells, out_cols, out_rows, cell_size=64)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, format="PNG")

    ref_path = Path(args.ref) if args.ref else validator.infer_default_ref_path(out_path)
    qa = validator.validate_battle_pose_sheet(
        out_path,
        ref_path=ref_path,
        allow_crouch_leap=args.allow_crouch_leap,
    )
    c = qa["checks"]
    print("=" * 78)
    print(f"BATTLE POSE PROCESSOR — out={out_path} ({out_cols}x{out_rows} = {out_cols*64}x{out_rows*64})")
    print("=" * 78)
    print(f"[{'PASS' if qa['ok'] else 'FAIL'}] {out_path.name}")
    print(f"       Palette Match   : {c.get('palette_status')} [ref={c.get('ref_file')}]")
    print(f"       Height (px)     : {c.get('height_min')}-{c.get('height_max')} px (allowed {c.get('height_range_allowed')}) -> {'OK' if c.get('height_ok') else 'FAIL'}")
    print(f"       Per-frame H     : {c.get('cell_heights')}")
    print(f"       Foot Anchor     : y={c.get('foot_y_min')}-{c.get('foot_y_max')} (allowed 60-61) -> {'OK' if c.get('foot_y_ok') else 'FAIL'}")
    print(f"       Per-frame foot_y: {c.get('cell_foot_ys')}")
    print(f"       Edge Luma       : {c.get('edge_luma_status')}")
    print(f"       Magenta Residue : {c.get('magenta_status')}")
    for iss in qa["issues"]:
        print(f"       -> ISSUE: {iss}")
    print("=" * 78)

    if args.json_out:
        Path(args.json_out).write_text(json.dumps(qa, indent=2), encoding="utf-8")
    return 0 if qa["ok"] else 1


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
    ap = argparse.ArgumentParser(description="Process Nano Banana sheets into Nocturne Seal assets or battle_pose grids.")
    ap.add_argument("--mode", choices=["prop", "battle_pose"], default="prop", help="Processing mode.")
    ap.add_argument("--input", default=None, help="Path to source PNG image/sheet.")
    ap.add_argument("--input-a", default=None, help="Batch A 8-cell PNG (for --mode battle_pose 2x8 -> 4x4 merge).")
    ap.add_argument("--input-b", default=None, help="Batch B 8-cell PNG (for --mode battle_pose 2x8 -> 4x4 merge).")
    ap.add_argument("--cols", type=int, default=4, help="Input grid columns (default: 4).")
    ap.add_argument("--rows", type=int, default=2, help="Input grid rows (default: 2).")
    ap.add_argument("--out", default=None, help="Output PNG path (for --mode battle_pose).")
    ap.add_argument("--out-grid", choices=["4x2", "1x8", "1x6", "4x3", "4x4"], default="4x2", help="Single-input output grid.")
    ap.add_argument("--ref", default=None, help="Reference MC sheet PNG for battle_pose QA.")
    ap.add_argument("--target-height", type=int, default=57, help="Target upright character height in px (default: 57).")
    ap.add_argument("--scale-ref", choices=["upright", "median"], default="upright", help="Scale reference across batch (default: upright).")
    ap.add_argument("--foot-y", type=int, default=61, help="Target bottom-most opaque pixel row in 64x64 cell (default: 61).")
    ap.add_argument("--allow-crouch-leap", action="store_true", help="Allow +/-2 px height tolerance (54-60 px).")
    ap.add_argument("--targets", nargs="+", default=None, help="Target manifest paths (prop mode).")
    ap.add_argument("--out-dir", default=None, help="Staging output folder (prop mode).")
    ap.add_argument("--write-to-assets", action="store_true", help="Write directly to repo assets/ paths (prop mode).")
    ap.add_argument("--chroma-tol", type=int, default=75, help="Magenta chroma-key tolerance (default: 75).")
    ap.add_argument("--colors", type=int, default=36, help="Max quantized palette colors (default: 36).")
    ap.add_argument("--json-out", default=None, help="Optional JSON summary output path.")
    args = ap.parse_args()

    if args.mode == "battle_pose":
        return run_battle_pose_mode(args)

    if not args.input or not args.targets:
        print("ERROR: prop mode requires --input and --targets.", file=sys.stderr)
        return 2
    if not args.write_to_assets and not args.out_dir:
        print("ERROR: Specify --out-dir <staging_dir> OR --write-to-assets.", file=sys.stderr)
        return 2

    manifest = validator.parse_manifest(validator.MANIFEST_PATH)
    src_path = Path(args.input)
    if not src_path.exists():
        print(f"ERROR: Input not found: {src_path}", file=sys.stderr)
        return 2

    with Image.open(src_path) as raw:
        cells = slice_grid(raw, args.cols, args.rows)

    if len(args.targets) > len(cells):
        print(f"ERROR: {len(args.targets)} targets > {len(cells)} sliced cells ({args.cols}x{args.rows}).", file=sys.stderr)
        return 2

    reports: list[dict[str, Any]] = []
    for idx, target_rel in enumerate(args.targets):
        norm_rel = validator.normalize_rel_path(target_rel)
        if validator.is_locked_character_path(norm_rel):
            print(f"ERROR: Target '{norm_rel}' berada di folder KARAKTER TERKUNCI — ditolak!", file=sys.stderr)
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
        out_path = (ROOT / norm_rel) if args.write_to_assets else (Path(args.out_dir) / Path(norm_rel).name)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        processed.save(out_path, format="PNG")
        reports.append(validate_output_file(out_path, norm_rel, manifest))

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
