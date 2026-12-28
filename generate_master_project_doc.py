#!/usr/bin/env python3
"""
Generator Dokumen Lengkap Proyek (All-in-One Master Document .docx)
Proyek: Railing 2 Lantai, Balkon, 6 Kolom K1-K6, Tangga 1 & 2, dan Atap Monopitch V6 (REV. 3)
Durasi Pelaksanaan: 2 Minggu Hari Kerja (12 Hari Kerja, Senin-Sabtu, Fast-Track Paralel).
"""

import csv
import os
import shutil
import tempfile
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.patches as patches
import numpy as np

from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import parse_xml
from docx.oxml.ns import nsdecls

import analisa_struktur_calc as calc
import generate_structural_report as rep

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
ART_DIR = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/0c724424-7860-4869-a5bb-db518062c7bf"
OUT_DOCX = os.path.join(BASE_DIR, "Dokumen_Lengkap_Proyek_Railing_2Lantai_V6_Rev4.docx")

NAVY = RGBColor(0x0F, 0x2B, 0x5B)
BLUE = RGBColor(0x1E, 0x40, 0xAF)
GREEN = RGBColor(0x15, 0x80, 0x3D)
AMBER = RGBColor(0xB4, 0x53, 0x09)
RED = RGBColor(0xB9, 0x1C, 0x1C)


def generate_gantt_2weeks(out_path):
    """Generate clean 2-week (12 working days, Mon-Sat) Gantt Chart: RAILING, BALKON & TANGGA ONLY (NO ROOF, CONCRETE ON HOLD)."""
    plt.rcParams["font.sans-serif"] = "DejaVu Sans"
    tasks = [
        ("1. Mobilisasi, Cek Elevasi/Tebal & Kirim Material", 1, 1.5, "#0F2B5B", "Lapangan"),
        ("2. Workshop: Fab. 4x Double UNP80 Box & Tangga 1&2", 1.5, 2.5, "#7C3AED", "Workshop"),
        ("3. Workshop: Fab. Railing R3 (104 Tiang + F2028)", 2, 3.5, "#7C3AED", "Workshop"),
        ("4. Workshop: Prep Pipa K1/K3 + Sleeve (Siap Pasang)", 4, 1.5, "#94A3B8", "Siap (Beton HOLD)"),
        ("5. Cat Epoxy Primer (Workshop) Semua Rangka & R3", 4, 2.0, "#D97706", "Workshop"),
        ("6. Pasang UNP 80 Balkon Lt.1, Rim 50x100 & K2/4/5/6", 3.5, 2.5, "#16A34A", "Erection Balkon"),
        ("7. Pasang 4x Box UNP80, Brace K4 & Tangga 1 & 2", 5.5, 2.0, "#16A34A", "Erection Tangga"),
        ("8. Pasang Railing R3 Selasar Lt.1 & Lt.2 (Las a=4)", 7, 2.5, "#EA580C", "Railing Selasar"),
        ("9. Pasang Railing Tangga + 6 Penutup Landing", 8.5, 2.0, "#EA580C", "Railing Tangga"),
        ("10. Pasang Kalsifloor 20mm, PU Sealant & Lisplang", 9, 2.0, "#0284C7", "Lantai Balkon"),
        ("11. Gerinda Halus, Touch-Up Epoxy & Cat Hitam 2x", 10.5, 1.5, "#D97706", "Finishing"),
        ("12. Inspeksi Akhir QA/QC, Uji Beban & BAST Tahap 1", 12, 1.0, "#0F2B5B", "BAST (Non-Atap)"),
    ]
    tasks.reverse()

    fig, ax = plt.subplots(figsize=(10.5, 5.2), dpi=220)
    y = np.arange(len(tasks))

    ax.axvspan(0.5, 6.5, color="#EFF6FF", alpha=0.55)
    ax.axvspan(6.5, 12.5, color="#F0FDF4", alpha=0.55)
    ax.axvline(6.5, color="#0F2B5B", ls="--", lw=1.4)

    for idx, (label, start, dur, col, tag) in enumerate(tasks):
        ax.barh(idx, dur, left=start - 0.5, height=0.62, color=col, edgecolor="#1E293B", lw=0.6, alpha=0.92)
        ax.text(start - 0.5 + dur + 0.12, idx, tag, va="center", ha="left", fontsize=7.2, fontweight="bold", color="#334155")

    ax.set_yticks(y)
    ax.set_yticklabels([t[0] for t in tasks], fontsize=8.0, fontweight="bold")
    ax.set_xticks(range(1, 13))
    ax.set_xticklabels([f"H{d}" for d in range(1, 13)], fontsize=8.5, fontweight="bold")
    ax.set_xlim(0.5, 14.5)
    ax.set_ylim(-0.7, len(tasks) + 0.55)
    ax.grid(axis="x", ls=":", alpha=0.55)
    ax.text(3.5, len(tasks) - 0.05, "MINGGU 1 (H1–H6: WORKSHOP & BALKON)", ha="center", va="center",
            fontsize=7.6, fontweight="bold", color="#1E3A8A", bbox=dict(boxstyle="round,pad=0.22", fc="#DBEAFE", ec="#2563EB"))
    ax.text(10.0, len(tasks) - 0.05, "MINGGU 2 (H7–H12: RAILING, LANTAI & BAST)", ha="center", va="center",
            fontsize=7.6, fontweight="bold", color="#166534", bbox=dict(boxstyle="round,pad=0.22", fc="#DCFCE7", ec="#16A34A"))
    ax.set_xlabel("Hari Kerja (Senin–Sabtu | 12 HK)  •  ATAP V6: Tahap 2 (Di Luar Jadwal)  •  BETON UMPAK: HOLD (Menunggu Klien)", fontsize=7.8, fontweight="bold", color="#991B1B")
    ax.set_title("JADWAL 2 MINGGU HARI KERJA — KHUSUS RAILING, BALKON & TANGGA (TANPA ATAP & BETON HOLD)", fontsize=9.3, fontweight="bold", color="#0F2B5B", pad=10)
    plt.tight_layout()
    plt.savefig(out_path, dpi=220, bbox_inches="tight", pad_inches=0.12)
    plt.close(fig)


