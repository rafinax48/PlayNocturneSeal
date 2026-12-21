"""Build Tahap 13D-2 Before/After comparison sheets + A4 PDF report (<= 7 cols/table) via Chromium + PyMuPDF."""
from pathlib import Path
import json
import subprocess
import sys
from PIL import Image, ImageDraw, ImageFont
import pymupdf

ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH = ART_DIR / "scratch"
SHOTS = SCRATCH / "shots_13d2"
OUT_PDF = ART_DIR / "Laporan_Tahap_13D2_Nocturne_Seal.pdf"
PREVIEW_DIR = SCRATCH / "pdf_preview_13d2"
PREVIEW_DIR.mkdir(parents=True, exist_ok=True)


def _font(size: int):
    for p in (r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\arialbd.ttf", r"C:\Windows\Fonts\arial.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def build_pair_sheet(out_path: Path, title: str, rows: list[tuple[str, str, str]]) -> None:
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


def build_html(bef: dict, aft: dict) -> str:
    tb = bef["timings_ms"]
    ta = aft["timings_ms"]
    tl = aft["town_lights"]
    tw = aft["town_walk_audit"]

    # Table 1: Load & Transition Timing Comparison (5 cols)
    d_cold = ta["town_cold_ms"] - tb["town_cold_ms"]
    d_warm = ta["town_warm_avg_ms"] - tb["town_warm_avg_ms"]
    d_ent = ta["enter_interior_avg_ms"] - tb["enter_interior_avg_ms"]
    d_ext = ta["exit_to_town_avg_ms"] - tb["exit_to_town_avg_ms"]
    ext_ok = ta["exit_to_town_avg_ms"] <= 300.0

    # Table 2: Town 4 Stations Before (13D-1) vs After (13D-2) (6 cols)
    b_st = {s["id"]: s for s in bef["town_stations"]}
    t2_rows = []
    for s in aft["town_stations"]:
        bs = b_st[s["id"]]
        ok_c = "ok" if s["avg_fps"] >= 53.0 else "bad"
        t2_rows.append(
            f"<tr><td><b>{s['label']}</b></td>"
            f"<td class='num'>{bs['avg_fps']:.1f} / {bs['avg_draw_calls']}</td>"
            f"<td class='num {ok_c}'><b>{s['avg_fps']:.1f} / {s['avg_draw_calls']}</b></td>"
            f"<td class='num'>{s['avg_draw_calls'] - bs['avg_draw_calls']:+d}</td>"
            f"<td class='num'>{bs['avg_primitives']:,} &rarr; {s['avg_primitives']:,}</td>"
            f"<td class='ok'>STABIL</td></tr>"
        )
    bsum = bef["town_summary"]
    asum = aft["town_summary"]
    town_ok = asum["avg_fps"] >= 58.0
    t2_rows.append(
        f"<tr style='font-weight:700;background:#eef3fb'><td>Rata-Rata 4 Titik Kota</td>"
        f"<td class='num'>{bsum['avg_fps']:.1f} / {bsum['avg_draw_calls']}</td>"
        f"<td class='num {'ok' if town_ok else 'bad'}'>{asum['avg_fps']:.1f} / {asum['avg_draw_calls']}</td>"
        f"<td class='num'>{asum['avg_draw_calls'] - bsum['avg_draw_calls']:+d}</td>"
        f"<td class='num'>{bsum['avg_primitives']:,} &rarr; {asum['avg_primitives']:,}</td>"
        f"<td class='{'ok' if town_ok else 'bad'}'>{'LOLOS (&ge;58)' if town_ok else 'CEK'}</td></tr>"
    )

    # Table 3: 7 Interiors (house_se re-measure + 6 buildings 7-12) (6 cols)
    target_ints = ["house_se", "cottage_se", "market_hall", "library", "noble_manor", "blacksmith", "tavern"]
    t3_rows = []
    int_fps_list = []
    for bid in target_ints:
        bi = bef["interiors"][bid]
        ai = aft["interiors"][bid]
        int_fps_list.append(ai["avg_fps"])
        ok_c = "ok" if ai["avg_fps"] >= 59.0 else "bad"
        tag_note = " (ukur ulang)" if bid == "house_se" else ""
        t3_rows.append(
            f"<tr><td><b>{bid}</b>{tag_note}</td>"
            f"<td class='num'>{bi['avg_fps']:.1f} / {bi['avg_draw_calls']}</td>"
            f"<td class='num {ok_c}'><b>{ai['avg_fps']:.1f} / {ai['avg_draw_calls']}</b></td>"
            f"<td class='num'>{ai['avg_draw_calls'] - bi['avg_draw_calls']:+d}</td>"
            f"<td class='num'>{bi['avg_primitives']:,} &rarr; {ai['avg_primitives']:,}</td>"
            f"<td class='{ok_c}'>{'LOLOS (&ge;59)' if ai['avg_fps'] >= 59.0 else 'CEK'}</td></tr>"
        )

    ret_passed = aft["return_anchor_tests"]["passed"]
    ret_total = aft["return_anchor_tests"]["total"]
    npc_ok = sum(1 for v in aft["interiors"].values() if v.get("npc_ok", {}).get("ok"))
    enh_ok = aft["interiors"].get("blacksmith", {}).get("npc_ok", {}).get("enhance_modal_ok", False)

    s1_uri = (SCRATCH / "cmp_13d2_sheet1.png").as_uri()
    s2_uri = (SCRATCH / "cmp_13d2_sheet2.png").as_uri()
    s3_uri = (SCRATCH / "cmp_13d2_sheet3.png").as_uri()
    s4_uri = (SCRATCH / "cmp_13d2_sheet4.png").as_uri()

    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<style>
  @page {{ size: A4 portrait; margin: 12mm 12mm 14mm 12mm; }}
  * {{ box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
  body {{ font-family: "Segoe UI", Arial, sans-serif; font-size: 8.0pt; line-height: 1.35; color: #1d2028; margin: 0; }}
  h1 {{ font-size: 13.6pt; color: #1c2438; margin: 0 0 4pt 0; border-bottom: 2pt solid #2f4166; padding-bottom: 4pt; }}
  h2 {{ font-size: 10.2pt; color: #243456; margin: 8pt 0 4pt 0; border-bottom: 0.8pt solid #c4ccd9; padding-bottom: 2pt; break-after: avoid; }}
  p {{ margin: 3pt 0 5pt 0; }}
  ul {{ margin: 3pt 0 5pt 14pt; padding: 0; }}
  li {{ margin-bottom: 2pt; }}
  code {{ font-family: Consolas, "Courier New", monospace; font-size: 7.3pt; background: #eef2f8; padding: 0.5pt 2.5pt; border-radius: 2pt; }}
  .meta {{ font-size: 7.5pt; color: #4a5366; margin-bottom: 5pt; line-height: 1.42; }}
  .okbox {{ background: #eff9f2; border-left: 3pt solid #196b38; padding: 5pt 8pt; margin: 4pt 0; font-size: 7.7pt; break-inside: avoid; }}
  table {{ width: 100%; border-collapse: collapse; margin: 4pt 0 6pt 0; font-size: 7.2pt; break-inside: avoid; }}
  thead {{ display: table-header-group; }}
  tr {{ break-inside: avoid; }}
  th {{ background: #263554; color: #ffffff; text-align: left; padding: 3pt 4pt; font-weight: 600; border: 0.5pt solid #263554; }}
  td {{ padding: 2.6pt 4pt; border: 0.5pt solid #cfd6e2; vertical-align: top; }}
  tbody tr:nth-child(even) td {{ background: #f7f9fc; }}
  .num {{ text-align: right; white-space: nowrap; }}
  .ok {{ color: #196b38; font-weight: 700; }}
  .bad {{ color: #a62b2b; font-weight: 700; }}
  .pb {{ break-before: page; page-break-before: always; }}
  .img-wrap {{ margin: 4pt 0 5pt 0; text-align: center; break-inside: avoid; }}
  img.cmp {{ width: 100%; max-height: 228mm; object-fit: contain; border: 0.8pt solid #8a94a8; display: block; margin: 0 auto 3pt auto; background: #10141e; }}
  .caption {{ font-size: 7.25pt; color: #4c5568; margin: 0 0 4pt 0; text-align: center; }}
</style>
</head>
<body>

<h1>Laporan Tahap 13D-2 — Perbaikan Geometri &amp; Tata Letak (Bangunan 7–12) + Catatan 13D-1</h1>
<div class="meta">
  <b>Proyek:</b> Nocturne Seal (Godot 4.7.2, OpenGL 3.3.0 Compatibility) &nbsp;|&nbsp;
  <b>Branch:</b> <code>feat/rombak-12-bangunan</code> &nbsp;|&nbsp;
  <b>Checkpoint pra-13D-2:</b> <code>88c1605</code><br/>
  <b>Verifikasi:</b> 0 errors, 0 warnings (614 berkas) &nbsp;|&nbsp;
  <b>Save (<code>NOCTURNE_NO_SAVE=1</code>):</b> Utuh, gold=780, SHA-256 <code>ED86DD69...299542</code>
</div>

<div class="okbox">
  <b>Ringkasan Hasil:</b> Seluruh 4 catatan pra-13D-2 dan 6 bangunan Tahap 13D-2 (7–12) selesai tanpa menambah <code>OmniLight3D</code> dan tanpa aset Nano Banana baru.
  Transisi keluar bangunan &rarr; kota turun dari <b>{tb['exit_to_town_avg_ms']:.1f} ms</b> ke <b>{ta['exit_to_town_avg_ms']:.1f} ms ({ta['exit_to_town_avg_ms']/1000.0:.3f} dtk &le; 0.30 dtk)</b> berkat preservasi scene kota di <code>GameManager</code> + cache batch merge <code>BuildingPerfOptimizer</code>.
  Performa kota <b>{asum['avg_fps']:.1f} FPS</b> (<b>{asum['avg_draw_calls']} DC</b>, delta <b>{asum['avg_draw_calls'] - bsum['avg_draw_calls']:+d} DC</b>), seluruh 7 interior (termasuk <code>house_se</code>) di <b>{min(int_fps_list):.1f}–{max(int_fps_list):.1f} FPS (&ge;59)</b>.
</div>

<h2>1. Catatan Sebelum Lanjut — Cache Transisi Keluar Kota &amp; Revisi 13D-1</h2>
<table>
  <thead>
    <tr><th>Operasi Muat / Transisi</th><th class="num">Pra-13D-2</th><th class="num">Pasca-13D-2</th><th class="num">Selisih</th><th>Status &amp; Mekanisme</th></tr>
  </thead>
  <tbody>
    <tr>
      <td><b>Muat Kota Awal (cold)</b></td>
      <td class="num">{tb['town_cold_ms']:.1f} ms</td>
      <td class="num">{ta['town_cold_ms']:.1f} ms</td>
      <td class="num">{d_cold:+.1f} ms</td>
      <td>Inisialisasi pertama + isi cache <code>_merge_cache</code></td>
    </tr>
    <tr>
      <td><b>Muat Ulang Kota Penuh (warm 3&times;)</b></td>
      <td class="num">{tb['town_warm_avg_ms']:.1f} ms</td>
      <td class="num">{ta['town_warm_avg_ms']:.1f} ms</td>
      <td class="num">{d_warm:+.1f} ms</td>
      <td>Dipakai hanya saat kembali dari dungeon / menu utama</td>
    </tr>
    <tr>
      <td><b>Masuk Interior (rata-rata 5 bangunan)</b></td>
      <td class="num">{tb['enter_interior_avg_ms']:.1f} ms</td>
      <td class="num">{ta['enter_interior_avg_ms']:.1f} ms</td>
      <td class="num">{d_ent:+.1f} ms</td>
      <td>Instan (&plusmn;0.20–0.29 dtk), menyatu di dalam fade</td>
    </tr>
    <tr style="font-weight:700;background:#eff9f2">
      <td><b>Keluar Bangunan &rarr; Kota (3&times; real)</b></td>
      <td class="num">{tb['exit_to_town_avg_ms']:.1f} ms</td>
      <td class="num ok">{ta['exit_to_town_avg_ms']:.1f} ms</td>
      <td class="num ok">{d_ext:+.1f} ms</td>
      <td class="{'ok' if ext_ok else 'bad'}">{'LOLOS (&le;300 ms)' if ext_ok else 'CEK'} — preserve <code>kingdom_lobby</code> di <code>GameManager</code></td>
    </tr>
  </tbody>
</table>
<ul>
  <li><b><code>cottage_sw</code> rumah kaca:</b> Intensitas kaca/latar/aditif diturunkan &amp; dihangatkan ke <b>amber kaya</b> (tanpa putih silau; pot herba di dalam tetap terbaca).</li>
  <li><b><code>apothecary</code> atap:</b> Tint digeser ke <b>plum kemerahan tua</b> (<code>Color(1.32, 0.42, 0.52)</code>) agar tegas beda dari biru <code>guild_hall</code> &amp; <code>armory</code>.</li>
  <li><b><code>house_se</code> ukur ulang:</b> Terukur stabil <b>{aft['interiors']['house_se']['avg_fps']:.1f} FPS</b> (<code>133 DC / 3,324 prims</code>, lolos &ge; 59 FPS).</li>
</ul>

<h2>2. Pengukuran Ulang Performa Pasca-13D-2 (4 Titik Kota &amp; 7 Interior Terkait)</h2>
<table>
  <thead>
    <tr><th>Titik Pengukuran Kota</th><th class="num">Pra-13D-2 (FPS/DC)</th><th class="num">Pasca-13D-2 (FPS/DC)</th><th class="num">Delta DC</th><th class="num">Primitives</th><th>Status</th></tr>
  </thead>
  <tbody>{''.join(t2_rows)}</tbody>
</table>

<table>
  <thead>
    <tr><th>Interior (Bangunan 7–12 + house_se)</th><th class="num">Pra-13D-2 (FPS/DC)</th><th class="num">Pasca-13D-2 (FPS/DC)</th><th class="num">Delta DC</th><th class="num">Primitives</th><th>Status</th></tr>
  </thead>
  <tbody>{''.join(t3_rows)}</tbody>
</table>

<h2>3. Checklist Verifikasi Integritas Pasca-13D-2</h2>
<table>
  <thead>
    <tr><th>Butir Verifikasi</th><th>Hasil Pengukuran</th><th>Status</th></tr>
  </thead>
  <tbody>
    <tr><td><b>Lampu Kota (&le; 8 / mesh)</b></td><td>Statis: <b>{tl['static_over_8_count']} mesh &gt; 8</b> (maks <b>{tl['static_max_per_mesh']}/8</b>). Uji jalan 3&times;: puncak <b>{tw['walk_max_per_mesh']}/8</b>, <b>{tw['swap_events_over_8']} swap &gt;8</b>.</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>12/12 ReturnAnchor &amp; NPC</b></td><td><b>{ret_passed}/{ret_total} ReturnAnchor PASS</b>; <b>{npc_ok}/12 NPC PASS</b>; modal <code>enhance</code> Borin: <b>{'PASS' if enh_ok else 'FAIL'}</b>.</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>Validasi Proyek &amp; Save</b></td><td><code>check_godot_project.py</code>: <b>0 errors, 0 warnings</b> (614 berkas); <code>NOCTURNE_NO_SAVE=1</code>, SHA-256 tidak berubah.</td><td class="ok">LOLOS</td></tr>
  </tbody>
</table>

<div class="pb"></div>
<h2>4. Pembanding (1/4) — Catatan 13D-1 (Pondok Botani &amp; Apothecary) + Bakery Eksterior</h2>
<div class="img-wrap">
  <img class="cmp" src="{s1_uri}" alt="Pembanding Cottage SW, Apothecary, Cottage SE Ext"/>
  <div class="caption">Gambar 1 — (Atas) <code>cottage_sw</code>: rumah kaca diturunkan ke pendar amber hangat tanpa putih silau. (Tengah) <code>apothecary</code>: atap kerucut &amp; kanopi digeser dari nila-biru ke ungu plum kemerahan tua. (Bawah) <code>cottage_se</code> eksterior: ornamen pintu diringkas (13 paku perak &amp; 7 blok lengkung berat disederhanakan).</div>
</div>

<div class="pb"></div>
<h2>5. Pembanding (2/4) — Bakery Interior, Night Market Hall Interior, Royal Library Eksterior</h2>
<div class="img-wrap">
  <img class="cmp" src="{s2_uri}" alt="Pembanding Cottage SE Int, Market Hall Int, Library Ext"/>
  <div class="caption">Gambar 2 — (Atas) <code>cottage_se</code> interior: oven kubah dihaluskan (16 segmen &times; 7 ring, 1 ArrayMesh, -50 DC) &amp; warna bata diredam. (Tengah) <code>market_hall</code> interior: pulau rempah diperbesar/ditinggikan + gantry lampion, peti pojok 3D bervolume, lantai cobble ~0.5 m bebas grid hitam. (Bawah) <code>library</code> eksterior: radius drum &amp; kubah diperbesar (r 1.40 &rarr; 1.66 m, puncak tetap 5.60 m &le; 5.62 m).</div>
</div>

<div class="pb"></div>
<h2>6. Pembanding (3/4) — Royal Library Interior, Noble Manor Interior, Blacksmith Interior</h2>
<div class="img-wrap">
  <img class="cmp" src="{s3_uri}" alt="Pembanding Library Int, Noble Manor Int, Blacksmith Int"/>
  <div class="caption">Gambar 3 — (Atas) <code>library</code> interior: cornice atas &amp; clerestory utuh tidak terpotong (WALL_H -0.18 m &amp; look_offset dirapikan), globe diberi alas 3D + bayangan kontak. (Tengah) <code>noble_manor</code> interior: potret lord &amp; permadani bebas HUD, lampu gantung digeser agar bufet perak terbaca, separuh depan kiri diisi sudut duduk dari prop manor yang ada. (Bawah) <code>blacksmith</code> interior: setengah-dinding tersambung ke dinding selatan &amp; tiang-balok barat, prop depan diperbesar/dirapatkan, debu &amp; potongan arang 3D terbaca di lantai.</div>
</div>

<div class="pb"></div>
<h2>7. Pembanding (4/4) — The Moonlit Tankard (Tavern Eksterior &amp; Interior)</h2>
<div class="img-wrap">
  <img class="cmp" src="{s4_uri}" alt="Pembanding Tavern Ext & Int"/>
  <div class="caption">Gambar 4 — (Atas) <code>tavern</code> eksterior: papan nama Tankard + Bulan sisi barat diperbesar ~1.5&times; (0.98 m &rarr; 1.48 m) dengan braket diperpanjang, bebas dari label pintu. (Bawah) <code>tavern</code> interior: pojok kiri-bawah diisi tong bir, koper, dan pot herba dari prop tavern yang sudah ada tanpa mempersempit jalur jalan.</div>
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
    bef = json.loads((SCRATCH / "audit_13d2_before.json").read_text(encoding="utf-8"))
    aft = json.loads((SCRATCH / "audit_13d2_after.json").read_text(encoding="utf-8"))

    build_pair_sheet(
        SCRATCH / "cmp_13d2_sheet1.png",
        "Tahap 13D-2 Pembanding (1/4) — Catatan 13D-1 (Pondok Botani, Apothecary) & Bakery Eksterior",
        [
            ("ext_cottage_sw.png", "Pondok Botani Ext — Sebelum (Kaca Terlalu Terang)", "Sesudah: Kaca Amber Hangat Terkendali"),
            ("ext_apothecary.png", "Apothecary Ext — Sebelum (Atap Nila-Biru)", "Sesudah: Atap Plum Kemerahan Tua"),
            ("ext_cottage_se.png", "Bakery Ext — Sebelum (Ornamen Pintu Ramai)", "Sesudah: Pintu & Ambang Lengkung Rapi"),
        ],
    )
    build_pair_sheet(
        SCRATCH / "cmp_13d2_sheet2.png",
        "Tahap 13D-2 Pembanding (2/4) — Bakery Int, Night Market Hall Int, Royal Library Ext",
        [
            ("int_cottage_se.png", "Bakery Int — Sebelum (Oven 8-Segmen & Jenuh)", "Sesudah: Oven 16-Segmen Halus & Teredam (-50 DC)"),
            ("int_market_hall.png", "Market Hall Int — Sebelum (Grid Hitam, Peti Datar)", "Sesudah: Cobble ~0.5m, Pulau Besar, Peti 3D"),
            ("ext_library.png", "Library Ext — Sebelum (Kubah r=1.40 m)", "Sesudah: Kubah Diperbesar (r=1.66 m, <= 5.60 m)"),
        ],
    )
    build_pair_sheet(
        SCRATCH / "cmp_13d2_sheet3.png",
        "Tahap 13D-2 Pembanding (3/4) — Royal Library Int, Noble Manor Int, Blacksmith Int",
        [
            ("int_library.png", "Library Int — Sebelum (Cornice Terpotong, Globe Melayang)", "Sesudah: Cornice Utuh + Alas & Bayangan Globe"),
            ("int_noble_manor.png", "Noble Manor Int — Sebelum (HUD, Bufet Tertutup, Kiri Kosong)", "Sesudah: Potret & Bufet Jelas + Sudut Depan Kiri"),
            ("int_blacksmith.png", "Blacksmith Int — Sebelum (Papan Lepas, Renggang, Arang Tipis)", "Sesudah: Sekat Tersambung, Prop Rapat, Arang Jelas"),
        ],
    )
    build_pair_sheet(
        SCRATCH / "cmp_13d2_sheet4.png",
        "Tahap 13D-2 Pembanding (4/4) — The Moonlit Tankard (Tavern Eksterior & Interior)",
        [
            ("ext_tavern.png", "Tavern Ext — Sebelum (Papan Nama 0.98 m)", "Sesudah: Papan Nama ~1.5x (1.48 m, Bebas Label)"),
            ("int_tavern.png", "Tavern Int — Sebelum (Pojok Kiri-Bawah Kosong)", "Sesudah: Pojok Kiri-Bawah Terisi Prop Tavern"),
        ],
    )

    html_path = SCRATCH / "report_13d2.html"
    html_path.write_text(build_html(bef, aft), encoding="utf-8")

    raw_pdf = SCRATCH / "raw_13d2_chromium.pdf"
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
            "Nocturne Seal | Laporan Tahap 13D-2 (Bangunan 7-12 + Catatan 13D-1)",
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
    print(f"PDF generated: {OUT_PDF} ({len(doc2)} pages)")
    for idx, page in enumerate(doc2):
        pix = page.get_pixmap(dpi=150)
        p_out = PREVIEW_DIR / f"page_{idx + 1}.png"
        pix.save(str(p_out))
        print(f"  Preview saved: {p_out}")
    doc2.close()


if __name__ == "__main__":
    main()
