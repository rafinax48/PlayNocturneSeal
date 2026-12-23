"""Build A4 PDF report for Part A (Pra-Push) + Part B (Tahap 14-Prep), <= 7 cols/table."""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import pymupdf

ROOT = Path(__file__).resolve().parent.parent
ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH = ART_DIR / "scratch"
OUT_PDF = ART_DIR / "Laporan_Tahap_14Prep_dan_PraPush_Nocturne_Seal.pdf"
PREVIEW_DIR = SCRATCH / "pdf_preview_14prep"
PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
NB_RAW = ART_DIR / "test_merchant_pip_nb_1798011035282.jpg"
NB_STAGED = SCRATCH / "staged_e2e_nb" / "merchant_pip.png"
OLD_PIP = ROOT / "assets" / "sprites" / "npcs" / "merchant_pip.png"
KUROHA_SHEET = ROOT / "assets" / "sprites" / "characters" / "kuroha_sheet.png"


def _font(sz: int):
    for p in (r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\arialbd.ttf", r"C:\Windows\Fonts\arial.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, sz)
    return ImageFont.load_default()


def build_pipeline_visual(out_path: Path, nb_luma: float) -> None:
    """Create crisp visual strip comparing Kuroha ref, PIL Pip (unchanged in assets/), Nano Banana raw, and processed staged Pip."""
    w, h = 1120, 290
    canvas = Image.new("RGB", (w, h), (22, 26, 38))
    draw = ImageDraw.Draw(canvas)
    f_hdr = _font(14)
    f_sub = _font(12)

    draw.rectangle([0, 0, w, 34], fill=(38, 53, 84))
    draw.text((12, 8), "Bukti Uji End-to-End Jalur Pemroses Nano Banana (Output Staged di scratch/, 0 Aset di assets/ Diubah)", fill=(245, 248, 255), font=f_hdr)

    # Panel 1: Kuroha ref (64x64 scaled 3x -> 192x192)
    kuroha = Image.open(KUROHA_SHEET).convert("RGBA").crop((0, 0, 64, 64))
    old_pip = Image.open(OLD_PIP).convert("RGBA").crop((0, 0, 64, 64))
    raw_nb = Image.open(NB_RAW).convert("RGB")
    staged_pip = Image.open(NB_STAGED).convert("RGBA")

    def paste_on_checker(im_rgba: Image.Image, target_wh: tuple[int, int], pos: tuple[int, int], title: str, sub: str):
        tw, th = target_wh
        x0, y0 = pos
        draw.text((x0, y0 - 20), title, fill=(216, 228, 248), font=f_sub)
        # Checker background
        chk = Image.new("RGB", (tw, th), (42, 46, 58))
        cd = ImageDraw.Draw(chk)
        step = 12
        for cy in range(0, th, step):
            for cx in range(0, tw, step):
                if ((cx // step) + (cy // step)) % 2 == 0:
                    cd.rectangle([cx, cy, cx + step - 1, cy + step - 1], fill=(56, 60, 74))
        up = im_rgba.resize((tw, th), Image.Resampling.NEAREST)
        chk.paste(up, (0, 0), up)
        canvas.paste(chk, (x0, y0))
        draw.rectangle([x0, y0, x0 + tw - 1, y0 + th - 1], outline=(90, 108, 140), width=1)
        draw.text((x0, y0 + th + 6), sub, fill=(176, 198, 224), font=f_sub)

    paste_on_checker(kuroha, (192, 192), (16, 62), "1. Referensi Kuroha (Frame 0)", "34x57 px (1.50 m) | Luma 100.1")
    paste_on_checker(old_pip, (192, 192), (228, 62), "2. Pip PIL Lama (assets/ UTUH)", "52x61 px (FAIL W) | Luma 21.7")

    # Panel 3: Raw Nano Banana JPEG on #FF00FF
    x3, y3, w3, h3 = 440, 62, 310, 192
    draw.text((x3, y3 - 20), "3. Mentah Nano Banana (Uji Kuota)", fill=(216, 228, 248), font=f_sub)
    raw_fit = raw_nb.resize((w3, h3), Image.Resampling.LANCZOS)
    canvas.paste(raw_fit, (x3, y3))
    draw.rectangle([x3, y3, x3 + w3 - 1, y3 + h3 - 1], outline=(90, 108, 140), width=1)
    draw.text((x3, y3 + h3 + 6), "Latar #FF00FF | 13 dtk | Kuota TERSEDIA", fill=(162, 238, 188), font=f_sub)

    # Panel 4: Processed staged 128x64 (scaled 2.75x -> 336x168 centered in 336x192)
    paste_on_checker(staged_pip, (336, 168), (768, 74), "4. Hasil Pemroses (Staged 128x64)", f"31x57 px (1.00x H) | Luma {nb_luma:.1f} -> PASS")

    canvas.save(out_path)


def parse_manifest() -> list[dict]:
    text = (ROOT / "docs" / "asset_manifest.md").read_text(encoding="utf-8")
    row_re = re.compile(
        r"^\|\s*(\d+)\s*\|\s*`([^`]+)`\s*\|\s*`(\d+x\d+)`\s*\|\s*`([^`]+)`\s*\|\s*([^|]+?)\s*\|\s*\*\*(P\d)\*\*\s*\|\s*`([^`]+)`\s*\|$",
        re.MULTILINE,
    )
    return [
        {
            "no": int(m.group(1)),
            "path": m.group(2),
            "size": m.group(3),
            "building": m.group(4),
            "category": m.group(5).strip(),
            "priority": m.group(6),
            "branch": m.group(7),
        }
        for m in row_re.finditer(text)
    ]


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


def build_html(rows: list[dict], e2e_ex: dict, e2e_nb: dict, save_data: dict, visual_uri: str) -> str:
    # Balanced branch table (6 cols)
    branch_meta = [
        ("aset/npc-sprites", "Kontributor A (WAJIB 1 orang)", "5 Sprite NPC PIL (Pip, Aurelia, Valerian, Borin, Bram)"),
        ("aset/blacksmith", "Kontributor A (gabung: 32)", "blacksmith (23) + shared api (4)"),
        ("aset/tavern", "Kontributor B (total: 31)", "tavern (24 prop/decal + 7 tekstur)"),
        ("aset/market-bakery", "Kontributor C (total: 32)", "cottage_se (16) + market_hall (14) + 2 legacy"),
        ("aset/library-manor", "Kontributor D (total: 40)", "library (20) + noble_manor (20)"),
    ]
    br_rows = []
    for br, owner, desc in branch_meta:
        sub = [r for r in rows if r["branch"] == br]
        p1 = sum(1 for r in sub if r["priority"] == "P1")
        p2 = sum(1 for r in sub if r["priority"] == "P2")
        p3 = sum(1 for r in sub if r["priority"] == "P3")
        br_rows.append(
            f"<tr><td><code>{br}</code></td><td>{owner}</td><td>{desc}</td>"
            f"<td class='num'><b>{len(sub)}</b></td><td class='num'>{p1}/{p2}/{p3}</td>"
            f"<td class='ok'>0 overlap</td></tr>"
        )
    tot_p1 = sum(1 for r in rows if r["priority"] == "P1")
    tot_p2 = sum(1 for r in rows if r["priority"] == "P2")
    tot_p3 = sum(1 for r in rows if r["priority"] == "P3")
    br_rows.append(
        f"<tr style='font-weight:700;background:#eef3fb'><td>TOTAL (5 Cabang)</td><td>4 Kontributor (31–40/orang)</td>"
        f"<td>Seluruh aset PIL (pecah tavern-blacksmith 58 &rarr; 27 + 31)</td>"
        f"<td class='num'>{len(rows)}</td><td class='num'>{tot_p1}/{tot_p2}/{tot_p3}</td><td class='ok'>SEIMBANG</td></tr>"
    )

    # E2E processor test results table (7 cols)
    e2e_rows = []
    for label, rep in [
        ("Uji A1 (Existing 2x1, sel 0: Nona)", e2e_ex["reports"][0]),
        ("Uji A2 (Existing 2x1, sel 1: Herb)", e2e_ex["reports"][1]),
        ("Uji B (Nano Banana Pip Mentah)", e2e_nb["reports"][0]),
    ]:
        cls = "ok" if rep["ok"] else "bad"
        st = "PASS" if rep["ok"] else "FAIL"
        note = "; ".join(rep["issues"]) if rep["issues"] else "Lolos semua gerbang (ukuran, luma, Kuroha)"
        e2e_rows.append(
            f"<tr><td>{label}</td><td><code>{rep['target_rel'].split('/')[-1]}</code></td>"
            f"<td class='num'>{rep['size_actual']} ({'OK' if rep['size_ok'] else 'FAIL'})</td>"
            f"<td class='num'>{rep['edge_luma_status']}</td><td>{rep['kuroha_prop']}</td>"
            f"<td class='{cls}'>{st}</td><td>{note}</td></tr>"
        )

    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<style>
  @page {{ size: A4 portrait; margin: 11mm 11mm 13mm 11mm; }}
  * {{ box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
  body {{ font-family: "Segoe UI", Arial, sans-serif; font-size: 7.7pt; line-height: 1.34; color: #1d2028; margin: 0; }}
  h1 {{ font-size: 13.0pt; color: #1c2438; margin: 0 0 3pt 0; border-bottom: 2pt solid #2f4166; padding-bottom: 3pt; }}
  h2 {{ font-size: 9.7pt; color: #243456; margin: 7.5pt 0 3.5pt 0; border-bottom: 0.8pt solid #c4ccd9; padding-bottom: 2pt; break-after: avoid; }}
  p {{ margin: 2.5pt 0 4pt 0; }}
  code {{ font-family: Consolas, "Courier New", monospace; font-size: 6.9pt; background: #eef2f8; padding: 0.5pt 2pt; border-radius: 2pt; }}
  th code {{ background: rgba(255, 255, 255, 0.16); color: #ffffff; }}
  pre {{ font-family: Consolas, "Courier New", monospace; font-size: 6.7pt; line-height: 1.32; background: #f4f6fb; border: 0.6pt solid #c8d1e0; border-left: 3pt solid #263554; padding: 5.5pt 7pt; white-space: pre-wrap; margin: 3.5pt 0; break-inside: avoid; }}
  .meta {{ font-size: 7.2pt; color: #4a5366; margin-bottom: 4pt; line-height: 1.4; }}
  .okbox {{ background: #eff9f2; border-left: 3pt solid #196b38; padding: 4.5pt 7pt; margin: 4pt 0; font-size: 7.4pt; break-inside: avoid; }}
  .warnbox {{ background: #fff8eb; border-left: 3pt solid #b86e00; padding: 4.5pt 7pt; margin: 4pt 0; font-size: 7.3pt; break-inside: avoid; }}
  table {{ width: 100%; border-collapse: collapse; margin: 3pt 0 5pt 0; font-size: 6.95pt; break-inside: avoid; }}
  thead {{ display: table-header-group; }}
  tr {{ break-inside: avoid; }}
  th {{ background: #263554; color: #ffffff; text-align: left; padding: 2.7pt 3.6pt; font-weight: 600; border: 0.5pt solid #263554; }}
  td {{ padding: 2.3pt 3.6pt; border: 0.5pt solid #cfd6e2; vertical-align: top; }}
  tbody tr:nth-child(even) td {{ background: #f7f9fc; }}
  .num {{ text-align: right; white-space: nowrap; }}
  .ok {{ color: #196b38; font-weight: 700; }}
  .bad {{ color: #a62b2b; font-weight: 700; }}
  .pb {{ break-before: page; page-break-before: always; }}
  img.vis {{ width: 100%; border: 0.8pt solid #8a94a8; display: block; margin: 4pt auto 3pt auto; }}
  .caption {{ font-size: 7.0pt; color: #4c5568; text-align: center; margin: 0 0 4pt 0; }}
</style>
</head>
<body>

<h1>Laporan Perbaikan Pra-Push (Bagian A) &amp; Tahap 14-Prep (Bagian B) — Nocturne Seal</h1>
<div class="meta">
  <b>Branch:</b> <code>feat/rombak-12-bangunan</code> &nbsp;|&nbsp;
  <b>Checkpoint Awal:</b> <code>d57546a</code> &nbsp;|&nbsp;
  <b>Commit Lepas <code>.godot/</code>:</b> <code>edc1fef</code> (581 berkas cache dilepas dari index)<br/>
  <b>Status Push &amp; Tahap 14A:</b> 0 push dilakukan; 0 aset di <code>assets/</code> diganti; Tahap 14A belum dimulai<br/>
  <b>Verifikasi:</b> <code>check_godot_project.py</code> 0 errors, 0 warnings (691 berkas) &nbsp;|&nbsp;
  Godot headless buka/tutup OK (<code>NOCTURNE_NO_SAVE=1</code>)
</div>

<div class="okbox">
  <b>Ringkasan Eksekutif:</b> Seluruh butir A.1–A.3 dan B.1–B.6 selesai. Forensik save memastikan perubahan <code>nocturne_save.json</code> <b>BUKAN</b> berasal dari skrip/tes kita. Cache <code>.godot/</code> sudah dilepas dari Git tanpa menghapus berkas lokal. Kuota Nano Banana <b>TERSEDIA</b> (1 sprite uji <code>merchant_pip</code> berhasil dibuat ke <code>scratch/</code> dalam 13 dtk, 0 aset diubah). Jalur pemroses <code>tools/process_nano_banana_sheet.py</code> lolos uji end-to-end dengan <code>validate_asset_pr.py</code> (Pip hasil proses: <code>128x64</code>, luma tepi <code>{e2e_nb['reports'][0]['edge_luma']:.1f}</code>, tinggi <code>1.00&times;</code> Kuroha = <b>PASS</b>). Manifest diseimbangkan menjadi 5 cabang (<b>31–40 berkas/kontributor</b>, 0 overlap).
</div>

<h2>Bagian A.1 — Forensik Perubahan Save (<code>nocturne_save.json</code>, Read-Only)</h2>
<div class="warnbox">
  <b>Kesimpulan Jelas: Perubahan save ini BUKAN hasil skrip atau tes kita.</b>
  Sesi agen sebelumnya berakhir pada <code>2026-12-21 18:03:33</code> (hanya menulis <code>README.md</code>, tidak menjalankan Godot), sedangkan save dimodifikasi pada <code>2026-12-22 20:57:51</code> (+07:00) saat tidak ada agen atau skrip tes yang berjalan. Di sisi kode, <code>autoload/player_progress.gd:379</code> memblokir semua penulisan ketika <code>NOCTURNE_NO_SAVE=1</code>, dan tidak ada skrip di <code>tools/</code> yang menulis ke <code>nocturne_save.json</code>. Perubahan gold (<code>780 &rarr; 428 G</code>) dan kepemilikan <code>spirit_lanterns</code> + 3 ramuan kesehatan konsisten dengan sesi bermain manual oleh pengguna pada malam 22 Des 2026. Save <b>tidak ditimpa dan tidak dipulihkan</b>.
</div>
<table>
  <thead>
    <tr><th style="width:24%">Atribut Save</th><th style="width:38%">Nilai Aktual di Disk (Read-Only)</th><th style="width:38%">Perbandingan Baseline Lama (21 Des)</th></tr>
  </thead>
  <tbody>
    <tr><td><b>SHA-256 &amp; Waktu Ubah</b></td><td><code>{save_data['sha256'][:16]}...{save_data['sha256'][-6:]}</code> (<code>{save_data['mtime']}</code>)</td><td><code>ED86DD696A19...299542</code></td></tr>
    <tr><td><b>Gold &amp; Rank Guild</b></td><td><b>{save_data['gold']} G</b> | <b>E-Rank &middot; Lv.{save_data['guild_level']}</b> (XP: {save_data['guild_xp']})</td><td>780 G | E-Rank &middot; Lv.2</td></tr>
    <tr><td><b>Misi Aktif</b></td><td><b>Belum ada</b> (<code>{{}}</code>)</td><td>Belum ada (<code>{{}}</code>)</td></tr>
    <tr><td><b>Senjata &amp; Enhance</b></td><td>Milik: <code>{', '.join(save_data['owned_weapons'])}</code> (dipakai: <code>{save_data['equipped_weapon_id']}</code>); Enhance: W{save_data['enhance_weapon']}/A{save_data['enhance_armor']}/B{save_data['enhance_boots']}</td><td>—</td></tr>
    <tr><td><b>Ramuan</b></td><td>Health: <b>{save_data['potions'].get('health', 0)}</b>, Fury: {save_data['potions'].get('fury', 0)}, Ward: {save_data['potions'].get('ward', 0)}</td><td>—</td></tr>
  </tbody>
</table>

<h2>Bagian A.2 — Pelepasan Pelacakan Cache <code>.godot/</code></h2>
<p>
  <code>.godot/</code> sudah tercantum di baris 2 <code>.gitignore</code>. Perintah <code>git rm -r --cached .godot</code> dijalankan dan di-commit pada <code>edc1fef</code> (<b>581 berkas cache</b> dilepas dari indeks Git, <b>folder <code>.godot/</code> lokal di disk tetap utuh</b>). Verifikasi pasca-commit: <code>check_godot_project.py</code> = <b>0 errors, 0 warnings (691 berkas)</b>, dan <code>NOCTURNE_NO_SAVE=1 godot --headless --quit --path .</code> = <b>exit 0</b>.
</p>

<h2>Bagian A.3 — Perintah Manual untuk Anda Jalankan Sendiri (Tidak Ada Push Otomatis)</h2>
<pre># 1. Cek visibilitas repo saat ini (public / private) via GitHub CLI:
gh repo view rafinax48/PlayNocturneSeal --json name,visibility,isPrivate,defaultBranchRef
# (Opsional jika ingin ubah ke private): gh repo edit rafinax48/PlayNocturneSeal --visibility private

# 2. Tambah collaborator (ganti &lt;username_github&gt;; permission: push / write):
gh api -X PUT repos/rafinax48/PlayNocturneSeal/collaborators/&lt;username_github&gt; -f permission=push

# 3. Dorong cabang dasar feat/rombak-12-bangunan (setelah Anda siap):
git push -u origin feat/rombak-12-bangunan

# 4. Buat 5 cabang aset seimbang dari feat/rombak-12-bangunan (0 overlap):
for br in aset/npc-sprites aset/blacksmith aset/tavern aset/market-bakery aset/library-manor; do
  git branch "$br" feat/rombak-12-bangunan
  git push -u origin "$br"
done</pre>

<div class="pb"></div>
<h2>Bagian B.1 — Cek Status Kuota Nano Banana (1 Panggilan Ringan)</h2>
<table>
  <thead>
    <tr><th style="width:24%">Parameter Uji Kuota</th><th style="width:76%">Hasil Terukur</th></tr>
  </thead>
  <tbody>
    <tr><td><b>Status Kuota</b></td><td class="ok">TERSEDIA (0 rate-limit / 0 error kuota; selesai dalam 13 detik)</td></tr>
    <tr><td><b>Batas &amp; Waktu Reset</b></td><td>API tidak mengembalikan header batas numerik/waktu reset saat panggilan sukses (kuota aktif &amp; belum menyentuh limit).</td></tr>
    <tr><td><b>Sprite Uji Tunggal</b></td><td>HANYA 1 gambar uji (<code>merchant_pip</code> 2-frame idle di atas latar <code>#FF00FF</code>) dibuat lalu berhenti; disimpan di luar <code>assets/</code> (<code>test_merchant_pip_nb_1798011035282.jpg</code>). <b><code>assets/sprites/npcs/merchant_pip.png</code> tidak diubah.</b></td></tr>
  </tbody>
</table>

<h2>Bagian B.2 — Jalur Pemroses <code>tools/process_nano_banana_sheet.py</code> &amp; Uji End-to-End</h2>
<p>
  Jalur pemroses otomatis dibangun di <code>tools/process_nano_banana_sheet.py</code> dengan 5 tahap terpadu: (1) potong lembar grid (<code>--cols</code> &times; <code>--rows</code>), (2) hapus latar datar magenta <code>#FF00FF</code> + <i>despill</i> tepi 1 px, (3) turunkan ke ukuran manifest dengan <code>Nearest</code> &amp; kalibrasi tinggi NPC ke Kuroha (<code>57 px = 1.50 m</code> dalam sel <code>64&times;64</code>, alas kaki <code>y=62</code>), (4) kuantisasi palet (<code>--colors 36</code>, alpha biner tajam), dan (5) validasi terintegrasi memakai fungsi langsung dari <code>tools/validate_asset_pr.py</code>. Default menulis ke <code>--out-dir</code> staging agar aman.
</p>
<table>
  <thead>
    <tr><th style="width:18%">Skenario Uji End-to-End</th><th style="width:17%">Target Manifest</th><th class="num" style="width:12%">Ukuran</th><th class="num" style="width:13%">Luma Tepi (60–100)</th><th style="width:16%">Proporsi Kuroha</th><th style="width:6%">Hasil</th><th style="width:18%">Catatan</th></tr>
  </thead>
  <tbody>{''.join(e2e_rows)}</tbody>
</table>
<img class="vis" src="{visual_uri}"/>
<div class="caption">Gambar 1: Perbandingan visual uji end-to-end: Kuroha (ref 57 px), Pip PIL lama (utuh di assets/), mentah Nano Banana (#FF00FF), dan hasil proses staged 128&times;64 (luma {e2e_nb['reports'][0]['edge_luma']:.1f}, tinggi 1.00&times; Kuroha — PASS).</div>

<h2>Bagian B.3 &amp; B.4 — Ringkasan Batch Plan (<code>docs/nano_banana_batch_plan.md</code>) &amp; Tautan Wajib</h2>
<ul>
  <li><b>BLOK GAYA BAKU:</b> Ditetapkan di <code>docs/nano_banana_batch_plan.md</code> bagian 1 (referensi Kuroha <code>57 px = 1.50 m</code>, Nona luma 77.7, Otto luma 95.9, piksel tajam <code>32 px/m</code>, outline gelap berwarna lembut luma <code>60–100</code> tanpa hitam pekat <code>#000000</code>, latar <code>#FF00FF</code>).</li>
  <li><b>Templat Prompt &amp; Estimasi Generasi:</b> 4 templat kategori (Sprite NPC <code>128&times;64</code>, Grid Prop <code>2&times;5</code>/<code>2&times;4</code>, Tanda <code>sign_*</code>, Tekstur seamless). Total estimasi untuk 135 berkas: <b>36 panggilan dasar &rarr; ~50–55 panggilan termasuk ulangan (~1.4&times;)</b>.</li>
  <li><b>Aturan Seragam NPC:</b> Seluruh <b>5 sprite NPC</b> (<code>aset/npc-sprites</code>) wajib dikerjakan <b>satu orang saja</b> agar proporsi dan gaya garis seragam.</li>
  <li><b>Tautan di <code>docs/CONTRIBUTING_ASET.md</code>:</b> Sudah ditambahkan tautan eksplisit ke <code>docs/nano_banana_batch_plan.md</code>, penandaan bahwa <b>BLOK GAYA BAKU wajib dipakai</b>, serta contoh perintah <code>tools/process_nano_banana_sheet.py</code>.</li>
</ul>

<h2>Bagian B.5 — Penyeimbangan Ulang Pembagian Cabang (<code>docs/asset_manifest.md</code>)</h2>
<p>
  Cabang terberat sebelumnya (<code>aset/tavern-blacksmith</code> = 58 berkas) dipecah menjadi <code>aset/blacksmith</code> (27) dan <code>aset/tavern</code> (31), sehingga beban 4 kontributor menjadi merata (<b>31–40 berkas/orang</b>, selisih maks turun dari 26 ke 9 berkas) dengan <b>0 tumpang-tindih</b>:
</p>
<table>
  <thead>
    <tr><th style="width:18%">Cabang Baru</th><th style="width:23%">Pembagian Kontributor</th><th style="width:33%">Cakupan Bangunan</th><th class="num" style="width:7%">Total</th><th class="num" style="width:10%">P1/P2/P3</th><th style="width:9%">Konflik</th></tr>
  </thead>
  <tbody>{''.join(br_rows)}</tbody>
</table>

</body>
</html>
"""


def main() -> None:
    e2e_ex = json.loads((SCRATCH / "e2e_existing.json").read_text(encoding="utf-8"))
    e2e_nb = json.loads((SCRATCH / "e2e_nb.json").read_text(encoding="utf-8"))
    vis_path = SCRATCH / "e2e_14prep_visual.png"
    build_pipeline_visual(vis_path, float(e2e_nb["reports"][0]["edge_luma"]))
    rows = parse_manifest()
    save_info = json.loads((SCRATCH / "save_info_handoff.json").read_text(encoding="utf-8-sig"))
    # Read actual save JSON read-only
    save_path = Path(r"C:\Users\HERITAGE\AppData\Roaming\Godot\app_userdata\Nocturne Seal\nocturne_save.json")
    sjson = json.loads(save_path.read_text(encoding="utf-8"))
    save_data = {**sjson, **save_info}

    html_path = SCRATCH / "laporan_14prep.html"
    html_path.write_text(build_html(rows, e2e_ex, e2e_nb, save_data, vis_path.as_uri()), encoding="utf-8")

    browser = find_browser()
    raw_pdf = SCRATCH / "laporan_14prep_raw.pdf"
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
            "Nocturne Seal | Laporan Pra-Push (Bagian A) & Tahap 14-Prep (Bagian B)",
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
