#!/usr/bin/env python3
"""Validate Nano Banana replacement asset PRs against docs/asset_manifest.md.

Checks performed:
  1. Git scope guard: forbids any modified/added .gd or .tscn files (and anything outside assets/ & docs/).
  2. Manifest match: every validated PNG must exist in docs/asset_manifest.md with exact WxH dimensions.
  3. Sprite edge luminance: mean Rec.709 luminance of transparent-boundary edge pixels must be in [60, 100].
     (Opaque textures without alpha cutout are reported as N/A - opaque texture.)
  4. Height proportion vs Kuroha: for NPC sprites (assets/sprites/npcs/*.png), compares frame-0 visible
     bounding-box height against Kuroha reference frame-0 height (57 px in 64x64 cell), requiring ratio in [0.90, 1.08]
     and single-frame width ratio <= 1.45x Kuroha (34 px).

Usage:
  python tools/validate_asset_pr.py --base feat/rombak-12-bangunan
  python tools/validate_asset_pr.py --files assets/sprites/npcs/merchant_pip.png assets/buildings/props/prop_tavern_bar_kegs.png
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path
from typing import Any

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MANIFEST_PATH = ROOT / "docs" / "asset_manifest.md"
KUROHA_PATH = ROOT / "assets" / "sprites" / "characters" / "kuroha_sheet.png"

EDGE_LUMA_MIN = 60.0
EDGE_LUMA_MAX = 100.0
KUROHA_HEIGHT_RATIO_MIN = 0.90
KUROHA_HEIGHT_RATIO_MAX = 1.08
KUROHA_WIDTH_RATIO_MAX = 1.45


def parse_manifest(manifest_path: Path) -> dict[str, dict[str, Any]]:
    if not manifest_path.exists():
        raise FileNotFoundError(f"Manifest not found: {manifest_path}")
    text = manifest_path.read_text(encoding="utf-8")
    row_re = re.compile(
        r"^\|\s*(\d+)\s*\|\s*`([^`]+)`\s*\|\s*`(\d+)x(\d+)`\s*\|\s*`([^`]+)`\s*\|\s*([^|]+?)\s*\|\s*\*\*(P\d)\*\*\s*\|\s*`([^`]+)`\s*\|$",
        re.MULTILINE,
    )
    entries: dict[str, dict[str, Any]] = {}
    for m in row_re.finditer(text):
        rel = m.group(2).replace("\\", "/")
        entries[rel] = {
            "no": int(m.group(1)),
            "path": rel,
            "width": int(m.group(3)),
            "height": int(m.group(4)),
            "building": m.group(5).strip(),
            "category": m.group(6).strip(),
            "priority": m.group(7).strip(),
            "branch": m.group(8).strip(),
        }
    if not entries:
        raise ValueError(f"No manifest entries parsed from {manifest_path}")
    return entries


def get_kuroha_reference() -> tuple[int, int]:
    """Return Kuroha frame-0 visible (width, height) in pixels from 64x64 cell."""
    with Image.open(KUROHA_PATH) as im:
        frame = im.convert("RGBA").crop((0, 0, 64, 64))
        bbox = frame.getbbox()
        if not bbox:
            raise ValueError("Kuroha reference frame 0 is empty")
        return (bbox[2] - bbox[0], bbox[3] - bbox[1])


def compute_sprite_metrics(img_path: Path, is_npc: bool) -> dict[str, Any]:
    with Image.open(img_path) as im:
        fmt = im.format or ""
        rgba = im.convert("RGBA")
        w, h = rgba.size

        # For 2-frame horizontal NPC sheets (128x64 -> two 64x64 cells), analyze frame 0 for single-character proportion
        if is_npc and w == 128 and h == 64:
            frame = rgba.crop((0, 0, 64, 64))
        else:
            frame = rgba

        fw, fh = frame.size
        bbox = frame.getbbox()
        bw = (bbox[2] - bbox[0]) if bbox else 0
        bh = (bbox[3] - bbox[1]) if bbox else 0

        px = frame.load()
        transparent_count = 0
        edge_lumas: list[float] = []
        for y in range(fh):
            for x in range(fw):
                r, g, b, a = px[x, y]
                if a <= 128:
                    transparent_count += 1
                    continue
                is_edge = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= fw or ny >= fh or px[nx, ny][3] <= 128:
                        is_edge = True
                        break
                if is_edge:
                    edge_lumas.append(0.2126 * r + 0.7152 * g + 0.0722 * b)

        has_transparency = transparent_count > 0
        mean_edge_luma = (sum(edge_lumas) / len(edge_lumas)) if edge_lumas else 0.0
        return {
            "format": fmt,
            "width": w,
            "height": h,
            "frame_w": fw,
            "frame_h": fh,
            "bbox_w": bw,
            "bbox_h": bh,
            "has_transparency": has_transparency,
            "edge_luma": round(mean_edge_luma, 1),
            "edge_px_count": len(edge_lumas),
        }


def get_git_changed_files(base_ref: str) -> list[str]:
    changed: set[str] = set()
    # Committed diff vs base_ref (if base_ref resolves)
    res = subprocess.run(
        ["git", "diff", "--name-only", f"{base_ref}...HEAD"],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if res.returncode == 0:
        for ln in res.stdout.splitlines():
            ln = ln.strip().replace("\\", "/")
            if ln:
                changed.add(ln)
    # Unstaged + staged working tree changes
    res_wt = subprocess.run(
        ["git", "status", "--porcelain"],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if res_wt.returncode == 0:
        for ln in res_wt.stdout.splitlines():
            if len(ln) >= 4:
                path_part = ln[3:].strip().replace("\\", "/")
                if " -> " in path_part:
                    path_part = path_part.split(" -> ", 1)[1].strip()
                if path_part:
                    changed.add(path_part)
    return sorted(changed)


def check_git_scope(changed_files: list[str]) -> dict[str, Any]:
    forbidden_code: list[str] = []
    outside_allowed: list[str] = []
    for f in changed_files:
        fl = f.lower()
        if fl.endswith(".gd") or fl.endswith(".tscn") or fl.endswith(".tres") or fl == "project.godot":
            forbidden_code.append(f)
        if not (fl.startswith("assets/") or fl.startswith("docs/")):
            outside_allowed.append(f)
    return {
        "ok": len(forbidden_code) == 0 and len(outside_allowed) == 0,
        "changed_count": len(changed_files),
        "forbidden_code_files": forbidden_code,
        "outside_allowed_folders": outside_allowed,
    }


def validate_file(
    rel_path: str,
    manifest: dict[str, dict[str, Any]],
    kuroha_ref: tuple[int, int],
) -> dict[str, Any]:
    rel = rel_path.replace("\\", "/")
    if rel.startswith("./"):
        rel = rel[2:]
    full = ROOT / rel
    issues: list[str] = []
    checks: dict[str, Any] = {}

    # 1. Existence & manifest membership
    in_manifest = rel in manifest
    checks["manifest_match"] = in_manifest
    if not in_manifest:
        issues.append("Berkas tidak terdaftar di docs/asset_manifest.md")
    if not full.exists():
        issues.append("Berkas tidak ditemukan di disk")
        return {
            "path": rel,
            "ok": False,
            "checks": checks,
            "issues": issues,
        }

    entry = manifest.get(rel)
    is_npc = rel.startswith("assets/sprites/npcs/")
    is_texture = rel.startswith("assets/buildings/textures/")
    metrics = compute_sprite_metrics(full, is_npc=is_npc)
    checks["format_png"] = metrics["format"] == "PNG"
    if metrics["format"] != "PNG":
        issues.append(f"Format bukan PNG ({metrics['format']})")

    # 2. Exact dimension match
    if entry is not None:
        exp_w, exp_h = entry["width"], entry["height"]
        dim_ok = (metrics["width"] == exp_w and metrics["height"] == exp_h)
        checks["size_actual"] = f"{metrics['width']}x{metrics['height']}"
        checks["size_expected"] = f"{exp_w}x{exp_h}"
        checks["size_ok"] = dim_ok
        if not dim_ok:
            issues.append(f"Ukuran {metrics['width']}x{metrics['height']} != manifest {exp_w}x{exp_h}")
    else:
        checks["size_actual"] = f"{metrics['width']}x{metrics['height']}"
        checks["size_expected"] = "N/A"
        checks["size_ok"] = False

    # 3. Sprite edge luminance [60, 100] (applies to sprites/props with transparency; opaque textures marked N/A)
    if is_texture and not metrics["has_transparency"]:
        checks["edge_luma"] = metrics["edge_luma"]
        checks["edge_luma_status"] = "N/A (tekstur opak)"
        checks["edge_luma_ok"] = True
    else:
        el = metrics["edge_luma"]
        el_ok = EDGE_LUMA_MIN <= el <= EDGE_LUMA_MAX
        checks["edge_luma"] = el
        checks["edge_luma_status"] = f"{el:.1f} ({'PASS' if el_ok else 'FAIL; target 60-100'})"
        checks["edge_luma_ok"] = el_ok
        if not el_ok:
            issues.append(f"Luma tepi sprite {el:.1f} di luar rentang 60.0-100.0")

    # 4. Proportion vs Kuroha (NPC sprites)
    kw, kh = kuroha_ref
    if is_npc:
        h_ratio = metrics["bbox_h"] / float(kh)
        w_ratio = metrics["bbox_w"] / float(kw)
        h_ok = KUROHA_HEIGHT_RATIO_MIN <= h_ratio <= KUROHA_HEIGHT_RATIO_MAX
        w_ok = w_ratio <= KUROHA_WIDTH_RATIO_MAX
        prop_ok = h_ok and w_ok
        checks["kuroha_height_ratio"] = round(h_ratio, 3)
        checks["kuroha_width_ratio"] = round(w_ratio, 3)
        checks["kuroha_bbox"] = f"{metrics['bbox_w']}x{metrics['bbox_h']} vs Kuroha {kw}x{kh}"
        checks["kuroha_prop_ok"] = prop_ok
        if not h_ok:
            issues.append(
                f"Rasio tinggi NPC {h_ratio:.2f}x ({metrics['bbox_h']}/{kh} px) di luar 0.90x-1.08x Kuroha"
            )
        if not w_ok:
            issues.append(
                f"Rasio lebar NPC {w_ratio:.2f}x ({metrics['bbox_w']}/{kw} px) melebihi batas 1.45x Kuroha"
            )
    else:
        checks["kuroha_prop_ok"] = True
        checks["kuroha_bbox"] = "N/A (non-NPC)"

    return {
        "path": rel,
        "building": entry["building"] if entry else "unknown",
        "branch": entry["branch"] if entry else "unknown",
        "category": entry["category"] if entry else ("Sprite NPC" if is_npc else "Prop/Tekstur"),
        "ok": len(issues) == 0,
        "checks": checks,
        "issues": issues,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Validate Nocturne Seal Nano Banana asset PRs.")
    ap.add_argument("--base", default="HEAD", help="Git base ref for diff check (default: HEAD).")
    ap.add_argument("--files", nargs="*", default=None, help="Explicit asset PNG paths to validate.")
    ap.add_argument("--skip-git-scope", action="store_true", help="Skip git folder/.gd/.tscn scope check.")
    ap.add_argument("--json-out", default=None, help="Optional path to save JSON report.")
    args = ap.parse_args()

    manifest = parse_manifest(MANIFEST_PATH)
    kuroha_ref = get_kuroha_reference()

    git_changed = get_git_changed_files(args.base) if not args.skip_git_scope else []
    scope_res = (
        {"ok": True, "changed_count": 0, "forbidden_code_files": [], "outside_allowed_folders": []}
        if args.skip_git_scope
        else check_git_scope(git_changed)
    )

    if args.files is not None and len(args.files) > 0:
        target_pngs = [f.replace("\\", "/") for f in args.files]
    else:
        target_pngs = [f for f in git_changed if f.lower().startswith("assets/") and f.lower().endswith(".png")]

    results = [validate_file(p, manifest, kuroha_ref) for p in target_pngs]

    all_assets_ok = all(r["ok"] for r in results) if results else True
    overall_ok = scope_res["ok"] and all_assets_ok

    print("=" * 78)
    print("NOCTURNE SEAL — ASSET PR VALIDATOR (docs/asset_manifest.md)")
    print("=" * 78)
    print(f"Manifest entries loaded : {len(manifest)}")
    print(f"Kuroha frame-0 ref      : {kuroha_ref[0]}x{kuroha_ref[1]} px (in 64x64 cell)")
    if not args.skip_git_scope:
        print(
            f"Git scope check ({args.base}) : {'PASS' if scope_res['ok'] else 'FAIL'} "
            f"(changed={scope_res['changed_count']}, forbidden .gd/.tscn={len(scope_res['forbidden_code_files'])}, "
            f"outside assets/docs={len(scope_res['outside_allowed_folders'])})"
        )
        if scope_res["forbidden_code_files"]:
            print("  [FAIL] Forbidden code/scene files modified:", ", ".join(scope_res["forbidden_code_files"]))
        if scope_res["outside_allowed_folders"]:
            print("  [FAIL] Files outside assets/ or docs/:", ", ".join(scope_res["outside_allowed_folders"]))
    print("-" * 78)

    if not results:
        print("No target PNG files to validate (pass --files <path...> or stage/commit PNG changes under assets/).")
    for r in results:
        c = r["checks"]
        status = "PASS" if r["ok"] else "FAIL"
        print(f"[{status}] {r['path']}  ({r['building']} | {r['category']} | {r['branch']})")
        print(f"       Manifest & Size : {c.get('size_actual')} vs {c.get('size_expected')} -> {'OK' if c.get('size_ok') and c.get('manifest_match') else 'FAIL'}")
        print(f"       Edge Luma       : {c.get('edge_luma_status')}")
        print(f"       Kuroha Prop     : {c.get('kuroha_bbox')} -> {'OK' if c.get('kuroha_prop_ok') else 'FAIL'}")
        for iss in r["issues"]:
            print(f"       -> ISSUE: {iss}")
    print("=" * 78)
    print(f"OVERALL VERDICT: {'PASS' if overall_ok else 'FAIL'} ({sum(1 for r in results if r['ok'])}/{len(results)} assets passed)")

    payload = {
        "manifest_count": len(manifest),
        "kuroha_ref_bbox": list(kuroha_ref),
        "git_scope": scope_res,
        "results": results,
        "overall_ok": overall_ok,
    }
    if args.json_out:
        Path(args.json_out).write_text(json.dumps(payload, indent=2), encoding="utf-8")

    return 0 if overall_ok else 1


if __name__ == "__main__":
    sys.exit(main())