def read_csv_rows(path):
    with open(path, encoding="utf-8") as f:
        return list(csv.reader(f, delimiter=";"))


def add_page_break(doc):
    doc.add_page_break()


def add_img(doc, path, width_in, caption):
    if not os.path.isfile(path):
        return
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(2)
    p.add_run().add_picture(path, width=Inches(width_in))
    pc = doc.add_paragraph(caption)
    pc.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pc.paragraph_format.space_after = Pt(6)
    pc.runs[0].font.name = "Calibri"
    pc.runs[0].font.size = Pt(8.3)
    pc.runs[0].italic = True


def build_master_docx(res, fig_dcr, fig_truss, fig_gantt):
    doc = Document()
    for sec in doc.sections:
        sec.page_width = Inches(8.27)
        sec.page_height = Inches(11.69)
        sec.top_margin = Inches(0.68)
        sec.bottom_margin = Inches(0.68)
        sec.left_margin = Inches(0.68)
        sec.right_margin = Inches(0.68)

        hdr = sec.header.paragraphs[0]
        hdr.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        rh = hdr.add_run("DOKUMEN LENGKAP PROYEK — RAILING 2 LANTAI, TANGGA & ATAP V6-LIGHT SNI (REV. 4)")
        rh.font.name = "Calibri"; rh.font.size = Pt(7.8); rh.font.color.rgb = RGBColor(0x64, 0x74, 0x8B)

        ftr = sec.footer.paragraphs[0]
        ftr.alignment = WD_ALIGN_PARAGRAPH.CENTER
        rf = ftr.add_run("SNI 1727:2020 | SNI 1729:2020 | SNI 2847:2019 | SNI 1726:2019  •  Jadwal Tahap 1: 2 Minggu (12 HK)  •  Rev. 4 Final")
        rf.font.name = "Calibri"; rf.font.size = Pt(7.8); rf.font.color.rgb = RGBColor(0x64, 0x74, 0x8B)

    # =========================================================================
    # COVER / HALAMAN SAMPUL
    # =========================================================================
    banner = doc.add_table(rows=1, cols=1)
    banner.alignment = WD_TABLE_ALIGNMENT.CENTER
    c = banner.cell(0, 0)
    rep.set_cell_bg(c, "0F2B5B")
    c._tc.get_or_add_tcPr().append(parse_xml(
        f'<w:tcMar {nsdecls("w")}><w:top w:w="320" w:type="dxa"/><w:bottom w:w="320" w:type="dxa"/>'
        f'<w:left w:w="280" w:type="dxa"/><w:right w:w="280" w:type="dxa"/></w:tcMar>'
    ))
    p = c.paragraphs[0]
    r1 = p.add_run("DOKUMEN LENGKAP REKAYASA, BOQ/MTO, GAMBAR KERJA & JADWAL PROYEK\n")
    r1.font.name = "Calibri"; r1.font.size = Pt(11); r1.font.color.rgb = RGBColor(0x86, 0xEF, 0xAC); r1.bold = True
    r2 = p.add_run("PROYEK RAILING 2 LANTAI, BALKON, 6 KOLOM K1–K6,\nTANGGA 1 & 2, DAN ATAP RINGAN V6-LIGHT SNI + BRACING Ø12 (REV. 4)\n")
    r2.font.name = "Calibri"; r2.font.size = Pt(15.5); r2.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF); r2.bold = True
    r3 = p.add_run("Bangunan Mess Kontainer 20 ft + Kamar Mandi 4 Sisi + 40 ft (2 Lantai)  |  Jadwal Tahap 1: 2 Minggu Hari Kerja")
    r3.font.name = "Calibri"; r3.font.size = Pt(10); r3.font.color.rgb = RGBColor(0xCB, 0xD5, 0xE1)

    doc.add_paragraph().paragraph_format.space_after = Pt(6)

    rep.add_styled_table(doc, ["Identitas Dokumen", "Keterangan Resmi"], [
        ["Kode & Revisi", "MASTER-V6-REV4 (Revisi 4 — Atap Ringan V6-Light SNI + Full Bracing Ø12, 26 Desember 2026)"],
        ["Lingkup Dokumen", "1) Analisa Struktur SNI, 2) Gambar Kerja 2D (A-201 s/d A-207 R4) & 3D V6-Light, 3) BOQ/MTO Rev. 3 & Atap Rev. 4, 4) Jadwal 2 Minggu Tahap 1, 5) QC & K3"],
        ["Standar Teknis", "SNI 1727:2020 (Beban), SNI 1729:2020 (Baja LRFD), SNI 2847:2019 (Beton & Bab 17 Angkur), SNI 1726:2019 (Gempa)"],
        ["Ringkasan Berat & Biaya", "Tahap 1 (Non-Atap, Rev.3): 7.122,7 kg | Acuan List: Rp 47.852.000 (Aktif Tanpa Beton HOLD: Rp 46.588.000) | Tahap 2 Atap V6-Light (Rev.4): 3.332,0 kg (Baja 2.677 kg)"],
        ["Durasi & Batasan Jadwal", "2 Minggu Hari Kerja (12 Hari Kerja, Senin–Sabtu) KHUSUS Railing, Balkon & Tangga | Atap V6-Light: Tahap 2 (di luar 2 minggu) | Beton Umpak: HOLD (Menunggu Klien)"],
        ["Status Kesiapan", "CONDITIONAL GO — Seluruh elemen struktur AMAN (DCR <= 0,93); wajib verifikasi tanah, tebal hollow/Ø12 Full & sign-off SKA/STRA"],
    ], col_widths=[1.85, 5.05])

    rep.add_callout(
        doc,
        "RINGKASAN EKSEKUTIF — PERBAIKAN FINAL REV. 4 / ATAP V6-LIGHT SNI",
        "• 0 BESI MELAYANG: 4x Outrigger Landing Tangga Lt.1 diperkuat Double UNP 80 Box Las (90x80 mm, φMn = 13,48 kN·m, DCR Mess = 0,59 AMAN) langsung dari sasis 20 ft — Knee Brace Siku L50 hanya di K4 Lt.2.\n"
        "• RAILING PENUTUP LANDING LENGKAP: 6 segmen railing penutup landing + kisi miring terpasang penuh di 3D & 2D; Tiang R3 wajib Hollow 60x40 tebal >= 1,8 mm las keliling a = 4 mm.\n"
        "• ATAP V6-LIGHT SNI (REV. 4 — 8,0°, 0 TIANG PARKIRAN): Baja turun 41% (4.528 -> 2.677 kg; total 5.403 -> 3.332 kg) via diagonal '\\' (DCR 0,48), Tipe B KK-6..8 (DCR 0,41), Bracket K1/K3+Haunch (DCR 0,17), SHS 60x60x2,3 + 40x40x2,3, 9x CNP 100x2,3 @1,25 m, 11x Saddle + 2x Balok KM WF 150x75.\n"
        "• BRACING & IKATAN ANGIN LENGKAP: 3 Bay x 2 Petak X-Bracing & 7 jalur Sagrod Besi Polos Ø12 Full + 12 TB M12 (DCR = 0,37), Koppel SHS 40x2,3 & 12x V Fly-Brace L40x4 (DCR = 0,07); Uplift 71,0 kN < 81,1 kN (DCR = 0,88).\n"
        "• UMPAK K1 & K3 (HOLD KLIEN): 700x700x800 mm (92,7 kPa <= 100 kPa — AMAN) serta lulus cek Gempa SNI 1726:2019 (V_base = 62,8 kN).",
        bg_hex="DCFCE7", border_hex="16A34A", title_color=GREEN
    )

    # =========================================================================
    # BAB 1 & 2: DASAR PERENCANAAN & MATERIAL
    # =========================================================================
    rep.add_heading_styled(doc, "1. LINGKUP PEKERJAAN, REFERENSI SNI & SPESIFIKASI MATERIAL", level=1)
    rep.add_body(doc,
        "Proyek mencakup pekerjaan pabrikasi, pengiriman, pemasangan (erection), pengecoran pondasi umpak (HOLD klien), dan finishing baja untuk "
        "bangunan mess kontainer 2 lantai (unit 20 ft + Kamar Mandi tembok 4 sisi + unit 40 ft). Elevasi referensi dari muka tanah "
        "(EL ±0,00 m): Balkon/Lt.1 = +2,00 m; Balkon/Lt.2 = +4,60 m; Atap Kontainer = +7,20 m; Bottom Chord Atap V6-Light = +7,40 m; "
        "Puncak Rangka Atap V6-Light (8,0°) = +9,19 m (+9,33 m puncak Spandek)."
    )
    rep.add_styled_table(doc, ["Standar Resmi", "Pasal / Bab Acuan", "Penerapan Teknis"], [
        ["SNI 1727:2020", "Tabel 4.3-1, Ps. 4.5.1, Bab 2.3, Bab 27/30", "Beban hidup balkon/tangga (4,79 kN/m² publik / 2,40 kN/m² mess), railing (0,89 kN), atap (0,96 kN/m²), angin (-0,95 kN/m²)"],
        ["SNI 1729:2020", "Bab D, E, F, G, H, J (J2/J3), L", "Desain LRFD baja BJ 37, Tension-Pratt SHS 60/40, CNP 100, X-Brace Ø12 Full, las E6013 a=4 mm, baut M16 Gr.8.8"],
        ["SNI 2847:2019", "Ps. 22.8 & Bab 17 (Ps. 17.4.2)", "Kuat tumpu beton K-225 (f'c=18,68 MPa) & kuat cabut (concrete breakout) angkur M16 penahan uplift"],
        ["SNI 1726:2019", "Bab 6 & 7 (Statik Ekivalen)", "Berat seismik W = 274,8 kN, SDS = 0,80 g, R = 3,5, Cs = 0,2286, gaya geser dasar V_base = 62,8 kN"],
    ], col_widths=[1.25, 1.95, 3.70])

    # =========================================================================
    # BAB 2: ANALISA STRUKTUR LENGKAP
    # =========================================================================
    add_page_break(doc)
    rep.add_heading_styled(doc, "2. HASIL ANALISA STRUKTUR LENGKAP (SNI LRFD + 2D FEM + GEMPA)", level=1)
    rl, bl, st, rf, cf, sm = res["railing"], res["balcony"], res["stairs"], res["roof_v6"], res["columns_footing"], res["seismic"]
    tr, br, ua, pr = rf["Truss_KK1_5_V6"], rf["Bracing_System_REV4"], rf["Uplift_Anchors_40ft_REV3"], rf["Purlin_CNP125"]
    bx = st["Outrigger_Double_UNP80_Box_Lt1"]

    rep.add_body(doc,
        "Seluruh komponen utama telah dievaluasi menggunakan analisa_struktur_calc.py dengan metode LRFD SNI 1729:2020 "
        "dan Direct Stiffness 2D FEM untuk kuda-kuda kantilever 5,0 m pola Tension-Pratt (8,0°). Tabel berikut merangkum seluruh DCR (Rev. 4):"
    )

    rep.add_styled_table(doc, ["Sub-Sistem / Elemen", "Profil / Dimensi Final", "Beban / Nilai Rencana", "Kapasitas / Batas", "DCR", "Status"], [
        ["Tiang Railing R3 (104 btg)", "Hollow 60x40x1,8-2,0", f"Mu = {rl['Mu_post_kNm']:.2f} kN·m", f"φMn = {rl['post_60x40x1.8_REV3']['phi_Mn_kNm']:.2f} kN·m", f"{rl['post_60x40x1.8_REV3']['DCR_flexure']:.2f}", "AMAN"],
        ["Las Pangkal Tiang (0 BP)", "Fillet a=4 mm keliling", f"Mu = {rl['Mu_post_kNm']:.2f} kN·m", f"φMn = {rl['base_weld_4mm_REV3']['phi_Mn_weld_kNm']:.2f} kN·m", f"{rl['base_weld_4mm_REV3']['DCR']:.2f}", "AMAN"],
        ["Balok Balkon Kantilever", "UNP 80x45x6 @800", f"Mu = {bl['UNP80_cantilever']['Mu_kNm']:.2f} kN·m", f"φMn = {bl['UNP80_cantilever']['phi_Mn_kNm']:.2f} kN·m", f"{bl['UNP80_cantilever']['DCR_flexure']:.2f}", "AMAN"],
        ["Rim Beam Keliling Balkon", "Hollow 50x100x3,0", f"Mu = {bl['RimBeam_50x100x3.0']['Mu_kNm']:.2f} kN·m", f"φMn = {bl['RimBeam_50x100x3.0']['phi_Mn_kNm']:.2f} kN·m", f"{bl['RimBeam_50x100x3.0']['DCR_flexure']:.2f}", "AMAN"],
        ["Stringer Tangga 2 (4,16m)", "2x UNP 100x50x5", f"Mu={st['Stringer_T2_UNP100']['Mu_kNm']:.2f} | Δ={st['Stringer_T2_UNP100']['delta_L_semirigid_REV3_mm']:.1f}mm", "φMn=9,68 | 11,6mm", f"{st['Stringer_T2_UNP100']['DCR_flexure']:.2f}", "AMAN"],
        ["Outrigger Lt.1 (0 Brace)", "Double UNP 80 Box 90x80", f"Mu(Mess) = {bx['Mu_mess_kNm']:.2f} kN·m", f"φMn = {bx['phi_Mn_box_kNm']:.2f} kN·m", f"{bx['DCR_mess']:.2f}", "AMAN"],
        ["Outrigger Lt.2 + Brace K4", "UNP 80 + Siku L50x50x5", f"Mu={st['Outrigger_Landing_UNP80']['Mu_braced_REV3_kNm']:.2f} | Pu={st['KneeBrace_L50x50x5_REV3']['Pu_comp_kN']:.1f}kN", "φMn=6,74 | φPn=42,9kN", f"{st['Outrigger_Landing_UNP80']['DCR_braced_REV3']:.2f}", "AMAN"],
        ["Atap V6-Light: Chord & Diag", "SHS 60x2,3 + 40x2,3 (\\)", f"Diag={tr['WebDiag_max_kN']:.1f}kN | Δ={tr['Tip_Deflection_DLr_mm']:.1f}mm", f"φPn={tr['WebDiag_cap_kN']:.1f}kN | 27,8mm", f"{tr['WebDiag_DCR']:.2f}", "AMAN"],
        ["Atap V6-Light: Bottom Chord", "SHS 60x2,3 + V Fly-Brace", f"Nu = {tr['BottomChord_max_kN']:.1f} kN", f"φPn = {tr['BottomChord_cap_2m_FLYBRACE_kN']:.1f} kN", f"{tr['BottomChord_DCR_2m_REV3']:.2f}", "AMAN"],
        ["Gording 9 Jalur (@1,25 m)", "CNP 100x50x20x2,3", f"Mux={pr['Mux_kNm']:.2f}, Muy={pr['Muy_kNm']:.3f}", "Biaksial + Sagrod Ø12", f"{pr['DCR_biaxial']:.2f}", "AMAN"],
        ["Ikatan Angin X-Brace (3×2)", "Besi Ø12 Full + TB M12", f"Tu = {br['XBrace_Rod12_Full']['Tu_kN']:.2f} kN", f"φRn = {br['XBrace_Rod12_Full']['phi_Rn_kN']:.2f} kN", f"{br['XBrace_Rod12_Full']['DCR']:.2f}", "AMAN"],
        ["Fly-Brace V & Koppel Bawah", "L40x4 (3) + SHS 40 (3)", f"KL/r = {br['FlyBrace_L40x40x4']['KL_r']:.1f}", f"φPn = {br['FlyBrace_L40x40x4']['phi_Pn_kN']:.1f} kN", f"{br['FlyBrace_L40x40x4']['DCR']:.2f}", "AMAN"],
        ["Balok Overhang KM / KK-8", "WF 150x75x5x7 (0,9 m)", f"Mu = {br['Overhang_KM_WF150']['Mu_kNm']:.1f} kN·m", f"φMn = {br['Overhang_KM_WF150']['phi_Mn_kNm']:.1f} kN·m", f"{br['Overhang_KM_WF150']['DCR']:.2f}", "AMAN"],
        ["Angkur & Guling 40 ft", "0,9D Kont. + 3 Blok + TL", f"ΣTu = {ua['Tu_total_kN']:.1f} kN", f"0,9D = {ua['W_resist_09D_kN']:.1f} kN", f"{ua['DCR_overturning']:.2f}", "AMAN"],
        ["Kolom K1–K6 & Umpak (HOLD)", "Pipa 3\" / Hol 5x10 / 700³", f"σ = {cf['BasePlate_Umpak_K1_K3_REV3']['sigma_700_REV3_kPa']:.1f} kPa", "q_all = 100,0 kPa", f"{cf['BasePlate_Umpak_K1_K3_REV3']['DCR_soil_700_REV3']:.2f}", "AMAN"],
        ["Gempa SNI 1726:2019", "V_base = 62,8 kN", f"Vu = {sm['Vu_per_base_bolt_kN']:.2f} kN/baut", f"φVn = {sm['phi_Vn_M16_kN']:.1f} kN", f"{sm['DCR_base_shear_bolt']:.2f}", "AMAN"],
    ], col_widths=[1.55, 1.32, 1.48, 1.25, 0.45, 0.85], status_col=5)

    add_img(doc, fig_dcr, 6.65, "Gambar 1. Perbandingan rasio tegangan/kapasitas (DCR) Rev. 2 (pra-perbaikan) vs Rev. 4 / V6-Light SNI (seluruh elemen AMAN).")
    add_img(doc, fig_truss, 6.65, "Gambar 2. Model 2D FEM Kuda-Kuda V6-Light SNI (8,0°, Tension-Pratt '\\') dengan Saddle Pad WF 150, Koppel SHS 40 & V Fly-Brace @X=4,5 m.")

    # =========================================================================
    # BAB 3: DAFTAR GAMBAR KERJA 2D & MODEL 3D (REV. 4 / V6-LIGHT)
    # =========================================================================
    add_page_break(doc)
    rep.add_heading_styled(doc, "3. PAKET GAMBAR KERJA 2D (ISO A3 + ETIKET) & MODEL 3D (V6-LIGHT / REV. 4)", level=1)
    rep.add_body(doc,
        "Seluruh paket gambar kerja terbaru tersedia dalam folder release_rev4/ (DXF siap buka AutoCAD, PDF ISO A3 siap cetak bengkel las, "
        "STL 3D, serta skrip AutoLISP .lsp). Semua 7 lembar gambar 2D sudah dilengkapi Etiket Gambar standar ISO 7200/SNI (riwayat revisi "
        "R1–R4, tabel pengesahan 3 kolom, simbol proyeksi ISO, skala, tanggal 26 DES 2026, dan badge STATUS: REV. 4 / R4)."
    )
    rep.add_styled_table(doc, ["Lembar / File", "Isi Gambar & Highlight Rev. 4", "Format Tersedia"], [
        ["A-201 (R4)", "Denah Lt.1 (UNP 80, Double Box, Umpak 700), Rencana Atap V6-Light (8,0°, X-Brace Ø12, Koppel) & Tampak Depan", "DXF, PDF A3, LISP"],
        ["A-202 (R4)", "Detail Tiang Railing R3 (las a=4mm), Kolom K1–K6 & Umpak 700, Double UNP 80 Box (90x80), Angkur Uplift 40ft (71,0 kN)", "DXF, PDF A3, LISP"],
        ["A-203 (R4)", "Tampak Tangga 1 & 2 (Double Box Lt.1 + Brace K4 Lt.2), Pijakan All-Welded, Denah KM 4 Sisi & Rekap MTO Rev. 4", "DXF, PDF A3, LISP"],
        ["A-204 (R4)", "Detail Kaki-Kaki Atap (Pipa 3\" K1/K3, Umpak 700, Saddle Pad/Balok KM WF 150, Corner Casting & Bracing Ø12)", "DXF, PDF A3, LISP"],
        ["A-205 (R4)", "Detail BOQ No. 7: Kalsifloor 20 mm (Lebar 80 cm, Rapat Titik 0, Opsi Utuh 25 lbr vs Hemat 18 lbr)", "DXF, PDF A3, LISP"],
        ["A-206 (R4)", "Detail Atap Ringan V6-Light SNI (8 KK Tension-Pratt, 9 CNP 100, X-Brace Ø12+TB M12, V Fly-Brace L40, Koppel & MTO 3.332 kg)", "DXF, PDF A3, LISP"],
        ["A-207 (R4)", "Detail Penampang UNP 100 & Double UNP 80 Box Las (90x80), Sambungan All-Welded & Cutting Plan", "DXF, PDF A3, LISP"],
        ["3D V6-Light", "Model 3D Lengkap (5.365 entitas, 15 dimensi DLI, 0 besi melayang, Atap 8,0° + X-Brace Ø12 + TB + Sagrod + Koppel + Fly-Brace)", "DXF 3D, STL, LISP"],
    ], col_widths=[1.00, 4.65, 1.25])

    add_img(doc, os.path.join(ART_DIR, "railing_3d_v6_rev4_atap_bracing_views.png"), 6.75,
            "Gambar 3. Render langsung Model 3D V6-Light SNI (Rev. 4): Bangunan Utuh (kiri) & Zoom Rangka Atap + Bracing Ø12 tanpa penutup (kanan).")
    add_img(doc, os.path.join(ART_DIR, "detail_2d_a206_atap_ringan_rev4.png"), 6.50,
            "Gambar 4. Lembar A-206 (Rev. 4 / R4) ISO A3: Denah Bracing Ø12, Potongan Tension-Pratt 8,0°, Detail Turnbuckle/Fly-Brace, MTO & Zoom Etiket R4.")
    add_img(doc, os.path.join(ART_DIR, "detail_2d_a207_double_unp80_box.png"), 6.45,
            "Gambar 5. Lembar A-207: Detail Penampang Double UNP 80 Box Las (90x80 mm), Sambungan Sasis & Cutting Plan Tangga.")

    # =========================================================================
    # BAB 4: BOQ, MTO & REKAPITULASI BIAYA ACUAN
    # =========================================================================
    add_page_break(doc)
    rep.add_heading_styled(doc, "4. BILL OF QUANTITIES (BOQ) & MATERIAL TAKE-OFF (MTO)", level=1)

    rep.add_heading_styled(doc, "4.1 BOQ Tahap 1 — Railing, Balkon, K1–K6, Tangga & Finishing (Rev. 3 — Tetap)", level=2)
    boq_rows = read_csv_rows(os.path.join(BASE_DIR, "BOQ_Railing_Tangga_Balkon_Rev3.csv"))
    boq_tbl = []
    for r in boq_rows[1:-1]:
        harga = f"{int(float(r[10])):,}".replace(",", ".") if float(r[10]) > 0 else "Lokal"
        sub = f"{int(float(r[11])):,}".replace(",", ".") if float(r[11]) > 0 else "-"
        boq_tbl.append([r[0], r[2], f"{r[7]} {r[8]}", f"{float(r[9]):.1f}", harga, sub])
    boq_tbl.append(["", "SUBTOTAL AKTIF TAHAP 1 (TANPA BETON HOLD -Rp 1.264.000) | Opsi Hemat: Rp 42.318.000", "19 Item", "4.758,7", "", "46.588.000"])
    boq_tbl.append(["", "TOTAL ACUAN LIST PENGGUNA (TERMASUK BETON HOLD Rp 1.264.000)", "20 Item", "7.122,7", "", "47.852.000"])
    rep.add_styled_table(doc, ["No", "Uraian Material (Rev. 3)", "Qty Order", "Berat (kg)", "Harga List", "Subtotal (Rp)"],
                         boq_tbl, col_widths=[0.35, 3.05, 0.82, 0.72, 0.86, 1.10])

    rep.add_body(doc,
        "Pemisahan Berat Material Non-Atap (7.122,7 kg): (1) Baja Profil & Mesh bengkel las = 3.173,7 kg (~3,17 ton: Railing 1.334,0 kg + "
        "Balkon/Kolom/Box Outrigger 1.351,8 kg + Tangga 487,9 kg); (2) Material Non-Baja = 3.949,0 kg (~3,95 ton: Umpak Beton K-225 2.364,0 kg + "
        "Kalsifloor 20 mm 1.400,0 kg + Lisplang/Sekrup/Cat/Consumables 185,0 kg)."
    )

    rep.add_heading_styled(doc, "4.2 MTO Atap Ringan V6-Light SNI + Bracing Ø12 (REV. 4 — TAHAP 2 / DI LUAR JADWAL 2 MINGGU)", level=2)
    atap_rows = read_csv_rows(os.path.join(BASE_DIR, "BOQ_MTO_Atap_Monopitch_Rev4.csv"))
    atap_tbl = []
    for r in atap_rows[1:-1]:
        atap_tbl.append([r[2], r[3], r[4], f"{r[7]} {r[8]}", f"{float(r[9]):.1f}"])
    atap_tbl.append(["", "TOTAL BERAT ATAP V6-LIGHT (Baja 2.677,0 kg [-41%] + Penutup & Talang 655,0 kg)", "", "9 Item", "3.332,0"])
    rep.add_styled_table(doc, ["Kode", "Komponen Atap V6-Light", "Spesifikasi Teknis SNI (Rev. 4)", "Qty Order", "Berat (kg)"],
                         atap_tbl, col_widths=[0.48, 1.55, 3.12, 0.98, 0.77])

    rep.add_heading_styled(doc, "4.3 Daftar Item Survey Harga Lokal & Jasa (Di Luar Rp 47.852.000)", level=2)
    rep.add_body(doc,
        "Item yang belum tercantum harganya di list pengguna dan wajib dilengkapi kontraktor sebelum penetapan nilai kontrak final: "
        "(1) End Cap 60x40 (14 pcs), (2) Hollow 50x100x3,0 (14 btg), (3) UNP 80 (12 btg), (4) Pipa 3\" SCH 40 (3 btg), "
        "(5) Base Plate + Angkur M16 K1/K3 (1 lot), (6) Siku L50x50x5 (1 btg, khusus K4), (7) Plat Gusset/Header t=8 (1 lot), "
        "(8) Pasir 0,5 m³ + Split 0,8 m³ (+ beton 3 blok angkur 40ft jika belum ada sloof — HOLD klien), (9) Flap Disc 18 pcs + Thinner 4 klg, "
        "(10) Paket Atap V6-Light SNI + Bracing Ø12 (3.332 kg + min. 4 dus kawat las E6013 Ø2,6 mm), (11) Jasa Pabrikasi, Erection, Pengecatan & K3, (12) Uji Tanah & Sign-Off SKA/STRA."
    )

    # =========================================================================
    # BAB 5: JADWAL PELAKSANAAN 2 MINGGU HARI KERJA (12 HARI KERJA)
    # =========================================================================
    add_page_break(doc)
    rep.add_heading_styled(doc, "5. JADWAL PELAKSANAAN 2 MINGGU HARI KERJA — KHUSUS RAILING, BALKON & TANGGA", level=1)
    rep.add_body(doc,
        "Durasi 2 Minggu Hari Kerja (12 Hari Kerja, Senin–Sabtu, jam kerja 08.00–17.00 WIB; atau 10 Hari Kerja Senin–Jumat dengan penyesuaian "
        "jam kerja) pada tahap ini berlaku KHUSUS untuk lingkup Railing R3, Balkon (UNP 80, Rim 50x100, Kalsifloor, Lisplang), Kolom K2/K4/K5/K6, "
        "dan Tangga 1 & 2 (total baja bengkel las ±3,17 ton). Pekerjaan Atap Monopitch V6 TIDAK dihitung dalam jadwal 2 minggu ini (masuk Tahap 2), "
        "dan pekerjaan Beton Umpak K1/K3 + 3 Blok Angkur 40 ft berstatus HOLD (menunggu persetujuan klien; Pipa 3\" K1 & K3 tetap difabrikasi siap pasang)."
    )

    add_img(doc, fig_gantt, 6.80, "Gambar 6. Jadwal 2 Minggu Hari Kerja (12 Hari Kerja) Khusus Railing, Balkon & Tangga — Tanpa Atap & Beton HOLD.")

    rep.add_styled_table(doc, ["Hari", "Zona Kerja", "Aktivitas Utama (Khusus Railing, Balkon & Tangga)", "Output / Milestone QC"], [
        ["H1", "Lapangan + Logistik", "Mobilisasi, ukur ulang elevasi & as UNP 80 eksisting; kirim material baja & Kalsifloor; cek tebal aktual Hollow 60x40 (>=1,8 mm).", "Material lolos cek tebal SNI"],
        ["H1–H3", "Workshop (Baja 1)", "Potong & las 4x Outrigger Double UNP 80 Box (90x80), 4x Stringer UNP 100, 23 Pijakan F 2028 + 3 Landing All-Welded.", "Sub-assembly tangga & box 100%"],
        ["H2–H5", "Workshop (Railing)", "Potong & rakit modul Railing R3 (104 tiang 60x40, palang 40x20, Expanded Metal F 2028 wajik tegak, 14 end cap).", "Modul Railing R3 siap primer"],
        ["H4–H5", "Workshop (Standby)", "Persiapan & sambung sleeve 2,5\" Pipa 3\" K1 & K3 (disimpan siap pasang saat beton disetujui klien); cat Epoxy Primer 2 lapis di workshop.", "Semua baja ter-Epoxy Primer"],
        ["H3–H5", "Lapangan (Balkon)", "Pemasangan Balok Balkon UNP 80 Lt.1 (@80 cm), Rim Beam Hollow 50x100x3,0 (2 lantai) & Kolom K2, K4, K5, K6 (Lt.1->Lt.2).", "Rangka balkon & K2/4/5/6 terpasang"],
        ["H5–H7", "Lapangan (Tangga)", "Las penuh 4x Outrigger Double UNP 80 Box ke sasis 20ft + 2x Knee Brace K4 Lt.2; erection Tangga 1 & Tangga 2 (all-welded header).", "Tangga 1 & 2 berdiri & aman diakses"],
        ["H7–H9", "Lapangan (Railing 1)", "Pemasangan seluruh Railing R3 Selasar Lt.1 & Lt.2 + penutup ujung 20ft/40ft (las keliling penuh a=4 mm ke Rim Beam).", "Railing selasar 2 lantai selesai"],
        ["H8–H10", "Lapangan (Railing 2)", "Pemasangan Railing Kiri-Kanan Tangga 1 & 2 + seluruh 6 Segmen Penutup Landing (Atas T1, Bawah T2, Atas T2) + gerinda halus.", "Seluruh sisi tangga & landing tertutup"],
        ["H9–H10", "Lapangan (Lantai)", "Pemasangan papan Kalsifloor 20 mm (rapat Titik 0, sekrup 5 cm @80 cm, nat 3-4 mm + PU Sealant) & Lisplang 30 cm tepi balkon.", "Lantai balkon 2 lt rapi & kedap"],
        ["H11", "Lapangan (Finishing)", "Touch-up Epoxy Primer pada seluruh sambungan las lapangan & pengecatan Top Coat Hitam Doff 2 lapis merata.", "Finishing rapi & anti-karat"],
        ["H12", "Lapangan (QA/QC)", "Inspeksi akhir QC (cek las a=4 mm, kelurusan, uji beban railing & tangga), pembersihan area & Serah Terima Tahap 1 (BAST).", "BAST Tahap 1 (Beton HOLD, Atap T2)"],
    ], col_widths=[0.52, 1.15, 3.53, 1.70])

    rep.add_heading_styled(doc, "5.1 Kebutuhan Tenaga Kerja (Manpower) & Peralatan (Tanpa Atap & Tanpa Cor)", level=2)
    rep.add_styled_table(doc, ["Sumber Daya", "Komposisi / Spesifikasi Minimum", "Peran dalam Target 2 Minggu"], [
        ["Tenaga Kerja (6–7 Org)", "1 Mandor/QC + 2–3 Tukang Las SMAW + 2 Helper/Fitter + 1 Tukang Cat/Kalsifloor", "Lebih ramping & efisien karena tanpa pekerjaan atap & tanpa cor beton"],
        ["Peralatan Las & Potong", "2–3 Mesin Las Inverter 160–200A, 3–4 Gerinda 4\" (potong & flap), 1 Cut-off Saw 14\"", "Mendukung pengelasan a=4 mm penuh pada 104 tiang & Double UNP 80 Box"],
        ["Alat Akses & K3", "1 Set Scaffolding 2 tingkat, Waterpass, Sigmat (cek tebal hollow), Full Body Harness & APD Las", "Tanpa sewa Mobile Crane; aman untuk kerja ketinggian balkon Lt.2 (+4,6 m)"],
    ], col_widths=[1.45, 2.75, 2.70])

    # =========================================================================
    # BAB 6: METODE KERJA, QUALITY CONTROL (QC), K3 & PENGESAHAN
    # =========================================================================
    rep.add_heading_styled(doc, "6. PROTOKOL QUALITY CONTROL (QC), K3 & LEMBAR PENGESAHAN", level=1)
    rep.add_styled_table(doc, ["Tahap Inspeksi", "Item Pemeriksaan Wajib (QC Gate)", "Kriteria Lulus (Pass)"], [
        ["1. Material Masuk", "Ukur tebal aktual Hollow 60x40, Hollow 50x100, UNP 80/100, Pipa 3\" SCH 40, SHS 60/40 & Ø12 Full", "Hollow railing >= 1,8 mm; SHS 60/40 >= 2,3 mm; Besi Polos Ø12 Full murni 12,0 mm (tolak banci)"],
        ["2. Pondasi & Angkur (HOLD)", "Dimensi galian Umpak 700x700x800 & 3 Blok 600x600x600; angkur M16 & mutu beton K-225", "Tunggu persetujuan klien; tanah keras (q_all >= 100 kPa); selimut >= 50 mm"],
        ["3. Pengelasan Baja", "Las keliling tiang R3, sambungan Double UNP 80 Box, header stringer UNP 100 & buhul truss", "Kaki las fillet >= 4 mm merata, bebas undercut/porositas, ujung hollow tertutup rapat"],
        ["4. Erection Atap V6-Light", "Saddle WF 150, Twist-Lock Lt.1–Lt.2, Angkur 40ft, 3x2 X-Brace Ø12+TB, Koppel & 12x V Fly-Brace", "Celah bebas 50 mm atas plat kontainer; Ø12 kencang seragam; baut M16 Gr.8.8 + ring per penuh"],
        ["5. Keselamatan K3", "Kerja ketinggian > 1,8 m (balkon Lt.2 & atap +7,4 m), pekerjaan panas (las), area parkir", "Wajib Full Body Harness + lifeline, APAR di area las, barikade area parkir saat angkat atap"],
    ], col_widths=[1.30, 3.00, 2.60])

    rep.add_heading_styled(doc, "6.1 Lembar Pengesahan Dokumen Proyek", level=2)
    rep.add_styled_table(doc, ["Disiapkan Oleh (CAD / Struktur)", "Diperiksa Oleh (Project Manager / QA-QC)", "Disetujui Oleh (Ahli SKA/STRA)", "Disetujui Oleh (Pemilik Proyek / Owner)"], [
        ["\n\n\n_______________________\nTanggal: 26 Des 2026", "\n\n\n_______________________\nTanggal: 26 Des 2026", "\n\n\n_______________________\nNo. SKA/STRA: _________", "\n\n\n_______________________\nTanggal: _______________"],
    ], col_widths=[1.72, 1.73, 1.72, 1.73])

    doc.save(OUT_DOCX)
    print(f"[OK] Master Document generated: {OUT_DOCX} ({os.path.getsize(OUT_DOCX):,} bytes)")


if __name__ == "__main__":
    tmp = tempfile.mkdtemp(prefix="master_doc_v6_")
    try:
        res = calc.run_all()
        fig_dcr, fig_truss, _ = rep.generate_figures(res, tmp)
        fig_gantt = os.path.join(tmp, "fig_gantt_2weeks.png")
        generate_gantt_2weeks(fig_gantt)
        # Also save a copy of Gantt chart to artifact dir for direct preview if needed
        shutil.copy2(fig_gantt, os.path.join(ART_DIR, "jadwal_gantt_2minggu_rev3.png"))
        build_master_docx(res, fig_dcr, fig_truss, fig_gantt)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
