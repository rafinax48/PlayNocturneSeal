"""Build A4 PDF report for Layout Fixes (market_hall & cottage_se) + 4-Point Town FPS,
NPC Renames & Dialogue Verification, and Tahap 14A Blacksmith Prop Sheet Trial (<= 7 cols/table).
"""
from __future__ import annotations

import hashlib
import json
import subprocess
import sys
from pathlib import Path
import pymupdf

ROOT = Path(__file__).resolve().parent.parent
ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH = ART_DIR / "scratch"
OUT_PDF = ART_DIR / "Laporan_Koreksi_Tata_Letak_Nama_NPC_dan_Uji_14A_Nocturne_Seal.pdf"
PREVIEW_DIR = SCRATCH / "pdf_preview_fix14a"
PREVIEW_DIR.mkdir(parents=True, exist_ok=True)


def find_browser() -> Path:
    for p in (
        Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
        Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
        Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
        Path(r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"),
    ):
        if p.exists():
            return p
    raise FileNotFoundError("Chromium/Edge not found")


def build_html(qa: dict, qa_15a: dict, lbl_b: dict, lbl_a: dict, pipe: dict, save_sha: str) -> str:
    uri_layout = (ART_DIR / "before_after_layout_fix2.png").resolve().as_uri()
    uri_labels = (ART_DIR / "before_after_npc_labels.png").resolve().as_uri()
    uri_sliced = (ART_DIR / "trial_14a_blacksmith_sliced.png").resolve().as_uri()
    uri_4x = (ART_DIR / "trial_14a_blacksmith_4x.png").resolve().as_uri()
    uri_comp = (ART_DIR / "trial_14a_blacksmith_composite.png").resolve().as_uri()

    # 4-point town FPS comparison vs Tahap 15A (7 cols)
    st_15a = {s["id"]: s for s in qa_15a.get("town_stations", [])}
    fps_rows = []
    for s in qa.get("town_stations", []):
        prev = st_15a.get(s["id"], {})
        ddc = s["avg_draw_calls"] - prev.get("avg_draw_calls", s["avg_draw_calls"])
        ddc_s = f"+{ddc}" if ddc > 0 else str(ddc)
        fps_cls = "ok" if s["avg_fps"] >= 58.0 else ("warn" if s["avg_fps"] >= 45.0 else "bad")
        fps_rows.append(
            f"<tr><td>{s['label']}</td><td class='num'>{prev.get('avg_fps',0):.1f}</td>"
            f"<td class='num {fps_cls}'>{s['avg_fps']:.1f}</td><td class='num'>{s['avg_frame_ms']:.1f} ms</td>"
            f"<td class='num'>{prev.get('avg_draw_calls',0)} &rarr; <b>{s['avg_draw_calls']}</b> ({ddc_s})</td>"
            f"<td class='num'>{s['avg_primitives']:,}</td>"
            f"<td>{'Terkunci 60 Hz' if s['avg_fps'] >= 58 else 'Lewat batas 16.67 ms (kuantisasi VSync)'}</td></tr>"
        )
    ts = qa.get("town_summary", {})
    fps_rows.append(
        f"<tr style='font-weight:700;background:#eef3fb'><td>Rata-rata / Min (4 Titik)</td>"
        f"<td class='num'>58.3</td><td class='num warn'>{ts.get('avg_fps',0):.1f} (min {ts.get('min_fps',0):.1f})</td>"
        f"<td class='num'>{ts.get('avg_frame_ms',0):.1f} ms</td><td class='num'>445 &rarr; {ts.get('avg_draw_calls',0)} (+14)</td>"
        f"<td class='num'>{ts.get('avg_primitives',0):,}</td><td>12 Interior tetap 58.7–60.8 FPS</td></tr>"
    )

    # NPC dialogue & rename verification table (7 cols)
    npc_checks = [
        ("cottage_se", "cottage_se", "Otto -> Ottilie (+ judul toko)"),
        ("library", "library", "Aurelia -> Aurel"),
        ("tavern (utama)", "tavern_main", "Bram -> Brenna"),
        ("tavern (Hana)", "tavern_hana", "Tetap Hana (cek ulang dialog)"),
        ("lobby BardNPC", "bard", "Lyra -> Lyon (+ teks dialog)"),
        ("lobby ScholarNPC", "scholar", "sprite_key: alchemist -> villager_male_2"),
        ("lobby VillagerNPC", "villager", "sprite_key: town_bard -> villager_female_1"),
        ("lobby PatronA", "patron_a", "Speaker Elena -> Warga Malam (sprite tetap)"),
        ("lobby PatronB", "patron_b", "Speaker Lyra -> Penjelajah (sprite tetap)"),
    ]
    npc_rows = []
    for loc, key, desc in npc_checks:
        b = lbl_b.get(key, {})
        a = lbl_a.get(key, {})
        st = "<span class='ok'>PASS</span>" if a.get("ok") else "<span class='bad'>FAIL</span>"
        npc_rows.append(
            f"<tr><td>{loc}</td><td>{desc}</td><td><code>{b.get('sprite_key','')}</code> &rarr; <code>{a.get('sprite_key','')}</code></td>"
            f"<td>{b.get('speaker_shown','').split('—')[0].strip()} &rarr; <b>{a.get('speaker_shown','').split('—')[0].strip()}</b></td>"
            f"<td><code>{a.get('dialogue_id','')}</code></td><td>{st}</td></tr>"
        )

    # 14A trial validator table (6 cols)
    prio_map = {
        "prop_forge_enhance_anvil.png": "P1",
        "sign_forge_anvil.png": "P1",
    }
    p14_rows = []
    for idx, r in enumerate(pipe.get("reports", []), 1):
        fn = Path(r["target_rel"]).name
        pr = prio_map.get(fn, "P2")
        st = "<span class='ok'>PASS</span>" if r["ok"] else "<span class='warn'>FAIL (Luma)</span>"
        note = "Bersih; luma tipis < 60 (palet besi gelap)"
        if fn == "prop_forge_bellows.png":
            note = "2 px sisa magenta di celah kaki; luma < 60"
        elif fn == "prop_forge_slack_tub.png":
            note = "Uap air bersih tanpa halo pink; luma < 60"
        p14_rows.append(
            f"<tr><td class='num'>{idx}</td><td><code>{fn}</code></td><td><b>{pr}</b></td>"
            f"<td class='num'>{r['size_actual']} (OK)</td><td class='num warn'>{r['edge_luma']:.1f}</td>"
            f"<td>{st} — {note}</td></tr>"
        )

    ret = qa.get("return_anchor_tests", {})
    tl = qa.get("town_lights", {})
    tw = qa.get("town_walk_audit", {})
    ints = qa.get("interiors", {})

    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<style>
  @page {{ size: A4 portrait; margin: 10mm 10mm 12mm 10mm; }}
  * {{ box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
  body {{ font-family: "Segoe UI", Arial, sans-serif; font-size: 7.4pt; line-height: 1.32; color: #1d2028; margin: 0; }}
  h1 {{ font-size: 12.4pt; color: #1c2438; margin: 0 0 3pt 0; border-bottom: 2pt solid #2f4166; padding-bottom: 3pt; }}
  h2 {{ font-size: 9.4pt; color: #243456; margin: 7pt 0 3pt 0; border-bottom: 0.8pt solid #c4ccd9; padding-bottom: 2pt; break-after: avoid; }}
  h3 {{ font-size: 8.1pt; color: #2b3e64; margin: 5pt 0 2pt 0; break-after: avoid; }}
  p {{ margin: 2pt 0 3.5pt 0; }}
  ul {{ margin: 2pt 0 4pt 14pt; padding: 0; }}
  li {{ margin: 1.2pt 0; }}
  code {{ font-family: Consolas, "Courier New", monospace; font-size: 6.6pt; background: #eef2f8; padding: 0.4pt 2pt; border-radius: 2pt; }}
  .meta {{ font-size: 7.0pt; color: #4a5366; margin-bottom: 4pt; line-height: 1.38; }}
  .okbox {{ background: #eff9f2; border-left: 3pt solid #196b38; padding: 4pt 6.5pt; margin: 3.5pt 0; font-size: 7.2pt; break-inside: avoid; }}
  .warnbox {{ background: #fff8eb; border-left: 3pt solid #b86e00; padding: 4pt 6.5pt; margin: 3.5pt 0; font-size: 7.1pt; break-inside: avoid; }}
  table {{ width: 100%; border-collapse: collapse; margin: 2.5pt 0 4.5pt 0; font-size: 6.65pt; break-inside: avoid; }}
  thead {{ display: table-header-group; }}
  tr {{ break-inside: avoid; }}
  th {{ background: #263554; color: #ffffff; text-align: left; padding: 2.4pt 3.2pt; font-weight: 600; border: 0.5pt solid #263554; }}
  td {{ padding: 2.0pt 3.2pt; border: 0.5pt solid #cfd6e2; vertical-align: top; }}
  tbody tr:nth-child(even) td {{ background: #f7f9fc; }}
  .num {{ text-align: right; white-space: nowrap; }}
  .ok {{ color: #196b38; font-weight: 700; }}
  .bad {{ color: #a62b2b; font-weight: 700; }}
  .warn {{ color: #a35d00; font-weight: 700; }}
  .pb {{ break-before: page; page-break-before: always; }}
  img.vis {{ width: 100%; border: 0.8pt solid #8a94a8; display: block; margin: 3pt auto 2pt auto; }}
  .caption {{ font-size: 6.8pt; color: #4c5568; text-align: center; margin: 0 0 4pt 0; }}
</style>
</head>
<body>

<h1>Laporan Koreksi Tata Letak, Penerapan Nama NPC &amp; Uji Coba Tahap 14A (`aset/blacksmith`)</h1>
<div class="meta">
  <b>Proyek:</b> Nocturne Seal (Godot 4.7.2 · <code>gl_compatibility</code>) &nbsp;|&nbsp;
  <b>Cabang:</b> <code>feat/rombak-12-bangunan</code> (tanpa cabang baru / tanpa push) &nbsp;|&nbsp;
  <b>Checkpoint:</b> <code>d108f5a</code> &nbsp;|&nbsp;
  <b>Save Baseline:</b> <code>{save_sha[:16]}...{save_sha[-8:]}</code> (UTUH, <code>NOCTURNE_NO_SAVE=1</code>)
</div>

<div class="okbox">
  <b>Ringkasan Eksekutif:</b> Seluruh folder karakter tetap <b>TERKUNCI</b> (0 berkas PNG karakter diubah). (1) Koreksi <code>market_hall</code> (luma <b>87.3 &rarr; 70.1</b>, tanpa putih murni, Pip berdiri jelas di celah tengah konter di atas alas panggung) &amp; <code>cottage_se</code> (etalase diturunkan ke <b>0.82 m</b>, badan penuh Ottilie terlihat di samping etalase) selesai dengan <b>0 OmniLight3D baru</b>. (2) Seluruh nama NPC &amp; dialog diterapkan (0 sisa nama lama di grep game aktif, <b>9/9 uji dialog PASS</b>). (3) Uji coba 1 lembar prop 14A (<code>aset/blacksmith</code>, 10 prop) selesai di staging <code>scratch/</code> (<b>0 berkas <code>assets/</code> diubah</b>) beserta komposit simulasi. <code>check_godot_project.py</code> = <b>0 errors, 0 warnings</b>; <b>ReturnAnchor 12/12 PASS</b>; <b>12/12 NPC + Borin Enhance PASS</b>.
</div>

<h2>1. KOREKSI TATA LETAK (`market_hall` &amp; `cottage_se`) &amp; UKUR ULANG FPS KOTA</h2>
<ul>
  <li><b><code>market_hall</code>:</b> Runner kain putih-terang diganti ke <b>anyaman krem hangat berpola (<code>mat_rush_woven.png</code>, tint <code>0.68, 0.58, 0.44</code>)</b> &amp; kayu depan diredam ke ek sedang &rarr; luma tengah turun dari <b>87.3 &rarr; 70.1</b> (bebas silau putih). Rak tingkat atas dibelah kiri-kanan membuka jendela pelayanan <code>1.24 m</code> di tengah; <b>Pip</b> berdiri di atas panggung kayu rendah (<code>+0.14 m</code>, <code>z=-1.08</code>) dengan latar kain tenun hangat di belakangnya sehingga siluet jubah &amp; topeng terbaca jelas (jarak interaksi <code>2.33 m &lt; 2.65 m</code>, 0 <code>OmniLight3D</code> baru).</li>
  <li><b><code>cottage_se</code>:</b> Tinggi etalase kaca roti diturunkan dari <code>1.15 m</code> ke <b><code>0.82 m</code></b> (lebar diperpendek dari <code>4.40 m</code> ke <code>3.80 m</code>) dan <code>NPCAnchor</code> <b>Ottilie</b> digeser ke sisi kiri etalase <code>(-0.48, 0, 0.55)</code> sehingga <b>seluruh badan Ottilie (kepala–sepatu)</b> terlihat utuh menyambut pelanggan (jarak interaksi <code>1.34 m &lt; 2.65 m</code>, lorong <code>2.9 m &ge; 1.50 m</code>).</li>
</ul>

<img class="vis" src="{uri_layout}" alt="Sebelum vs Sesudah Koreksi market_hall dan cottage_se"/>
<div class="caption">Gambar 1.1 — Sebelum vs Sesudah koreksi <code>market_hall</code> (luma 87.3 &rarr; 70.1, Pip jelas terbaca) dan <code>cottage_se</code> (etalase 0.82 m + Ottilie terlihat utuh).</div>

<h3>Pengukuran Ulang 4 Titik Kota (`1280×720`, VSync 60 Hz, 30 Frame Warm-up) &amp; Penjelasan 47.4–47.7 FPS</h3>
<table>
  <thead><tr><th>Stasiun Kota</th><th class="num">FPS 15A</th><th class="num">FPS Kini</th><th class="num">Frame Time</th><th class="num">Draw Calls (15A &rarr; Kini)</th><th class="num">Primitives</th><th>Catatan Teknis</th></tr></thead>
  <tbody>{"".join(fps_rows)}</tbody>
</table>

<div class="warnbox">
  <b>Penjelasan Jujur Penyebab Penurunan FPS Kota (58.3 FPS di 15A &rarr; 47.4–47.7 FPS sekarang):</b><br/>
  (1) Pull <code>934203c</code> menambahkan <b>9 NPC jalanan baru</b> (<code>StreetMale1..3</code>, <code>StreetFemale1..3</code>, <code>ChildPlay1..2</code>, <code>ChildWalk1</code>) yang masing-masing merender <code>AnimatedSprite3D</code> berkast bayangan (<code>cast_shadow=1</code>) + <code>ContactShadow</code> alpha + 2 <code>Label3D</code> + <code>Area3D</code>, serta 3 <code>Label3D</code> not musik melayang pada <code>BardNPC</code>. Hal ini menaikkan draw call di <code>Spawn</code> (<code>457 &rarr; 476</code>, +19 DC), <code>Timur Atas</code> (<code>348 &rarr; 357</code>, +9 DC), dan <code>Pusat Bawah</code> (<code>709 &rarr; 737</code>, +28 DC).<br/>
  (2) Pada VSync 60 Hz terkunci (<code>VSYNC_ENABLED</code>) di iGPU Radeon 7535HS, begitu frame time melewati sedikit saja ambang <b><code>16.67 ms</code></b> (mis. 17–22 ms karena tambahan 9 shadow-caster &amp; overdraw transparan, ditambah fluktuasi clock/daya laptop), VSync otomatis mengkuantisasi refresh ke 30–48 Hz — terlihat jelas di <code>Pusat Bawah</code> (<code>737 DC</code> &rarr; <code>33.1 FPS</code>), sedangkan <code>Barat Atas</code> (<code>267 DC</code>) tetap <b><code>60.0 FPS</code></b> dan <b>seluruh 12 interior tetap 58.7–60.8 FPS</b> (<code>market_hall 60.0</code>, <code>cottage_se 60.0</code>, <code>blacksmith 60.8</code>).<br/>
  (3) <i>Rekomendasi (belum diubah):</i> matikan <code>cast_shadow</code> pada 9 NPC ambient baru (cukup pakai <code>ContactShadow</code>) agar frame time kembali di bawah <code>16.67 ms</code>. Lampu kota tetap aman: maks statis <b>{tl.get('static_max_per_mesh','?')}/8</b>, jalan 3 putaran maks <b>{tw.get('walk_max_per_mesh','?')}/8</b> (<code>0 swap &gt; 8</code>), <b>ReturnAnchor {ret.get('passed',0)}/{ret.get('total',12)} PASS</b>.
</div>

<h2 class="pb">2. PENERAPAN NAMA NPC, DIALOG &amp; SCREENSHOT LABEL SEBELUM/SESUDAH</h2>
<p>Seluruh nama diterapkan hanya pada data/dialog/scene/dokumen (<code>building_interior.gd</code>, <code>kingdom_lobby_3d_builder.gd</code>, <code>kingdom_map.gd</code>, <code>kingdom_lobby.tscn</code>, <code>data/dialogue/kingdom_npcs.json</code>, <code>README.md</code>, <code>TODO.md</code>, <code>docs/npc_name_audit.md</code>, <code>tools/build_audit_contact_sheets.py</code>). Hasil grep <code>\b(Otto|OTTO|Aurelia|Bram|Lyra)\b</code> di seluruh berkas game aktif (<code>*.gd</code>, <code>*.tscn</code>, <code>*.json</code>) = <b>0 sisa</b> (ID dialog <code>baker_otto</code> dipertahankan sesuai instruksi).</p>

<table>
  <thead><tr><th>Lokasi / Node</th><th>Perubahan Diterapkan</th><th><code>sprite_key</code></th><th>Speaker Dialog</th><th>ID Dialog</th><th>Uji Dialog</th></tr></thead>
  <tbody>{"".join(npc_rows)}</tbody>
</table>

<div class="warnbox">
  <b>Laporan Duplikasi Sprite <code>SidewalkPatronA</code> &amp; <code>SidewalkPatronB</code> (TIDAK diubah sesuai perintah):</b><br/>
  &bull; <code>SidewalkPatronA</code> (<b>Warga Malam</b>, Pedagang Keliling) memakai <code>royal_guard.png</code> &rarr; <b>menduplikasi</b> Sir Gareth &amp; Sir Rowan. <i>Usulan alternatif:</i> <code>villager_male_3</code> atau <code>market_merchant</code>.<br/>
  &bull; <code>SidewalkPatronB</code> (<b>Penjelajah</b>, Petualang Kota) memakai <code>weapon_merchant.png</code> &rarr; <b>menduplikasi</b> Seraphina (Royal Armory). <i>Usulan alternatif:</i> <code>villager_male_1</code> atau <code>villager_female_2</code>.
</div>

<img class="vis" src="{uri_labels}" alt="Sebelum vs Sesudah Label NPC"/>
<div class="caption">Gambar 2.1 — Pembanding screenshot label &amp; sprite Sebelum (kiri) vs Sesudah (kanan) untuk Ottilie (interior &amp; pintu luar), Aurel, Brenna, Lyon, Master Corvus, Elena, dan Warga Malam.</div>

<h2 class="pb">3. UJI COBA TAHAP 14A — SATU LEMBAR PROP (`aset/blacksmith`, 10 Aset, Staged)</h2>
<p>Uji coba dikerjakan <b>hanya</b> untuk 1 lembar <code>5×2</code> (10 prop dari <code>aset/blacksmith</code>: 2 P1 + 8 P2) menggunakan <b>BLOK GAYA BAKU</b> &amp; templat Prop Grid di <code>docs/nano_banana_batch_plan.md</code>, lalu diproses lewat <code>tools/process_nano_banana_sheet.py</code> ke folder staging <code>scratch/trial_14a_blacksmith/staged/</code> (<b>0 berkas di <code>assets/</code> diubah</b>, tanpa membuat cabang baru, tanpa push).</p>

<h3>3.1 Lembar Mentah Nano Banana &amp; Garis Potong Grid 5×2</h3>
<img class="vis" style="width:94%" src="{uri_sliced}" alt="Lembar Mentah dan Garis Potong Grid 5x2"/>
<div class="caption">Gambar 3.1 — Lembar mentah Nano Banana (<code>16:9</code>, latar <code>#FF00FF</code>, 1 kali generasi, 0 ulangan) dengan overlay garis potong grid 5×2 (10/10 objek terpisah bersih tanpa bersentuhan).</div>

<h3>3.2 Hasil Akhir 10 Prop Diperbesar 4× (Staged Nearest-Neighbor + Kuantisasi 36 Warna)</h3>
<img class="vis" src="{uri_4x}" alt="10 Prop Blacksmith Diperbesar 4x"/>
<div class="caption">Gambar 3.2 — Hasil potong &amp; pemrosesan akhir 10 prop <code>aset/blacksmith</code> diperbesar 4× di atas latar catur transparan.</div>

<h2 class="pb">3.3 Hasil Validator, Simulasi Komposit &amp; Analisis Temuan Uji Coba 14A</h2>
<table>
  <thead><tr><th class="num">#</th><th>Berkas Target (Staged)</th><th>Prioritas</th><th class="num">Ukuran</th><th class="num">Luma Tepi</th><th>Hasil Validator &amp; Catatan</th></tr></thead>
  <tbody>{"".join(p14_rows)}</tbody>
</table>

<h3>Simulasi Komposit Penempatan di Interior Blacksmith (Komposit Gambar, BUKAN Ganti Berkas)</h3>
<img class="vis" src="{uri_comp}" alt="Simulasi Komposit 14A di Interior Blacksmith"/>
<div class="caption">Gambar 3.3 — Perbandingan interior <code>blacksmith</code> saat ini (prop PIL, kiri) vs simulasi komposit 10 prop hasil uji coba 14A (kanan, 0 aset di <code>assets/</code> diubah).</div>

<h3>Analisis Masalah Gaya, Luma, Skala &amp; Jumlah Ulangan</h3>
<table>
  <thead><tr><th>Aspek Evaluasi</th><th>Temuan Aktual Uji Coba 14A</th><th>Dampak &amp; Rekomendasi Sebelum 14A Penuh</th></tr></thead>
  <tbody>
    <tr><td><b>Jumlah Ulangan</b></td><td><b>0 ulangan (1 panggilan generasi saja)</b> menghasilkan 10/10 prop utuh, perspektif 3/4 konsisten, dan jarak grid 5×2 bersih tanpa menempel tepi.</td><td>Efisiensi batch sangat tinggi (1 panggilan = 10 prop).</td></tr>
    <tr><td><b>Gaya &amp; Chroma Key</b></td><td>Gaya piksel HD-2D sangat menyatu dengan Borin (<code>blacksmith.png</code>) &amp; Grace (<code>mc_cewe_sheet.png</code>). Uap air <code>slack_tub</code> bersih tanpa halo pink; ditemukan <b>2 piksel sisa magenta</b> di celah sempit kaki <code>prop_forge_bellows.png</code>.</td><td>Tingkatkan <code>chroma_tol</code> ke <code>85</code> atau perluas pass despill 2-piksel untuk celah dalam objek berkaki.</td></tr>
    <tr><td><b>Luma Tepi (Kritis)</b></td><td>Seluruh 10/10 prop mencetak luma <b><code>50.3 – 59.2</code></b> &rarr; gagal tipis terhadap ambang validator <code>60.0–100.0</code> (kurang 0.8–9.7 poin), padahal jauh lebih lembut dari PIL lama (<code>21–38</code>) dan tidak memakai hitam pekat <code>#000000</code>. Penyebab: (a) palet besi/arang/jelaga memang gelap, (b) rumus despill di <code>process_nano_banana_sheet.py</code> (<code>max(48, g+10)</code>) menarik pinggiran turun ke ~50.</td><td><b>Usulan sebelum Tahap 14A penuh:</b> naikkan batas bawah warna despill di <code>process_nano_banana_sheet.py</code> dari <code>48 &rarr; 64</code> (atau turunkan ambang luma prop besi/gelap ke <code>50–100</code>) agar tidak membuang kuota untuk regenerasi yang tidak perlu.</td></tr>
    <tr><td><b>Skala vs Karakter</b></td><td>Dalam simulasi komposit terhadap Borin (<code>1.50 m</code>) dan Grace (<code>1.47 m</code>), ukuran <code>enhance_anvil</code> (<code>96×80</code>), <code>grindstone</code>, <code>slack_tub</code>, <code>tool_rack</code>, dan <code>ingot_stacks</code> proporsional dan terbaca jauh lebih bervolume tanpa menutupi karakter.</td><td>Dimensi manifest <code>aset/blacksmith</code> siap dipakai tanpa ubah <code>blacksmith_interior.gd</code>.</td></tr>
  </tbody>
</table>

<div class="okbox">
  <b>Status Akhir &amp; Kepatuhan Aturan:</b> <code>check_godot_project.py</code> = <b>0 errors, 0 warnings</b> (711 berkas) | <b>ReturnAnchor 12/12 PASS</b> | <b>12/12 NPC + Enhance Borin PASS</b> | Save baseline <code>A48B69C12FD71295...AF262FA7</code> <b>UTUH</b> | Folder karakter <b>TERKUNCI</b> (0 berkas berubah) | 0 aset 14A dipasang ke <code>assets/</code> | Tidak membuat cabang / tidak push. Berhenti menunggu persetujuan.
</div>

</body>
</html>
"""


def main() -> None:
    qa = json.loads((SCRATCH / "audit_master_fix14a.json").read_text(encoding="utf-8"))
    qa_15a = json.loads((SCRATCH / "audit_master_after.json").read_text(encoding="utf-8"))
    lbl_b = json.loads((SCRATCH / "npc_labels" / "results_before.json").read_text(encoding="utf-8"))
    lbl_a = json.loads((SCRATCH / "npc_labels" / "results_after.json").read_text(encoding="utf-8"))
    pipe = json.loads((SCRATCH / "trial_14a_blacksmith" / "pipeline_report.json").read_text(encoding="utf-8"))
    save_p = Path(r"C:/Users/HERITAGE/AppData/Roaming/Godot/app_userdata/Nocturne Seal/nocturne_save.json")
    save_sha = hashlib.sha256(save_p.read_bytes()).hexdigest().upper()

    html = build_html(qa, qa_15a, lbl_b, lbl_a, pipe, save_sha)
    html_path = SCRATCH / "laporan_fix14a.html"
    raw_pdf = SCRATCH / "laporan_fix14a_raw.pdf"
    html_path.write_text(html, encoding="utf-8")

    browser = find_browser()
    cmd = [
        str(browser),
        "--headless",
        "--disable-gpu",
        "--no-sandbox",
        "--no-pdf-header-footer",
        f"--print-to-pdf={raw_pdf}",
        html_path.resolve().as_uri(),
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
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
            pymupdf.Point(28, rect.height - 24),
            pymupdf.Point(rect.width - 28, rect.height - 24),
            color=(0.78, 0.81, 0.87),
            width=0.5,
        )
        page.insert_text(
            pymupdf.Point(28, rect.height - 14),
            "Nocturne Seal | Laporan Koreksi Tata Letak, Nama NPC & Uji Coba Tahap 14A (aset/blacksmith)",
            fontsize=6.9,
            fontname="helv",
            color=(0.35, 0.39, 0.48),
        )
        page.insert_text(
            pymupdf.Point(rect.width - 82, rect.height - 14),
            f"Halaman {idx + 1} / {total}",
            fontsize=6.9,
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
