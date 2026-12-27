"""Build Tahap 13A Combined Audit Contact Sheets & Quantitative Image/NPC Metrics (READ-ONLY).

Outputs in Artifact Directory:
- audit_12_exteriors_contact_sheet.png (4x3 grid of all 12 exteriors, identical camera/distance)
- audit_12_interiors_contact_sheet.png (4x3 grid of all 12 interiors)
- audit_12_npcs_comparison.png (MC Grace/Gavin + all active building NPCs aligned on ground line at 3x zoom w/ bbox stats)
- scratch/audit_12_computed_metrics.json (luminance stats + outlier flags + NPC pixel/outline metrics)
"""

from pathlib import Path
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH_DIR = ART_DIR / "scratch"
SHOTS_DIR = SCRATCH_DIR / "audit_shots"
TELEMETRY_PATH = SCRATCH_DIR / "audit_12_telemetry.json"

BUILDINGS = [
    ("tavern", "The Moonlit Tankard"),
    ("blacksmith", "Blacksmith Forge"),
    ("noble_manor", "Noble Manor House"),
    ("guild_hall", "Adventurer's Guild Hall"),
    ("library", "Royal Library"),
    ("market_hall", "Night Market Hall"),
    ("cottage_sw", "Pondok Botani Nona"),
    ("house_sw", "Rumah Pengrajin Mira"),
    ("armory", "Royal Armory"),
    ("apothecary", "Alchemist Apothecary"),
    ("house_se", "Rumah Ksatria Sir Rowan"),
    ("cottage_se", "Toko Roti Malam Ottilie"),
]

# Active locked character sprites (MC + 13 building NPCs from current pack)
NPCS = [
    ("Grace MC (REF)", "assets/sprites/characters/mc_cewe_sheet.png", "Terkunci", (0, 0, 64, 64)),
    ("Gavin MC", "assets/sprites/characters/mc_cowo_sheet.png", "Terkunci", (0, 0, 64, 64)),
    ("Aldric (Guild)", "assets/sprites/npcs/guildmaster.png", "Terkunci", (0, 0, 64, 64)),
    ("Nona (Botani)", "assets/sprites/npcs/botanist_nona.png", "Terkunci", (0, 0, 64, 64)),
    ("Mira (Kerajinan)", "assets/sprites/npcs/artisan_mira.png", "Terkunci", (0, 0, 64, 64)),
    ("Seraphina (Armory)", "assets/sprites/npcs/weapon_merchant.png", "Terkunci", (0, 0, 64, 64)),
    ("Vespera (Apoth.)", "assets/sprites/npcs/alchemist.png", "Terkunci", (0, 0, 64, 64)),
    ("Sir Rowan (Knight)", "assets/sprites/npcs/royal_guard.png", "Terkunci", (0, 0, 64, 64)),
    ("Ottilie (Bakery)", "assets/sprites/npcs/baker_girl.png", "Terkunci", (0, 0, 64, 64)),
    ("Pip (Market)", "assets/sprites/npcs/market_merchant.png", "Terkunci", (0, 0, 64, 64)),
    ("Aurel (Library)", "assets/sprites/npcs/librarian_boy.png", "Terkunci", (0, 0, 64, 64)),
    ("Valerian (Manor)", "assets/sprites/npcs/noble_elder.png", "Terkunci", (0, 0, 64, 64)),
    ("Borin (Blacksmith)", "assets/sprites/npcs/blacksmith.png", "Terkunci", (0, 0, 64, 64)),
    ("Brenna (Tavern)", "assets/sprites/npcs/tavern_cashier.png", "Terkunci", (0, 0, 64, 64)),
    ("Hana (Tavern)", "assets/sprites/npcs/tavern_server.png", "Terkunci", (0, 0, 64, 64)),
]


def load_font(size: int, bold: bool = False):
    candidates = (
        ["C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"]
        if bold
        else ["C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"]
    )
    for c in candidates:
        p = Path(c)
        if p.exists():
            return ImageFont.truetype(str(p), size)
    return ImageFont.load_default()


