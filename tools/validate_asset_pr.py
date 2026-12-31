#!/usr/bin/env python3
"""Validate Nano Banana replacement asset PRs and battle_v2 MC pose sheets.

Checks performed:
  1. Git scope guard & KARAKTER TERKUNCI lock:
     - `assets/sprites/npcs/` is 100% LOCKED (no add, modify, rename, or delete).
     - `assets/sprites/characters/` root & existing locked MC sheets are 100% LOCKED.
     - Whitelist exception: ONLY NEW files under `assets/sprites/characters/battle_v2/`
       (status Added / Untracked relative to base ref) are allowed.
     - In standard asset-PR mode, forbids .gd/.tscn/.tres/project.godot outside assets/ & docs/.
  2. Building manifest mode (`--mode manifest`, default):
     - Exact WxH match vs `docs/asset_manifest.md`, edge luma [45, 100] (HARD FAIL < 35), 0 magenta.
  3. Battle pose mode (`--mode battle_pose`, or auto-applied to `assets/sprites/characters/battle_v2/*.png`):
     - Valid 64x64 grid dimensions: 256x256 (4x4=16f), 256x192 (4x3=12f), 256x128 (4x2=8f batch), 512x64 (1x8=8f).
     - Palette consistency: >= 88.0% of opaque pixels within Euclidean RGB distance <= 28.0 of reference MC sheet.
     - Character visible height per cell: 56-58 px (tolerance +/-2 px -> 54-60 px with `--allow-crouch-leap`).
     - Foot anchor per cell: `foot_y` (bottom-most opaque row index) in 60-61.
     - Magenta residue: 0 pixels (alpha > 0, R > 180, B > 180, G < 110).
     - Edge luminance: Rec.709 boundary-pixel mean in [45.0, 100.0] (HARD FAIL < 35.0).
"""
from __future__ import annotations

import argparse
import json
import math
import re
import subprocess
import sys
from pathlib import Path
from typing import Any

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MANIFEST_PATH = ROOT / "docs" / "asset_manifest.md"

# KARAKTER TERKUNCI — locked by folder prefix, with strict NEW-ONLY whitelist for battle_v2/
LOCKED_CHARACTER_FOLDERS: tuple[str, ...] = (
    "assets/sprites/characters/",
    "assets/sprites/npcs/",
)
BATTLE_V2_WHITELIST_PREFIX = "assets/sprites/characters/battle_v2/"

DEFAULT_REF_MALE = ROOT / "assets" / "sprites" / "characters" / "mc_cowo_combat_sheet.png"
DEFAULT_REF_FEMALE = ROOT / "assets" / "sprites" / "characters" / "mc_cewe_combat_sheet.png"

VALID_BATTLE_POSE_SIZES: dict[tuple[int, int], tuple[int, int]] = {
    (256, 256): (4, 4),  # 16-frame signature skill grid
    (256, 192): (4, 3),  # 12-frame standard skill grid
    (256, 128): (4, 2),  # 8-frame half-batch (Batch A / Batch B)
    (512, 64): (8, 1),   # 8-frame horizontal strip
    (384, 64): (6, 1),   # 6-frame horizontal strip (basic shoot / cast)
}

VALID_WEAPON_OVERLAY_SIZES: dict[tuple[int, int], str] = {
    (256, 192): "4x4 (16f @ 64x48)",
    (176, 144): "4x4 (16f @ 44x36)",
    (704, 36): "1x16 (16f @ 44x36)",
    (528, 36): "1x12 (12f @ 44x36)",
}

EDGE_LUMA_MIN = 45.0
EDGE_LUMA_HARD_FAIL = 35.0
EDGE_LUMA_MAX = 100.0

MAGENTA_R_MIN = 180
MAGENTA_B_MIN = 180
MAGENTA_G_MAX = 110

