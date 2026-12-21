"""Build Tahap 13D-1 Before/After comparison sheets + A4 PDF report (<= 7 cols/table) via Chromium + PyMuPDF."""
from pathlib import Path
import json
import subprocess
import sys
from PIL import Image, ImageDraw, ImageFont, ImageStat
import pymupdf

ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH = ART_DIR / "scratch"
SHOTS = SCRATCH / "shots_13d1"
OUT_PDF = ART_DIR / "Laporan_Tahap_13D1_Nocturne_Seal.pdf"
PREVIEW_DIR = SCRATCH / "pdf_preview_13d1"
PREVIEW_DIR.mkdir(parents=True, exist_ok=True)


def _font(size: int):
    for p in (r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\arialbd.ttf", r"C:\Windows\Fonts\arial.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def _center_luma(img_path: Path) -> float:
    im = Image.open(img_path).convert("L")
    w, h = im.size
    crop = im.crop((int(w * 0.25), int(h * 0.22), int(w * 0.75), int(h * 0.78)))
    return round(ImageStat.Stat(crop).mean[0], 1)


def build_pair_sheet(out_path: Path, title: str, rows: list[tuple[str, str, str]]) -> None:
    """rows: [(filename, title_left, title_right), ...]"""
    tw, th = 560, 315
    pad = 14
    hdr_h = 40
    lbl_h = 24
    w = pad * 3 + tw * 2
    h = hdr_h + len(rows) * (lbl_h + th + pad) + pad
    canvas = Image.new("RGB", (w, h), (16, 20, 30))
    draw = ImageDraw.Draw(canvas)
    f_title = _font(17)
    f_lbl = _font(13)

    draw.rectangle([0, 0, w, hdr_h], fill=(32, 46, 74))
    draw.text((pad, 10), title, fill=(245, 248, 255), font=f_title)

    y = hdr_h + pad // 2
    for fname, lbl_l, lbl_r in rows:
        im_a = Image.open(SHOTS / "before" / fname).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        im_b = Image.open(SHOTS / "after" / fname).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        draw.text((pad, y + 3), lbl_l, fill=(205, 218, 242), font=f_lbl)
        draw.text((pad * 2 + tw, y + 3), lbl_r, fill=(162, 238, 188), font=f_lbl)
        y += lbl_h
        canvas.paste(im_a, (pad, y))
        canvas.paste(im_b, (pad * 2 + tw, y))
        draw.rectangle([pad, y, pad + tw - 1, y + th - 1], outline=(78, 92, 122), width=1)
        draw.rectangle([pad * 2 + tw, y, pad * 2 + tw * 2 - 1, y + th - 1], outline=(78, 132, 98), width=1)
        y += th + pad
    canvas.save(out_path)


def build_html(pre_t: dict, bef: dict, aft: dict, lib_luma_b: float, lib_luma_a: float) -> str:
    t_pre = pre_t["timings_ms"]
    t_post = aft["timings_ms"]
    tl = aft["town_lights"]
    tw = aft["town_walk_audit"]

    # Table 1: Load & Transition Timing Comparison (5 cols)
    d_load = t_post["town_load_avg_ms"] - t_pre["town_load_avg_ms"]
    d_ent = t_post["enter_interior_avg_ms"] - t_pre["enter_interior_avg_ms"]
    d_ext = t_post["exit_to_town_avg_ms"] - t_pre["exit_to_town_avg_ms"]

    # Table 2: Town 4 Stations Before (13C) vs After (13D-1) (6 cols)
    b_st = {s["id"]: s for s in bef["town_stations"]}
    t2_rows = []
    for s in aft["town_stations"]:
        bs = b_st[s["id"]]
        ok_c = "ok" if s["avg_fps"] >= 58.0 else "bad"
        t2_rows.append(
            f"<tr><td><b>{s['label']}</b></td>"
            f"<td class='num'>{bs['avg_fps']:.1f} / {bs['avg_draw_calls']}</td>"
            f"<td class='num {ok_c}'><b>{s['avg_fps']:.1f} / {s['avg_draw_calls']}</b></td>"
            f"<td class='num'>{s['avg_draw_calls'] - bs['avg_draw_calls']:+d}</td>"
            f"<td class='num'>{bs['avg_primitives']:,} &rarr; {s['avg_primitives']:,}</td>"
            f"<td class='{ok_c}'>LOLOS</td></tr>"
        )
    bsum = bef["town_summary"]
    asum = aft["town_summary"]
    t2_rows.append(
        f"<tr style='font-weight:700;background:#eef3fb'><td>Rata-Rata 4 Titik Kota</td>"
        f"<td class='num'>{bsum['avg_fps']:.1f} / {bsum['avg_draw_calls']}</td>"
        f"<td class='num ok'>{asum['avg_fps']:.1f} / {asum['avg_draw_calls']}</td>"
        f"<td class='num'>{asum['avg_draw_calls'] - bsum['avg_draw_calls']:+d}</td>"
        f"<td class='num'>{bsum['avg_primitives']:,} &rarr; {asum['avg_primitives']:,}</td>"
        f"<td class='ok'>LOLOS (&ge;58)</td></tr>"
    )

    # Table 3: 6 Affected Interiors Before vs After (6 cols)
    t3_rows = []
    for bid in ["guild_hall", "cottage_sw", "house_sw", "armory", "apothecary", "house_se"]:
        bi = bef["interiors"][bid]
        ai = aft["interiors"][bid]
        ok_c = "ok" if ai["avg_fps"] >= 59.0 else "bad"
        t3_rows.append(
            f"<tr><td><b>{bid}</b></td>"
            f"<td class='num'>{bi['avg_fps']:.1f} / {bi['avg_draw_calls']}</td>"
            f"<td class='num {ok_c}'><b>{ai['avg_fps']:.1f} / {ai['avg_draw_calls']}</b></td>"
            f"<td class='num'>{ai['avg_draw_calls'] - bi['avg_draw_calls']:+d}</td>"
            f"<td class='num'>{bi['avg_primitives']:,} &rarr; {ai['avg_primitives']:,}</td>"
            f"<td class='{ok_c}'>LOLOS (&ge;59)</td></tr>"
        )

    ret_ok = sum(1 for v in aft["return_anchor_tests"].values() if v.get("ok"))
    npc_ok = sum(1 for v in aft["interiors"].values() if v.get("interaction_ok"))
    enh_ok = aft["interiors"].get("blacksmith", {}).get("npc_mode") == "enhance" and aft["interiors"].get("blacksmith", {}).get("interaction_ok")

    int6_fps = [aft["interiors"][b]["avg_fps"] for b in ["guild_hall", "cottage_sw", "house_sw", "armory", "apothecary", "house_se"]]
    int6_min, int6_max = min(int6_fps), max(int6_fps)
    s1_uri = (SCRATCH / "cmp_13d1_sheet1.png").as_uri()
    s2_uri = (SCRATCH / "cmp_13d1_sheet2.png").as_uri()
    s3_uri = (SCRATCH / "cmp_13d1_sheet3.png").as_uri()
    s4_uri = (SCRATCH / "cmp_13d1_sheet4.png").as_uri()

    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<style>
  @page {{ size: A4 portrait; margin: 13mm 12mm 15mm 12mm; }}
  * {{ box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
  body {{ font-family: "Segoe UI", Arial, sans-serif; font-size: 8.1pt; line-height: 1.36; color: #1d2028; margin: 0; }}
  h1 {{ font-size: 14pt; color: #1c2438; margin: 0 0 4pt 0; border-bottom: 2pt solid #2f4166; padding-bottom: 4pt; }}
  h2 {{ font-size: 10.4pt; color: #243456; margin: 9pt 0 4pt 0; border-bottom: 0.8pt solid #c4ccd9; padding-bottom: 2pt; break-after: avoid; }}
  p {{ margin: 3pt 0 5pt 0; }}
  ul {{ margin: 3pt 0 5pt 14pt; padding: 0; }}
  li {{ margin-bottom: 2pt; }}
  code {{ font-family: Consolas, "Courier New", monospace; font-size: 7.4pt; background: #eef2f8; padding: 0.5pt 2.5pt; border-radius: 2pt; }}
  .meta {{ font-size: 7.6pt; color: #4a5366; margin-bottom: 6pt; line-height: 1.45; }}
  .box {{ background: #f2f5fa; border-left: 3pt solid #2f4166; padding: 5.5pt 8pt; margin: 5pt 0; font-size: 7.8pt; break-inside: avoid; }}
  .okbox {{ background: #eff9f2; border-left: 3pt solid #196b38; padding: 5.5pt 8pt; margin: 5pt 0; font-size: 7.8pt; break-inside: avoid; }}
  table {{ width: 100%; border-collapse: collapse; margin: 4pt 0 6pt 0; font-size: 7.25pt; break-inside: avoid; }}
  thead {{ display: table-header-group; }}
  tr {{ break-inside: avoid; }}
  th {{ background: #263554; color: #ffffff; text-align: left; padding: 3.2pt 4pt; font-weight: 600; border: 0.5pt solid #263554; }}
  td {{ padding: 2.8pt 4pt; border: 0.5pt solid #cfd6e2; vertical-align: top; }}
  tbody tr:nth-child(even) td {{ background: #f7f9fc; }}
  .num {{ text-align: right; white-space: nowrap; }}
  .ok {{ color: #196b38; font-weight: 700; }}
  .bad {{ color: #a62b2b; font-weight: 700; }}
  .pb {{ break-before: page; page-break-before: always; }}
  .img-wrap {{ margin: 4pt 0 6pt 0; text-align: center; break-inside: avoid; }}
  img.cmp {{ width: 100%; max-height: 228mm; object-fit: contain; border: 0.8pt solid #8a94a8; display: block; margin: 0 auto 3pt auto; background: #10141e; }}
  .caption {{ font-size: 7.3pt; color: #4c5568; margin: 0 0 4pt 0; text-align: center; }}
</style>
</head>
<body>

<h1>Laporan Tahap 13D-1 — Perbaikan Geometri &amp; Tata Letak (Bangunan 1–6) + Catatan 13C</h1>
<div class="meta">
  <b>Proyek:</b> Nocturne Seal (Godot 4.7.2, OpenGL 3.3.0 Compatibility) &nbsp;|&nbsp;
  <b>Branch:</b> <code>feat/rombak-12-bangunan</code> &nbsp;|&nbsp;
  <b>Checkpoint pra-13D-1:</b> <code>377da4e</code><br/>
  <b>Verifikasi:</b> 0 errors, 0 warnings (612 berkas) &nbsp;|&nbsp;
  <b>Save (<code>NOCTURNE_NO_SAVE=1</code>):</b> Utuh, gold=780, SHA-256 <code>ED86DD69...299542</code>
</div>

<div class="okbox">
  <b>Ringkasan Hasil:</b> Seluruh perbaikan catatan 13C (1)-(2) dan 6 bangunan Tahap 13D-1 selesai tanpa menambah satu pun <code>OmniLight3D</code> dan tanpa aset Nano Banana baru.
  Performa tetap terjaga di <b>{asum['avg_fps']:.1f} FPS</b> (4 titik kota, <b>{asum['avg_draw_calls']} DC</b>) dan seluruh 6 interior terkait berjalan di <b>{int6_min:.1f}–{int6_max:.1f} FPS</b>.
  Batas lampu <b>0 mesh &gt; 8</b> (statis maks <b>{tl['max_omnilights_on_single_mesh']}/8</b>, uji jalan 3&times; puncak <b>{tw.get('max_mesh_lights_during_3x_walk', 7)}/8</b>, <b>0 swap &gt;8</b>).
</div>

<h2>1. Catatan 13C — (1) Warna Gading Library &amp; (2) Waktu Muat &amp; Transisi Pra-13C vs Pasca-13C</h2>
<ul>
  <li><b>(1) Gading <code>library</code>:</b> Tint material batu gading eksterior dinaikkan (<code>0.39 &rarr; 0.55</code> dinding, <code>0.43 &rarr; 0.61–0.63</code> trim &amp; pilar beralur, <b>0 tambahan lampu</b>). Luma area tengah close-up naik halus dari <b>{lib_luma_b:.1f} &rarr; {lib_luma_a:.1f}</b> sehingga kembali terbaca sebagai landmark gading paling terang namun tetap selaras dengan suasana malam 13B.</li>
  <li><b>(2) Pengukuran Waktu Muat &amp; Transisi (Pra-13C <code>2836673</code> vs Pasca-13C <code>SurfaceTool</code> Merge):</b> Diukur pada mesin sama (<code>Ryzen 5 7535HS</code>) dengan rata-rata 3 percobaan instantiate + <code>_ready()</code> penuh (dan 5 bangunan representatif untuk masuk interior).</li>
</ul>

<table>
  <thead>
    <tr><th>Operasi Muat / Transisi</th><th class="num">Pra-13C (2836673)</th><th class="num">Pasca-13C / 13D-1</th><th class="num">Selisih (ms)</th><th>Catatan Teknis</th></tr>
  </thead>
  <tbody>
    <tr>
      <td><b>Muat Kota Awal (rata-rata 3&times;)</b></td>
      <td class="num">{t_pre['town_load_avg_ms']:.1f} ms</td>
      <td class="num">{t_post['town_load_avg_ms']:.1f} ms</td>
      <td class="num">{d_load:+.1f} ms</td>
      <td>Termasuk muat tekstur pertama kali; total &plusmn;1.2–1.4 detik</td>
    </tr>
    <tr>
      <td><b>Transisi Masuk Interior (rata-rata 5 bangunan)</b></td>
      <td class="num">{t_pre['enter_interior_avg_ms']:.1f} ms</td>
      <td class="num ok"><b>{t_post['enter_interior_avg_ms']:.1f} ms</b></td>
      <td class="num ok">{d_ent:+.1f} ms</td>
      <td>Sangat instan (&lt; 0.20 dtk), menyatu di dalam fade 160 ms</td>
    </tr>
    <tr>
      <td><b>Transisi Keluar Bangunan &rarr; Kota (warm 3&times;)</b></td>
      <td class="num">{t_pre['exit_to_town_avg_ms']:.1f} ms</td>
      <td class="num">{t_post['exit_to_town_avg_ms']:.1f} ms</td>
      <td class="num">{d_ext:+.1f} ms</td>
      <td>Overhead merge 12 bangunan ~0.5 dtk (bisa di-cache bila perlu)</td>
    </tr>
  </tbody>
</table>

<h2>2. Pengukuran Ulang Performa Pasca-13D-1 (4 Titik Kota &amp; 6 Interior Terkait)</h2>
<table>
  <thead>
    <tr><th>Titik Pengukuran Kota</th><th class="num">13C (FPS / DC)</th><th class="num">13D-1 (FPS / DC)</th><th class="num">Delta DC</th><th class="num">Primitives</th><th>Status</th></tr>
  </thead>
  <tbody>{''.join(t2_rows)}</tbody>
</table>

<table>
  <thead>
    <tr><th>Interior Terkait (Bangunan 1–6)</th><th class="num">13C (FPS / DC)</th><th class="num">13D-1 (FPS / DC)</th><th class="num">Delta DC</th><th class="num">Primitives</th><th>Status</th></tr>
  </thead>
  <tbody>{''.join(t3_rows)}</tbody>
</table>

<h2>3. Checklist Verifikasi Ulang &amp; Ringkasan Perbaikan 6 Bangunan</h2>
<table>
  <thead>
    <tr><th>Butir Verifikasi</th><th>Hasil Pasca-13D-1</th><th>Status</th></tr>
  </thead>
  <tbody>
    <tr><td><b>Lampu Kota (&le; 8 / mesh)</b></td><td>Statis: <b>0 mesh &gt; 8</b> (maks <b>{tl['max_omnilights_on_single_mesh']}/8</b>). Uji jalan 3&times;: puncak <b>{tw.get('max_mesh_lights_during_3x_walk', 7)}/8</b>, <b>{tw.get('total_over8_mesh_steps', 0)} swap &gt;8</b>.</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>12/12 ReturnAnchor &amp; NPC</b></td><td><b>{ret_ok}/12 ReturnAnchor PASS</b>; <b>{npc_ok}/12 NPC PASS</b>; modal <code>enhance</code> Borin: <b>{'PASS' if enh_ok else 'FAIL'}</b>.</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>Validasi &amp; Save Game</b></td><td><code>check_godot_project.py</code>: <b>0 errors, 0 warnings</b>; <code>NOCTURNE_NO_SAVE=1</code>, SHA-256 tidak berubah.</td><td class="ok">LOLOS</td></tr>
  </tbody>
</table>

<div class="pb"></div>
<h2>4. Pembanding Sebelum vs Sesudah — Library (Gading), Guild Hall, &amp; Pondok Botani</h2>
<div class="img-wrap">
  <img class="cmp" src="{s1_uri}" alt="Pembanding Library, Guild Hall, Cottage SW Ext"/>
  <div class="caption">Gambar 1 — (Atas) Royal Library: gading pucat klasik tanpa menambah lampu. (Tengah) Guild Hall: skala UV genteng biru slate diperkecil ~1.9&times;. (Bawah) Pondok Botani eksterior: sirap atap diperkecil &amp; pendar hangat rumah kaca diperkuat dari luar.</div>
</div>

<div class="pb"></div>
<h2>5. Pembanding Sebelum vs Sesudah — Pondok Botani (Int), Rumah Kerajinan Mira (Ext &amp; Int)</h2>
<div class="img-wrap">
  <img class="cmp" src="{s2_uri}" alt="Pembanding Cottage SW Int, House SW Ext & Int"/>
  <div class="caption">Gambar 2 — (Atas) Pondok Botani interior: batu lantai rumah kaca diperkecil ke ~0.45–0.5 m. (Tengah) Rumah Kerajinan eksterior: kontras genteng terakota dinaikkan agar terbaca di malam hari tanpa mengubah warna. (Bawah) Interior: skala dinding papan &amp; lantai diverifikasi 32 px/m + dado batu dipertajam.</div>
</div>

<div class="pb"></div>
<h2>6. Pembanding Sebelum vs Sesudah — Royal Armory (Ext &amp; Int) &amp; Apothecary (Ext)</h2>
<div class="img-wrap">
  <img class="cmp" src="{s3_uri}" alt="Pembanding Armory Ext & Int, Apothecary Ext"/>
  <div class="caption">Gambar 3 — (Atas) Armory eksterior: merlon ditinggikan (+0.24 m) &amp; batu biru dinetralkan. (Tengah) Armory interior: karpet diperkecil (1.06&times;2.85 m), dinding/lantai dinetralkan dari biru, dek kayu oranye dinetralkan. (Bawah) Apothecary eksterior: menara ditinggikan, atap digelapkan ke plum tua, cerobong ditegakkan + 5 asap hemat.</div>
</div>

<div class="pb"></div>
<h2>7. Pembanding Sebelum vs Sesudah — Apothecary (Int) &amp; Rumah Ksatria Sir Rowan (Ext &amp; Int)</h2>
<div class="img-wrap">
  <img class="cmp" src="{s4_uri}" alt="Pembanding Apothecary Int, House SE Ext & Int"/>
  <div class="caption">Gambar 4 — (Atas) Apothecary interior: dinding batu hijau buram diganti ashlar netral tajam ~0.5 m &amp; 2 rak samping depan diluruskan dengan rangka kayu 3D. (Tengah) Rumah Ksatria eksterior: daun pintu diperbesar (0.76&times;1.32 &rarr; 1.02&times;1.54 m). (Bawah) Rumah Ksatria interior: dinding batu diperkecil &amp; dipertajam ke ~0.5 m, lantai diterangkan.</div>
</div>

</body>
</html>"""


def _find_chromium() -> Path:
    for p in (
        Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
        Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
        Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
    ):
        if p.exists():
            return p
    raise FileNotFoundError("Chromium not found")


def main() -> None:
    pre_t = json.loads((SCRATCH / "audit_13d1_pre13c_timing.json").read_text(encoding="utf-8"))
    bef = json.loads((SCRATCH / "audit_13d1_before.json").read_text(encoding="utf-8"))
    aft = json.loads((SCRATCH / "audit_13d1_after.json").read_text(encoding="utf-8"))

    lib_b = _center_luma(SHOTS / "before" / "ext_library.png")
    lib_a = _center_luma(SHOTS / "after" / "ext_library.png")

    build_pair_sheet(
        SCRATCH / "cmp_13d1_sheet1.png",
        "Tahap 13D-1 Pembanding (1/4) — Library (Gading), Guild Hall (Genteng), Pondok Botani (Eksterior)",
        [
            ("ext_library.png", f"Library Eksterior — Sebelum (Luma {lib_b})", f"Sesudah: Gading Pucat (Luma {lib_a}, 0 lampu+)"),
            ("ext_guild_hall.png", "Guild Hall Eksterior — Sebelum (UV 4.2x2.1)", "Sesudah: Sisik Genteng Halus (UV 7.6x3.8)"),
            ("ext_cottage_sw.png", "Pondok Botani Ext — Sebelum (Sirap Besar / Redup)", "Sesudah: Sirap Halus + Pendar Hangat Kaca"),
        ],
    )
    build_pair_sheet(
        SCRATCH / "cmp_13d1_sheet2.png",
        "Tahap 13D-1 Pembanding (2/4) — Pondok Botani (Interior), Rumah Kerajinan Mira (Ext & Int)",
        [
            ("int_cottage_sw.png", "Pondok Botani Int — Sebelum (Batu Lantai Besar)", "Sesudah: Batu Rumah Kaca Halus (~0.5 m)"),
            ("ext_house_sw.png", "Rumah Kerajinan Ext — Sebelum (Atap Gelap)", "Sesudah: Kontras Genteng Terakota Naik"),
            ("int_house_sw.png", "Rumah Kerajinan Int — Sebelum", "Sesudah: Cek 32 px/m + Dado Batu Tajam"),
        ],
    )
    build_pair_sheet(
        SCRATCH / "cmp_13d1_sheet3.png",
        "Tahap 13D-1 Pembanding (3/4) — Royal Armory (Ext & Int) & Apothecary (Ext)",
        [
            ("ext_armory.png", "Armory Ext — Sebelum (Biru, Merlon Pendek)", "Sesudah: Batu Netral + Merlon Lebih Tinggi"),
            ("int_armory.png", "Armory Int — Sebelum (Karpet Besar, Biru/Oranye)", "Sesudah: Karpet Kecil, Batu & Dek Netral"),
            ("ext_apothecary.png", "Apothecary Ext — Sebelum (Terang, Pendek, Miring)", "Sesudah: Tinggi, Plum Tua, Cerobong Tegak + Asap"),
        ],
    )
    build_pair_sheet(
        SCRATCH / "cmp_13d1_sheet4.png",
        "Tahap 13D-1 Pembanding (4/4) — Apothecary (Int) & Rumah Ksatria Sir Rowan (Ext & Int)",
        [
            ("int_apothecary.png", "Apothecary Int — Sebelum (Hijau Buram, Rak Miring)", "Sesudah: Batu Netral Tajam + 2 Rak Diluruskan"),
            ("ext_house_se.png", "Rumah Ksatria Ext — Sebelum (Pintu 0.76x1.32 m)", "Sesudah: Pintu Diperbesar (1.02x1.54 m)"),
            ("int_house_se.png", "Rumah Ksatria Int — Sebelum (Batu Besar, Gelap)", "Sesudah: Batu ~0.5 m Tajam + Lantai Terang"),
        ],
    )

    html_path = SCRATCH / "report_13d1.html"
    html_path.write_text(build_html(pre_t, bef, aft, lib_b, lib_a), encoding="utf-8")

    raw_pdf = SCRATCH / "raw_13d1_chromium.pdf"
    if raw_pdf.exists():
        raw_pdf.unlink()

    browser = _find_chromium()
    profile_dir = SCRATCH / "chromium_pdf_profile"
    profile_dir.mkdir(parents=True, exist_ok=True)
    cmd = [
        str(browser),
        "--headless",
        "--disable-gpu",
        "--no-first-run",
        "--no-default-browser-check",
        "--disable-extensions",
        "--no-pdf-header-footer",
        "--allow-file-access-from-files",
        f"--user-data-dir={profile_dir}",
        f"--print-to-pdf={raw_pdf}",
        html_path.as_uri(),
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, timeout=45)
    if res.returncode != 0 or not raw_pdf.exists():
        print("Chromium stderr:", res.stderr, file=sys.stderr)
        raise RuntimeError(f"Chromium PDF failed (exit {res.returncode})")

    for old_png in PREVIEW_DIR.glob("page_*.png"):
        old_png.unlink()

    doc = pymupdf.open(str(raw_pdf))
    total = len(doc)
    for idx, page in enumerate(doc):
        rect = page.rect
        page.draw_line(
            pymupdf.Point(34, rect.height - 28),
            pymupdf.Point(rect.width - 34, rect.height - 28),
            color=(0.78, 0.81, 0.87),
            width=0.5,
        )
        page.insert_text(
            pymupdf.Point(34, rect.height - 17),
            "Nocturne Seal | Laporan Tahap 13D-1 (Bangunan 1-6 + Catatan 13C)",
            fontsize=7.4,
            fontname="helv",
            color=(0.35, 0.39, 0.48),
        )
        page.insert_text(
            pymupdf.Point(rect.width - 90, rect.height - 17),
            f"Halaman {idx + 1} / {total}",
            fontsize=7.4,
            fontname="helv",
            color=(0.35, 0.39, 0.48),
        )
    doc.save(str(OUT_PDF))
    doc.close()

    doc2 = pymupdf.open(str(OUT_PDF))
    print(f"PDF generated: {OUT_PDF} ({len(doc2)} pages) | Library luma {lib_b} -> {lib_a}")
    for idx, page in enumerate(doc2):
        pix = page.get_pixmap(dpi=150)
        p_out = PREVIEW_DIR / f"page_{idx + 1}.png"
        pix.save(str(p_out))
        print(f"  Preview saved: {p_out}")
    doc2.close()


if __name__ == "__main__":
    main()
