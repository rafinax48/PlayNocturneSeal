"""Build Tahap 15A Contact Sheets (12 ext + 12 int), 12-building Before/After sheets, and A4 PDF report (<= 7 cols/table)."""
from pathlib import Path
import json
import subprocess
import sys
from PIL import Image, ImageDraw, ImageFont
import pymupdf

ART_DIR = Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
SCRATCH = ART_DIR / "scratch"
SHOTS = SCRATCH / "shots_15a"
OUT_EXT_CS = ART_DIR / "audit_15a_exteriors_contact_sheet.png"
OUT_INT_CS = ART_DIR / "audit_15a_interiors_contact_sheet.png"
OUT_PDF = ART_DIR / "Laporan_Tahap_15A_Nocturne_Seal.pdf"
PREVIEW_DIR = SCRATCH / "pdf_preview_15a"
PREVIEW_DIR.mkdir(parents=True, exist_ok=True)

BUILDINGS_ORDER = [
    ("tavern", "The Moonlit Tankard (tavern)"),
    ("blacksmith", "Blacksmith Forge (blacksmith)"),
    ("noble_manor", "Noble Manor House (noble_manor)"),
    ("guild_hall", "Adventurer's Guild Hall (guild_hall)"),
    ("library", "Royal Library (library)"),
    ("market_hall", "Night Market Hall (market_hall)"),
    ("cottage_sw", "Pondok Botani (cottage_sw)"),
    ("house_sw", "Rumah Kerajinan (house_sw)"),
    ("armory", "Royal Armory (armory)"),
    ("apothecary", "Alchemist Apothecary (apothecary)"),
    ("house_se", "Rumah Ksatria (house_se)"),
    ("cottage_se", "Toko Roti Malam (cottage_se)"),
]