PALETTE_MATCH_MIN_PCT = 88.0
PALETTE_RGB_MAX_DIST = 28.0
POSE_HEIGHT_MIN = 56
POSE_HEIGHT_MAX = 58
POSE_HEIGHT_CROUCH_TOL = 2
POSE_FOOT_Y_MIN = 60
POSE_FOOT_Y_MAX = 61


def normalize_rel_path(rel_path: str) -> str:
    rel = rel_path.replace("\\", "/").strip()
    while rel.startswith("./"):
        rel = rel[2:]
    return rel


def is_battle_v2_path(rel_path: str) -> bool:
    """Return True iff path is safely inside the whitelisted battle_v2/ subfolder."""
    fl = normalize_rel_path(rel_path).lower()
    if ".." in fl.split("/"):
        return False
    if not fl.startswith(BATTLE_V2_WHITELIST_PREFIX):
        return False
    return fl.endswith(".png") or fl.endswith(".png.import")


def is_locked_character_path(rel_path: str) -> bool:
    """Return True if path resides inside a locked character folder (outside battle_v2 whitelist)."""
    fl = normalize_rel_path(rel_path).lower()
    if is_battle_v2_path(fl):
        return False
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


def extract_reference_palette(ref_path: Path) -> list[tuple[int, int, int]]:
    with Image.open(ref_path) as im:
        rgba = im.convert("RGBA")
        w, h = rgba.size
        px = rgba.load()
        uniq: set[tuple[int, int, int]] = set()
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a > 128:
                    uniq.add((r, g, b))
    return sorted(uniq)


def infer_default_ref_path(img_path: Path) -> Path:
    name_l = img_path.name.lower()
    if "cewe" in name_l or "grace" in name_l or "female" in name_l:
        return DEFAULT_REF_FEMALE
    return DEFAULT_REF_MALE


