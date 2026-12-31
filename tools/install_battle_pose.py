#!/usr/bin/env python3
"""
Nocturne Seal — Plug-and-Play Battle Pose Installer & Readiness QA Auditor (Tahap 18C-2d)

Purpose:
  1. `--audit-readiness`: Verifies that ALL 6 weapons have their BasicAttackAnimData .tres,
     battle_v2 weapon overlay PNG, and BasicAttack3D registration wired so dropping in new
     Nano Banana pose sheets (R & L) activates them immediately with ZERO GDScript edits.
  2. `--weapon <id> --mc <male|female> --input-r <raw> [--input-l <raw>] [--dry-run]`:
     Processes raw NB sheets (4x2 -> 1x8 or 3x2 -> 1x6), enforces strict 57px / foot_y=61 /
     palette / 0-magenta QA via `process_nano_banana_sheet.py` & `validate_asset_pr.py`,
     and renders an 8px hand-anchor coordinate grid for immediate anchor calibration.
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
V2_DIR = ROOT / "assets" / "sprites" / "characters" / "battle_v2"
CHARS_DIR = ROOT / "assets" / "sprites" / "characters"
BASIC_ATTACK_SCRIPT = ROOT / "weapons" / "basic_attack_3d.gd"

WEAPON_SPECS: dict[str, dict] = {
    "katana_iaido": {
        "display": "Moonshadow Iaido (Katana)",
        "tres": "data/basic_attacks/katana_iaido_basic.tres",
        "overlay": "assets/sprites/characters/battle_v2/mc_cowo_weapon_katana.png",
        "pose_id": "pose_basic_katana_combo",
        "grid": "1x8",
        "in_cols": 4,
        "in_rows": 2,
        "frames": 8,
        "size": (512, 64),
    },
    "ofuda_barrage": {
        "display": "Ofuda Barrage (Pistol)",
        "tres": "data/basic_attacks/ofuda_barrage_basic.tres",
        "overlay": "assets/sprites/characters/battle_v2/mc_cowo_weapon_pistol.png",
        "pose_id": "pose_basic_shoot",
        "grid": "1x6",
        "in_cols": 3,
        "in_rows": 2,
        "frames": 6,
        "size": (384, 64),
    },
    "royal_sword": {
        "display": "Nocturne Greatsword (Pedang Besi)",
        "tres": "data/basic_attacks/nocturne_greatsword_basic.tres",
        "overlay": "assets/sprites/characters/battle_v2/mc_cowo_weapon_greatsword.png",
        "pose_id": "pose_basic_heavy_cleave",
        "grid": "1x8",
        "in_cols": 4,
        "in_rows": 2,
        "frames": 8,
        "size": (512, 64),
    },
    "eclipse_slash": {
        "display": "Eclipse Slash (Sabit)",
        "tres": "data/basic_attacks/eclipse_slash_basic.tres",
        "overlay": "assets/sprites/characters/battle_v2/mc_cowo_weapon_scythe.png",
        "pose_id": "pose_basic_scythe_sweep",
        "grid": "1x8",
        "in_cols": 4,
        "in_rows": 2,
        "frames": 8,
        "size": (512, 64),
    },
    "spirit_lanterns": {
        "display": "Spirit Lanterns (Tongkat Lentera)",
        "tres": "data/basic_attacks/spirit_lanterns_basic.tres",
        "overlay": "assets/sprites/characters/battle_v2/mc_cowo_weapon_lantern.png",
        "pose_id": "pose_basic_staff_swing",
        "grid": "1x6",
        "in_cols": 3,
        "in_rows": 2,
        "frames": 6,
        "size": (384, 64),
    },
    "astral_grimoire": {
        "display": "Astral Grimoire (Buku Sihir)",
        "tres": "data/basic_attacks/astral_grimoire_basic.tres",
        "overlay": "assets/sprites/characters/battle_v2/mc_cowo_weapon_grimoire.png",
        "pose_id": "pose_basic_book_cast",
        "grid": "1x6",
        "in_cols": 3,
        "in_rows": 2,
        "frames": 6,
        "size": (384, 64),
    },
}


def audit_readiness(json_out: Path | None = None) -> int:
    ba_text = BASIC_ATTACK_SCRIPT.read_text(encoding="utf-8")
    print("=" * 86)
    print("NOCTURNE SEAL — BATTLE POSE DROP-IN READINESS AUDIT (6 WEAPONS x GAVIN & GRACE)")
    print("=" * 86)

    rows = []
    all_infra_ok = True
    for wid, sp in WEAPON_SPECS.items():
        tres_path = ROOT / sp["tres"]
        ov_path = ROOT / sp["overlay"]
        tres_ok = tres_path.exists()
        ov_ok = ov_path.exists()
        reg_ok = f'&"{wid}": "res://{sp["tres"]}"' in ba_text

        pose_id_ok = False
        grid_ok = False
        grace_safe = False
        if tres_ok:
            t_txt = tres_path.read_text(encoding="utf-8")
            pose_id_ok = f'pose_id = &"{sp["pose_id"]}"' in t_txt
            grid_ok = f'grid_cols = {sp["frames"]}' in t_txt and f'frame_count = {sp["frames"]}' in t_txt
            grace_safe = 'require_pose_sheet_for_female = true' in t_txt

        m_r = V2_DIR / f'mc_cowo_{sp["pose_id"]}.png'
        m_l = V2_DIR / f'mc_cowo_{sp["pose_id"]}_left.png'
        f_r = V2_DIR / f'mc_cewe_{sp["pose_id"]}.png'
        f_l = V2_DIR / f'mc_cewe_{sp["pose_id"]}_left.png'

        infra_ok = tres_ok and ov_ok and reg_ok and pose_id_ok and grid_ok and grace_safe
        if not infra_ok:
            all_infra_ok = False

        gavin_pose = "R+L DONE" if (m_r.exists() and m_l.exists()) else ("R ONLY" if m_r.exists() else "FALLBACK")
        grace_pose = "R+L DONE" if (f_r.exists() and f_l.exists()) else "SAFE FALLBACK"

        rows.append({
            "weapon_id": wid,
            "display": sp["display"],
            "pose_id": sp["pose_id"],
            "grid": sp["grid"],
            "tres_ok": tres_ok,
            "overlay_ok": ov_ok,
            "registered_ok": reg_ok,
            "pose_id_ok": pose_id_ok,
            "grid_ok": grid_ok,
            "grace_safe_gate": grace_safe,
            "zero_code_dropin_ready": infra_ok,
            "gavin_pose_status": gavin_pose,
            "grace_pose_status": grace_pose,
        })
        print(
            f"[{'READY' if infra_ok else 'FAIL '}] {wid:<16} | grid={sp['grid']} | "
            f"tres={int(tres_ok)} ov={int(ov_ok)} reg={int(reg_ok)} gateF={int(grace_safe)} | "
            f"Gavin={gavin_pose:<8} | Grace={grace_pose}"
        )

    print("=" * 86)
    print(f"ZERO-CODE DROP-IN INFRASTRUCTURE: {'PASS (6/6 READY)' if all_infra_ok else 'FAIL'}")
    if json_out:
        json_out.parent.mkdir(parents=True, exist_ok=True)
        json_out.write_text(json.dumps({"all_infra_ok": all_infra_ok, "weapons": rows}, indent=2), encoding="utf-8")
        print(f"JSON SAVED: {json_out}")
    return 0 if all_infra_ok else 1


def render_anchor_grid(sheet_path: Path, out_grid_png: Path, frames: int, label: str) -> None:
    im = Image.open(sheet_path).convert("RGBA")
    sc = 3
    cw, ch = 64 * sc, 64 * sc
    canvas = Image.new("RGB", (frames * cw, ch), (20, 24, 34))
    d = ImageDraw.Draw(canvas)
    for f in range(frames):
        cell = im.crop((f * 64, 0, (f + 1) * 64, 64)).resize((cw, ch), Image.NEAREST)
        bg = Image.new("RGBA", (cw, ch), (24, 28, 42, 255))
        bg.alpha_composite(cell)
        ox = f * cw
        canvas.paste(bg.convert("RGB"), (ox, 0))
        for g in range(0, 64, 8):
            col = (90, 120, 170) if g % 16 == 0 else (46, 56, 78)
            d.line([(ox + g * sc, 0), (ox + g * sc, ch)], fill=col)
            d.line([(ox, g * sc), (ox + cw, g * sc)], fill=col)
        d.text((ox + 4, 2), f"{label} f{f}", fill=(255, 220, 120))
    out_grid_png.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out_grid_png)
    print(f"ANCHOR GRID SAVED: {out_grid_png}")


def process_one(
    weapon_id: str,
    mc: str,
    direction: str,
    raw_input: Path,
    dry_run_dir: Path | None,
) -> int:
    sp = WEAPON_SPECS[weapon_id]
    prefix = "mc_cowo" if mc == "male" else "mc_cewe"
    ref_png = CHARS_DIR / f"{prefix}_combat_sheet.png"
    suffix = "_left" if direction == "left" else ""
    filename = f"{prefix}_{sp['pose_id']}{suffix}.png"
    out_path = (dry_run_dir / filename) if dry_run_dir else (V2_DIR / filename)
    out_path.parent.mkdir(parents=True, exist_ok=True)

    proc_cmd = [
        sys.executable,
        str(ROOT / "tools" / "process_nano_banana_sheet.py"),
        "--mode", "battle_pose",
        "--input", str(raw_input),
        "--cols", str(sp["in_cols"]),
        "--rows", str(sp["in_rows"]),
        "--out", str(out_path),
        "--out-grid", sp["grid"],
        "--ref", str(ref_png),
        "--target-height", "57",
        "--scale-ref", "upright",
        "--foot-y", "61",
        "--allow-crouch-leap",
    ]
    r1 = subprocess.run(proc_cmd, cwd=str(ROOT))
    if r1.returncode != 0:
        return r1.returncode

    val_cmd = [
        sys.executable,
        str(ROOT / "tools" / "validate_asset_pr.py"),
        "--mode", "battle_pose",
        "--ref", str(ref_png),
        "--skip-git",
        "--allow-crouch-leap",
        "--files", str(out_path),
    ]
    r2 = subprocess.run(val_cmd, cwd=str(ROOT))
    if dry_run_dir:
        render_anchor_grid(out_path, dry_run_dir / f"grid_{filename}", sp["frames"], f"{mc[0].upper()}-{direction[0].upper()}")
    return r2.returncode


def main() -> int:
    ap = argparse.ArgumentParser(description="Battle pose installer & readiness QA auditor.")
    ap.add_argument("--audit-readiness", action="store_true", help="Audit all 6 weapons for zero-code drop-in readiness.")
    ap.add_argument("--json-out", type=Path, default=None, help="Optional JSON output path for audit.")
    ap.add_argument("--weapon", choices=sorted(WEAPON_SPECS.keys()), help="Weapon ID to process.")
    ap.add_argument("--mc", choices=["male", "female"], default="male", help="MC gender.")
    ap.add_argument("--input-r", type=Path, default=None, help="Raw NB right-facing sheet.")
    ap.add_argument("--input-l", type=Path, default=None, help="Raw NB left-facing sheet.")
    ap.add_argument("--dry-run-dir", type=Path, default=None, help="Output to staging folder instead of assets/battle_v2/.")
    args = ap.parse_args()

    if args.audit_readiness:
        return audit_readiness(args.json_out)

    if not args.weapon or (not args.input_r and not args.input_l):
        ap.error("Specify --audit-readiness OR --weapon with --input-r / --input-l.")

    rc = 0
    if args.input_r:
        rc |= process_one(args.weapon, args.mc, "right", args.input_r, args.dry_run_dir)
    if args.input_l:
        rc |= process_one(args.weapon, args.mc, "left", args.input_l, args.dry_run_dir)
    return rc


if __name__ == "__main__":
    raise SystemExit(main())
