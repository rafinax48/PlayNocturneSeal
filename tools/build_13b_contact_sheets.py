"""Compute Tahap 13B luminance stats (frame + center facade) and build 13B contact sheets."""
from pathlib import Path
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH_DIR = ART_DIR / "scratch"
SHOTS_DIR = SCRATCH_DIR / "audit_13b_shots"
TEL_PATH = SCRATCH_DIR / "audit_13b_telemetry.json"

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
    ("cottage_se", "Toko Roti Malam Otto"),
]

# Tahap 13A baseline mean & SD for comparison
BASE_13A = {
    "ext_frame": (44.77, 7.58),
    "ext_center": (50.31, 10.63),
    "int_frame": (38.39, 8.18),
}


def load_font(size: int, bold: bool = False):
    cands = (
        ["C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"]
        if bold
        else ["C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"]
    )
    for c in cands:
        p = Path(c)
        if p.exists():
            return ImageFont.truetype(str(p), size)
    return ImageFont.load_default()


def measure_shot(path: Path) -> dict:
    arr = np.asarray(Image.open(path).convert("RGB"), dtype=np.float32)
    sc = arr[85:660, :, :]
    luma = 0.2126 * sc[:, :, 0] + 0.7152 * sc[:, :, 1] + 0.0722 * sc[:, :, 2]
    h, w, _ = arr.shape
    ct = arr[120:560, w // 4 : (3 * w) // 4, :]
    cl = 0.2126 * ct[:, :, 0] + 0.7152 * ct[:, :, 1] + 0.0722 * ct[:, :, 2]
    return {
        "mean_luma": round(float(luma.mean()), 2),
        "center_luma": round(float(cl.mean()), 2),
        "dark_pct": round(float((luma < 20.0).mean() * 100.0), 1),
        "bright_pct": round(float((luma > 210.0).mean() * 100.0), 1),
    }


def analyze(prefix: str, key: str, base_tuple: tuple[float, float], ignore_id: str = "") -> tuple[dict, float, float]:
    res = {bid: measure_shot(SHOTS_DIR / f"{prefix}_{bid}.png") for bid, _ in BUILDINGS}
    used = [v[key] for bid, v in res.items() if bid != ignore_id]
    mean = float(np.mean(used))
    std = float(np.std(used))
    b_mean, b_std = base_tuple
    for bid, st in res.items():
        z_new = (st[key] - mean) / max(1e-5, std)
        z_13a = (st[key] - b_mean) / max(1e-5, b_std)
        st["z_new"] = round(z_new, 2)
        st["z_vs_13a"] = round(z_13a, 2)
        if abs(z_new) >= 1.25:
            st["flag"] = "TERANG" if z_new > 0 else "GELAP"
        elif abs(z_new) >= 1.0:
            st["flag"] = "Batas"
        else:
            st["flag"] = "OK"
    return res, round(mean, 2), round(std, 2)


def build_sheet(prefix: str, title: str, out_name: str, stats_map: dict, key: str, telemetry: dict) -> None:
    cols, rows = 4, 3
    tw, th = 480, 270
    pad, hdr, top_bar = 16, 30, 54
    W = cols * tw + (cols + 1) * pad
    H = top_bar + rows * (th + hdr) + (rows + 1) * pad
    sheet = Image.new("RGB", (W, H), (22, 22, 26))
    d = ImageDraw.Draw(sheet)
    f_t, f_h, f_sm = load_font(21, True), load_font(13, True), load_font(12)
    d.rectangle([0, 0, W, top_bar], fill=(32, 32, 38))
    d.text((pad, 14), title, fill=(240, 232, 214), font=f_t)

    b_tel = telemetry.get("buildings", {})
    for idx, (bid, label) in enumerate(BUILDINGS):
        c, r = idx % cols, idx // cols
        ox = pad + c * (tw + pad)
        oy = top_bar + pad + r * (th + hdr + pad)
        p = SHOTS_DIR / f"{prefix}_{bid}.png"
        if p.exists():
            im = Image.open(p).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
            sheet.paste(im, (ox, oy + hdr))
        st = stats_map[bid]
        bt = b_tel.get(bid, {})
        bar_col = (44, 62, 48) if st["flag"] == "OK" else ((84, 66, 38) if st["flag"] == "Batas" else (112, 46, 42))
        d.rectangle([ox, oy, ox + tw, oy + hdr], fill=bar_col)
        d.rectangle([ox - 1, oy - 1, ox + tw, oy + hdr + th], outline=(98, 96, 108), width=1)
        d.text((ox + 8, oy + 6), f"{idx + 1:02d}. {bid} ({label})", fill=(244, 238, 224), font=f_h)
        if prefix == "ext":
            meta_txt = f"Ctr {st['center_luma']:.1f} (z {st['z_new']:+.2f}) | y={bt.get('label_y', 0)}"
        else:
            meta_txt = f"Luma {st['mean_luma']:.1f} (z {st['z_new']:+.2f}) | {bt.get('int_avg_fps', 0)}fps"
        bb = d.textbbox((0, 0), meta_txt, font=f_sm)
        d.text((ox + tw - (bb[2] - bb[0]) - 8, oy + 7), meta_txt, fill=(236, 222, 184), font=f_sm)

    out_p = ART_DIR / out_name
    sheet.save(out_p, "PNG")
    print(f"Saved: {out_p}")


def main() -> None:
    tel = json.loads(TEL_PATH.read_text(encoding="utf-8"))
    ext_stats, ext_c_mean, ext_c_std = analyze("ext", "center_luma", BASE_13A["ext_center"])
    int_stats, int_m_mean, int_m_std = analyze("int", "mean_luma", BASE_13A["int_frame"])

    print(f"=== EXT CENTER (mean={ext_c_mean}, std={ext_c_std}) ===")
    for bid, _ in BUILDINGS:
        s = ext_stats[bid]
        print(f"  {bid:12s}: frame={s['mean_luma']:5.2f} | center={s['center_luma']:5.2f} | z_new={s['z_new']:+.2f} | z_13a={s['z_vs_13a']:+.2f} | {s['flag']}")

    print(f"=== INT FRAME (mean={int_m_mean}, std={int_m_std}) ===")
    for bid, _ in BUILDINGS:
        s = int_stats[bid]
        print(f"  {bid:12s}: frame={s['mean_luma']:5.2f} | center={s['center_luma']:5.2f} | z_new={s['z_new']:+.2f} | z_13a={s['z_vs_13a']:+.2f} | dark={s['dark_pct']:4.1f}% | {s['flag']}")

    build_sheet(
        "ext",
        f"TAHAP 13B CONTACT SHEET - 12 EKSTERIOR (Luma Tengah Mean={ext_c_mean}, SD={ext_c_std})",
        "audit_13b_exteriors_contact_sheet.png",
        ext_stats,
        "center_luma",
        tel,
    )
    build_sheet(
        "int",
        f"TAHAP 13B CONTACT SHEET - 12 INTERIOR (Luma Mean={int_m_mean}, SD={int_m_std})",
        "audit_13b_interiors_contact_sheet.png",
        int_stats,
        "mean_luma",
        tel,
    )
    (SCRATCH_DIR / "audit_13b_computed_metrics.json").write_text(
        json.dumps(
            {
                "ext_center_summary": {"mean": ext_c_mean, "std": ext_c_std, "by_building": ext_stats},
                "int_frame_summary": {"mean": int_m_mean, "std": int_m_std, "by_building": int_stats},
            },
            indent=2,
        ),
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