def validate_battle_pose_sheet(
    img_path: Path,
    ref_path: Path | None = None,
    allow_crouch_leap: bool = False,
) -> dict[str, Any]:
    """Run strict Tahap 18B-0 battle_pose QA on a 64x64-cell MC pose sheet."""
    issues: list[str] = []
    if ref_path is None:
        ref_path = infer_default_ref_path(img_path)
    if not img_path.exists():
        return {
            "path": str(img_path),
            "mode": "battle_pose",
            "ok": False,
            "checks": {},
            "issues": [f"Berkas tidak ditemukan: {img_path}"],
        }
    if not ref_path.exists():
        return {
            "path": str(img_path),
            "mode": "battle_pose",
            "ok": False,
            "checks": {},
            "issues": [f"Referensi MC tidak ditemukan: {ref_path}"],
        }

    metrics = compute_sprite_metrics(img_path)
    w, h = metrics["width"], metrics["height"]
    dim_ok = (w, h) in VALID_BATTLE_POSE_SIZES
    if dim_ok:
        cols, rows = VALID_BATTLE_POSE_SIZES[(w, h)]
    else:
        cols = max(1, w // 64) if w >= 64 and w % 64 == 0 else 1
        rows = max(1, h // 64) if h >= 64 and h % 64 == 0 else 1
        issues.append(
            f"Ukuran {w}x{h} bukan grid battle_pose baku "
            f"(256x256=4x4, 256x192=4x3, 256x128=4x2, 512x64=1x8)"
        )

    if metrics["format"] != "PNG":
        issues.append(f"Format bukan PNG ({metrics['format']})")

    # Palette consistency check against reference MC sheet
    ref_pal = extract_reference_palette(ref_path)
    max_dist_sq = PALETTE_RGB_MAX_DIST * PALETTE_RGB_MAX_DIST
    color_dist_cache: dict[tuple[int, int, int], float] = {}

    with Image.open(img_path) as im:
        rgba = im.convert("RGBA")
        px = rgba.load()

        total_opaque = 0
        matched_opaque = 0
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a <= 128:
                    continue
                total_opaque += 1
                key = (r, g, b)
                d_sq = color_dist_cache.get(key)
                if d_sq is None:
                    best = 1e12
                    for cr, cg, cb in ref_pal:
                        dr = r - cr
                        dg = g - cg
                        db = b - cb
                        cand = dr * dr + dg * dg + db * db
                        if cand < best:
                            best = cand
                            if best <= max_dist_sq:
                                break
                    d_sq = best
                    color_dist_cache[key] = d_sq
                if d_sq <= max_dist_sq:
                    matched_opaque += 1

        palette_match_pct = round((100.0 * matched_opaque / total_opaque), 2) if total_opaque > 0 else 0.0
        palette_ok = (total_opaque > 0) and (palette_match_pct >= PALETTE_MATCH_MIN_PCT)
        if not palette_ok:
            issues.append(
                f"Konsistensi palet {palette_match_pct:.2f}% < {PALETTE_MATCH_MIN_PCT:.1f}% "
                f"(dalam jarak RGB <= {PALETTE_RGB_MAX_DIST:.0f} dari {ref_path.name})"
            )

        # Per-cell height & foot_y checks
        h_min_allowed = POSE_HEIGHT_MIN - (POSE_HEIGHT_CROUCH_TOL if allow_crouch_leap else 0)
        h_max_allowed = POSE_HEIGHT_MAX + (POSE_HEIGHT_CROUCH_TOL if allow_crouch_leap else 0)
        cw = w // cols
        ch = h // rows
        cell_heights: list[int] = []
        cell_foot_ys: list[int] = []
        bad_height_cells: list[str] = []
        bad_foot_cells: list[str] = []
        empty_cells: list[int] = []

        for r_i in range(rows):
            for c_i in range(cols):
                idx = r_i * cols + c_i
                cell = rgba.crop((c_i * cw, r_i * ch, (c_i + 1) * cw, (r_i + 1) * ch))
                cpx = cell.load()
                top_y = ch
                bot_y = -1
                for cy in range(ch):
                    for cx in range(cw):
                        if cpx[cx, cy][3] > 128:
                            if cy < top_y:
                                top_y = cy
                            if cy > bot_y:
                                bot_y = cy
                if bot_y < 0:
                    empty_cells.append(idx)
                    cell_heights.append(0)
                    cell_foot_ys.append(-1)
                    continue
                vis_h = bot_y - top_y + 1
                foot_y = bot_y
                cell_heights.append(vis_h)
                cell_foot_ys.append(foot_y)
                if vis_h < h_min_allowed or vis_h > h_max_allowed:
                    bad_height_cells.append(f"f{idx}:{vis_h}px")
                if foot_y < POSE_FOOT_Y_MIN or foot_y > POSE_FOOT_Y_MAX:
                    bad_foot_cells.append(f"f{idx}:y={foot_y}")

    if empty_cells:
        issues.append(f"Sel kosong terdeteksi pada frame: {empty_cells}")

    height_ok = (len(empty_cells) == 0) and (len(bad_height_cells) == 0)
    if bad_height_cells:
        issues.append(
            f"Tinggi figur di luar {h_min_allowed}-{h_max_allowed} px: {', '.join(bad_height_cells)}"
        )

    foot_ok = (len(empty_cells) == 0) and (len(bad_foot_cells) == 0)
    if bad_foot_cells:
        issues.append(
            f"Titik pijak foot_y di luar {POSE_FOOT_Y_MIN}-{POSE_FOOT_Y_MAX}: {', '.join(bad_foot_cells)}"
        )

    # Edge luminance check
    el = float(metrics["edge_luma"])
    if el < EDGE_LUMA_HARD_FAIL:
        el_ok = False
        el_status = f"{el:.1f} (GAGAL KERAS; hitam pekat < 35)"
        issues.append(f"GAGAL KERAS: luma tepi {el:.1f} < 35.0 (garis luar hitam pekat)")
    elif el < EDGE_LUMA_MIN or el > EDGE_LUMA_MAX:
        el_ok = False
        el_status = f"{el:.1f} (FAIL; target 45-100)"
        issues.append(f"Luma tepi {el:.1f} di luar rentang 45.0-100.0")
    else:
        el_ok = True
        el_status = f"{el:.1f} (PASS; target 45-100)"

    # Magenta residue check
    mag_cnt = int(metrics["magenta_px_count"])
    mag_ok = mag_cnt == 0
    if not mag_ok:
        issues.append(f"Sisa magenta terdeteksi: {mag_cnt} piksel (alpha>0, R>180, B>180, G<110)")

    valid_heights = [v for v in cell_heights if v > 0]
    valid_foots = [v for v in cell_foot_ys if v >= 0]
    checks = {
        "locked_character_folder": False,
        "format_png": metrics["format"] == "PNG",
        "grid": f"{cols}x{rows}",
        "size_actual": f"{w}x{h}",
        "size_ok": dim_ok,
        "ref_file": ref_path.name,
        "palette_match_pct": palette_match_pct,
        "palette_ok": palette_ok,
        "palette_status": f"{palette_match_pct:.2f}% ({'PASS' if palette_ok else 'FAIL'}; >=88% @ RGB<=28)",
        "height_range_allowed": f"{h_min_allowed}-{h_max_allowed} px",
        "height_min": min(valid_heights) if valid_heights else 0,
        "height_max": max(valid_heights) if valid_heights else 0,
        "cell_heights": cell_heights,
        "height_ok": height_ok,
        "foot_y_min": min(valid_foots) if valid_foots else -1,
        "foot_y_max": max(valid_foots) if valid_foots else -1,
        "cell_foot_ys": cell_foot_ys,
        "foot_y_ok": foot_ok,
        "magenta_px_count": mag_cnt,
        "magenta_ok": mag_ok,
        "magenta_status": "0 px (PASS)" if mag_ok else f"{mag_cnt} px (FAIL)",
        "edge_luma": el,
        "edge_luma_ok": el_ok,
        "edge_luma_status": el_status,
    }
    return {
        "path": str(img_path),
        "building": "mc_battle_v2",
        "branch": "feat/battle-gerakan-mc",
        "category": "Battle Pose (battle_v2)",
        "mode": "battle_pose",
        "ok": len(issues) == 0,
        "checks": checks,
        "issues": issues,
    }


def get_git_changed_entries(base_ref: str) -> list[tuple[str, str]]:
    """Return list of (status, rel_path) with actual content diffs (ignores 0-diff CRLF stat noise)."""
    entries: dict[str, str] = {}

    def _collect_diff(cmd: list[str]) -> None:
        res = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
        if res.returncode != 0:
            return
        for ln in res.stdout.splitlines():
            parts = ln.strip().split("\t")
            if len(parts) < 2:
                continue
            st = parts[0].strip()
            for p in parts[1:]:
                norm = normalize_rel_path(p)
                if norm:
                    entries[norm] = st

    _collect_diff(["git", "diff", "--name-status", f"{base_ref}...HEAD"])
    _collect_diff(["git", "diff", "--cached", "--name-status"])
    _collect_diff(["git", "diff", "--name-status"])

    res_u = subprocess.run(
        ["git", "ls-files", "--others", "--exclude-standard"],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if res_u.returncode == 0:
        for ln in res_u.stdout.splitlines():
            norm = normalize_rel_path(ln.strip())
            if norm and norm not in entries:
                entries[norm] = "??"

    return sorted((st, p) for p, st in entries.items())


def get_git_changed_files(base_ref: str) -> list[str]:
    return [p for _, p in get_git_changed_entries(base_ref)]


def check_git_scope(changed_entries: list[tuple[str, str]], base_ref: str) -> dict[str, Any]:
    locked_character_files: list[str] = []
    non_new_battle_v2: list[str] = []
    forbidden_code: list[str] = []
    outside_allowed: list[str] = []

    for st, f in changed_entries:
        norm = normalize_rel_path(f)
        fl = norm.lower()
        if is_locked_character_path(norm):
            locked_character_files.append(f"{st}:{norm}")
        elif is_battle_v2_path(norm):
            # Whitelist allows ONLY NEW files (Added or Untracked) relative to base_ref
            if st not in ("A", "??"):
                # Verify if file existed in base_ref; if so, reject overwrite/delete
                chk = subprocess.run(
                    ["git", "cat-file", "-e", f"{base_ref}:{norm}"],
                    cwd=ROOT,
                    capture_output=True,
                )
                if chk.returncode == 0:
                    non_new_battle_v2.append(f"{st}:{norm}")
        if fl.endswith(".gd") or fl.endswith(".tscn") or fl.endswith(".tres") or fl == "project.godot":
            forbidden_code.append(norm)
        if not (fl.startswith("assets/") or fl.startswith("docs/")):
            outside_allowed.append(norm)

    return {
        "ok": (
            len(locked_character_files) == 0
            and len(non_new_battle_v2) == 0
            and len(forbidden_code) == 0
            and len(outside_allowed) == 0
        ),
        "changed_count": len(changed_entries),
        "locked_character_files": locked_character_files,
        "non_new_battle_v2_files": non_new_battle_v2,
        "forbidden_code_files": forbidden_code,
        "outside_allowed_folders": outside_allowed,
    }


def is_battle_v2_weapon_path(rel_path: str) -> bool:
    fl = normalize_rel_path(rel_path).lower()
    return is_battle_v2_path(fl) and "_weapon_" in Path(fl).name


def validate_weapon_overlay_sheet(img_path: Path) -> dict[str, Any]:
    issues: list[str] = []
    if not img_path.exists():
        return {"path": str(img_path), "mode": "weapon_overlay", "ok": False, "checks": {}, "issues": [f"Berkas tidak ditemukan: {img_path}"]}
    metrics = compute_sprite_metrics(img_path)
    w, h = metrics["width"], metrics["height"]
    dim_ok = (w, h) in VALID_WEAPON_OVERLAY_SIZES
    if not dim_ok:
        issues.append(f"Ukuran overlay senjata {w}x{h} tidak cocok format baku (256x192, 176x144, 704x36, 528x36)")
    if metrics["format"] != "PNG":
        issues.append(f"Format bukan PNG ({metrics['format']})")

    el = float(metrics["edge_luma"])
    if el < EDGE_LUMA_HARD_FAIL:
        el_ok = False
        el_status = f"{el:.1f} (GAGAL KERAS; hitam pekat < 35)"
        issues.append(f"GAGAL KERAS: luma tepi {el:.1f} < 35.0")
    elif el < EDGE_LUMA_MIN or el > EDGE_LUMA_MAX:
        el_ok = False
        el_status = f"{el:.1f} (FAIL; target 45-100)"
        issues.append(f"Luma tepi {el:.1f} di luar rentang 45.0-100.0")
    else:
        el_ok = True
        el_status = f"{el:.1f} (PASS; target 45-100)"

    mag_cnt = int(metrics["magenta_px_count"])
    mag_ok = mag_cnt == 0
    if not mag_ok:
        issues.append(f"Sisa magenta terdeteksi: {mag_cnt} piksel")

    return {
        "path": str(img_path),
        "building": "mc_battle_v2",
        "branch": "feat/battle-gerakan-mc",
        "category": "Weapon Overlay (battle_v2)",
        "mode": "weapon_overlay",
        "ok": len(issues) == 0,
        "checks": {
            "locked_character_folder": False,
            "size_actual": f"{w}x{h}",
            "size_expected": VALID_WEAPON_OVERLAY_SIZES.get((w, h), "256x192 / 528x36"),
            "size_ok": dim_ok,
            "manifest_match": True,
            "edge_luma": el,
            "edge_luma_ok": el_ok,
            "edge_luma_status": el_status,
            "magenta_px_count": mag_cnt,
            "magenta_ok": mag_ok,
            "magenta_status": "0 px (PASS)" if mag_ok else f"{mag_cnt} px (FAIL)",
        },
        "issues": issues,
    }


def validate_file(
    rel_path: str,
    manifest: dict[str, dict[str, Any]],
    mode: str = "manifest",
    ref_path: Path | None = None,
    allow_crouch_leap: bool = False,
) -> dict[str, Any]:
    rel = normalize_rel_path(rel_path)
    full = Path(rel_path) if Path(rel_path).is_absolute() else (ROOT / rel)
    issues: list[str] = []
    checks: dict[str, Any] = {}

    # 0. Folder-based character lock (KARAKTER TERKUNCI, with battle_v2/ new-file whitelist)
    if not Path(rel_path).is_absolute() and is_locked_character_path(rel):
        checks["locked_character_folder"] = True
        checks["manifest_match"] = False
        checks["size_ok"] = False
        checks["edge_luma_ok"] = False
        checks["edge_luma_status"] = "REJECTED (KARAKTER TERKUNCI)"
        issues.append(
            "KARAKTER TERKUNCI: dilarang mengubah, menambah, atau menghapus berkas di folder "
            "assets/sprites/characters/ (di luar battle_v2/) atau assets/sprites/npcs/"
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

    # Route battle_v2 weapon overlays vs battle_pose sheets
    if is_battle_v2_weapon_path(rel):
        return validate_weapon_overlay_sheet(full)
    if mode == "battle_pose" or is_battle_v2_path(rel):
        return validate_battle_pose_sheet(full, ref_path=ref_path, allow_crouch_leap=allow_crouch_leap)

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

    # 3. Edge luminance [45, 100] with HARD FAIL < 35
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

    # 4. Magenta residue check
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
    ap = argparse.ArgumentParser(description="Validate Nocturne Seal Nano Banana asset PRs & battle_v2 poses.")
    ap.add_argument("--mode", choices=["manifest", "battle_pose"], default="manifest", help="Validation mode.")
    ap.add_argument("--base", default="HEAD", help="Git base ref for diff check (default: HEAD).")
    ap.add_argument("--files", nargs="*", default=None, help="Explicit asset PNG paths to validate.")
    ap.add_argument("--ref", default=None, help="Reference MC sheet PNG for --mode battle_pose.")
    ap.add_argument("--allow-crouch-leap", action="store_true", help="Allow +/-2 px height tolerance (54-60 px).")
    ap.add_argument("--skip-git-scope", action="store_true", help="Skip git folder/.gd/.tscn scope check.")
    ap.add_argument("--json-out", default=None, help="Optional path to save JSON report.")
    args = ap.parse_args()

    manifest = parse_manifest(MANIFEST_PATH) if MANIFEST_PATH.exists() else {}
    ref_path = Path(args.ref) if args.ref else None

    git_entries = get_git_changed_entries(args.base) if not args.skip_git_scope else []
    scope_res = (
        {
            "ok": True,
            "changed_count": 0,
            "locked_character_files": [],
            "non_new_battle_v2_files": [],
            "forbidden_code_files": [],
            "outside_allowed_folders": [],
        }
        if args.skip_git_scope
        else check_git_scope(git_entries, args.base)
    )

    if args.files is not None and len(args.files) > 0:
        target_pngs = [f if Path(f).is_absolute() else normalize_rel_path(f) for f in args.files]
    else:
        target_pngs = [
            f
            for _, f in git_entries
            if f.lower().startswith("assets/") and (f.lower().endswith(".png") or is_locked_character_path(f))
        ]

    results = [
        validate_file(p, manifest, mode=args.mode, ref_path=ref_path, allow_crouch_leap=args.allow_crouch_leap)
        for p in target_pngs
    ]

    all_assets_ok = all(r["ok"] for r in results) if results else True
    overall_ok = scope_res["ok"] and all_assets_ok

    print("=" * 78)
    print(f"NOCTURNE SEAL — ASSET PR VALIDATOR (mode={args.mode})")
    print("=" * 78)
    print(f"Manifest entries loaded : {len(manifest)}")
    print(f"Locked char folders     : {', '.join(LOCKED_CHARACTER_FOLDERS)}")
    print(f"Battle v2 whitelist     : {BATTLE_V2_WHITELIST_PREFIX} (NEW files only)")
    if not args.skip_git_scope:
        print(
            f"Git scope check ({args.base}) : {'PASS' if scope_res['ok'] else 'FAIL'} "
            f"(changed={scope_res['changed_count']}, locked_chars={len(scope_res['locked_character_files'])}, "
            f"non_new_v2={len(scope_res['non_new_battle_v2_files'])}, "
            f"forbidden .gd/.tscn={len(scope_res['forbidden_code_files'])}, "
            f"outside assets/docs={len(scope_res['outside_allowed_folders'])})"
        )
        if scope_res["locked_character_files"]:
            print("  [FAIL] KARAKTER TERKUNCI touched:", ", ".join(scope_res["locked_character_files"]))
        if scope_res["non_new_battle_v2_files"]:
            print("  [FAIL] battle_v2 existing file modified/deleted:", ", ".join(scope_res["non_new_battle_v2_files"]))
        if scope_res["forbidden_code_files"]:
            print("  [FAIL] Forbidden code/scene files modified:", ", ".join(scope_res["forbidden_code_files"]))
        if scope_res["outside_allowed_folders"]:
            print("  [FAIL] Files outside assets/ or docs/:", ", ".join(scope_res["outside_allowed_folders"]))
    print("-" * 78)

    if not results:
        print("No target PNG files to validate.")
    for r in results:
        c = r["checks"]
        status = "PASS" if r["ok"] else "FAIL"
        print(f"[{status}] {r['path']}  ({r['building']} | {r['category']} | {r['branch']})")
        if c.get("locked_character_folder"):
            print("       Folder Lock     : REJECTED (KARAKTER TERKUNCI)")
        elif r.get("mode") == "battle_pose":
            print(f"       Grid & Size     : {c.get('size_actual')} ({c.get('grid')}) -> {'OK' if c.get('size_ok') else 'FAIL'}")
            print(f"       Palette Match   : {c.get('palette_status')} [ref={c.get('ref_file')}]")
            print(f"       Height (px)     : {c.get('height_min')}-{c.get('height_max')} px (allowed {c.get('height_range_allowed')}) -> {'OK' if c.get('height_ok') else 'FAIL'}")
            print(f"       Foot Anchor     : y={c.get('foot_y_min')}-{c.get('foot_y_max')} (allowed 60-61) -> {'OK' if c.get('foot_y_ok') else 'FAIL'}")
            print(f"       Edge Luma       : {c.get('edge_luma_status')}")
            print(f"       Magenta Residue : {c.get('magenta_status')}")
        else:
            print(f"       Manifest & Size : {c.get('size_actual')} vs {c.get('size_expected')} -> {'OK' if c.get('size_ok') and c.get('manifest_match') else 'FAIL'}")
            print(f"       Edge Luma       : {c.get('edge_luma_status')}")
            print(f"       Magenta Residue : {c.get('magenta_status')}")
        for iss in r["issues"]:
            print(f"       -> ISSUE: {iss}")
    print("=" * 78)
    print(f"OVERALL VERDICT: {'PASS' if overall_ok else 'FAIL'} ({sum(1 for r in results if r['ok'])}/{len(results)} assets passed)")

    payload = {
        "mode": args.mode,
        "manifest_count": len(manifest),
        "locked_character_folders": list(LOCKED_CHARACTER_FOLDERS),
        "battle_v2_whitelist": BATTLE_V2_WHITELIST_PREFIX,
        "git_scope": scope_res,
        "results": results,
        "overall_ok": overall_ok,
    }
    if args.json_out:
        Path(args.json_out).write_text(json.dumps(payload, indent=2), encoding="utf-8")

    return 0 if overall_ok else 1


if __name__ == "__main__":
    sys.exit(main())
