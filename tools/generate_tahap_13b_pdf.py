"""Generate polished A4 PDF report for Tahap 13B (Perbaikan Teknis + Profiling) via Chromium Headless + PyMuPDF.

Rules enforced:
- Every table strictly has <= 7 columns so zero columns clip or overflow.
- Embeds high-res 13B exterior & interior contact sheets via file:// URI.
- Renders all generated PDF pages to PNGs in scratch/pdf_preview_13b/ for visual QA.
"""
from pathlib import Path
import json
import subprocess
import sys
import pymupdf

ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH = ART_DIR / "scratch"
TEL = json.loads((SCRATCH / "audit_13b_telemetry.json").read_text(encoding="utf-8"))
BASE = json.loads((SCRATCH / "baseline_town_perf.json").read_text(encoding="utf-8"))
LUMA = json.loads((SCRATCH / "audit_13b_computed_metrics.json").read_text(encoding="utf-8"))
OUT_PDF = ART_DIR / "Laporan_Tahap_13B_Nocturne_Seal.pdf"
PREVIEW_DIR = SCRATCH / "pdf_preview_13b"
PREVIEW_DIR.mkdir(parents=True, exist_ok=True)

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

# Previous 13A exterior center & interior frame values for Before->After delta visibility
EXT_13A_CTR = {
    "tavern": 49.07, "blacksmith": 48.30, "noble_manor": 48.89, "guild_hall": 58.77,
    "library": 78.93, "market_hall": 50.82, "cottage_sw": 47.12, "house_sw": 43.91,
    "armory": 36.24, "apothecary": 50.23, "house_se": 57.35, "cottage_se": 42.06,
}
INT_13A_FRM = {
    "tavern": 42.75, "blacksmith": 40.26, "noble_manor": 37.95, "guild_hall": 38.33,
    "library": 59.31, "market_hall": 39.95, "cottage_sw": 45.13, "house_sw": 35.44,
    "armory": 33.31, "apothecary": 30.15, "house_se": 31.98, "cottage_se": 26.09,
}

DOOR_INFO = {
    "tavern": ("Ya", "Ganda bulan sabit", "Ek cokelat sedang", "Tinggi", "Bersih (di atap pelana atas)"),
    "blacksmith": ("Ya", "Dutch door belah", "Ek cokelat hangat (baru)", "Baik", "Bersih (antara kanopi & cerobong)"),
    "noble_manor": ("Ya", "Lengkung runcing Gotik", "Burgundi sangat gelap", "Baik", "Bersih (di sisi atap atas)"),
    "guild_hall": ("Custom", "Ganda beranda ceruk", "Ek tua + pita besi", "Baik", "Bersih (lembah atap, di atas crest)"),
    "library": ("Ya", "Ganda klasik + transom", "Mahoni gelap dingin (baru)", "Tinggi", "Bersih (di kubah, lepas entablature)"),
    "market_hall": ("Ya", "Gerbang ganda lebar", "Ek hangat kemerahan", "Baik", "Bersih (bidang tenda atas)"),
    "cottage_sw": ("Custom", "Tunggal lengkung batu", "Ek tua + ring kuningan", "Baik", "Bersih (lereng sirap berlumut)"),
    "house_sw": ("Custom", "Tunggal + kaca intip", "Madu-cedar + kusen ash (baru)", "Tinggi", "Bersih (lereng pelana atas)"),
    "armory": ("Custom", "Besi ganda berpaku", "Baja gunmetal + pita perunggu (baru)", "Tinggi", "Bersih (di atas crest & merlon)"),
    "apothecary": ("Custom", "Tunggal lengkung berpaku", "Ek lengkung hangat", "Baik", "Bersih (menara kerucut, lepas pintu)"),
    "house_se": ("Ya", "Tunggal lengkung", "Ek hangat + kusen batu", "Baik", "Bersih (puncak pelana, lepas pintu)"),
    "cottage_se": ("Ya", "Lengkung berkaca & paku", "Ek hangat", "Baik", "Bersih (di atas kanopi & papan roti)"),
}


