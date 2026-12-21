"""Build Tahap 13C comparison grids (Before vs After per step) + requested close-up PNG of Library & Guild Hall."""
from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageStat

ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH = ART_DIR / "scratch"
SHOTS = SCRATCH / "bench_13c_shots"


def _font(size: int):
    for p in (r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\arialbd.ttf", r"C:\Windows\Fonts\arial.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def _load_crop(step: str, fname: str, size=(600, 338)) -> Image.Image:
    im = Image.open(SHOTS / step / fname).convert("RGB")
    return im.resize(size, Image.Resampling.LANCZOS)


def _pair_mae(step_a: str, step_b: str, fname: str) -> float:
    a = Image.open(SHOTS / step_a / fname).convert("RGB")
    b = Image.open(SHOTS / step_b / fname).convert("RGB")
    diff = ImageChops.difference(a, b)
    st = ImageStat.Stat(diff)
    return round(sum(st.mean) / 3.0, 2)


def build_step_comparison(out_path: Path, title: str, step_before: str, lbl_before: str, step_after: str, lbl_after: str, pairs: list[tuple[str, str]]) -> dict:
    tw, th = 560, 315
    pad = 14
    hdr_h = 40
    row_lbl_h = 24
    w = pad * 3 + tw * 2
    h = hdr_h + len(pairs) * (row_lbl_h + th + pad) + pad
    canvas = Image.new("RGB", (w, h), (16, 20, 30))
    draw = ImageDraw.Draw(canvas)
    f_title = _font(18)
    f_lbl = _font(13)

    draw.rectangle([0, 0, w, hdr_h], fill=(32, 46, 74))
    draw.text((pad, 9), title, fill=(245, 248, 255), font=f_title)

    maes = {}
    y = hdr_h + pad // 2
    for fname, view_name in pairs:
        mae = _pair_mae(step_before, step_after, fname)
        maes[view_name] = mae
        im_a = _load_crop(step_before, fname, (tw, th))
        im_b = _load_crop(step_after, fname, (tw, th))
        draw.text((pad, y + 3), f"{view_name} — {lbl_before}", fill=(200, 214, 240), font=f_lbl)
        draw.text((pad * 2 + tw, y + 3), f"{view_name} — {lbl_after} (MAE {mae:.2f})", fill=(160, 236, 185), font=f_lbl)
        y += row_lbl_h
        canvas.paste(im_a, (pad, y))
        canvas.paste(im_b, (pad * 2 + tw, y))
        draw.rectangle([pad, y, pad + tw - 1, y + th - 1], outline=(78, 92, 122), width=1)
        draw.rectangle([pad * 2 + tw, y, pad * 2 + tw * 2 - 1, y + th - 1], outline=(78, 128, 98), width=1)
        y += th + pad

    canvas.save(out_path)
    return maes


def build_closeup_png() -> Path:
    im_gh = Image.open(SHOTS / "step3_primitives" / "closeup_guild_hall.png").convert("RGB")
    im_lb = Image.open(SHOTS / "step3_primitives" / "closeup_library.png").convert("RGB")
    tw, th = im_gh.size
    pad = 16
    hdr_h = 54
    lbl_h = 30
    w = pad * 3 + tw * 2
    h = hdr_h + lbl_h + th + pad * 2
    canvas = Image.new("RGB", (w, h), (15, 18, 26))
    draw = ImageDraw.Draw(canvas)
    f_title = _font(24)
    f_sub = _font(17)

    draw.rectangle([0, 0, w, hdr_h], fill=(32, 46, 74))
    draw.text((pad, 13), "Close-Up Eksterior Pasca-13C — Adventurer's Guild Hall & Royal Library (Kecerahan Baru 13B + Optimasi 13C)", fill=(245, 248, 255), font=f_title)

    y_lbl = hdr_h + pad // 2
    draw.text((pad, y_lbl + 4), "Adventurer's Guild Hall (Eksterior · Luma Tengah 43.6)", fill=(230, 224, 248), font=f_sub)
    draw.text((pad * 2 + tw, y_lbl + 4), "Royal Library / Arsip Kerajaan (Eksterior · Luma Tengah 48.1)", fill=(224, 238, 248), font=f_sub)

    y_img = y_lbl + lbl_h
    canvas.paste(im_gh, (pad, y_img))
    canvas.paste(im_lb, (pad * 2 + tw, y_img))
    draw.rectangle([pad, y_img, pad + tw - 1, y_img + th - 1], outline=(90, 102, 130), width=2)
    draw.rectangle([pad * 2 + tw, y_img, pad * 2 + tw * 2 - 1, y_img + th - 1], outline=(90, 102, 130), width=2)

    out_path = ART_DIR / "closeup_library_guild_hall_13c.png"
    canvas.save(out_path)
    return out_path


def main() -> None:
    stats = {}
    stats["step1"] = build_step_comparison(
        SCRATCH / "cmp_13c_step1.png",
        "Pembanding Langkah 1 — Optimasi Bayangan (Baseline -> Langkah 1)",
        "step0_baseline", "Baseline 13B",
        "step1_shadows", "L1: 2-Split + Mikro OFF",
        [
            ("shot_spawn.png", "Spawn (Noble Manor & Guild Hall)"),
            ("shot_library_guild.png", "Dekat Library & Guild Hall"),
            ("shot_tavern_blacksmith.png", "Dekat Tavern & Blacksmith"),
        ],
    )
    stats["step2"] = build_step_comparison(
        SCRATCH / "cmp_13c_step2.png",
        "Pembanding Langkah 2 — Gabung Mesh Statis SurfaceTool (Langkah 1 -> Langkah 2)",
        "step1_shadows", "Langkah 1",
        "step2_merged", "L2: SurfaceTool Merge",
        [
            ("shot_spawn.png", "Spawn (Noble Manor & Guild Hall)"),
            ("shot_library_guild.png", "Dekat Library & Guild Hall"),
            ("shot_tavern_blacksmith.png", "Dekat Tavern & Blacksmith"),
        ],
    )
    stats["step3"] = build_step_comparison(
        SCRATCH / "cmp_13c_step3.png",
        "Pembanding Langkah 3 — Reduksi Primitif Berlebih (Langkah 2 -> Langkah 3)",
        "step2_merged", "Langkah 2",
        "step3_primitives", "L3: Reduksi Primitif",
        [
            ("shot_spawn.png", "Spawn (Noble Manor & Guild Hall)"),
            ("shot_library_guild.png", "Dekat Library & Guild Hall"),
            ("shot_int_guild_hall.png", "Interior Guild Hall (Lampu Gantung Torus)"),
        ],
    )
    stats["base_vs_final"] = {
        "spawn": _pair_mae("step0_baseline", "step3_primitives", "shot_spawn.png"),
        "library_guild": _pair_mae("step0_baseline", "step3_primitives", "shot_library_guild.png"),
        "tavern_blacksmith": _pair_mae("step0_baseline", "step3_primitives", "shot_tavern_blacksmith.png"),
        "int_library": _pair_mae("step0_baseline", "step3_primitives", "shot_int_library.png"),
        "int_guild_hall": _pair_mae("step0_baseline", "step3_primitives", "shot_int_guild_hall.png"),
    }
    cu = build_closeup_png()
    (SCRATCH / "cmp_13c_stats.json").write_text(json.dumps(stats, indent=2), encoding="utf-8")
    print(f"Built 3 comparison sheets + close-up: {cu}")
    print("Base vs Final MAE:", stats["base_vs_final"])


if __name__ == "__main__":
    main()