def compute_luma_stats(img_path: Path) -> dict:
    im = Image.open(img_path).convert("RGB")
    arr = np.asarray(im, dtype=np.float32)
    # Exclude top/bottom HUD strips (y=0..82 and y=665..720) for accurate scene brightness!
    scene = arr[85:660, :, :]
    luma = 0.2126 * scene[:, :, 0] + 0.7152 * scene[:, :, 1] + 0.0722 * scene[:, :, 2]
    # Also measure center building focus window (middle 50% width, y=120..560)
    h, w, _ = arr.shape
    center = arr[120:560, w // 4 : (3 * w) // 4, :]
    c_luma = 0.2126 * center[:, :, 0] + 0.7152 * center[:, :, 1] + 0.0722 * center[:, :, 2]
    return {
        "mean_luma": round(float(luma.mean()), 2),
        "center_luma": round(float(c_luma.mean()), 2),
        "p10": round(float(np.percentile(luma, 10)), 1),
        "p90": round(float(np.percentile(luma, 90)), 1),
        "dark_pct": round(float((luma < 20.0).mean() * 100.0), 1),
        "bright_pct": round(float((luma > 210.0).mean() * 100.0), 1),
    }


def flag_outliers(stats_map: dict[str, dict], key: str = "mean_luma") -> tuple[float, float]:
    vals = np.array([v[key] for v in stats_map.values()], dtype=np.float32)
    mean = float(vals.mean())
    std = float(vals.std())
    for bid, st in stats_map.items():
        z = (st[key] - mean) / max(1e-5, std)
        st["z_score"] = round(z, 2)
        if z >= 1.25:
            st["flag"] = "TERLALU TERANG (pencilan)"
        elif z <= -1.25:
            st["flag"] = "TERLALU GELAP (pencilan)"
        else:
            st["flag"] = "Normal"
    return round(mean, 2), round(std, 2)


def build_contact_sheet(prefix: str, title: str, out_name: str, stats_map: dict, telemetry: dict) -> None:
    cols, rows = 4, 3
    tw, th = 480, 270
    pad = 16
    hdr = 30
    top_bar = 54
    W = cols * tw + (cols + 1) * pad
    H = top_bar + rows * (th + hdr) + (rows + 1) * pad

    sheet = Image.new("RGB", (W, H), (22, 22, 26))
    d = ImageDraw.Draw(sheet)
    f_t = load_font(22, True)
    f_h = load_font(13, True)
    f_sm = load_font(12)

    d.rectangle([0, 0, W, top_bar], fill=(32, 32, 38))
    d.text((pad, 14), title, fill=(240, 232, 214), font=f_t)

    b_tel = telemetry.get("buildings", {})
    for idx, (bid, label) in enumerate(BUILDINGS):
        c = idx % cols
        r = idx // cols
        ox = pad + c * (tw + pad)
        oy = top_bar + pad + r * (th + hdr + pad)

        shot_p = SHOTS_DIR / f"{prefix}_{bid}.png"
        if shot_p.exists():
            im = Image.open(shot_p).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
            sheet.paste(im, (ox, oy + hdr))

        st = stats_map[bid]
        bt = b_tel.get(bid, {})
        flag = st["flag"]
        bar_col = (120, 48, 42) if "TERANG" in flag else ((48, 56, 98) if "GELAP" in flag else (42, 42, 50))
        d.rectangle([ox, oy, ox + tw, oy + hdr], fill=bar_col)
        d.rectangle([ox - 1, oy - 1, ox + tw, oy + hdr + th], outline=(98, 96, 108), width=1)

        d.text((ox + 8, oy + 6), f"{idx + 1:02d}. {bid} ({label})", fill=(244, 238, 224), font=f_h)
        if prefix == "ext":
            meta_txt = f"Luma {st['mean_luma']:.1f} | L:{bt.get('ext_omnilights', 0)}"
        else:
            meta_txt = f"Luma {st['mean_luma']:.1f} | {bt.get('int_avg_fps', 0)}fps | DC:{bt.get('int_draw_calls', 0)}"
        bb = d.textbbox((0, 0), meta_txt, font=f_sm)
        d.text((ox + tw - (bb[2] - bb[0]) - 8, oy + 7), meta_txt, fill=(230, 212, 168), font=f_sm)

    out_path = ART_DIR / out_name
    sheet.save(out_path, "PNG")
    print(f"Saved contact sheet: {out_path} ({W}x{H})")


def analyze_npcs() -> list[dict]:
    results = []
    # Reference MC (mc_cewe_sheet.png)
    ref_im = Image.open(ROOT / NPCS[0][1]).convert("RGBA").crop(NPCS[0][3])
    rb = ref_im.getbbox()
    k_w, k_h = rb[2] - rb[0], rb[3] - rb[1]

    for name, rel_path, origin, crop_box in NPCS:
        im = Image.open(ROOT / rel_path).convert("RGBA").crop(crop_box)
        arr = np.asarray(im)
        alpha = arr[:, :, 3]
        ys, xs = np.where(alpha > 20)
        x0, x1 = int(xs.min()), int(xs.max()) + 1
        y0, y1 = int(ys.min()), int(ys.max()) + 1
        bw, bh = x1 - x0, y1 - y0
        world_h = round((bh / 64.0) * 1.68, 2)
        world_w = round((bw / 64.0) * 1.68, 2)

        # Measure opaque perimeter darkness (outline style check: pure black vs colored soft outline)
        rgb = arr[:, :, :3].astype(np.float32)
        luma = 0.2126 * rgb[:, :, 0] + 0.7152 * rgb[:, :, 1] + 0.0722 * rgb[:, :, 2]
        opaque = alpha > 128
        # Edge pixels: opaque pixels adjacent to transparent
        padded = np.pad(opaque, 1, mode="constant", constant_values=False)
        is_edge = opaque & ~(padded[:-2, 1:-1] & padded[2:, 1:-1] & padded[1:-1, :-2] & padded[1:-1, 2:])
        edge_luma = float(luma[is_edge].mean()) if is_edge.any() else 0.0
        pure_black_edge_pct = float((luma[is_edge] < 18.0).mean() * 100.0) if is_edge.any() else 0.0
        fill_density = float(opaque[y0:y1, x0:x1].mean() * 100.0)

        h_ratio = round(bh / k_h, 2)
        w_ratio = round(bw / k_w, 2)
        notes = []
        if name != "Grace MC (REF)":
            if h_ratio > 1.07:
                notes.append("Terlalu tinggi")
            elif h_ratio < 0.90:
                notes.append("Lebih pendek")
            if w_ratio > 1.22:
                notes.append("Terlalu lebar")
            if pure_black_edge_pct > 35.0:
                notes.append("Garis luar hitam pekat")
            elif origin == "Skrip PIL":
                notes.append("Gaya piksel blok PIL (bukan cat halus)")
        results.append({
            "name": name,
            "path": rel_path,
            "origin": origin,
            "bbox": [x0, y0, x1, y1],
            "px_w": bw,
            "px_h": bh,
            "foot_y": y1 - 1,
            "world_h_m": world_h,
            "world_w_m": world_w,
            "h_ratio_vs_mc": h_ratio,
            "w_ratio_vs_mc": w_ratio,
            "edge_mean_luma": round(edge_luma, 1),
            "black_edge_pct": round(pure_black_edge_pct, 1),
            "fill_pct": round(fill_density, 1),
            "flag": "; ".join(notes) if notes else "Selaras",
        })

    # Build visual NPC comparison sheet (MC + 13 building NPCs in 3 rows of 5 at 3x zoom)
    cols, rows = 5, 3
    cw, ch = 204, 248
    pad = 12
    top_h = 48
    W = cols * cw + (cols + 1) * pad
    H = top_h + rows * ch + (rows + 1) * pad
    sheet = Image.new("RGB", (W, H), (28, 27, 31))
    d = ImageDraw.Draw(sheet)
    f_t = load_font(20, True)
    f_h = load_font(12, True)
    f_sm = load_font(11)
    d.rectangle([0, 0, W, top_h], fill=(38, 36, 44))
    d.text((pad, 12), "Audit Karakter Aktif (Terkunci) - Perbandingan Skala 1:1 (MC vs 13 NPC Bangunan, Zoom 3x)", fill=(240, 232, 214), font=f_t)

    for i, rinfo in enumerate(results):
        c = i % cols
        r = i // cols
        ox = pad + c * (cw + pad)
        oy = top_h + pad + r * (ch + pad)
        bg_c = (46, 54, 48) if i == 0 else ((56, 46, 42) if rinfo["origin"] == "Skrip PIL" else (44, 44, 52))
        d.rectangle([ox, oy, ox + cw, oy + ch], fill=bg_c, outline=(104, 98, 112), width=1)
        im = Image.open(ROOT / rinfo["path"]).convert("RGBA").crop((0, 0, 64, 64))
        big = im.resize((192, 192), Image.Resampling.NEAREST)
        gy = oy + 22 + 61 * 3
        d.line([(ox + 6, gy), (ox + cw - 6, gy)], fill=(198, 162, 82), width=1)
        sheet.paste(big, (ox + 6, oy + 22), big)
        d.text((ox + 8, oy + 5), rinfo["name"], fill=(246, 238, 224), font=f_h)
        d.text((ox + 8, oy + 214), f"{rinfo['px_w']}x{rinfo['px_h']}px ({rinfo['world_h_m']}m) | {rinfo['origin']}", fill=(214, 204, 186), font=f_sm)
        tag_col = (242, 162, 118) if rinfo["flag"] != "Selaras" else (144, 218, 164)
        d.text((ox + 8, oy + 230), rinfo["flag"][:32], fill=tag_col, font=f_sm)

    out_npc = ART_DIR / "audit_12_npcs_comparison.png"
    sheet.save(out_npc, "PNG")
    print(f"Saved NPC comparison sheet: {out_npc}")
    return results


def main() -> None:
    telemetry = json.loads(TELEMETRY_PATH.read_text(encoding="utf-8"))
    ext_stats = {bid: compute_luma_stats(SHOTS_DIR / f"ext_{bid}.png") for bid, _ in BUILDINGS}
    int_stats = {bid: compute_luma_stats(SHOTS_DIR / f"int_{bid}.png") for bid, _ in BUILDINGS}
    ext_mean, ext_std = flag_outliers(ext_stats)
    int_mean, int_std = flag_outliers(int_stats)

    build_contact_sheet(
        "ext",
        f"TAHAP 13A AUDIT CONTACT SHEET - 12 EKSTERIOR (Kamera & Jarak Seragam, Malam | Mean Luma={ext_mean}, SD={ext_std})",
        "audit_12_exteriors_contact_sheet.png",
        ext_stats,
        telemetry,
    )
    build_contact_sheet(
        "int",
        f"TAHAP 13A AUDIT CONTACT SHEET - 12 INTERIOR (Mean Luma={int_mean}, SD={int_std})",
        "audit_12_interiors_contact_sheet.png",
        int_stats,
        telemetry,
    )
    npc_metrics = analyze_npcs()

    out_metrics = {
        "ext_luma_summary": {"mean": ext_mean, "std": ext_std, "by_building": ext_stats},
        "int_luma_summary": {"mean": int_mean, "std": int_std, "by_building": int_stats},
        "npcs": npc_metrics,
    }
    (SCRATCH_DIR / "audit_12_computed_metrics.json").write_text(json.dumps(out_metrics, indent=2), encoding="utf-8")
    print(f"Ext luma mean={ext_mean} std={ext_std} | Int luma mean={int_mean} std={int_std}")


if __name__ == "__main__":
    main()