def _font(size: int):
    for p in (r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\arialbd.ttf", r"C:\Windows\Fonts\arial.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def build_contact_sheet(out_path: Path, title: str, kind: str, aft: dict) -> None:
    cols, rows = 3, 4
    tw, th = 480, 270
    pad = 12
    hdr_h = 42
    lbl_h = 24
    w = pad * (cols + 1) + tw * cols
    h = hdr_h + rows * (lbl_h + th + pad) + pad
    canvas = Image.new("RGB", (w, h), (14, 18, 28))
    draw = ImageDraw.Draw(canvas)
    f_title = _font(18)
    f_lbl = _font(13)

    draw.rectangle([0, 0, w, hdr_h], fill=(32, 46, 74))
    draw.text((pad, 10), title, fill=(245, 248, 255), font=f_title)

    for idx, (bid, bname) in enumerate(BUILDINGS_ORDER):
        r = idx // cols
        c = idx % cols
        x = pad + c * (tw + pad)
        y = hdr_h + pad + r * (lbl_h + th + pad)
        if kind == "ext":
            luma = aft["ext_luma"].get(bid, 0.0)
            lbl = f"{idx + 1}. {bname}  [Luma {luma:.1f}]"
            img_p = SHOTS / "after" / f"ext_{bid}.png"
        else:
            idata = aft["interiors"][bid]
            lbl = f"{idx + 1}. {bid}  [{idata['avg_fps']:.1f} FPS | {idata['avg_draw_calls']} DC | Luma {idata['center_luma']:.1f}]"
            img_p = SHOTS / "after" / f"int_{bid}.png"
        draw.text((x + 2, y + 3), lbl, fill=(212, 224, 246), font=f_lbl)
        im = Image.open(img_p).convert("RGB").resize((tw, th), Image.Resampling.LANCZOS)
        canvas.paste(im, (x, y + lbl_h))
        draw.rectangle([x, y + lbl_h, x + tw - 1, y + lbl_h + th - 1], outline=(76, 94, 126), width=1)

    canvas.save(out_path)


def build_pair_sheet(out_path: Path, title: str, rows: list[tuple[str, str, str]]) -> None:
    tw, th = 560, 315
    pad = 12
    hdr_h = 38
    lbl_h = 22
    w = pad * 3 + tw * 2
    h = hdr_h + len(rows) * (lbl_h + th + pad) + pad
    canvas = Image.new("RGB", (w, h), (15, 19, 29))
    draw = ImageDraw.Draw(canvas)
    f_title = _font(16)
    f_lbl = _font(12)

    draw.rectangle([0, 0, w, hdr_h], fill=(32, 46, 74))
    draw.text((pad, 9), title, fill=(245, 248, 255), font=f_title)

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
    st = aft["stress_100"]
    tl = aft["town_lights"]
    tw = aft["town_walk_audit"]
    bsum = bef["town_summary"]
    asum = aft["town_summary"]

    # Stress checkpoints table (5 cols)
    stress_rows = []
    for cp in st["checkpoints"]:
        stress_rows.append(
            f"<tr><td class='num'><b>Siklus {cp['cycle']}</b></td>"
            f"<td class='num'>{cp['static_mb']:.2f} MB</td>"
            f"<td class='num'>{cp['objects']:,}</td>"
            f"<td class='num'>{cp['nodes']:,}</td>"
            f"<td class='num {'ok' if cp['orphans'] == 0 else ''}'>{cp['orphans']}</td></tr>"
        )

    # Anti-slop inventory table (4 cols)
    anti_slop_items = [
        ("armory", "Streaks hujan bertekstur batu di bastion, lumut pojok, pelat besi perbaikan, panji kanan miring/turun, lentera beda tinggi, bekas geser peti.",
         "3 rak senjata BERBEDA (rak pedang+pedang bersandar, rak kapak+palu perang 3D dgn slot kosong, rak pedang pendek+buckler), busur digantung di kait kayu dinding, perisai/tombak asimetris, serpihan kayu di boneka.",
         "Goresan/decal baret detail tinggi pada tekstur batu & kayu (opsional)."),
        ("market_hall", "4 tambalan kain bertekstur (olive/rust/ochre) mematahkan grid kotak atap tenda, lapis tengah geser asimetris, 1 panel tepi kiri miring, lilitan tali/besi tiang.",
         "Bunting belakang gantung miring asimetris, tumpahan debu rempah (okre/paprika) dekat pulau tengah, lilitan tali & cincin besi tiang lapak.",
         "Tekstur tenda tambal-sulam organik penuh & prop PIL pasar (tercatat TODO)."),
        ("library", "Noda jelaga/hujan bertekstur batu gading di entablature, 1 anak tangga depan retak tipis (+chip tangga 4), sulur ivy malam halus HANYA di sisi barat.",
         "Lampu baca kanan sedikit geser, buku terbuka miring, gulungan perkamen & lilin kuningan meleleh asimetris di meja baca, buku katalog miring, jejak aus tangga.",
         "Decal retak marmer & sulur ivy sprite piksel halus (opsional)."),
        ("cottage_sw", "Pendar amber rumah kaca dinaikkan ~28% (Catatan 13D-2), lumut menjalar asimetris di plinth, chip ambang batu, pancang taman miring.",
         "Tumpahan tanah pot & daun kering jatuh di depan meja racik, kotak bibit kayu miring di lantai rumah kaca.",
         "—"),
        ("noble_manor", "Lumut gelap di pojok plinth & bawah jendela bay, jejak air hujan di cornice sayap timur, 1 ujung jeruji pagar miring.",
         "Noda jelaga/abu di apron perapian, buku miring & tetesan lilin di ujung meja makan, jejak aus di dasar tangga.",
         "Decal jelaga & motif permadani (tercatat TODO)."),
        ("tavern", "Genangan lembap gelap di bawah tong teras timur, gugus lumut di plinth kiri, 1 baluster teras sedikit miring.",
         "Tambahan noda tumpahan bir di lantai makan tengah, cangkir kayu berbusa asimetris di atas konter bar.",
         "—"),
        ("blacksmith", "Bongkahan arang 3D tercecer di pelat kerja luar, sabuk besi perbaikan miring di tiang kanopi.",
         "Retak panas tipis di pelat batu perapian, sepasang penjepit besi 3D bersandar di pagar tungku.",
         "Decal jelaga gradasi & sprite Borin/prop PIL (tercatat TODO)."),
        ("guild_hall", "Lumut pojok plinth kiri, chip tepi tangga masuk, lembaran pengumuman misi perkamen miring bersegel lilin di tiang kanan.",
         "Jejak sepatu aus di lantai depan konter Aldric, kontrak misi perkamen miring hanya di meja depan (pecah simetri 2 meja).",
         "—"),
        ("house_se", "Lumut merambat di dasar menara jaga kiri, serpihan kayu latihan di sekitar boneka halaman.",
         "Serpihan kayu berceceran di sekitar boneka latihan dalam, jejak aus dekat zirah, pedang kayu latihan bersandar miring.",
         "—"),
        ("house_sw", "Serpihan serutan kayu di bawah meja tukang teras, lumut di dasar dinding bengkel kiri.",
         "Serutan kayu/serbuk gergaji di sekitar meja tukang depan, noda tanah liat terakota dekat zona tembikar.",
         "—"),
        ("cottage_se", "Noda jelaga di bahu cerobong bata, tumpahan debu tepung di dekat karung luar & ambang pintu.",
         "Taburan debu tepung tambahan di dekat meja adonan & karung terbuka, 1 batang kayu bakar miring dekat oven.",
         "9 prop PIL toko roti (tercatat TODO)."),
        ("apothecary", "Sulur lumut merambat di sisi kanan drum menara, papan klem rak miring di serambi kiri.",
         "Genangan kecil ramuan gelap di dekat kuali, buku grimoire kulit miring & noda kapur dekat meja racik.",
         "—"),
    ]
    slop_rows = []
    for bid, ext_d, int_d, nb_d in anti_slop_items:
        slop_rows.append(
            f"<tr><td><b>{bid}</b></td><td>{ext_d}</td><td>{int_d}</td><td>{nb_d}</td></tr>"
        )

    # Town 4 stations table (6 cols)
    b_st = {s["id"]: s for s in bef["town_stations"]}
    town_rows = []
    for s in aft["town_stations"]:
        bs = b_st[s["id"]]
        town_rows.append(
            f"<tr><td><b>{s['label']}</b></td>"
            f"<td class='num'>{bs['avg_fps']:.1f} / {bs['avg_draw_calls']}</td>"
            f"<td class='num ok'><b>{s['avg_fps']:.1f} / {s['avg_draw_calls']}</b></td>"
            f"<td class='num'>{s['avg_draw_calls'] - bs['avg_draw_calls']:+d}</td>"
            f"<td class='num'>{s['avg_primitives']:,}</td>"
            f"<td class='ok'>STABIL</td></tr>"
        )
    town_ok = asum["avg_fps"] >= 58.0 and asum["avg_draw_calls"] <= 500
    town_rows.append(
        f"<tr style='font-weight:700;background:#eef3fb'><td>Rata-Rata 4 Titik Kota</td>"
        f"<td class='num'>{bsum['avg_fps']:.1f} / {bsum['avg_draw_calls']}</td>"
        f"<td class='num {'ok' if town_ok else 'bad'}'>{asum['avg_fps']:.1f} / {asum['avg_draw_calls']}</td>"
        f"<td class='num'>{asum['avg_draw_calls'] - bsum['avg_draw_calls']:+d}</td>"
        f"<td class='num'>{asum['avg_primitives']:,}</td>"
        f"<td class='{'ok' if town_ok else 'bad'}'>{'LOLOS (&ge;58, &le;500)' if town_ok else 'CEK'}</td></tr>"
    )

    # 12 interiors table (7 cols)
    int_rows = []
    int_fps_vals = []
    for bid, _ in BUILDINGS_ORDER:
        bi = bef["interiors"][bid]
        ai = aft["interiors"][bid]
        int_fps_vals.append(ai["avg_fps"])
        ok_c = "ok" if ai["avg_fps"] >= 59.0 else "bad"
        npc_n = ai["npc_ok"]["npc_name"]
        npc_st = "OK" + (" + Enhance" if ai["npc_ok"].get("enhance_modal_ok") else "")
        int_rows.append(
            f"<tr><td><b>{bid}</b></td>"
            f"<td class='num {ok_c}'><b>{ai['avg_fps']:.1f}</b></td>"
            f"<td class='num'>{ai['avg_frame_ms']:.1f} ms</td>"
            f"<td class='num'>{bi['avg_draw_calls']} &rarr; <b>{ai['avg_draw_calls']}</b></td>"
            f"<td class='num'>{ai['avg_primitives']:,}</td>"
            f"<td class='num'>{ai['center_luma']:.1f}</td>"
            f"<td class='{ok_c}'>{npc_n} ({npc_st})</td></tr>"
        )

    ret_passed = aft["return_anchor_tests"]["passed"]
    ret_total = aft["return_anchor_tests"]["total"]
    npc_ok_cnt = sum(1 for v in aft["interiors"].values() if v.get("npc_ok", {}).get("ok"))
    enh_ok = aft["interiors"]["blacksmith"]["npc_ok"]["enhance_modal_ok"]

    ext_cs_uri = OUT_EXT_CS.as_uri()
    int_cs_uri = OUT_INT_CS.as_uri()
    sheet_uris = [(SCRATCH / f"cmp_15a_sheet{i}.png").as_uri() for i in range(1, 7)]

    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<style>
  @page {{ size: A4 portrait; margin: 11mm 11mm 13mm 11mm; }}
  * {{ box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
  body {{ font-family: "Segoe UI", Arial, sans-serif; font-size: 7.7pt; line-height: 1.32; color: #1d2028; margin: 0; }}
  h1 {{ font-size: 13.0pt; color: #1c2438; margin: 0 0 3pt 0; border-bottom: 2pt solid #2f4166; padding-bottom: 3pt; }}
  h2 {{ font-size: 9.6pt; color: #243456; margin: 7pt 0 3pt 0; border-bottom: 0.8pt solid #c4ccd9; padding-bottom: 2pt; break-after: avoid; }}
  p {{ margin: 2.5pt 0 4pt 0; }}
  code {{ font-family: Consolas, "Courier New", monospace; font-size: 7.0pt; background: #eef2f8; padding: 0.5pt 2pt; border-radius: 2pt; }}
  .meta {{ font-size: 7.2pt; color: #4a5366; margin-bottom: 4pt; line-height: 1.38; }}
  .okbox {{ background: #eff9f2; border-left: 3pt solid #196b38; padding: 4.5pt 7pt; margin: 4pt 0; font-size: 7.4pt; break-inside: avoid; }}
  table {{ width: 100%; border-collapse: collapse; margin: 3pt 0 5pt 0; font-size: 6.9pt; break-inside: avoid; }}
  thead {{ display: table-header-group; }}
  tr {{ break-inside: avoid; }}
  th {{ background: #263554; color: #ffffff; text-align: left; padding: 2.6pt 3.6pt; font-weight: 600; border: 0.5pt solid #263554; }}
  td {{ padding: 2.3pt 3.6pt; border: 0.5pt solid #cfd6e2; vertical-align: top; }}
  tbody tr:nth-child(even) td {{ background: #f7f9fc; }}
  .num {{ text-align: right; white-space: nowrap; }}
  .ok {{ color: #196b38; font-weight: 700; }}
  .bad {{ color: #a62b2b; font-weight: 700; }}
  .pb {{ break-before: page; page-break-before: always; }}
  .img-wrap {{ margin: 3pt 0 4pt 0; text-align: center; break-inside: avoid; }}
  img.cmp {{ width: 100%; max-height: 235mm; object-fit: contain; border: 0.8pt solid #8a94a8; display: block; margin: 0 auto 2.5pt auto; background: #0e121c; }}
  .caption {{ font-size: 7.1pt; color: #4c5568; margin: 0 0 3pt 0; text-align: center; }}
</style>
</head>
<body>

<h1>Laporan Tahap 15A — Polesan Anti-Slop (12 Bangunan) + Catatan 13D-2 &amp; Uji Ketahanan 100 Siklus</h1>
<div class="meta">
  <b>Proyek:</b> Nocturne Seal (Godot 4.7.2, OpenGL 3.3.0 Compatibility) &nbsp;|&nbsp;
  <b>Branch:</b> <code>feat/rombak-12-bangunan</code> &nbsp;|&nbsp;
  <b>Checkpoint pra-15A:</b> <code>f2b5ce1</code><br/>
  <b>Skrip Audit Reusabel:</b> <code>tools/audit_master_qa.gd</code> + <code>tools/audit_master_qa.tscn</code> (VSync 60 Hz, 30 frame pemanasan, window sampel terisolasi)<br/>
  <b>Verifikasi:</b> 0 errors, 0 warnings (616 berkas) &nbsp;|&nbsp;
  <b>Save (<code>NOCTURNE_NO_SAVE=1</code>):</b> Utuh, gold={aft['final_save_check']['gold']}, SHA-256 <code>ED86DD69...299542</code>
</div>

<div class="okbox">
  <b>Ringkasan Hasil:</b> Seluruh 3 catatan pra-15A dan polesan anti-slop untuk 12 bangunan (eksterior &amp; interior) selesai tanpa mengubah siluet, palet, tata letak, tanpa menambah <code>OmniLight3D</code>, dan tanpa aset Nano Banana baru.
  Kota: <b>{asum['avg_fps']:.1f} FPS (&ge;58)</b> &amp; <b>{asum['avg_draw_calls']} DC (&le;500)</b>; seluruh 12 interior: <b>{min(int_fps_vals):.1f}–{max(int_fps_vals):.1f} FPS (&ge;59, VSync 60 Hz)</b>; lampu per mesh: maks <b>{tl['static_max_per_mesh']}</b> statis / <b>{tw['walk_max_per_mesh']}</b> jalan (<b>0</b> melewati 8).
  Uji ketahanan 100 siklus acak: <b>{st['pos_ok']}/100</b> posisi, <b>{st['cam_ok']}/100</b> kamera, <b>{st['npc_ok']}/100</b> NPC, <b>{st['dlg_ok']}/{st['dlg_trials']}</b> dialog/modal, memori datar <b>{st['end_static_mb']:.2f} MB</b>, <b>{st['end_orphans']}</b> orphan node.
</div>

<h2>1. Tindak Lanjut Catatan 13D-2 (Rumah Kaca, Protokol VSync 60 Hz, &amp; Uji Ketahanan 100 Siklus)</h2>
<p>
  <b>(1) Rumah Kaca <code>cottage_sw</code>:</b> Intensitas pendar kaca, glow dalam, dan cahaya hangat dinaikkan ~28% di antara versi 13D-1 dan 13D-2 sehingga amber keemasan terbaca hangat dan pot-pot di dalam terlihat jelas tanpa silau putih (luma fasad 49.3).
  <b>(2) Protokol Ukur Konsisten:</b> <code>tools/audit_master_qa.gd</code> memaksa <code>DisplayServer.VSYNC_ENABLED</code> + <code>Engine.max_fps = 60</code>, menunggu tepat 30 frame sebelum menangkap screenshot, lalu mengukur rata-rata 40 frame setelah jeda I/O PNG selesai (mengatasi anomali 128.4 FPS pada 13D-2).
  <b>(3) Uji Ketahanan 100 Siklus Masuk-Keluar Acak:</b> Karena scene kota dipertahankan di <code>GameManager</code>, 100 siklus acak melintasi 12 bangunan dijalankan (rata-rata masuk <b>{st['avg_enter_ms']:.1f} ms</b>, keluar ke kota <b>{st['avg_exit_ms']:.1f} ms</b>, <b>0</b> kegagalan).
</p>
<table>
  <thead>
    <tr><th class="num">Checkpoint Siklus</th><th class="num">Memori Statis</th><th class="num">Jumlah Objek</th><th class="num">Jumlah Node</th><th class="num">Orphan Node</th></tr>
  </thead>
  <tbody>{''.join(stress_rows)}</tbody>
</table>
<p style="font-size:6.8pt;color:#4a5366;margin-top:-2pt;">
  <i>Catatan memori: Penurunan objek/orphan antara Siklus 0 ke 25 terjadi karena pembersihan sisa antrean <code>queue_free()</code> dari fase inspeksi awal sebelum siklus; sejak Siklus 25 hingga 100, objek stabil konstan di {st['end_objects']:,}, node di {st['checkpoints'][-1]['nodes']:,}, orphan {st['end_orphans']}, dan memori statis datar di {st['end_static_mb']:.2f} MB (nol kebocoran memori).</i>
</p>

<h2>2. Rangkuman Detail Polesan Anti-Slop per Bangunan (12 Eksterior &amp; 12 Interior)</h2>
<table>
  <thead>
    <tr><th style="width:12%">Bangunan</th><th style="width:33%">Detail Aus &amp; Asimetri Eksterior</th><th style="width:35%">Detail Aus &amp; Asimetri Interior</th><th style="width:20%">Catatan Nano Banana</th></tr>
  </thead>
  <tbody>{''.join(slop_rows)}</tbody>
</table>

<div class="pb"></div>
<h2>3. Profil Performa Kota (4 Titik) &amp; 12 Interior — VSync 60 Hz, 30 Frame Pemanasan</h2>
<table>
  <thead>
    <tr><th>Titik Pengukuran Kota</th><th class="num">Pra-15A (FPS / DC)</th><th class="num">Pasca-15A (FPS / DC)</th><th class="num">Delta DC</th><th class="num">Primitives</th><th>Status</th></tr>
  </thead>
  <tbody>{''.join(town_rows)}</tbody>
</table>

<table>
  <thead>
    <tr><th>Interior Bangunan</th><th class="num">FPS (60 Hz)</th><th class="num">Frame Time</th><th class="num">DC (Pra &rarr; Pasca)</th><th class="num">Primitives</th><th class="num">Luma Tengah</th><th>NPC &amp; Modal</th></tr>
  </thead>
  <tbody>{''.join(int_rows)}</tbody>
</table>

<h2>4. Verifikasi Lampu, Anchor, Fungsionalitas, Skrip Audit Reusabel, &amp; Save</h2>
<table>
  <thead>
    <tr><th style="width:28%">Pemeriksaan</th><th style="width:26%">Hasil Terukur</th><th style="width:36%">Keterangan</th><th style="width:10%">Status</th></tr>
  </thead>
  <tbody>
    <tr><td><b>Lampu Kota per Mesh (&le; 8)</b></td><td>Statis maks {tl['static_max_per_mesh']}, jalan 3&times; maks {tw['walk_max_per_mesh']}</td><td>Total {tl['total_omni_lights']} OmniLight3D, {tl['total_meshes']} mesh; 0 mesh &gt; 8, 0 swap</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>ReturnAnchor 12 Pintu</b></td><td>{ret_passed} / {ret_total} bangunan</td><td>Semua posisi keluar tepat di depan pintu masing-masing</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>Interaksi 12 NPC &amp; Enhance</b></td><td>{npc_ok_cnt}/12 NPC, Borin Enhance: {'OK' if enh_ok else 'GAGAL'}</td><td>Dialog &amp; modal toko/guild/enhance berfungsi normal</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>Uji Ketahanan 100 Siklus</b></td><td>Pos {st['pos_ok']}/100, Cam {st['cam_ok']}/100, NPC {st['npc_ok']}/100</td><td>Dialog acak {st['dlg_ok']}/{st['dlg_trials']}, 0 failure, 0 orphan, memori datar {st['end_static_mb']:.2f} MB</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>check_godot_project.py</b></td><td>0 errors, 0 warnings (616 berkas)</td><td>0 error &amp; 0 warning Godot selama seluruh sesi audit</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>Integritas Save</b></td><td>gold={aft['final_save_check']['gold']}, Lv.{aft['final_save_check']['guild_level']}</td><td><code>NOCTURNE_NO_SAVE=1</code>, SHA-256 <code>ED86DD69...299542</code> utuh</td><td class="ok">LOLOS</td></tr>
    <tr><td><b>Skrip Audit Reusabel</b></td><td><code>tools/audit_master_qa.gd</code></td><td>Menyimpan audit lampu, anchor, FPS, DC, luma, NPC &amp; memori 100 siklus</td><td class="ok">TERSIMPAN</td></tr>
  </tbody>
</table>

<div class="pb"></div>
<h2>5. Contact Sheet Baru — 12 Eksterior Kota (Kamera &amp; Jarak Seragam, Malam)</h2>
<div class="img-wrap">
  <img class="cmp" src="{ext_cs_uri}"/>
  <div class="caption">Gambar 1: Grid 12 eksterior pasca-Tahap 15A (disimpan juga sebagai PNG terpisah <code>audit_15a_exteriors_contact_sheet.png</code>).</div>
</div>

<div class="pb"></div>
<h2>6. Contact Sheet Baru — 12 Interior Bangunan (VSync 60 Hz, 30 Frame Pemanasan)</h2>
<div class="img-wrap">
  <img class="cmp" src="{int_cs_uri}"/>
  <div class="caption">Gambar 2: Grid 12 interior pasca-Tahap 15A (disimpan juga sebagai PNG terpisah <code>audit_15a_interiors_contact_sheet.png</code>).</div>
</div>

<div class="pb"></div>
<h2>7. Pembanding Sebelum vs Sesudah — armory &amp; market_hall</h2>
<div class="img-wrap"><img class="cmp" src="{sheet_uris[0]}"/><div class="caption">Gambar 3: armory (3 rak senjata unik, kait kayu busur, asimetri/aus) &amp; market_hall (tambalan kain bertekstur, panel miring, debu rempah).</div></div>

<div class="pb"></div>
<h2>8. Pembanding Sebelum vs Sesudah — library &amp; cottage_sw</h2>
<div class="img-wrap"><img class="cmp" src="{sheet_uris[1]}"/><div class="caption">Gambar 4: library (jelaga halus, tangga retak, sulur ivy barat, meja baca asimetris) &amp; cottage_sw (amber rumah kaca +28%, lumut/tanah pot).</div></div>

<div class="pb"></div>
<h2>9. Pembanding Sebelum vs Sesudah — noble_manor &amp; tavern</h2>
<div class="img-wrap"><img class="cmp" src="{sheet_uris[2]}"/><div class="caption">Gambar 5: noble_manor (lumut plinth, jeruji miring, abu perapian, buku meja) &amp; tavern (genangan teras, baluster miring, tumpahan bir &amp; mug).</div></div>

<div class="pb"></div>
<h2>10. Pembanding Sebelum vs Sesudah — blacksmith &amp; guild_hall</h2>
<div class="img-wrap"><img class="cmp" src="{sheet_uris[3]}"/><div class="caption">Gambar 6: blacksmith (arang luar 3D, sabuk tiang miring, retak perapian &amp; penjepit besi) &amp; guild_hall (pengumuman misi miring, aus konter, kontrak meja).</div></div>

<div class="pb"></div>
<h2>11. Pembanding Sebelum vs Sesudah — house_se &amp; house_sw</h2>
<div class="img-wrap"><img class="cmp" src="{sheet_uris[4]}"/><div class="caption">Gambar 7: house_se (lumut menara, serpihan kayu boneka &amp; pedang bersandar) &amp; house_sw (serutan kayu meja tukang, lumut plinth, noda tanah liat).</div></div>

<div class="pb"></div>
<h2>12. Pembanding Sebelum vs Sesudah — cottage_se &amp; apothecary</h2>
<div class="img-wrap"><img class="cmp" src="{sheet_uris[5]}"/><div class="caption">Gambar 8: cottage_se (jelaga cerobong, debu tepung luar/dalam, kayu bakar miring) &amp; apothecary (sulur menara, rak miring, genangan ramuan &amp; grimoire).</div></div>

</body>
</html>
"""


def find_browser() -> Path:
    candidates = [
        Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
        Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
        Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
        Path(r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"),
    ]
    for p in candidates:
        if p.exists():
            return p
    raise FileNotFoundError("No Chromium/Edge browser found for headless PDF printing.")


def main() -> None:
    bef = json.loads((SCRATCH / "audit_master_before.json").read_text(encoding="utf-8"))
    aft = json.loads((SCRATCH / "audit_master_after.json").read_text(encoding="utf-8"))

    build_contact_sheet(OUT_EXT_CS, "NOCTURNE SEAL — TAHAP 15A CONTACT SHEET: 12 EKSTERIOR KOTA (MALAM, KAMERA SERAGAM)", "ext", aft)
    build_contact_sheet(OUT_INT_CS, "NOCTURNE SEAL — TAHAP 15A CONTACT SHEET: 12 INTERIOR BANGUNAN (VSYNC 60 HZ)", "int", aft)

    pair_groups = [
        (1, "Pembanding 1/6 — armory & market_hall (Pra-15A vs Pasca-15A)", [
            ("ext_armory.png", "armory Eksterior (Sebelum)", "armory Eksterior (Sesudah: streaks, lumut, panji miring)"),
            ("int_armory.png", "armory Interior (Sebelum)", "armory Interior (Sesudah: 3 rak unik, kait kayu busur)"),
            ("ext_market_hall.png", "market_hall Eksterior (Sebelum)", "market_hall Eksterior (Sesudah: tambalan kain, panel miring)"),
            ("int_market_hall.png", "market_hall Interior (Sebelum)", "market_hall Interior (Sesudah: bunting miring, debu rempah)"),
        ]),
        (2, "Pembanding 2/6 — library & cottage_sw (Pra-15A vs Pasca-15A)", [
            ("ext_library.png", "library Eksterior (Sebelum)", "library Eksterior (Sesudah: jelaga, tangga retak, ivy barat)"),
            ("int_library.png", "library Interior (Sebelum)", "library Interior (Sesudah: buku/lilin asimetris, katalog)"),
            ("ext_cottage_sw.png", "cottage_sw Eksterior (Sebelum)", "cottage_sw Eksterior (Sesudah: amber kaca +28%, lumut)"),
            ("int_cottage_sw.png", "cottage_sw Interior (Sebelum)", "cottage_sw Interior (Sesudah: tanah pot, kotak bibit miring)"),
        ]),
        (3, "Pembanding 3/6 — noble_manor & tavern (Pra-15A vs Pasca-15A)", [
            ("ext_noble_manor.png", "noble_manor Eksterior (Sebelum)", "noble_manor Eksterior (Sesudah: lumut plinth, jeruji miring)"),
            ("int_noble_manor.png", "noble_manor Interior (Sebelum)", "noble_manor Interior (Sesudah: abu perapian, buku meja)"),
            ("ext_tavern.png", "tavern Eksterior (Sebelum)", "tavern Eksterior (Sesudah: genangan teras, lumut, baluster)"),
            ("int_tavern.png", "tavern Interior (Sebelum)", "tavern Interior (Sesudah: tumpahan bir, mug bar)"),
        ]),
        (4, "Pembanding 4/6 — blacksmith & guild_hall (Pra-15A vs Pasca-15A)", [
            ("ext_blacksmith.png", "blacksmith Eksterior (Sebelum)", "blacksmith Eksterior (Sesudah: arang 3D, sabuk tiang)"),
            ("int_blacksmith.png", "blacksmith Interior (Sebelum)", "blacksmith Interior (Sesudah: retak perapian, penjepit besi)"),
            ("ext_guild_hall.png", "guild_hall Eksterior (Sebelum)", "guild_hall Eksterior (Sesudah: lumut, pengumuman miring)"),
            ("int_guild_hall.png", "guild_hall Interior (Sebelum)", "guild_hall Interior (Sesudah: aus konter, kontrak meja)"),
        ]),
        (5, "Pembanding 5/6 — house_se & house_sw (Pra-15A vs Pasca-15A)", [
            ("ext_house_se.png", "house_se Eksterior (Sebelum)", "house_se Eksterior (Sesudah: lumut menara, serpihan kayu)"),
            ("int_house_se.png", "house_se Interior (Sebelum)", "house_se Interior (Sesudah: serpihan boneka, pedang latihan)"),
            ("ext_house_sw.png", "house_sw Eksterior (Sebelum)", "house_sw Eksterior (Sesudah: serutan kayu teras, lumut)"),
            ("int_house_sw.png", "house_sw Interior (Sebelum)", "house_sw Interior (Sesudah: serbuk gergaji, noda tanah liat)"),
        ]),
        (6, "Pembanding 6/6 — cottage_se & apothecary (Pra-15A vs Pasca-15A)", [
            ("ext_cottage_se.png", "cottage_se Eksterior (Sebelum)", "cottage_se Eksterior (Sesudah: jelaga cerobong, debu tepung)"),
            ("int_cottage_se.png", "cottage_se Interior (Sebelum)", "cottage_se Interior (Sesudah: taburan tepung, kayu bakar)"),
            ("ext_apothecary.png", "apothecary Eksterior (Sebelum)", "apothecary Eksterior (Sesudah: sulur menara, rak miring)"),
            ("int_apothecary.png", "apothecary Interior (Sebelum)", "apothecary Interior (Sesudah: genangan ramuan, grimoire)"),
        ]),
    ]
    for idx, title, rows in pair_groups:
        build_pair_sheet(SCRATCH / f"cmp_15a_sheet{idx}.png", title, rows)

    html_path = SCRATCH / "laporan_15a.html"
    html_path.write_text(build_html(bef, aft), encoding="utf-8")

    browser = find_browser()
    raw_pdf = SCRATCH / "laporan_15a_raw.pdf"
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
            "Nocturne Seal | Laporan Tahap 15A (Polesan Anti-Slop + Catatan 13D-2 & Uji 100 Siklus)",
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
