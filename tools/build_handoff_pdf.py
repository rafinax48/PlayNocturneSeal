"""Build A4 PDF report for Paket Serah-Terima Aset Nano Banana (<= 7 cols/table) via Chromium + PyMuPDF."""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path
import pymupdf

ROOT = Path(__file__).resolve().parent.parent
ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH = ART_DIR / "scratch"
OUT_PDF = ART_DIR / "Laporan_Paket_Serah_Terima_Aset_Nocturne_Seal.pdf"
PREVIEW_DIR = SCRATCH / "pdf_preview_handoff"
PREVIEW_DIR.mkdir(parents=True, exist_ok=True)


def parse_manifest() -> list[dict]:
    text = (ROOT / "docs" / "asset_manifest.md").read_text(encoding="utf-8")
    row_re = re.compile(
        r"^\|\s*(\d+)\s*\|\s*`([^`]+)`\s*\|\s*`(\d+x\d+)`\s*\|\s*`([^`]+)`\s*\|\s*([^|]+?)\s*\|\s*\*\*(P\d)\*\*\s*\|\s*`([^`]+)`\s*\|$",
        re.MULTILINE,
    )
    out = []
    for m in row_re.finditer(text):
        out.append({
            "no": int(m.group(1)),
            "path": m.group(2),
            "size": m.group(3),
            "building": m.group(4),
            "category": m.group(5).strip(),
            "priority": m.group(6),
            "branch": m.group(7),
        })
    return out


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