def build_html() -> str:
    tl = TEL["town_lights"]
    tw = TEL["town_walk_audit"]
    tp = TEL["town_perf"]
    b_tel = TEL["buildings"]
    ext_by = LUMA["ext_center_summary"]["by_building"]
    int_by = LUMA["int_frame_summary"]["by_building"]

    # --- Table A1: Revised Table 6.2 (<= 5 cols) ---
    a1_rows = []
    # Highlight the key previously-violating meshes + top sidewalk/ground meshes
    key_meshes = [
        ("Sidewalks/@123..136 (7 segmen/baris)", "6.0–10.0 × 0.1 × 1.7", "17 (1 mesh 54 m)", "4 – 6 (maks 6)", "AMAN (<= 8)"),
        ("Terraces/@MeshInstance3D@23", "10.0 × 0.0 × 5.8", "9 (MELANGGAR)", "6", "AMAN (<= 8)"),
        ("Terraces/@MeshInstance3D@24", "10.0 × 0.0 × 5.8", "9 (MELANGGAR)", "6", "AMAN (<= 8)"),
        ("Terraces/@19, @20, @31, @32", "10.0 × 0.0 × 5.8", "6 – 7", "6", "AMAN (<= 8)"),
        ("PlazaFloorDetails/@MeshInstance3D@115", "4.8 × 0.0 × 18.2", "8 (di batas)", "5", "AMAN (<= 8)"),
        ("Seluruh Mesh Kota (total 1.795 mesh)", "Semua AABB", "3 mesh > 8", "0 mesh > 8 (maks 6)", "100% LOLOS"),
    ]
    for path, sz, bef, aft, st in key_meshes:
        a1_rows.append(f"<tr><td>{path}</td><td>{sz}</td><td class='num'>{bef}</td><td class='num'><b>{aft}</b></td><td class='ok'>{st}</td></tr>")

    # --- Table A2: 3x Walk Audit (<= 7 cols) ---
    a2_rows = []
    for p in tw["passes"]:
        a2_rows.append(
            f"<tr><td class='num'>Uji #{p['pass']}</td>"
            f"<td class='num'>{p['upper_max_feet']}</td><td class='num'>{p['upper_max_mesh']} / 8</td><td class='num ok'>{p['upper_over8_swaps']}</td>"
            f"<td class='num'>{p['lower_max_feet']}</td><td class='num'>{p['lower_max_mesh']} / 8</td><td class='num ok'>{p['lower_over8_swaps']}</td></tr>"
        )

    # --- Table B1: Exterior Center Luma (7 cols max) ---
    b1_rows = []
    for bid, _ in BUILDINGS:
        st = ext_by[bid]
        b_val = EXT_13A_CTR[bid]
        d_val = st["center_luma"] - b_val
        note = "Hutan tepi kiri" if bid == "tavern" else ("Diturunkan" if bid in ("library", "guild_hall", "house_se") else ("Dinaikkan" if bid in ("armory", "cottage_se") else "Stabil"))
        b1_rows.append(
            f"<tr><td><b>{bid}</b></td><td class='num'>{b_val:.1f}</td><td class='num'><b>{st['center_luma']:.1f}</b></td>"
            f"<td class='num'>{d_val:+.1f}</td><td class='num'>{st['mean_luma']:.1f}</td>"
            f"<td class='num'>{st['z_vs_13a']:+.2f} / {st['z_new']:+.2f}</td><td>{note}</td></tr>"
        )

    # --- Table B2: Interior Frame Luma (7 cols max) ---
    b2_rows = []
    for bid, _ in BUILDINGS:
        st = int_by[bid]
        b_val = INT_13A_FRM[bid]
        d_val = st["mean_luma"] - b_val
        note = "Diturunkan" if bid == "library" else ("Dinaikkan" if bid in ("cottage_se", "apothecary", "house_se") else "Stabil")
        b2_rows.append(
            f"<tr><td><b>{bid}</b></td><td class='num'>{b_val:.1f}</td><td class='num'><b>{st['mean_luma']:.1f}</b></td>"
            f"<td class='num'>{d_val:+.1f}</td><td class='num'>{st['dark_pct']:.1f}%</td>"
            f"<td class='num ok'>{st['z_vs_13a']:+.2f} / {st['z_new']:+.2f}</td><td>{note}</td></tr>"
        )

    # --- Table C1: 12 Doors & Labels (7 cols max) ---
    c1_rows = []
    for bid, _ in BUILDINGS:
        bt = b_tel[bid]
        std_s, shape, col, ctr, lbl_note = DOOR_INFO[bid]
        c1_rows.append(
            f"<tr><td><b>{bid}</b></td><td>{std_s}</td><td>{shape}</td><td>{col}</td>"
            f"<td>{ctr}</td><td class='num'>y={bt['label_y']:.2f}, z={bt['label_z']:.2f}</td><td>{lbl_note}</td></tr>"
        )

    # --- Table D1: Baseline vs Current (6 cols) ---
    dc_diff = tp["avg_draw_calls"] - BASE["avg_draw_calls"]
    pr_diff = tp["avg_primitives"] - BASE["avg_primitives"]
    fps_diff = tp["avg_fps"] - BASE["avg_fps"]
    ms_diff = tp["avg_frame_ms"] - BASE["avg_frame_ms"]

    # --- Table D3a: Category Draw Calls (7 cols) ---
    d3a_rows = []
    for cat in TEL["town_category_profile"]:
        pct = (cat["dc_delta"] / max(1, tp["avg_draw_calls"])) * 100.0
        d3a_rows.append(
            f"<tr><td>{cat['name']}</td><td class='num'><b>{cat['dc_delta']}</b></td><td class='num'>{pct:.1f}%</td>"
            f"<td class='num'>{cat['prim_delta']:,}</td><td class='num'>{cat['meshes']}</td>"
            f"<td class='num'>{cat['sprites']}</td><td class='num'>{cat['shadow_casters']}</td></tr>"
        )

    # --- Table D3b: Per-Building Static & Spawn DC (7 cols) ---
    d3b_rows = []
    for bp in sorted(TEL["town_building_profile"], key=lambda x: (-x["meshes"], -x["dc_delta"])):
        dc_txt = str(bp["dc_delta"]) if bp["dc_delta"] > 0 else "0 (culled*)"
        d3b_rows.append(
            f"<tr><td><b>{bp['name']}</b></td><td class='num'>{bp['meshes']}</td><td class='num'>{bp['sprites']}</td>"
            f"<td class='num'>{bp['shadow_casters']}</td><td class='num'>{bp['unique_mats']}</td>"
            f"<td class='num'>{dc_txt}</td><td class='num'>{bp['prim_delta']:,}</td></tr>"
        )

    # --- Table D4: Guild Hall & Library Deep Profile (6 cols) ---
    gh = TEL["interior_deep_profile"]["guild_hall"]
    lb = TEL["interior_deep_profile"]["library"]

    ext_img = (ART_DIR / "audit_13b_exteriors_contact_sheet.png").as_uri()
    int_img = (ART_DIR / "audit_13b_interiors_contact_sheet.png").as_uri()

    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<style>
  @page {{ size: A4 portrait; margin: 13mm 12mm 15mm 12mm; }}
  * {{ box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
  body {{ font-family: "Segoe UI", Arial, sans-serif; font-size: 8.3pt; line-height: 1.38; color: #1d2028; margin: 0; }}
  h1 {{ font-size: 14.5pt; color: #1c2438; margin: 0 0 4pt 0; border-bottom: 2pt solid #2f4166; padding-bottom: 4pt; }}
  h2 {{ font-size: 10.8pt; color: #243456; margin: 11pt 0 4pt 0; border-bottom: 0.8pt solid #c4ccd9; padding-bottom: 2pt; break-after: avoid; }}
  h3 {{ font-size: 9.1pt; color: #314366; margin: 7.5pt 0 3pt 0; break-after: avoid; }}
  p {{ margin: 3pt 0 5pt 0; }}
  ul, ol {{ margin: 3pt 0 6pt 14pt; padding: 0; }}
  li {{ margin-bottom: 2.5pt; }}
  code {{ font-family: Consolas, "Courier New", monospace; font-size: 7.6pt; background: #eef2f8; padding: 0.5pt 2.5pt; border-radius: 2pt; }}
  .meta {{ font-size: 7.8pt; color: #4a5366; margin-bottom: 7pt; line-height: 1.45; }}
  .box {{ background: #f2f5fa; border-left: 3pt solid #2f4166; padding: 6pt 8pt; margin: 6pt 0; font-size: 7.9pt; break-inside: avoid; }}
  .warn {{ background: #fdf6ec; border-left: 3pt solid #b86b1a; padding: 6pt 8pt; margin: 6pt 0; font-size: 7.9pt; break-inside: avoid; }}
  table {{ width: 100%; border-collapse: collapse; margin: 4pt 0 7pt 0; font-size: 7.35pt; break-inside: avoid; }}
  thead {{ display: table-header-group; }}
  tr {{ break-inside: avoid; }}
  th {{ background: #263554; color: #ffffff; text-align: left; padding: 3.5pt 4.5pt; font-weight: 600; border: 0.5pt solid #263554; }}
  td {{ padding: 3pt 4.5pt; border: 0.5pt solid #cfd6e2; vertical-align: top; }}
  tbody tr:nth-child(even) td {{ background: #f7f9fc; }}
  .num {{ text-align: right; white-space: nowrap; }}
  .ok {{ color: #196b38; font-weight: 700; }}
  .bad {{ color: #a62b2b; font-weight: 700; }}
  .pb {{ break-before: page; page-break-before: always; }}
  .sheet-wrap {{ margin: 4pt 0 7pt 0; text-align: center; break-inside: avoid; }}
  img.sheet {{ width: 100%; max-height: 112mm; object-fit: contain; border: 0.8pt solid #8a94a8; display: block; margin: 0 auto 3pt auto; background: #0f121a; }}
  .caption {{ font-size: 7.4pt; color: #4c5568; margin: 0 0 4pt 0; text-align: center; }}
</style>
</head>
<body>

<h1>Laporan Tahap 13B — Perbaikan Teknis &amp; Profiling Performa</h1>
<div class="meta">
  <b>Proyek:</b> Nocturne Seal (Godot 4.7.2, Renderer: OpenGL 3.3.0 Compatibility) &nbsp;|&nbsp;
  <b>Branch:</b> <code>feat/rombak-12-bangunan</code> &nbsp;|&nbsp;
  <b>Checkpoint pra-13B:</b> <code>532bcd7</code><br/>
  <b>Verifikasi Proyek:</b> 0 errors, 0 warnings (607 berkas) &nbsp;|&nbsp;
  <b>Save Game (<code>NOCTURNE_NO_SAVE=1</code>):</b> Utuh, gold=780, SHA-256 <code>ED86DD69...299542</code>
</div>

<div class="box">
  <b>Ringkasan Eksekutif Tahap 13B:</b>
  (A) <b>0 mesh &gt; 8 OmniLight3D</b> di seluruh kota (maks statis <b>6</b>, maks saat jalan 3&times; = <b>7</b>, <b>0 swap &gt;8</b>, delta DC hanya <b>+13</b> dari 1.441 &rarr; 1.454).
  (B) Rentang luminansi menyempit drastis: sebaran tengah eksterior turun <b>75%</b> (SD 10.63 &rarr; 2.70; 39.1–48.1), sebaran interior turun <b>60%</b> (SD 8.18 &rarr; 3.25; <b>12/12 interior |z vs 13A| &lt; 0.85</b>).
  (C) Seluruh 12 bangunan memiliki offset label <code>y/z</code> eksplisit bebas tumpang tindih; kontras pintu <code>house_sw</code> &amp; <code>armory</code> ditegaskan; pintu <code>blacksmith</code> menjadi ek cokelat hangat &amp; <code>library</code> menjadi mahoni gelap dingin.
  (D) Profiling membuktikan penurunan FPS kota dari baseline <code>main</code> (<b>60.1 FPS / 552 DC</b>) ke <b>45.9 FPS / 1.454 DC</b> disebabkan oleh 1.334 mesh eksterior baru yang dikalikan 4-cascade bayangan <code>KeyLight</code> (<b>883 DC = 60.7%</b> total DC). Tidak ada optimasi performa yang diterapkan pada 13B.
</div>

<h2>Bagian A — Perbaikan Lampu Kota (Batas 8 OmniLight3D/Mesh gl_compatibility)</h2>
<p>
  Trotoar atas dan bawah (semula 2 balok utuh sepanjang 54 m) dipecah menjadi <b>7 potongan per kavling</b> (lebar 6.0–10.0 m) per baris dengan skala UV terkalibrasi (<code>sidewalk_lot</code> &amp; <code>sidewalk_mid</code>) agar sambungan tekstur mulus.
  Radius <code>omni_range</code> diperketat tanpa menambah satu pun lampu baru (total tetap <b>24 OmniLight3D</b>, 0 shadow): lampu jalan <code>11.5 &rarr; 6.8 m</code>, air mancur <code>8.5 &rarr; 6.4 m</code>, gerbang <code>8.0 &rarr; 6.2 m</code>, lentera pemain <code>4.6 &rarr; 4.0 m</code>, serta lampu eksterior bangunan baris atas <code>4.6–6.4 &rarr; 3.0–4.8 m</code>.
  <b>Delta draw call kota:</b> <code>1.441 &rarr; 1.454</code> (<b>+13 DC / +0.9%</b>).
</p>

<h3>Tabel A.1 — Hitung Ulang Tabel 6.2 (Mesh Besar &amp; Kritis Kota)</h3>
<table>
  <thead><tr><th>Mesh Path / Kelompok</th><th>Ukuran AABB (m)</th><th class="num">Lampu 13A</th><th class="num">Lampu 13B</th><th>Status Batas 8</th></tr></thead>
  <tbody>{''.join(a1_rows)}</tbody>
</table>

<h3>Tabel A.2 — Uji Jalan Kuroha 3&times; (x = -24 .. +24, Baris Atas &amp; Bawah, Lentera Aktif)</h3>
<table>
  <thead><tr><th>Pengulangan</th><th class="num">Atas: Maks Kaki</th><th class="num">Atas: Maks Mesh</th><th class="num">Atas: Swap &gt;8</th><th class="num">Bawah: Maks Kaki</th><th class="num">Bawah: Maks Mesh</th><th class="num">Bawah: Swap &gt;8</th></tr></thead>
  <tbody>{''.join(a2_rows)}</tbody>
</table>
<p><b>Kesimpulan Uji Jalan 3&times;:</b> Dari 150 titik sampel berjalan (3 &times; 2 baris &times; 25 langkah), jumlah langkah dengan mesh &gt; 8 OmniLight3D adalah <b>0</b>, puncak lampu pada satu mesh adalah <b>7/8</b> (<code>Terraces/@MeshInstance3D@20</code>), dan <b>0 swap lampu &gt;8</b>.</p>

<div class="pb"></div>
<h2>Bagian B — Kalibrasi Kecerahan (Tint, Energi Eksisting, &amp; Cahaya Aditif)</h2>
<p>
  Seluruh koreksi kecerahan dilakukan melalui tint material, penyesuaian energi lampu eksisting, dan quad cahaya aditif halus (<code>BLEND_MODE_ADD</code>) — <b>0 OmniLight3D tambahan</b>.
  Eksterior <code>library</code> dan <code>guild_hall</code> diturunkan; interior <code>library</code> diredam; interior <code>cottage_se</code>, <code>apothecary</code>, dan <code>house_se</code> dinaikkan.
</p>

<h3>Tabel B.1 — Kecerahan Eksterior 13B (Fokus Area Tengah Fasad; Abaikan Hutan Tepi Tavern)</h3>
<table>
  <thead><tr><th>building_id</th><th class="num">Tengah 13A</th><th class="num">Tengah 13B</th><th class="num">Delta</th><th class="num">Frame 13B</th><th class="num">z vs 13A / z Baru</th><th>Aksi / Catatan</th></tr></thead>
  <tbody>{''.join(b1_rows)}</tbody>
</table>
<p><i>Statistik Tengah Eksterior: 13A Mean=50.31 (SD=10.63, rentang 42.7) &rarr; <b>13B Mean=43.48 (SD=2.70, rentang 9.0)</b>. Penurunan SD sebesar 74.6%.</i></p>

<h3>Tabel B.2 — Kecerahan Interior 13B (Frame Penuh Non-HUD)</h3>
<table>
  <thead><tr><th>building_id</th><th class="num">Frame 13A</th><th class="num">Frame 13B</th><th class="num">Delta</th><th class="num">Gelap (&lt;20)</th><th class="num">z vs 13A / z Baru</th><th>Aksi / Catatan</th></tr></thead>
  <tbody>{''.join(b2_rows)}</tbody>
</table>
<div class="warn">
  <b>Catatan Statistik z-score:</b> Terhadap distribusi baseline 13A (SD 8.18), <b>12/12 interior memiliki |z vs 13A| &lt; 0.85</b> (rentang -0.62 s.d. +0.82) dan <b>11/12 eksterior &lt; 1.0</b> (<code>armory</code> -1.06, hanya 4.4 poin di bawah mean baru). Pada <code>z Baru</code> yang dihitung ulang memakai SD baru yang sudah sangat sempit (2.70 &amp; 3.25), secara matematis <code>(1/12)&Sigma;z&sup2; = 1</code> sehingga mustahil seluruh 12 titik sekaligus memiliki <code>|z Baru| &lt; 1.0</code> meskipun seluruh 12 bangunan kini berada dalam pita sempit <b>&plusmn;4.6 poin</b> (eksterior) dan <b>&plusmn;6.0 poin</b> (interior).
</div>

<div class="pb"></div>
<h2>Contact Sheet Baru — Tahap 13B (12 Eksterior &amp; 12 Interior)</h2>
<div class="sheet-wrap">
  <img class="sheet" src="{ext_img}" alt="Contact Sheet 12 Eksterior 13B"/>
  <div class="caption">Gambar B.1 — Contact Sheet 12 Eksterior Tahap 13B (kamera &amp; jarak seragam, malam hari). Semua 12 label bangunan terbaca jelas di atas pintu/atap tanpa menimpa pintu, Kuroha, lambang, entablature, maupun balok jetty.</div>
</div>
<div class="sheet-wrap">
  <img class="sheet" src="{int_img}" alt="Contact Sheet 12 Interior 13B"/>
  <div class="caption">Gambar B.2 — Contact Sheet 12 Interior Tahap 13B. Pencahayaan library, cottage_se, apothecary, dan house_se kini menyatu seimbang dalam rentang luma 33.3–45.1 (SD=3.25) dengan 60 FPS stabil.</div>
</div>

<div class="pb"></div>
<h2>Bagian C — Audit Pintu &amp; Label Baru (12 Bangunan)</h2>
<p>
  Keempat bangunan yang sebelumnya memakai <code>label_y = -1.0</code> default (<code>guild_hall</code>, <code>cottage_sw</code>, <code>house_sw</code>, <code>armory</code>) kini diberi koordinat eksplisit, dan seluruh label yang sebelumnya tumpang tindih (<code>apothecary</code>, <code>house_se</code>, <code>armory</code>, <code>library</code>, <code>tavern</code>) telah direlokasi. Kontras pintu <code>house_sw</code> (daun madu-cedar + kusen kayu ash terang + kaca intip hangat) dan <code>armory</code> (besi gunmetal + pita perunggu + bingkai batu terang) ditegaskan. Pintu <code>blacksmith</code> diubah dari abu pucat menjadi ek cokelat hangat, sedangkan pintu <code>library</code> diredam unsur oranyenya menjadi mahoni gelap dingin. Bentuk pintu eksisting yang sudah disetujui tetap dipertahankan (7 <code>StandardDoorAssembly</code>, 5 custom unik).
</p>

<h3>Tabel C.1 — Status Pintu &amp; Label 12 Bangunan (Pasca-13B)</h3>
<table>
  <thead><tr><th>building_id</th><th>Assembly</th><th>Bentuk Pintu</th><th>Warna Pintu</th><th>Kontras</th><th>Offset Label</th><th>Cek Tumpang Tindih</th></tr></thead>
  <tbody>{''.join(c1_rows)}</tbody>
</table>

<h2>Bagian D — Profiling Performa (Hanya Ukur, Tanpa Optimasi)</h2>

<h3>D.1 &amp; D.2 — Perbandingan Baseline main vs Branch Rombakan &amp; Spesifikasi Mesin</h3>
<ul>
  <li><b>Spesifikasi Mesin Pengujian:</b> CPU <b>AMD Ryzen 5 7535HS</b> (6 Core / 12 Thread), GPU <b>AMD Radeon(TM) Graphics</b> (terintegrasi, OpenGL 3.3.0 Core Profile Compatibility, Driver <code>32.0.21045.35002</code>), resolusi jendela <code>1280&times;720</code>, VSync aktif (60 Hz).</li>
  <li><b>Pemisahan Capture Screenshot:</b> Seluruh pengukuran FPS, frame time, dan draw call pada baseline maupun branch kerja dilakukan pada <b>30 frame bersih SEBELUM pengambilan screenshot PNG</b> (<code>measured_during_screenshot = false</code>), sehingga angka tidak terdistorsi oleh I/O penulisan berkas.</li>
  <li><b>Jawaban D.1:</b> <b>Ya, FPS kota turun dan draw call melonjak akibat rombakan 12 bangunan.</b> Pada baseline <code>main</code> (<code>BlmTauNamanya_backup_baseline</code>, commit <code>5a5aa13</code>), kota berjalan mulus di <b>60.1 FPS</b> (<code>552 DC</code>). Setelah 12 bangunan placeholder diganti 12 eksterior detail multi-mesh, draw call naik <b>+902 DC (+163%)</b> dan primitives naik <b>+23.846 (+180%)</b>, sehingga FPS turun ke <b>45.9 FPS</b>.</li>
</ul>

<table>
  <thead><tr><th>Versi Proyek (Kota)</th><th class="num">FPS Rata-Rata</th><th class="num">Frame (ms)</th><th class="num">Draw Calls</th><th class="num">Primitives</th><th class="num">Mesh / Sprite / Omni</th></tr></thead>
  <tbody>
    <tr>
      <td>Baseline <code>main</code> (5a5aa13)</td>
      <td class="num ok">{BASE['avg_fps']:.1f}</td><td class="num">{BASE['avg_frame_ms']:.1f}</td>
      <td class="num">{BASE['avg_draw_calls']:,}</td><td class="num">{BASE['avg_primitives']:,}</td>
      <td class="num">{BASE['mesh_instances']} / {BASE['sprites']} / {BASE['omnilights']}</td>
    </tr>
    <tr>
      <td>Branch <code>feat/rombak-12-bangunan</code> (13B)</td>
      <td class="num bad">{tp['avg_fps']:.1f}</td><td class="num">{tp['avg_frame_ms']:.1f}</td>
      <td class="num bad">{tp['avg_draw_calls']:,}</td><td class="num">{tp['avg_primitives']:,}</td>
      <td class="num">1.795 / 213 / 24</td>
    </tr>
    <tr>
      <td><b>Selisih (Rombakan vs Baseline)</b></td>
      <td class="num bad">{fps_diff:+.1f} FPS</td><td class="num bad">{ms_diff:+.1f} ms</td>
      <td class="num bad">+{dc_diff:,} ({tp['avg_draw_calls']/BASE['avg_draw_calls']:.2f}&times;)</td>
      <td class="num bad">+{pr_diff:,} ({tp['avg_primitives']/BASE['avg_primitives']:.2f}&times;)</td>
      <td class="num">+1.152 / +137 / +15</td>
    </tr>
  </tbody>
</table>

<div class="pb"></div>
<h3>D.3 — Rincian Draw Call Kota per Kategori &amp; per Bangunan</h3>
<table>
  <thead><tr><th>Kategori Scene Kota</th><th class="num">Delta DC</th><th class="num">% Total</th><th class="num">Delta Prims</th><th class="num">Meshes</th><th class="num">Sprites</th><th class="num">Shadow Cast</th></tr></thead>
  <tbody>{''.join(d3a_rows)}</tbody>
</table>
<p><b>Catatan Post-Process:</b> <code>PostProcessLayer/HD2DPostProcess</code> (<code>hd2d_tilt_shift.gdshader</code>) berjalan sebagai 1 fullscreen 2D <code>CanvasLayer</code> quad (di luar counter 3D <code>RENDER_TOTAL_DRAW_CALLS_IN_FRAME</code>), sehingga kontribusi 3D DC-nya <code>0</code>.</p>

<h3>Rincian 12 Eksterior Bangunan (Urut Jumlah Mesh Statis)</h3>
<table>
  <thead><tr><th>building_id</th><th class="num">Meshes</th><th class="num">Sprites</th><th class="num">Shadow Cast</th><th class="num">Mat Unik</th><th class="num">DC di Spawn</th><th class="num">Prims di Spawn</th></tr></thead>
  <tbody>{''.join(d3b_rows)}</tbody>
</table>
<p><i>*Bangunan berlabel <code>0 (culled*)</code> berada di luar frustum kamera spawn tengah (x=0, z=-8.8), namun tetap berkontribusi saat pemain berjalan ke baris bawah atau ujung timur.</i></p>

<div class="box">
  <b>5 Kontributor Draw Call Terbesar di Kota:</b>
  <ol>
    <li><b>Pass Bayangan <code>KeyLight</code> (DirectionalLight3D 4-cascade PSSM): 883 DC (60.7% dari 1.454 DC)</b> &amp; 22.844 primitives — mengalikan setiap mesh berstatus <code>cast_shadow = ON</code> hingga 3–4&times; render pass.</li>
    <li><b><code>noble_manor</code> (Eksterior): 489 DC di spawn</b> (176 mesh, 148 shadow caster, 20.008 prims — didominasi puluhan balok pagar besi tempa, baluster balkon, menara silinder/kerucut, dan bola finial).</li>
    <li><b><code>guild_hall</code> (Eksterior): 318 DC di spawn</b> (119 mesh, 102 shadow caster, 3.922 prims — rangka kayu, pelana ganda, bingkai jendela menjorok).</li>
    <li><b><code>blacksmith</code> &amp; <code>tavern</code> (Eksterior): 140 DC &amp; 110 DC di spawn</b> (79 &amp; 128 mesh; cerobong bertingkat, pagar teras, balok jetty, dan rangka kanopi).</li>
    <li><b><code>StreetlampsAndBraziers</code> (89 DC) &amp; <code>library</code> (84 DC di tepi frustum, namun 263 mesh / 235 shadow caster — mesh terbanyak se-kota</b> akibat 25 blok dentil, 64 segmen rusuk kubah, dan 4 pilar beralur).</li>
  </ol>
</div>

<div class="pb"></div>
<h3>D.4 — Akar Masalah Interior <code>guild_hall</code> (34.860 Prims) &amp; <code>library</code> (934 DC)</h3>
<table>
  <thead><tr><th>Interior</th><th class="num">DC ON</th><th class="num">DC OFF</th><th class="num">Pass Bayangan</th><th class="num">Prims ON / OFF</th><th>Komposisi Geometri Utama</th></tr></thead>
  <tbody>
    <tr>
      <td><b>guild_hall</b></td>
      <td class="num">{gh['dc_with_shadows']}</td><td class="num">{gh['dc_without_shadows']}</td>
      <td class="num bad">{gh['shadow_pass_dc']} (65.2%)</td>
      <td class="num bad">{gh['prims_with_shadows']:,} / {gh['prims_without_shadows']:,}</td>
      <td>1 <b>TorusMesh</b> (4.096 tris), 54 <b>CylinderMesh</b> (7.536 tris), 148 BoxMesh (1.776 tris), 157 shadow casters</td>
    </tr>
    <tr>
      <td><b>library</b></td>
      <td class="num bad">{lb['dc_with_shadows']}</td><td class="num">{lb['dc_without_shadows']}</td>
      <td class="num bad">{lb['shadow_pass_dc']} (69.1%)</td>
      <td class="num">{lb['prims_with_shadows']:,} / {lb['prims_without_shadows']:,}</td>
      <td><b>225 BoxMesh</b> (balustrade, tangga, pilaster, 7 jendela lengkung, 12 rak), 7 Cylinder, 20 Sprite, <b>215 shadow casters</b></td>
    </tr>
  </tbody>
</table>
<ul>
  <li><b>Penyebab <code>guild_hall</code> 34.860 primitives:</b> (1) <b>1 buah <code>TorusMesh</code></b> pada cincin lampu gantung memakai nilai default Godot <code>rings=64, ring_segments=32</code> = <b>4.096 segitiga</b> sendirian; (2) <b>54 buah <code>CylinderMesh</code></b> (kayu bakar, 6&times;3 cangkir tankard, tanduk trofi, lilin, lentera) menyumbang <b>7.536 segitiga</b> dasar; (3) <b>157 mesh</b> melempar bayangan ke multi-cascade <code>KeyLight</code> yang menambah <b>+18.912 primitives (54.3%)</b> dan <b>+476 DC</b>.</li>
  <li><b>Penyebab <code>library</code> 934 draw calls:</b> Interior <code>library</code> memiliki <b>246 <code>MeshInstance3D</code> terpisah</b> (225 <code>BoxMesh</code> untuk kisi-kisi pagar mezzanine, anak tangga, baluster, pilaster, bingkai 7 jendela, dan 12 rak buku) dengan <b>215 di antaranya berstatus <code>cast_shadow = ON</code></b>. Ketika dirender oleh 3 cascade bayangan aktif <code>KeyLight</code>, 215 mesh tersebut langsung menghasilkan <b>645 shadow draw calls (69.1%)</b> di atas 289 DC utama = <b>934 DC</b>.</li>
</ul>

<h3>D.5 — Usulan Optimasi Terurut (Dampak vs Usaha &amp; Risiko Visual — Belum Dikerjakan)</h3>
<table>
  <thead><tr><th class="num">No</th><th>Teknik Optimasi</th><th>Dampak Perkiraan</th><th>Usaha</th><th>Risiko Visual</th><th>Target Utama</th></tr></thead>
  <tbody>
    <tr>
      <td class="num"><b>1</b></td>
      <td><b>Kurangi shadow caster mikro &amp; split cascade (4 &rarr; 2)</b></td>
      <td class="ok">Sangat Tinggi (-45% s.d. -60% DC; +12–14 FPS kota)</td>
      <td>Kecil</td>
      <td>Rendah (bayangan bangunan &amp; NPC utama tetap tajam)</td>
      <td><code>KeyLight</code>, baluster, dentil, pagar besi, rusuk kubah</td>
    </tr>
    <tr>
      <td class="num"><b>2</b></td>
      <td><b>Merge mesh statis per-material per-bangunan (<code>SurfaceTool</code>)</b></td>
      <td class="ok">Sangat Tinggi (1.334 &rarr; ~80–120 mesh eksterior)</td>
      <td>Sedang</td>
      <td>Sangat Rendah (geometri identik; jaga AABB per kavling &le; 8 lampu)</td>
      <td>12 eksterior (<code>library</code>, <code>noble_manor</code>, <code>tavern</code>) &amp; interior <code>library</code></td>
    </tr>
    <tr>
      <td class="num"><b>3</b></td>
      <td><b>Turunkan segmen <code>TorusMesh</code> &amp; <code>CylinderMesh</code></b></td>
      <td>Tinggi pada primitives (-45% prims <code>guild_hall</code>)</td>
      <td>Kecil</td>
      <td>Sangat Rendah (tetap tampak bulat di skala piksel HD-2D)</td>
      <td><code>guild_hall</code> (chandelier &amp; tankard), <code>noble_manor</code>, <code>library</code></td>
    </tr>
    <tr>
      <td class="num"><b>4</b></td>
      <td><b><code>MultiMeshInstance3D</code> untuk objek berulang</b></td>
      <td>Sedang–Tinggi (-150 s.d. -250 DC)</td>
      <td>Sedang</td>
      <td>Rendah (kelompokkan per kavling agar AABB tidak &gt; 8 OmniLight)</td>
      <td>Jeruji pagar <code>noble_manor</code>, baluster <code>library</code>, dentil, fireflies</td>
    </tr>
    <tr>
      <td class="num"><b>5</b></td>
      <td><b>Deduplikasi material &amp; atlas tekstur prop</b></td>
      <td>Sedang (205 &rarr; ~40 material unik; kurangi state switch)</td>
      <td>Sedang–Besar</td>
      <td>Rendah–Sedang (cek padding UV agar tidak bleeding di Nearest)</td>
      <td>Material besi/kayu/batu berulang di 12 bangunan</td>
    </tr>
    <tr>
      <td class="num"><b>6</b></td>
      <td><b><code>visibility_range_end</code> pada dekorasi kecil jauh</b></td>
      <td>Kecil–Sedang (frustum culling sudah menyaring luar layar)</td>
      <td>Kecil</td>
      <td>Sedang (risiko pop-in bila batas jarak terlalu dekat)</td>
      <td>Prop kecil pinggir jalan, paku/ornamen pintu, debu</td>
    </tr>
  </tbody>
</table>

<div class="box">
  <b>Verifikasi Akhir &amp; Integritas:</b> 12/12 <code>ReturnAnchor</code> PASS, 12/12 interaksi NPC + modal <code>enhance</code> Borin PASS, <code>check_godot_project.py</code> <b>0 errors, 0 warnings</b> (607 berkas), <code>user://nocturne_save.json</code> SHA-256 tidak berubah (<code>ED86DD696A191224A6A0FCF81C6E07B984ED1CB7E34E4A2BEC3697813A299542</code>). Berhenti pada akhir Tahap 13B — tidak memulai Tahap 13C.
</div>

</body>
</html>"""


def _find_chromium() -> Path:
    candidates = [
        Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
        Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
        Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
        Path(r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"),
    ]
    for p in candidates:
        if p.exists():
            return p
    raise FileNotFoundError("Neither Microsoft Edge nor Google Chrome found for headless PDF printing.")


def main() -> None:
    html_path = SCRATCH / "report_13b.html"
    html_path.write_text(build_html(), encoding="utf-8")

    raw_pdf = SCRATCH / "raw_13b_chromium.pdf"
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
    res = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
    if res.returncode != 0 or not raw_pdf.exists():
        print("Chromium stderr:", res.stderr, file=sys.stderr)
        raise RuntimeError(f"Chromium PDF render failed (exit {res.returncode})")

    # Clean up old preview PNGs & any stray .tmp artifact
    for old_png in PREVIEW_DIR.glob("page_*.png"):
        old_png.unlink()
    stray_tmp = ART_DIR / "Laporan_Tahap_13B_Nocturne_Seal.pdf.tmp"
    if stray_tmp.exists():
        stray_tmp.unlink()

    # Stamp clean footer page numbers on every page & render preview PNGs for visual QA!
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
        footer_left = "Nocturne Seal | Laporan Tahap 13B (Perbaikan Teknis & Profiling)"
        footer_right = f"Halaman {idx + 1} / {total}"
        page.insert_text(
            pymupdf.Point(34, rect.height - 17),
            footer_left,
            fontsize=7.4,
            fontname="helv",
            color=(0.35, 0.39, 0.48),
        )
        page.insert_text(
            pymupdf.Point(rect.width - 90, rect.height - 17),
            footer_right,
            fontsize=7.4,
            fontname="helv",
            color=(0.35, 0.39, 0.48),
        )
    doc.save(str(OUT_PDF))
    doc.close()

    doc2 = pymupdf.open(str(OUT_PDF))
    print(f"PDF generated via {browser.name}: {OUT_PDF} ({len(doc2)} pages)")
    for idx, page in enumerate(doc2):
        pix = page.get_pixmap(dpi=150)
        p_out = PREVIEW_DIR / f"page_{idx + 1}.png"
        pix.save(str(p_out))
        print(f"  Preview saved: {p_out} ({pix.width}x{pix.height})")
    doc2.close()


if __name__ == "__main__":
    main()
