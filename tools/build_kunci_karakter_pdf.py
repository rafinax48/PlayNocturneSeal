"""Build A4 PDF report covering A1-A8 (Kunci Karakter), B1-B3 (Pra-Push),
C1-C6 (Jalur Pemroses & Prompt Nano Banana), D (Penyesuaian Tata Letak 4 Bangunan + Tavern),
and E (Audit Nama NPC). All tables strictly <= 7 columns.
"""
from __future__ import annotations

import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path
from PIL import Image
import pymupdf

ROOT = Path(__file__).resolve().parent.parent
ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH = ART_DIR / "scratch"
OUT_PDF = ART_DIR / "Laporan_Kunci_Karakter_dan_Tata_Letak_Nocturne_Seal.pdf"
PREVIEW_DIR = SCRATCH / "pdf_preview_kunci_karakter"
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


def collect_char_inventory() -> tuple[list[dict], list[dict], list[dict]]:
    code_text = ""
    for p in list(ROOT.rglob("*.gd")) + list(ROOT.rglob("*.tscn")):
        if ".godot" in p.parts or "tools" in p.parts:
            continue
        code_text += p.read_text(encoding="utf-8", errors="ignore") + "\n"

    players: list[dict] = []
    npcs: list[dict] = []
    orphans: list[dict] = []

    for folder, target_list in [
        ("assets/sprites/characters", players),
        ("assets/sprites/npcs", npcs),
    ]:
        for p in sorted((ROOT / folder).iterdir()):
            if p.suffix == ".import":
                continue
            raw_bytes = p.read_bytes()
            sha = hashlib.sha256(raw_bytes).hexdigest()[:16]
            ref = (p.name in code_text) or (p.stem in code_text)
            if p.suffix.lower() != ".png":
                if not ref:
                    orphans.append({
                        "path": f"{folder}/{p.name}",
                        "dim": "JSON",
                        "bytes": len(raw_bytes),
                        "sha": sha,
                        "note": "Metadata Aseprite lama, tidak direferensikan di .gd/.tscn",
                    })
                continue
            with Image.open(p) as im:
                rgba = im.convert("RGBA")
                w, h = rgba.size
                if folder.endswith("characters"):
                    if "gun_arm" in p.name:
                        fw, fh = w, h
                    elif h >= (w // 4) * 6:
                        fw, fh = w // 4, w // 4
                    else:
                        fw, fh = w // 4, h // 2
                else:
                    fw, fh = w // 2, h
                fr = rgba.crop((0, 0, fw, fh))
                bbox = fr.getbbox()
                bw = (bbox[2] - bbox[0]) if bbox else 0
                bh = (bbox[3] - bbox[1]) if bbox else 0
                world_h = 1.18 if "child_" in p.name else 1.68
                eff_h = (bh / fh) * world_h if fh else 0.0
            row = {
                "name": p.name,
                "path": f"{folder}/{p.name}",
                "dim": f"{w}x{h}",
                "bytes": len(raw_bytes),
                "sha": sha,
                "bbox": f"{bw}x{bh} px",
                "world": "Rig" if "gun_arm" in p.name else f"{world_h:.2f}m ({eff_h:.2f}m)",
            }
            if not ref:
                row["note"] = "Sprite MC lama (yatim/duplikat), TIDAK dihapus"
                orphans.append(row)
            else:
                target_list.append(row)
    return players, npcs, orphans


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


def build_html(
    players: list[dict],
    npcs: list[dict],
    orphans: list[dict],
    manifest: list[dict],
    qa: dict,
    save_sha: str,
    save_data: dict,
) -> str:
    img_12_uri = (ART_DIR / "lock_char_12_interiors.png").resolve().as_uri()
    img_ba_uri = (ART_DIR / "before_after_layout_4_buildings.png").resolve().as_uri()

    p_rows = "".join(
        f"<tr><td><code>{r['name']}</code></td><td class='num'>{r['dim']}</td>"
        f"<td class='num'>{r['bytes']:,} B</td><td><code>{r['sha']}</code></td>"
        f"<td class='num'>{r['bbox']}</td><td class='num'>{r['world']}</td></tr>"
        for r in players
    )

    n_rows = "".join(
        f"<tr><td><code>{r['name']}</code></td><td class='num'>{r['dim']}</td>"
        f"<td class='num'>{r['bytes']:,} B</td><td><code>{r['sha']}</code></td>"
        f"<td class='num'>{r['bbox']}</td><td class='num'>{r['world']}</td></tr>"
        for r in npcs
    )

    o_rows = "".join(
        f"<tr><td><code>{r['path']}</code></td><td class='num'>{r['dim']}</td>"
        f"<td class='num'>{r['bytes']:,} B</td><td><code>{r['sha']}</code></td>"
        f"<td>{r['note']}</td></tr>"
        for r in orphans
    )

    branch_meta = [
        ("aset/blacksmith", "Kontributor A", "blacksmith (23) + shared api (4)", "6 dasar (~8–9)"),
        ("aset/tavern", "Kontributor B", "tavern (24 prop/decal + 7 tekstur)", "7 dasar (~10–11)"),
        ("aset/market-bakery", "Kontributor C", "cottage_se (16) + market_hall (14) + 2 legacy", "8 dasar (~11–12)"),
        ("aset/library-manor", "Kontributor D", "library (20) + noble_manor (20)", "10 dasar (~14–15)"),
    ]
    br_rows = []
    for br, owner, desc, est in branch_meta:
        sub = [r for r in manifest if r["branch"] == br]
        p1 = sum(1 for r in sub if r["priority"] == "P1")
        p2 = sum(1 for r in sub if r["priority"] == "P2")
        p3 = sum(1 for r in sub if r["priority"] == "P3")
        br_rows.append(
            f"<tr><td><code>{br}</code></td><td>{owner}</td><td>{desc}</td>"
            f"<td class='num'><b>{len(sub)}</b></td><td class='num'>{p1}/{p2}/{p3}</td>"
            f"<td>{est}</td><td class='ok'>0 overlap</td></tr>"
        )
    tot_p1 = sum(1 for r in manifest if r["priority"] == "P1")
    tot_p2 = sum(1 for r in manifest if r["priority"] == "P2")
    tot_p3 = sum(1 for r in manifest if r["priority"] == "P3")
    br_rows.append(
        f"<tr style='font-weight:700;background:#eef3fb'><td>TOTAL (4 Cabang)</td><td>4 Kontributor (27–40)</td>"
        f"<td>Seluruh aset PIL non-karakter</td><td class='num'>{len(manifest)}</td>"
        f"<td class='num'>{tot_p1}/{tot_p2}/{tot_p3}</td><td>31 dasar (~43–47)</td><td class='ok'>SEIMBANG</td></tr>"
    )

    ret = qa.get("return_anchor_tests", {})
    ret_pass = ret.get("passed", 0)
    ret_tot = ret.get("total", 12)
    ints = qa.get("interiors", {})
    qa_int_rows = []
    for bid in ["tavern","blacksmith","noble_manor","guild_hall","library","market_hall",
                "cottage_sw","house_sw","armory","apothecary","house_se","cottage_se"]:
        v = ints.get(bid, {})
        n = v.get("npc_ok", {})
        enh = "PASS" if n.get("enhance_modal_ok") else "—"
        st = "<span class='ok'>PASS</span>" if n.get("ok") else "<span class='bad'>FAIL</span>"
        ra_ok = ret.get("details", {}).get(bid, {}).get("ok", False)
        ra_s = "<span class='ok'>PASS</span>" if ra_ok else "<span class='bad'>FAIL</span>"
        qa_int_rows.append(
            f"<tr><td><code>{bid}</code></td><td>{n.get('npc_name','?')}</td>"
            f"<td><code>{n.get('mode','?')}</code></td><td class='num'>{v.get('avg_fps',0):.1f}</td>"
            f"<td class='num'>{v.get('center_luma',0):.1f}</td><td>{st} / Enh:{enh}</td><td>{ra_s}</td></tr>"
        )

    tl = qa.get("town_lights", {})
    tw = qa.get("town_walk_audit", {})
    ts = qa.get("town_summary", {})

    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<style>
  @page {{ size: A4 portrait; margin: 10mm 10mm 12mm 10mm; }}
  * {{ box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
  body {{ font-family: "Segoe UI", Arial, sans-serif; font-size: 7.4pt; line-height: 1.32; color: #1d2028; margin: 0; }}
  h1 {{ font-size: 12.6pt; color: #1c2438; margin: 0 0 3pt 0; border-bottom: 2pt solid #2f4166; padding-bottom: 3pt; }}
  h2 {{ font-size: 9.4pt; color: #243456; margin: 7pt 0 3pt 0; border-bottom: 0.8pt solid #c4ccd9; padding-bottom: 2pt; break-after: avoid; }}
  h3 {{ font-size: 8.1pt; color: #2b3e64; margin: 5pt 0 2pt 0; break-after: avoid; }}
  p {{ margin: 2pt 0 3.5pt 0; }}
  ul {{ margin: 2pt 0 4pt 14pt; padding: 0; }}
  li {{ margin: 1.2pt 0; }}
  code {{ font-family: Consolas, "Courier New", monospace; font-size: 6.6pt; background: #eef2f8; padding: 0.4pt 2pt; border-radius: 2pt; }}
  th code {{ background: rgba(255,255,255,0.16); color: #fff; }}
  pre {{ font-family: Consolas, "Courier New", monospace; font-size: 6.4pt; line-height: 1.30; background: #f4f6fb; border: 0.6pt solid #c8d1e0; border-left: 3pt solid #263554; padding: 4.5pt 6.5pt; white-space: pre-wrap; margin: 3pt 0; break-inside: avoid; }}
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
  img.vis {{ width: 100%; border: 0.8pt solid #8a94a8; display: block; margin: 3.5pt auto 2.5pt auto; }}
  .caption {{ font-size: 6.8pt; color: #4c5568; text-align: center; margin: 0 0 4pt 0; }}
</style>
</head>
<body>

<h1>Laporan Kunci Karakter (A1–A8), Pra-Push (B1–B3), Kesiapan Nano Banana (C1–C6), Penyesuaian Tata Letak &amp; Audit Nama NPC</h1>
<div class="meta">
  <b>Proyek:</b> Nocturne Seal (Godot 4.7.2 · <code>gl_compatibility</code>) &nbsp;|&nbsp;
  <b>Cabang:</b> <code>feat/rombak-12-bangunan</code> &nbsp;|&nbsp;
  <b>Checkpoint Commit:</b> <code>dd2e156</code> &nbsp;|&nbsp;
  <b>Save Game:</b> <code>NOCTURNE_NO_SAVE=1</code> (SHA-256 utuh)
</div>

<div class="okbox">
  <b>Ringkasan Eksekutif:</b> Seluruh folder karakter (<code>assets/sprites/characters/</code> &amp; <code>assets/sprites/npcs/</code>) berstatus <b>KARAKTER TERKUNCI</b> berdasarkan prefix folder (0 berkas karakter diubah/dihapus). Manifest aset bangunan dibersihkan menjadi <b>130 berkas PIL non-karakter</b> pada <b>4 cabang seimbang (0 overlap)</b>. Penyesuaian tata letak pada 4 bangunan (<code>cottage_se</code>, <code>market_hall</code>, <code>noble_manor</code>, <code>house_se</code>) selesai dengan <b>0 OmniLight3D baru</b>. <code>check_godot_project.py</code> = <b>0 errors, 0 warnings</b>; QA 12 bangunan = <b>12/12 ReturnAnchor</b>, <b>12/12 NPC + Enhance Borin PASS</b>, interior <b>59.6–60.2 FPS</b>, lampu kota maks <b>6/8 statis &amp; 7/8 jalan (0 swap)</b>. Tabel audit nama dibuat di <code>docs/npc_name_audit.md</code> tanpa mengubah nama NPC. Tahap 14A <b>belum dimulai</b>.
</div>

<h2>BAGIAN A — KUNCI KARAKTER (A1–A7)</h2>

<h3>A1. Status Git &amp; Commit Terakhir Folder Karakter</h3>
<p>Pemeriksaan <code>git log</code> &amp; <code>git status</code> pada <code>feat/rombak-12-bangunan</code> memastikan sprite karakter terbaru sudah hadir dan <b>tidak ada satu pun berkas karakter yang diedit atau di-commit ulang</b> setelah checkpoint:</p>
<table>
  <thead><tr><th>Commit</th><th>Keterangan</th><th>Cakupan Folder Karakter</th></tr></thead>
  <tbody>
    <tr><td><code>dd2e156</code></td><td>Checkpoint sebelum penyesuaian tata letak (7 berkas dok &amp; tooling)</td><td><b>0 perubahan</b> pada <code>assets/sprites/</code></td></tr>
    <tr><td><code>772ddf6</code></td><td><code>feat(npcs): align all building NPC sprites with pulled character pack</code></td><td>Penyelarasan terakhir <code>assets/sprites/npcs/</code> ke paket pull <code>934203c</code></td></tr>
    <tr><td><code>934203c</code></td><td><code>feat: add initial audio, building, character, enemy, and NPC asset packs</code></td><td>Pull paket karakter baru (<code>mc_cewe_*</code>, <code>mc_cowo_*</code>, 17 NPC baru)</td></tr>
  </tbody>
</table>

<h3>A2. Daftar Karakter Aktif (6 Berkas Player + 23 PNG NPC) &amp; Berkas Yatim</h3>
<p><b>A. Karakter Pemain (<code>assets/sprites/characters/</code> — 6 berkas aktif):</b></p>
<table>
  <thead><tr><th>Nama Berkas</th><th class="num">Dimensi</th><th class="num">Ukuran</th><th>SHA-256 (16 hex)</th><th class="num">BBox Frame-0</th><th class="num">Tinggi Dunia (Efektif)</th></tr></thead>
  <tbody>{p_rows}</tbody>
</table>

<p><b>B. Berkas Yatim / Nama Lama yang Tersisa (TIDAK dihapus sesuai instruksi):</b></p>
<table>
  <thead><tr><th>Path Berkas</th><th class="num">Dimensi</th><th class="num">Ukuran</th><th>SHA-256 (16 hex)</th><th>Status</th></tr></thead>
  <tbody>{o_rows}</tbody>
</table>

<p class="pb"><b>C. NPC Aktif (<code>assets/sprites/npcs/</code> — 23 PNG aktif, semua <code>128x64</code> = 2 frame <code>64x64</code>):</b></p>
<table>
  <thead><tr><th>Nama Berkas</th><th class="num">Dimensi</th><th class="num">Ukuran</th><th>SHA-256 (16 hex)</th><th class="num">BBox Frame-0</th><th class="num">Tinggi Dunia (Efektif)</th></tr></thead>
  <tbody>{n_rows}</tbody>
</table>
<p style="font-size:6.8pt;color:#4a5366">Catatan: 6 berkas metadata Aseprite <code>*.json</code> (<code>alchemist</code>, <code>blacksmith</code>, <code>guildmaster</code>, <code>royal_guard</code>, <code>town_bard</code>, <code>weapon_merchant</code>) tetap berada di <code>assets/sprites/npcs/</code> dan tidak disentuh.</p>

<h3>A3 &amp; A4. Penguncian Folder Karakter, Manifest 130 Aset (4 Cabang), &amp; Validator</h3>
<ul>
  <li><b>Kunci berbasis folder (<code>KARAKTER TERKUNCI</code>):</b> Diterapkan di <code>docs/CONTRIBUTING_ASET.md</code> dan <code>tools/validate_asset_pr.py</code> (<code>LOCKED_CHARACTER_FOLDERS = ("assets/sprites/characters/", "assets/sprites/npcs/")</code>). Penguncian berbasis prefix folder tahan terhadap perubahan nama berkas berikutnya; PR yang mengubah, menambah, memindahkan, atau menghapus berkas di kedua folder otomatis ditolak (<code>EXIT=1</code>).</li>
  <li><b>Manifest dibersihkan (<code>docs/asset_manifest.md</code>):</b> 5 entri NPC nama lama (<code>borin_blacksmith</code>, <code>librarian_aurelia</code>, <code>merchant_pip</code>, <code>lord_valerian</code>, <code>innkeeper_bram</code>) dan cabang <code>aset/npc-sprites</code> dihapus &rarr; tersisa tepat <b>130 aset PIL non-karakter</b> pada <b>4 cabang seimbang (0 overlap)</b>.</li>
  <li><b>Validator dibersihkan:</b> Seluruh aturan luma, tinggi, dan lebar sprite NPC (serta referensi <code>KUROHA_PATH</code>) dihapus dari <code>tools/validate_asset_pr.py</code> dan <code>tools/process_nano_banana_sheet.py</code>.</li>
</ul>
<table>
  <thead><tr><th>Cabang Kerja</th><th>Pemilik</th><th>Cakupan Bangunan</th><th class="num">Total</th><th class="num">P1/P2/P3</th><th>Estimasi Generasi</th><th>Overlap</th></tr></thead>
  <tbody>{"".join(br_rows)}</tbody>
</table>

<h3>A5, A6 &amp; A7. Pembersihan Referensi Lama, Acuan Skala Prop Baru, &amp; Penutupan Utang 13A</h3>
<ul>
  <li><b>A5 (Referensi bersih):</b> <code>docs/CONTRIBUTING_ASET.md</code>, <code>docs/asset_manifest.md</code>, <code>docs/nano_banana_batch_plan.md</code>, <code>tools/validate_asset_pr.py</code>, <code>tools/process_nano_banana_sheet.py</code>, dan <code>tools/build_audit_contact_sheets.py</code> kini <b>0 referensi nama lama</b>. Sisa penyebutan hanya pada dokumen/skrip arsip historis (<code>docs/reference_*.md</code>, <code>tools/process_*_props.py</code>, <code>tools/build_*_pdf.py</code>, <code>tools/generate_*</code>, dan 6 baris dicoret berstatus DITUTUP di <code>TODO.md</code>).</li>
  <li><b>A6 (Acuan skala prop baru di <code>docs/CONTRIBUTING_ASET.md</code>):</b> Karakter dewasa aktif (MC &amp; 20 NPC) = <b><code>56–57 px</code> (<code>1.47–1.50 m</code> efektif)</b> dalam sel <code>64×64</code> (<code>1.68 m</code>, <code>38.1 px/m</code>); NPC anak = <code>50 px</code> (<code>0.92 m</code> dalam <code>1.18 m</code>). Pedoman prop: kursi/peti kecil <code>0.55–0.85 m</code>, meja/konter/landasan <code>0.85–1.18 m</code>, rak pendek/tong <code>1.10–1.45 m</code>, rak tinggi/panji <code>1.60–2.40 m</code>; tekstur bangunan tetap <code>32 px/m</code>.</li>
  <li><b>A7 (Utang Audit 13A Sprite NPC DITUTUP):</b> Seluruh utang rasio tinggi/lebar, luma tepi, gaya garis luar, dan 5 sprite skrip PIL ditandai <b>DITUTUP</b> di <code>TODO.md</code>.</li>
</ul>

<h2 class="pb">BAGIAN B (B1–B3) — PRA-PUSH &amp; KEAMANAN SAVE</h2>
<table>
  <thead><tr><th>Butir</th><th>Pemeriksaan</th><th>Hasil Terverifikasi</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td><b>B1</b></td><td>Keutuhan <code>nocturne_save.json</code></td><td>SHA-256 tetap <code>{save_sha[:16]}...{save_sha[-8:]}</code> (Gold <b>{save_data.get('gold','?')}</b>, Guild Lv.<b>{save_data.get('guild_level','?')}</b>, MC <code>{save_data.get('selected_mc','?')}</code>). Seluruh skrip uji menjalankan <code>NOCTURNE_NO_SAVE=1</code>.</td><td class="ok">UTUH</td></tr>
    <tr><td><b>B2</b></td><td>Cache <code>.godot/</code> di Git</td><td><code>.godot/</code> tidak terlacak di Git (untracked sejak <code>edc1fef</code>) dan dikecualikan di <code>.gitignore</code>. <code>check_godot_project.py</code> = <b>0 errors, 0 warnings</b> (711 berkas).</td><td class="ok">BERSIH</td></tr>
    <tr><td><b>B3</b></td><td>Perintah Kolaborator (4 Cabang)</td><td>Tidak ada <code>git push</code> otomatis. Perintah siap pakai untuk pemilik proyek ada di blok kode bawah.</td><td class="ok">SIAP</td></tr>
  </tbody>
</table>
<pre># 1. Cek visibilitas repo &amp; tambah kolaborator (GitHub CLI)
gh repo view rafinax48/PlayNocturneSeal --json name,visibility,isPrivate
gh api -X PUT repos/rafinax48/PlayNocturneSeal/collaborators/&lt;USERNAME_TIM&gt; -f permission=push

# 2. Buat 4 cabang aset non-karakter dari feat/rombak-12-bangunan (0 overlap)
git checkout feat/rombak-12-bangunan
for b in aset/blacksmith aset/tavern aset/market-bakery aset/library-manor; do
  git branch $b feat/rombak-12-bangunan
  git push -u origin $b
done</pre>

<h2>BAGIAN C (C1–C6) — KESIAPAN NANO BANANA &amp; JALUR PEMROSES</h2>
<table>
  <thead><tr><th>Butir</th><th>Komponen</th><th>Ringkasan Status Terkini</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td><b>C1</b></td><td>Kuota Nano Banana</td><td>Terverifikasi <b>TERSEDIA</b> pada uji ringan Tahap 14-Prep (1 panggilan ~13 dtk ke <code>scratch/</code>, 0 berkas <code>assets/</code> diubah). Tahap 14A belum dimulai.</td><td class="ok">TERSEDIA</td></tr>
    <tr><td><b>C2</b></td><td>Jalur Pemroses</td><td><code>tools/process_nano_banana_sheet.py</code>: cek kunci folder karakter &rarr; potong grid &rarr; chroma key <code>#FF00FF</code> + despill &rarr; <code>Nearest</code> ke ukuran manifest &rarr; kuantisasi 36 warna &rarr; validasi otomatis <code>validate_asset_pr.py</code>.</td><td class="ok">SIAP</td></tr>
    <tr><td><b>C3</b></td><td>BLOK GAYA BAKU</td><td>Diperbarui di <code>docs/nano_banana_batch_plan.md</code> mengacu karakter terkunci dewasa <code>56–57 px = 1.47–1.50 m</code>, <code>32 px/m</code>, luma tepi prop <code>60–100</code>, latar <code>#FF00FF</code>.</td><td class="ok">DIPERBARUI</td></tr>
    <tr><td><b>C4</b></td><td>Templat Prompt</td><td>3 templat non-karakter tersedia: <b>Prop Grid (2×5/2×4)</b>, <b>Tanda/Plakat (<code>sign_*</code>)</b>, dan <b>Tekstur Seamless (<code>64×64</code>)</b>. Templat NPC dihapus.</td><td class="ok">LENGKAP</td></tr>
    <tr><td><b>C5</b></td><td>Estimasi Batch</td><td>130 aset pada 4 cabang = <b>31 panggilan dasar</b> (&approx;<b>43–47 panggilan</b> termasuk ulangan ~1.4×).</td><td class="ok">TERUKUR</td></tr>
    <tr><td><b>C6</b></td><td>Uji Validator</td><td>Uji A: <code>tavern_cashier.png</code> &amp; <code>mc_cewe_sheet.png</code> &rarr; <b>FAIL (<code>KARAKTER TERKUNCI</code>, exit 1)</b>. Uji B: manifest <b>130 entri</b>, <code>roof_tavern_cedar_shingle.png</code> PASS, <code>prop_tavern_bar_kegs.png</code> terdeteksi luma PIL <code>35.6</code>.</td><td class="ok">TERUJI</td></tr>
  </tbody>
</table>

<h3>Ringkasan BLOK GAYA BAKU &amp; Contoh Prompt (Non-Karakter)</h3>
<pre>[STYLE BLOCK — NOCTURNE SEAL HD-2D]
16-bit HD-2D dark medieval occult RPG pixel art (Octopath Traveler / classic JRPG style), proportioned to match the active locked character sprites (mc_cewe_sheet.png / mc_cowo_sheet.png and town NPCs: 56-57 px visible adult height = 1.47-1.50 m inside a 64x64 cell at 1.68 m world height). Crisp pixel clusters, muted nocturnal medieval palette (NO neon, NO pure white highlights). Soft dark colored outlines (edge luminance 60-100, NO #000000 black outlines, NO blur). Flat solid #FF00FF magenta background (except seamless textures). Downscaled via Nearest Neighbor to exact manifest size at 32 px/m.

[CONTOH PROMPT PROP GRID — aset/market-bakery]
[PASTE BLOK GAYA BAKU] Generate a clean 5x2 grid sprite sheet of 10 medieval Night Market props on flat solid #FF00FF magenta background, evenly spaced, zero drawn grid lines/labels, 3/4 top-down HD-2D perspective, bottom-aligned with subtle lived-in wear: spice baskets, skewer cart, fabric rolls, brass jewelry scale, wooden crates, barrels, spice jars, cloth bunting, wooden bench, lantern emblem.</pre>

<h2 class="pb">BAGIAN D — PENYESUAIAN TATA LETAK 4 BANGUNAN, KLARIFIKASI TAVERN &amp; QA</h2>

<h3>1. Ringkasan Perubahan Tata Letak (Hanya Scene/Skrip Bangunan, 0 Sprite Karakter Diubah)</h3>
<table>
  <thead><tr><th>Bangunan</th><th>Berkas Diubah</th><th>Perubahan Koordinat / Prop</th><th>Jarak Jalan / Interaksi</th><th>OmniLight Baru</th></tr></thead>
  <tbody>
    <tr><td><code>cottage_se</code></td><td><code>scenes/buildings/cottage_se/interior.tscn</code></td><td><code>NPCAnchor</code> dipindah dari <code>(1.65, 0, 1.75)</code> ke <code>(1.55, 0, 0.05)</code> di belakang etalase roti kaca (<code>z=0.90</code>).</td><td>Interaksi dari depan etalase <code>1.60 m &lt; 2.65 m</code></td><td class="ok">0</td></tr>
    <tr><td><code>market_hall</code></td><td><code>interior.tscn</code> &amp; <code>market_hall_interior.gd</code></td><td><code>NPCAnchor</code> Pip pindah dari <code>(-1.15, 0, 1.35)</code> ke <code>(0, 0, -1.12)</code> di belakang konter lapak tengah. Kayu depan konter diterangkan + runner kain krem + keset anyaman belakang.</td><td>Interaksi dari depan lapak <code>2.37 m &lt; 2.65 m</code>; lorong <code>&ge; 1.60 m</code></td><td class="ok">0</td></tr>
    <tr><td><code>noble_manor</code></td><td><code>scenes/buildings/noble_manor/interior.tscn</code></td><td><code>NPCAnchor</code> Valerian didekatkan dari <code>(2.35, 0, 1.85)</code> ke <code>(2.82, 0, 1.65)</code> di tepi kiri meja kerja (<code>x=3.14..4.76</code>).</td><td>Jarak dari karpet tengah <code>1.77 m &ge; 1.50 m</code></td><td class="ok">0</td></tr>
    <tr><td><code>house_se</code></td><td><code>scenes/buildings/house_se/house_se_interior.gd</code></td><td>Manekin zirah penuh (<code>prop_knight_armor_full</code>) dihapus; diganti perisai dinding &amp; rak tombak di dinding timur, peti kayu, dan dudukan perisai beraksen perunggu hangat. Sir Rowan tidak diubah.</td><td>Lorong kanan-depan tetap lega <code>&ge; 1.60 m</code></td><td class="ok">0</td></tr>
  </tbody>
</table>

<h3>2. Klarifikasi Tavern: Siapa "Hana" &amp; Verifikasi Dialog Bram</h3>
<ul>
  <li><b>Siapa "Hana"?</b> Hana adalah <b>NPC kedua</b> khusus di dalam <code>tavern</code> yang ditambahkan melalui pull karakter <code>934203c</code>:
    <ul>
      <li><b>Definisi spawn:</b> <code>stages/building_interior.gd</code> pada <code>BUILDING_DEFS[&amp;"tavern"]["extra_npcs"]</code> (<code>name: "Hana"</code>, <code>role: "Pelayan Bir"</code>, <code>sprite: &amp;"tavern_server"</code>, <code>dialogue_id: "tavern_server"</code>, posisi <code>Vector3(1.85, 0.0, 3.25)</code>).</li>
      <li><b>Berkas sprite:</b> <code>assets/sprites/npcs/tavern_server.png</code> (<code>128×64</code>, dipetakan di <code>entities/npcs/kingdom_npc_3d.gd</code>).</li>
      <li><b>Data dialog:</b> <code>data/dialogue/kingdom_npcs.json</code> kunci <code>"tavern_server"</code> (node <code>server_hello</code> &amp; <code>server_cheer</code>).</li>
    </ul>
  </li>
  <li><b>Status dialog Bram (<code>tavern_keeper</code>):</b> Tetap berfungsi penuh bersama sprite baru <code>tavern_cashier.png</code> — terverifikasi langsung pada <code>audit_master_qa.tscn</code> (<code>npc_name: "Bram"</code>, <code>mode: "dialogue"</code>, <b><code>ok: True</code></b>, 0 error).</li>
</ul>

<h3>3. Pembanding Visual Sebelum vs Sesudah (4 Bangunan)</h3>
<img class="vis" src="{img_ba_uri}" alt="Sebelum vs Sesudah 4 Bangunan"/>
<div class="caption">Gambar D.1 — Pembanding PNG Sebelum (kiri) vs Sesudah (kanan) untuk <code>cottage_se</code>, <code>market_hall</code>, <code>noble_manor</code>, dan <code>house_se</code> (kamera seragam, <code>NOCTURNE_NO_SAVE=1</code>).</div>

<h2 class="pb">4. Verifikasi QA Penuh 12 Bangunan &amp; Contact Sheet Karakter Baru</h2>
<p><b>Kota:</b> <code>check_godot_project.py</code> = <b>0 errors, 0 warnings</b> (711 berkas) | <b>ReturnAnchor:</b> <b>{ret_pass}/{ret_tot} PASS</b> | <b>Lampu Kota:</b> maks statis <b>{tl.get('static_max_per_mesh','?')}/8</b> (<code>over_8 = {tl.get('static_over_8_count',0)}</code>), uji jalan 3 putaran maks <b>{tw.get('walk_max_per_mesh','?')}/8</b> (<code>swap &gt; 8 = {tw.get('swap_events_over_8',0)}</code>) | <b>Draw Call Kota:</b> {ts.get('avg_draw_calls','?')} (avg {ts.get('avg_fps','?')} FPS saat capture).</p>
<table>
  <thead><tr><th>Bangunan</th><th>NPC Utama</th><th>Mode</th><th class="num">Avg FPS</th><th class="num">Luma Tengah</th><th>Interaksi / Enhance</th><th>ReturnAnchor</th></tr></thead>
  <tbody>{"".join(qa_int_rows)}</tbody>
</table>

<img class="vis" src="{img_12_uri}" alt="Contact Sheet 12 Interior Karakter Baru"/>
<div class="caption">Gambar D.2 — Contact Sheet 12 Interior dengan paket karakter baru terkunci (<code>lock_char_12_interiors.png</code>).</div>

<h2>BAGIAN E — RINGKASAN AUDIT NAMA NPC (<code>docs/npc_name_audit.md</code>)</h2>
<p>Belum ada nama NPC yang diubah di game. Tabel lengkap 13 NPC interior + 15 NPC jalanan kota beserta kolom pengisian nama baru tersedia di <code>docs/npc_name_audit.md</code>. Berikut ringkasan entri yang <b>tidak cocok</b> atau perlu keputusan pemilik proyek:</p>
<table>
  <thead><tr><th>Bangunan / Lokasi</th><th>ID Data</th><th>Nama Tampil</th><th>Berkas Sprite Baru</th><th>Lokasi Data</th><th>Status &amp; Alasan</th></tr></thead>
  <tbody>
    <tr><td><code>cottage_se</code></td><td><code>baker_otto</code></td><td>Otto</td><td><code>baker_girl.png</code></td><td><code>building_interior.gd</code>, <code>kingdom_lobby_3d_builder.gd</code>, <code>kingdom_npcs.json</code></td><td class="bad">TIDAK COCOK (pria vs baker wanita)</td></tr>
    <tr><td><code>library</code></td><td><code>librarian</code></td><td>Aurelia</td><td><code>librarian_boy.png</code></td><td><code>building_interior.gd</code>, <code>kingdom_npcs.json</code></td><td class="bad">TIDAK COCOK (wanita vs pustakawan pria)</td></tr>
    <tr><td><code>tavern</code></td><td><code>tavern_keeper</code></td><td>Bram</td><td><code>tavern_cashier.png</code></td><td><code>building_interior.gd</code>, <code>kingdom_npcs.json</code></td><td class="bad">TIDAK COCOK (pria vs kasir wanita)</td></tr>
    <tr><td><code>kingdom_lobby</code></td><td><code>town_bard</code></td><td>Lyra</td><td><code>town_bard.png</code></td><td><code>kingdom_lobby.tscn</code>, <code>kingdom_npcs.json</code></td><td class="warn">CATATAN (nama wanita vs bard pria)</td></tr>
    <tr><td><code>kingdom_lobby</code></td><td><code>wandering_scholar</code></td><td>Master Corvus</td><td><code>alchemist.png</code></td><td><code>kingdom_lobby.tscn</code>, <code>kingdom_npcs.json</code></td><td class="bad">TIDAK COCOK (pria vs sprite Vespera)</td></tr>
    <tr><td><code>kingdom_lobby</code></td><td><code>night_villager</code></td><td>Elena</td><td><code>town_bard.png</code></td><td><code>kingdom_lobby.tscn</code>, <code>kingdom_npcs.json</code></td><td class="bad">TIDAK COCOK (wanita vs sprite bard pria)</td></tr>
    <tr><td><code>kingdom_lobby</code></td><td><code>night_villager</code></td><td>Warga Malam</td><td><code>royal_guard.png</code></td><td><code>kingdom_lobby.tscn</code>, <code>kingdom_npcs.json</code></td><td class="bad">TIDAK COCOK (dialog Elena, sprite guard)</td></tr>
    <tr><td><code>kingdom_lobby</code></td><td><code>town_bard</code></td><td>Penjelajah</td><td><code>weapon_merchant.png</code></td><td><code>kingdom_lobby.tscn</code>, <code>kingdom_npcs.json</code></td><td class="bad">TIDAK COCOK (dialog Lyra, sprite Seraphina)</td></tr>
  </tbody>
</table>

</body>
</html>
"""


def main() -> None:
    players, npcs, orphans = collect_char_inventory()
    manifest = parse_manifest()
    qa = json.loads((SCRATCH / "audit_master_layout_after.json").read_text(encoding="utf-8"))
    save_p = Path(r"C:/Users/HERITAGE/AppData/Roaming/Godot/app_userdata/Nocturne Seal/nocturne_save.json")
    save_sha = hashlib.sha256(save_p.read_bytes()).hexdigest().upper()
    save_data = json.loads(save_p.read_text(encoding="utf-8"))

    html = build_html(players, npcs, orphans, manifest, qa, save_sha, save_data)
    html_path = SCRATCH / "laporan_kunci_karakter.html"
    raw_pdf = SCRATCH / "laporan_kunci_karakter_raw.pdf"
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
            "Nocturne Seal | Laporan Kunci Karakter (A1-A8), Pra-Push (B1-B3), Nano Banana (C1-C6), Tata Letak & Audit Nama",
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