def build_html(rows: list[dict], test_a: dict, test_b: dict, save_info: dict) -> str:
    branch_meta = [
        ("aset/npc-sprites", "5 Sprite NPC PIL (market_hall, library, noble_manor, blacksmith, tavern)"),
        ("aset/market-bakery", "cottage_se (16), market_hall (14), apothecary (1), house_se (1)"),
        ("aset/library-manor", "library (20), noble_manor (20)"),
        ("aset/tavern-blacksmith", "blacksmith (23), tavern (31), shared api (4)"),
    ]
    br_rows = []
    tot_p1 = tot_p2 = tot_p3 = 0
    for br, desc in branch_meta:
        sub = [r for r in rows if r["branch"] == br]
        p1 = sum(1 for r in sub if r["priority"] == "P1")
        p2 = sum(1 for r in sub if r["priority"] == "P2")
        p3 = sum(1 for r in sub if r["priority"] == "P3")
        tot_p1 += p1
        tot_p2 += p2
        tot_p3 += p3
        br_rows.append(
            f"<tr><td><code>{br}</code></td><td>{desc}</td>"
            f"<td class='num'><b>{len(sub)}</b></td><td class='num'>{p1}</td>"
            f"<td class='num'>{p2}</td><td class='num'>{p3}</td></tr>"
        )
    br_rows.append(
        f"<tr style='font-weight:700;background:#eef3fb'><td>TOTAL (0 Overlap)</td>"
        f"<td>Seluruh aset PIL dari TODO.md (terverifikasi ada di disk)</td>"
        f"<td class='num'>{len(rows)}</td><td class='num'>{tot_p1}</td>"
        f"<td class='num'>{tot_p2}</td><td class='num'>{tot_p3}</td></tr>"
    )

    # Combine validator test results (Test A + Test B)
    all_tests = []
    for tag, data in [("Uji Utama (PIL NPC)", test_a["results"][0]),
                      ("Uji Utama (PIL Tekstur)", test_a["results"][1]),
                      ("Uji Tambahan (PIL NPC)", test_b["results"][0]),
                      ("Uji Tambahan (PIL Prop)", test_b["results"][1]),
                      ("Kontrol (Nano Banana)", test_b["results"][2])]:
        c = data["checks"]
        st_cls = "ok" if data["ok"] else "bad"
        st_txt = "PASS" if data["ok"] else "FAIL"
        note = "; ".join(data["issues"]) if data["issues"] else "Cocok manifest, dimensi, & aturan"
        all_tests.append(
            f"<tr><td>{tag}</td><td><code>{data['path'].split('/')[-1]}</code></td>"
            f"<td class='num'>{c.get('size_actual')} ({'OK' if c.get('size_ok') and c.get('manifest_match') else 'FAIL'})</td>"
            f"<td class='num'>{c.get('edge_luma_status')}</td>"
            f"<td>{c.get('kuroha_bbox')}</td>"
            f"<td class='{st_cls}'>{st_txt}</td><td>{note}</td></tr>"
        )

    p1_rows = []
    for r in [x for x in rows if x["priority"] == "P1"]:
        p1_rows.append(
            f"<tr><td class='num'>{r['no']}</td><td><code>{r['path']}</code></td>"
            f"<td class='num'><code>{r['size']}</code></td><td><code>{r['building']}</code></td>"
            f"<td>{r['category']}</td><td><code>{r['branch']}</code></td></tr>"
        )

    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<style>
  @page {{ size: A4 portrait; margin: 11mm 11mm 13mm 11mm; }}
  * {{ box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
  body {{ font-family: "Segoe UI", Arial, sans-serif; font-size: 7.8pt; line-height: 1.35; color: #1d2028; margin: 0; }}
  h1 {{ font-size: 13.0pt; color: #1c2438; margin: 0 0 3pt 0; border-bottom: 2pt solid #2f4166; padding-bottom: 3pt; }}
  h2 {{ font-size: 9.8pt; color: #243456; margin: 8pt 0 3.5pt 0; border-bottom: 0.8pt solid #c4ccd9; padding-bottom: 2pt; break-after: avoid; }}
  p {{ margin: 2.5pt 0 4.5pt 0; }}
  ul, ol {{ margin: 2.5pt 0 4.5pt 14pt; padding: 0; }}
  li {{ margin-bottom: 2pt; }}
  code {{ font-family: Consolas, "Courier New", monospace; font-size: 7.0pt; background: #eef2f8; padding: 0.5pt 2.5pt; border-radius: 2pt; }}
  th code {{ background: rgba(255, 255, 255, 0.16); color: #ffffff; }}
  pre {{ font-family: Consolas, "Courier New", monospace; font-size: 6.8pt; line-height: 1.32; background: #f4f6fb; border: 0.6pt solid #c8d1e0; border-left: 3pt solid #263554; padding: 6pt 7pt; white-space: pre-wrap; margin: 4pt 0; break-inside: avoid; }}
  .meta {{ font-size: 7.2pt; color: #4a5366; margin-bottom: 4.5pt; line-height: 1.4; }}
  .okbox {{ background: #eff9f2; border-left: 3pt solid #196b38; padding: 4.5pt 7pt; margin: 4pt 0; font-size: 7.5pt; break-inside: avoid; }}
  .warnbox {{ background: #fff8eb; border-left: 3pt solid #b86e00; padding: 4.5pt 7pt; margin: 4pt 0; font-size: 7.3pt; break-inside: avoid; }}
  table {{ width: 100%; border-collapse: collapse; margin: 3.5pt 0 5.5pt 0; font-size: 7.0pt; break-inside: avoid; }}
  thead {{ display: table-header-group; }}
  tr {{ break-inside: avoid; }}
  th {{ background: #263554; color: #ffffff; text-align: left; padding: 2.8pt 3.8pt; font-weight: 600; border: 0.5pt solid #263554; }}
  td {{ padding: 2.4pt 3.8pt; border: 0.5pt solid #cfd6e2; vertical-align: top; }}
  tbody tr:nth-child(even) td {{ background: #f7f9fc; }}
  .num {{ text-align: right; white-space: nowrap; }}
  .ok {{ color: #196b38; font-weight: 700; }}
  .bad {{ color: #a62b2b; font-weight: 700; }}
  .pb {{ break-before: page; page-break-before: always; }}
</style>
</head>
<body>

<h1>Laporan Paket Serah-Terima Aset Nano Banana — Nocturne Seal</h1>
<div class="meta">
  <b>Proyek:</b> Nocturne Seal (Godot 4.7.2, GL Compatibility) &nbsp;|&nbsp;
  <b>Branch Aktif:</b> <code>feat/rombak-12-bangunan</code> &nbsp;|&nbsp;
  <b>Checkpoint Pra-Serah-Terima:</b> <code>5abd3f9</code><br/>
  <b>Status Push:</b> Tidak ada push yang dilakukan &nbsp;|&nbsp;
  <b>Status Aset &amp; Tahap 14A:</b> 0 aset diganti, Tahap 14A belum dimulai<br/>
  <b>Verifikasi:</b> <code>check_godot_project.py</code> 0 errors, 0 warnings (691 berkas) &nbsp;|&nbsp;
  <b>Save:</b> Tidak disentuh (mtime <code>{save_info['mtime']}</code>, SHA-256 <code>{save_info['sha256'][:12]}...{save_info['sha256'][-6:]}</code>)
</div>

<div class="okbox">
  <b>Ringkasan Paket:</b> Seluruh 6 komponen paket serah-terima selesai disiapkan agar beberapa kontributor dapat mengganti aset PIL ke Nano Banana secara paralel tanpa konflik: (1) audit remote Git, (2) penguatan <code>.gitignore</code>, (3) panduan <code>docs/CONTRIBUTING_ASET.md</code> + contoh PR dummy, (4) manifest lengkap <code>docs/asset_manifest.md</code> (<b>135 berkas PIL</b>, 0 overlap di 4 cabang), dan (5) skrip validator otomatis <code>tools/validate_asset_pr.py</code> yang sudah diuji pada aset eksisting.
</div>

<h2>1. Audit Remote Git &amp; Kebijakan Push</h2>
<p>
  Pemeriksaan <code>git remote -v</code> menunjukkan repositori <b>sudah memiliki remote</b>:
  <code>origin &rarr; https://github.com/rafinax48/PlayNocturneSeal.git</code> (fetch &amp; push), dengan cabang aktif <code>feat/rombak-12-bangunan</code>.
  Sesuai instruksi, <b>tidak ada perintah <code>git push</code> yang dijalankan</b> sebelum Anda menyetujui.
</p>
<div class="warnbox">
  <b>Jika nanti ingin memakai repo privat terpisah khusus kolaborasi aset:</b> (1) Buat repo privat baru di GitHub (tanpa README/gitignore awal), (2) tambahkan remote baru <code>git remote add private https://github.com/&lt;user&gt;/&lt;repo-privat&gt;.git</code>, (3) setelah Anda setujui, dorong cabang kerja dengan <code>git push -u private feat/rombak-12-bangunan</code>, lalu buat 4 cabang aset dari cabang tersebut.
</div>

<h2>2. Audit &amp; Penguatan <code>.gitignore</code></h2>
<table>
  <thead>
    <tr><th style="width:20%">Kategori</th><th style="width:32%">Pola di <code>.gitignore</code></th><th style="width:16%">Uji <code>check-ignore</code></th><th style="width:32%">Keterangan</th></tr>
  </thead>
  <tbody>
    <tr><td><b>Save Game</b></td><td><code>nocturne_save.json</code>, <code>*nocturne_save*.json</code>, <code>*.save</code></td><td class="ok">DIABAIKAN</td><td>Save lokal tidak bisa tidak sengaja ter-commit.</td></tr>
    <tr><td><b>Kunci API &amp; Rahasia</b></td><td><code>*.key</code>, <code>*.pem</code>, <code>*.p12</code>, <code>*api_key*</code>, <code>*secret*</code>, <code>credentials*.json</code></td><td class="ok">DIABAIKAN</td><td>Melindungi kredensial Nano Banana / API lain.</td></tr>
    <tr><td><b>File <code>.env</code></b></td><td><code>.env</code>, <code>.env.*</code> (kecuali <code>!.env.example</code>)</td><td class="ok">DIABAIKAN</td><td>Variabel lingkungan lokal aman.</td></tr>
    <tr><td><b>Cache Python &amp; OS</b></td><td><code>__pycache__/</code>, <code>*.py[cod]</code>, <code>.pytest_cache/</code>, <code>scratch/</code>, <code>Thumbs.db</code></td><td class="ok">DIABAIKAN</td><td>Mencegah sampah cache &amp; bahan mentah masuk repo.</td></tr>
    <tr><td><b>Cache Godot</b></td><td><code>.godot/</code>, <code>*.translation</code>, <code>.godot_exe_path.txt</code></td><td class="ok">TERDAFTAR*</td><td>*Catatan: berkas lama di <code>.godot/</code> terlanjur terlacak di index dari commit sebelumnya; gunakan <code>git rm -r --cached .godot</code> bila ingin melepas pelacakan tanpa menghapus file lokal.</td></tr>
  </tbody>
</table>

<h2>3. Ringkasan Panduan Kontribusi (<code>docs/CONTRIBUTING_ASET.md</code>)</h2>
<table>
  <thead>
    <tr><th style="width:24%">Aspek Panduan</th><th style="width:76%">Aturan yang Ditetapkan di <code>docs/CONTRIBUTING_ASET.md</code></th></tr>
  </thead>
  <tbody>
    <tr><td><b>Nama &amp; Ukuran Berkas</b></td><td>Wajib <b>100% identik</b> dengan <code>docs/asset_manifest.md</code> (format PNG RGBA/RGB, skala <code>32 px/m</code>, filter <code>Nearest</code>, tekstur seamless uji 3&times;3).</td></tr>
    <tr><td><b>Folder Diizinkan</b></td><td><b>HANYA <code>assets/</code> dan <code>docs/</code></b> (sesuai daftar berkas cabang kerja masing-masing).</td></tr>
    <tr><td><b>Larangan Keras</b></td><td>Dilarang mengubah <code>.gd</code>, <code>.tscn</code>, <code>.tres</code>, <code>project.godot</code>, <code>data/*.json</code>, atau <code>nocturne_save.json</code>.</td></tr>
    <tr><td><b>Pemroses Lembar <code>tools/</code></b></td><td>Daftar lengkap skrip pemotong/pemroses lembar per bangunan (<code>process_nanobanana_assets.py</code>, <code>process_*_props.py</code>, <code>generate_*_textures.py</code>).</td></tr>
    <tr><td><b>Verifikasi Wajib</b></td><td>(1) <code>python tools/validate_asset_pr.py --base feat/rombak-12-bangunan</code>, (2) <code>check_godot_project.py</code> (0 error, 0 warning), (3) <code>tools/audit_master_qa.tscn</code> dengan <code>NOCTURNE_NO_SAVE=1</code>.</td></tr>
    <tr><td><b>Format PR</b></td><td>Judul berprefix cabang, daftar berkas + ukuran + hasil validator, screenshot sebelum/sesudah (kamera seragam), dan checklist kepatuhan.</td></tr>
  </tbody>
</table>

<div class="pb"></div>
<h2>4. Distribusi Manifest Aset PIL (<code>docs/asset_manifest.md</code>)</h2>
<p>
  Audit menyeluruh atas daftar <code>TAHAP GANTI ASET NANO BANANA</code> di <code>TODO.md</code> dan berkas di disk menghasilkan <b>135 berkas PIL unik</b> (129 aset bangunan Tahap 7–12 + 6 aset tambahan: <code>door_apothecary_oak_arched.png</code>, <code>stone_knight_exterior.png</code>, dan 4 lapisan <code>flame_*.png</code>), melampaui estimasi awal 128 berkas agar tidak ada aset tertinggal. Semua 135 berkas diverifikasi ada di disk dan dipetakan ke 4 cabang dengan <b>0 tumpang-tindih</b>:
</p>
<table>
  <thead>
    <tr><th style="width:23%">Cabang Disarankan</th><th style="width:45%">Cakupan Bangunan / Kategori</th><th class="num" style="width:9%">Total</th><th class="num" style="width:7%">P1</th><th class="num" style="width:8%">P2</th><th class="num" style="width:8%">P3</th></tr>
  </thead>
  <tbody>{''.join(br_rows)}</tbody>
</table>
<p style="font-size:7.0pt;color:#4a5366;">
  <i>Daftar lengkap seluruh 135 berkas (No, Berkas, Ukuran eksak dari disk, Bangunan, Kategori, Prioritas, Cabang) tersimpan sebagai sumber tunggal di <code>docs/asset_manifest.md</code>.</i>
</p>

<h2>5. Spesifikasi &amp; Hasil Uji Nyata <code>tools/validate_asset_pr.py</code></h2>
<p>
  Skrip <code>tools/validate_asset_pr.py</code> mem-parse langsung <code>docs/asset_manifest.md</code> dan memeriksa 4 gerbang otomatis: (1) <b>Git scope guard</b> (menolak semua perubahan <code>.gd</code>/<code>.tscn</code> atau di luar <code>assets/</code> &amp; <code>docs/</code>), (2) <b>Kecocokan nama &amp; dimensi PNG</b> terhadap manifest, (3) <b>Luma tepi sprite</b> piksel batas transparan dalam rentang <b>60–100</b> (Rec.709; tekstur opak ditandai <code>N/A</code>), dan (4) <b>Proporsi tinggi &amp; lebar NPC terhadap Kuroha</b> frame-0 (<code>34&times;57 px</code> pada sel <code>64&times;64</code>; target tinggi <code>0.90&times;–1.08&times;</code>, lebar &le; <code>1.45&times;</code>).
</p>
<table>
  <thead>
    <tr><th style="width:14%">Skenario Uji</th><th style="width:21%">Berkas Diuji</th><th class="num" style="width:13%">Ukuran &amp; Manifest</th><th class="num" style="width:13%">Luma Tepi (60–100)</th><th style="width:13%">Proporsi Kuroha</th><th style="width:6%">Hasil</th><th style="width:20%">Temuan Validator</th></tr>
  </thead>
  <tbody>{''.join(all_tests)}</tbody>
</table>
<p style="font-size:7.0pt;color:#4a5366;">
  <i>Interpretasi: Validator berhasil membedakan secara tepat aset PIL bergaris hitam pekat (<code>merchant_pip.png</code> luma 21.7 &amp; terlalu lebar 1.53&times;, <code>borin_blacksmith.png</code> luma 38.0, <code>prop_tavern_bar_kegs.png</code> luma 35.6), meloloskan tekstur opak yang ukurannya cocok (<code>roof_tavern_cedar_shingle.png</code>), serta memverifikasi sprite Nano Banana acuan (<code>botanist_nona.png</code> lolos luma 77.7 &amp; tinggi 1.00&times; Kuroha namun diblokir agar tidak menimpa aset non-manifest).</i>
</p>

<h2>6. Verifikasi Integritas Proyek &amp; Save</h2>
<table>
  <thead>
    <tr><th style="width:28%">Pemeriksaan</th><th style="width:28%">Hasil Terukur</th><th style="width:34%">Keterangan</th><th style="width:10%">Status</th></tr>
  </thead>
  <tbody>
    <tr><td><b><code>check_godot_project.py</code></b></td><td>0 errors, 0 warnings (691 berkas)</td><td>Tidak ada referensi/scene/skrip yang rusak</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>Kode &amp; Aset Game</b></td><td>0 berkas <code>.gd</code>/<code>.tscn</code>/<code>assets/</code> diubah</td><td>Hanya dokumen, <code>.gitignore</code>, &amp; skrip validator baru</td><td class="ok">TERJAGA</td></tr>
    <tr><td><b>Integritas Save Lokal</b></td><td>SHA-256 <code>{save_info['sha256'][:12]}...{save_info['sha256'][-6:]}</code></td><td>Terakhir diubah <code>{save_info['mtime']}</code> (tidak disentuh sesi ini)</td><td class="ok">UTUH</td></tr>
    <tr><td><b>Kebijakan Push &amp; Tahap 14A</b></td><td>Belum push; Tahap 14A belum mulai</td><td>Seluruh perubahan hanya di-commit lokal di <code>feat/rombak-12-bangunan</code></td><td class="ok">PATUH</td></tr>
  </tbody>
</table>

<div class="pb"></div>
<h2>7. Contoh PR Dummy (Teks Siap Pakai — Salinan dari <code>docs/CONTRIBUTING_ASET.md</code>)</h2>
<pre>### Judul PR
[Aset/npc-sprites] Ganti sprite PIL Merchant Pip &amp; Librarian Aurelia ke Nano Banana

### Ringkasan
Mengganti 2 sprite NPC placeholder buatan skrip PIL dengan aset piksel-art Nano Banana yang mengikuti lembar gaya HD-2D Nocturne Seal (garis luar lembut luma 60–100, tinggi figur setara Kuroha 57 px dalam sel 64×64, 2 frame idle horizontal).

### Cabang &amp; Cakupan
- Source branch: aset/npc-sprites
- Target branch: feat/rombak-12-bangunan
- Folder tersentuh: HANYA assets/sprites/npcs/ (0 berkas .gd/.tscn berubah)

### Daftar Berkas yang Diganti
| Berkas                                   | Ukuran | Bangunan    | Luma Tepi   | Rasio Tinggi vs Kuroha |
| assets/sprites/npcs/merchant_pip.png     | 128x64 | market_hall | 78.4 (PASS) | 1.00x (57/57 px, PASS) |
| assets/sprites/npcs/librarian_aurelia.png| 128x64 | library     | 74.2 (PASS) | 0.98x (56/57 px, PASS) |

### Screenshot Sebelum vs Sesudah (Kamera Seragam audit_master_qa.tscn)
- Sebelum (PIL): [lampirkan ext/int market_hall &amp; library sebelum]
- Sesudah (Nano Banana): [lampirkan ext/int market_hall &amp; library sesudah]

### Bukti Validasi Otomatis
- python tools/validate_asset_pr.py --base feat/rombak-12-bangunan -&gt; PASS (2/2 berkas lolos)
- python .agent/skills/godot-nodes-scenes/scripts/check_godot_project.py . -&gt; 0 errors, 0 warnings
- NOCTURNE_NO_SAVE=1 godot --path . res://tools/audit_master_qa.tscn --resolution 1280x720 -&gt; 0 Godot errors, interior 60.0 FPS, dialog Pip &amp; Aurelia OK

### Checklist Wajib
[x] Nama berkas &amp; ukuran piksel 100% cocok dengan docs/asset_manifest.md
[x] Tidak ada berkas .gd, .tscn, .tres, atau project.godot yang diubah
[x] Tidak ada kunci API, .env, atau nocturne_save.json yang ikut ter-commit
[x] Screenshot sebelum &amp; sesudah diambil dari dalam game (NOCTURNE_NO_SAVE=1)</pre>

<h2>8. Lampiran: Daftar 31 Aset Prioritas P1 (Dari Total 135 Aset di <code>docs/asset_manifest.md</code>)</h2>
<table>
  <thead>
    <tr><th class="num" style="width:5%">No</th><th style="width:42%">Berkas</th><th class="num" style="width:10%">Ukuran</th><th style="width:13%">Bangunan</th><th style="width:11%">Kategori</th><th style="width:19%">Cabang Disarankan</th></tr>
  </thead>
  <tbody>{''.join(p1_rows)}</tbody>
</table>

</body>
</html>
"""


def main() -> None:
    rows = parse_manifest()
    test_a = json.loads((SCRATCH / "validate_test_a.json").read_text(encoding="utf-8"))
    test_b = json.loads((SCRATCH / "validate_test_b.json").read_text(encoding="utf-8"))
    save_info = json.loads((SCRATCH / "save_info_handoff.json").read_text(encoding="utf-8-sig"))

    html_path = SCRATCH / "laporan_handoff.html"
    html_path.write_text(build_html(rows, test_a, test_b, save_info), encoding="utf-8")

    browser = find_browser()
    raw_pdf = SCRATCH / "laporan_handoff_raw.pdf"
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
            pymupdf.Point(32, rect.height - 26),
            pymupdf.Point(rect.width - 32, rect.height - 26),
            color=(0.78, 0.81, 0.87),
            width=0.5,
        )
        page.insert_text(
            pymupdf.Point(32, rect.height - 16),
            "Nocturne Seal | Laporan Paket Serah-Terima Aset Nano Banana",
            fontsize=7.3,
            fontname="helv",
            color=(0.35, 0.39, 0.48),
        )
        page.insert_text(
            pymupdf.Point(rect.width - 88, rect.height - 16),
            f"Halaman {idx + 1} / {total}",
            fontsize=7.3,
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
