#!/usr/bin/env python3
"""Validate Nano Banana replacement asset PRs against docs/asset_manifest.md.

Checks performed:
  1. Git scope guard & KARAKTER TERKUNCI lock:
     - Forbids ANY modified, added, renamed, or deleted file inside locked character folders:
       `assets/sprites/characters/` and `assets/sprites/npcs/` (locked by folder prefix).
     - Forbids any modified/added/deleted .gd, .tscn, .tres, or project.godot files.
     - Forbids changes outside `assets/` and `docs/`.
  2. Manifest match: every validated PNG must exist in `docs/asset_manifest.md` with exact WxH dimensions.
  3. Prop/decal edge luminance: for transparent non-character assets (props/signs/decals),
     mean Rec.709 luminance of transparent-boundary edge pixels must be in [45, 100],
     with HARD FAIL below 35 (pure black outlines).
     (Opaque textures without alpha cutout are reported as N/A - opaque texture.)
  4. Magenta residue check: ANY pixel with alpha > 0 and color near #FF00FF
     (R > 180, B > 180, G < 110) is an automatic FAIL.

Note: NPC sprite proportion/luma/size checks have been removed because all character
folders (`assets/sprites/characters/` and `assets/sprites/npcs/`) are locked.

Usage:
  python tools/validate_asset_pr.py --base feat/rombak-12-bangunan
  python tools/validate_asset_pr.py --files assets/buildings/props/prop_market_spice_baskets.png assets/buildings/textures/roof_tavern_cedar_shingle.png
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

# KARAKTER TERKUNCI — locked by folder prefix (resistant to future filename changes)
LOCKED_CHARACTER_FOLDERS: tuple[str, ...] = (
    "assets/sprites/characters/",
    "assets/sprites/npcs/",
)

EDGE_LUMA_MIN = 45.0
EDGE_LUMA_HARD_FAIL = 35.0
EDGE_LUMA_MAX = 100.0

MAGENTA_R_MIN = 180
MAGENTA_B_MIN = 180
MAGENTA_G_MAX = 110


def normalize_rel_path(rel_path: str) -> str:
    rel = rel_path.replace("\\", "/").strip()
    while rel.startswith("./"):
        rel = rel[2:]
    return rel


def is_locked_character_path(rel_path: str) -> bool:
    """Return True if path resides inside any locked character folder."""
    fl = normalize_rel_path(rel_path).lower()
    for folder in LOCKED_CHARACTER_FOLDERS:
        if fl.startswith(folder) or fl == folder.rstrip("/"):
            return True
    return False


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
        rel = normalize_rel_path(m.group(2))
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


def compute_sprite_metrics(img_path: Path) -> dict[str, Any]:
    with Image.open(img_path) as im:
        fmt = im.format or ""
        rgba = im.convert("RGBA")
        w, h = rgba.size

        bbox = rgba.getbbox()
        bw = (bbox[2] - bbox[0]) if bbox else 0
        bh = (bbox[3] - bbox[1]) if bbox else 0

        px = rgba.load()
        transparent_count = 0
        edge_lumas: list[float] = []
        magenta_px_count = 0
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a > 0 and r > MAGENTA_R_MIN and b > MAGENTA_B_MIN and g < MAGENTA_G_MAX:
                    magenta_px_count += 1
                if a <= 128:
                    transparent_count += 1
                    continue
                is_edge = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if nx < 0 or ny < 0 or nx >= w or ny >= h or px[nx, ny][3] <= 128:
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
            "bbox_w": bw,
            "bbox_h": bh,
            "has_transparency": has_transparency,
            "edge_luma": round(mean_edge_luma, 1),
            "edge_px_count": len(edge_lumas),
            "magenta_px_count": magenta_px_count,
        }


def get_git_changed_files(base_ref: str) -> list[str]:
    changed: set[str] = set()
    # Committed diff vs base_ref (include added, modified, deleted, renamed — both src & dst)
    res = subprocess.run(
        ["git", "diff", "--name-status", f"{base_ref}...HEAD"],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if res.returncode == 0:
        for ln in res.stdout.splitlines():
            parts = ln.strip().split("\t")
            if len(parts) >= 2:
                for p in parts[1:]:
                    norm = normalize_rel_path(p)
                    if norm:
                        changed.add(norm)
    # Unstaged + staged + untracked working tree changes
    res_wt = subprocess.run(
        ["git", "status", "--porcelain"],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if res_wt.returncode == 0:
        for ln in res_wt.stdout.splitlines():
            if len(ln) >= 4:
                path_part = ln[3:].strip()
                if " -> " in path_part:
                    src, dst = path_part.split(" -> ", 1)
                    changed.add(normalize_rel_path(src.strip('"')))
                    changed.add(normalize_rel_path(dst.strip('"')))
                else:
                    norm = normalize_rel_path(path_part.strip('"'))
                    if norm:
                        changed.add(norm)
    return sorted(changed)


def check_git_scope(changed_files: list[str]) -> dict[str, Any]:
    locked_character_files: list[str] = []
    forbidden_code: list[str] = []
    outside_allowed: list[str] = []
    for f in changed_files:
        norm = normalize_rel_path(f)
        fl = norm.lower()
        if is_locked_character_path(norm):
            locked_character_files.append(norm)
        if fl.endswith(".gd") or fl.endswith(".tscn") or fl.endswith(".tres") or fl == "project.godot":
            forbidden_code.append(norm)
        if not (fl.startswith("assets/") or fl.startswith("docs/")):
            outside_allowed.append(norm)
    return {
        "ok": len(locked_character_files) == 0 and len(forbidden_code) == 0 and len(outside_allowed) == 0,
        "changed_count": len(changed_files),
        "locked_character_files": locked_character_files,
        "forbidden_code_files": forbidden_code,
        "outside_allowed_folders": outside_allowed,
    }


def validate_file(
    rel_path: str,
    manifest: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    rel = normalize_rel_path(rel_path)
    full = ROOT / rel
    issues: list[str] = []
    checks: dict[str, Any] = {}

    # 0. Folder-based character lock (KARAKTER TERKUNCI)
    if is_locked_character_path(rel):
        checks["locked_character_folder"] = True
        checks["manifest_match"] = False
        checks["size_ok"] = False
        checks["edge_luma_ok"] = False
        checks["edge_luma_status"] = "REJECTED (KARAKTER TERKUNCI)"
        issues.append(
            "KARAKTER TERKUNCI: dilarang mengubah, menambah, atau menghapus berkas di folder "
            "assets/sprites/characters/ atau assets/sprites/npcs/"
        )
        return {
            "path": rel,
            "building": "locked_characters",
            "branch": "LOCKED",
            "category": "KARAKTER TERKUNCI",
            "ok": False,
            "checks": checks,
            "issues": issues,
        }

    checks["locked_character_folder"] = False

    # 1. Existence & manifest membership
    in_manifest = rel in manifest
    checks["manifest_match"] = in_manifest
    if not in_manifest:
        issues.append("Berkas tidak terdaftar di docs/asset_manifest.md")
    if not full.exists():
        issues.append("Berkas tidak ditemukan di disk")
        return {
            "path": rel,
            "building": "unknown",
            "branch": "unknown",
            "category": "Prop/Tekstur",
            "ok": False,
            "checks": checks,
            "issues": issues,
        }

    entry = manifest.get(rel)
    is_texture = rel.startswith("assets/buildings/textures/")
    metrics = compute_sprite_metrics(full)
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

    # 3. Edge luminance [45, 100] with HARD FAIL < 35 (opaque textures marked N/A; emissive flame layers enforce >= 45 without upper dark-outline cap)
    is_emissive_flame = Path(rel).name.startswith("flame_")
    if is_texture and not metrics["has_transparency"]:
        checks["edge_luma"] = metrics["edge_luma"]
        checks["edge_luma_status"] = "N/A (tekstur opak)"
        checks["edge_luma_ok"] = True
    elif is_emissive_flame:
        el = metrics["edge_luma"]
        if el < EDGE_LUMA_HARD_FAIL:
            el_ok = False
            checks["edge_luma_status"] = f"{el:.1f} (GAGAL KERAS; hitam pekat < 35)"
            issues.append(f"GAGAL KERAS: luma tepi api {el:.1f} < 35.0")
        elif el < EDGE_LUMA_MIN:
            el_ok = False
            checks["edge_luma_status"] = f"{el:.1f} (FAIL; api emisif >= 45)"
            issues.append(f"Luma tepi api emisif {el:.1f} < 45.0")
        else:
            el_ok = True
            checks["edge_luma_status"] = f"{el:.1f} (PASS; api emisif >= 45)"
        checks["edge_luma"] = el
        checks["edge_luma_ok"] = el_ok
    else:
        el = metrics["edge_luma"]
        if el < EDGE_LUMA_HARD_FAIL:
            el_ok = False
            checks["edge_luma_status"] = f"{el:.1f} (GAGAL KERAS; hitam pekat < 35)"
            issues.append(f"GAGAL KERAS: luma tepi aset {el:.1f} < 35.0 (garis luar hitam pekat)")
        elif el < EDGE_LUMA_MIN or el > EDGE_LUMA_MAX:
            el_ok = False
            checks["edge_luma_status"] = f"{el:.1f} (FAIL; target 45-100)"
            issues.append(f"Luma tepi aset {el:.1f} di luar rentang 45.0-100.0")
        else:
            el_ok = True
            checks["edge_luma_status"] = f"{el:.1f} (PASS; target 45-100)"
        checks["edge_luma"] = el
        checks["edge_luma_ok"] = el_ok

    # 4. Magenta residue check (alpha > 0 and R > 180, B > 180, G < 110 => FAIL)
    mag_cnt = int(metrics["magenta_px_count"])
    mag_ok = mag_cnt == 0
    checks["magenta_px_count"] = mag_cnt
    checks["magenta_ok"] = mag_ok
    checks["magenta_status"] = "0 px (PASS)" if mag_ok else f"{mag_cnt} px (FAIL; R>180,B>180,G<110)"
    if not mag_ok:
        issues.append(f"Sisa magenta terdeteksi: {mag_cnt} piksel (alpha>0, R>180, B>180, G<110)")

    return {
        "path": rel,
        "building": entry["building"] if entry else "unknown",
        "branch": entry["branch"] if entry else "unknown",
        "category": entry["category"] if entry else "Prop/Tekstur",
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

    git_changed = get_git_changed_files(args.base) if not args.skip_git_scope else []
    scope_res = (
        {
            "ok": True,
            "changed_count": 0,
            "locked_character_files": [],
            "forbidden_code_files": [],
            "outside_allowed_folders": [],
        }
        if args.skip_git_scope
        else check_git_scope(git_changed)
    )

    if args.files is not None and len(args.files) > 0:
        target_pngs = [normalize_rel_path(f) for f in args.files]
    else:
        target_pngs = [
            f
            for f in git_changed
            if f.lower().startswith("assets/") and (f.lower().endswith(".png") or is_locked_character_path(f))
        ]

    results = [validate_file(p, manifest) for p in target_pngs]

    all_assets_ok = all(r["ok"] for r in results) if results else True
    overall_ok = scope_res["ok"] and all_assets_ok

    print("=" * 78)
    print("NOCTURNE SEAL — ASSET PR VALIDATOR (docs/asset_manifest.md)")
    print("=" * 78)
    print(f"Manifest entries loaded : {len(manifest)}")
    print(f"Locked char folders     : {', '.join(LOCKED_CHARACTER_FOLDERS)}")
    if not args.skip_git_scope:
        print(
            f"Git scope check ({args.base}) : {'PASS' if scope_res['ok'] else 'FAIL'} "
            f"(changed={scope_res['changed_count']}, locked_chars={len(scope_res['locked_character_files'])}, "
            f"forbidden .gd/.tscn={len(scope_res['forbidden_code_files'])}, "
            f"outside assets/docs={len(scope_res['outside_allowed_folders'])})"
        )
        if scope_res["locked_character_files"]:
            print("  [FAIL] KARAKTER TERKUNCI touched:", ", ".join(scope_res["locked_character_files"]))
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
        if c.get("locked_character_folder"):
            print("       Folder Lock     : REJECTED (KARAKTER TERKUNCI)")
        else:
            print(f"       Manifest & Size : {c.get('size_actual')} vs {c.get('size_expected')} -> {'OK' if c.get('size_ok') and c.get('manifest_match') else 'FAIL'}")
            print(f"       Edge Luma       : {c.get('edge_luma_status')}")
            print(f"       Magenta Residue : {c.get('magenta_status')}")
        for iss in r["issues"]:
            print(f"       -> ISSUE: {iss}")
    print("=" * 78)
    print(f"OVERALL VERDICT: {'PASS' if overall_ok else 'FAIL'} ({sum(1 for r in results if r['ok'])}/{len(results)} assets passed)")

    payload = {
        "manifest_count": len(manifest),
        "locked_character_folders": list(LOCKED_CHARACTER_FOLDERS),
        "git_scope": scope_res,
        "results": results,
        "overall_ok": overall_ok,
    }
    if args.json_out:
        Path(args.json_out).write_text(json.dumps(payload, indent=2), encoding="utf-8")

    return 0 if overall_ok else 1


if __name__ == "__main__":
    sys.exit(main())
