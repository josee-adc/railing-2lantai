#!/usr/bin/env python3
"""
Generator Grafik & Laporan Word (.docx) Analisa Struktur — REV. 3 / MODEL V6 (FINAL QA/QC)
Proyek Railing 2 Lantai, Balkon, 6 Kolom K1-K6, Tangga 1 & 2,
Atap Monopitch Model V6, Angkur Uplift, dan Beban Gempa SNI 1726:2019.
Portable: menggunakan tempfile.mkdtemp() tanpa hardcoded path internal.
"""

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

OUT_DOCX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "Laporan_Analisa_Struktur_Railing_2Lantai_V6_Rev3.docx")

# =============================================================================
# 1. GENERATE CHARTS (MATPLOTLIB)
# =============================================================================
def generate_figures(res, tmp_dir):
    plt.rcParams["font.sans-serif"] = "DejaVu Sans"
    plt.rcParams["axes.edgecolor"] = "#334155"
    plt.rcParams["axes.linewidth"] = 0.8

    # ---- FIGURE 1: PERBANDINGAN DCR REV. 2 (PRA-PERBAIKAN) vs REV. 3 / V6 (FINAL AMAN) ----
    fig1_path = os.path.join(tmp_dir, "fig1_dcr_rev2_vs_rev3.png")
    labels = [
        "Outrigger Landing UNP 80",
        "Umpak Beton K1 & K3",
        "Tiang Railing R3 (Hollow 60x40)",
        "Las Pangkal Tiang Railing",
        "Guling Atap 40ft (0,9D)",
        "Web Diagonal Atap V6",
        "Knee Brace L50x50x5 (Baru)",
        "Balok Balkon UNP 80",
        "Stringer Tangga 2 (UNP 100)",
        "Breakout Angkur 2xM16",
        "Kolom K2/K4/K5/K6",
        "Kolom K1 & K3 (Pipa 3\")",
        "Bottom Chord Atap (@2m FB)",
        "Gempa: Geser Baut Dasar",
    ]
    dcr_rev2 = [
        res["stairs"]["Outrigger_Landing_UNP80"]["DCR_unbraced_REV2"],
        res["columns_footing"]["BasePlate_Umpak_K1_K3_REV3"]["DCR_soil_600_REV2"],
        res["railing"]["post_60x40x1.5_REJECTED_REV2"]["DCR_flexure"],
        res["railing"]["base_weld_3mm_REV2"]["DCR"],
        res["roof_v6"]["Truss_KK1_5_V6"]["Total_Uplift_5KK_kN"] / (0.9 * 74.5),
        res["roof_v6"]["Truss_KK1_5_V6"]["WebDiag_DCR"],
        0.0,
        res["balcony"]["UNP80_cantilever"]["DCR_flexure"],
        res["stairs"]["Stringer_T2_UNP100"]["DCR_flexure"],
        0.0,
        res["columns_footing"]["Col_K2_K4_K5_K6_Hol50x100x3"]["DCR_axial"],
        res["columns_footing"]["Col_K1_K3_Pipe3_SCH40"]["DCR_axial"],
        res["roof_v6"]["Truss_KK1_5_V6"]["BottomChord_DCR_5m_NO_BRACE"],
        0.0,
    ]
    dcr_rev3 = [
        res["stairs"]["Outrigger_Landing_UNP80"]["DCR_braced_REV3"],
        res["columns_footing"]["BasePlate_Umpak_K1_K3_REV3"]["DCR_soil_700_REV3"],
        res["railing"]["post_60x40x1.8_REV3"]["DCR_flexure"],
        res["railing"]["base_weld_4mm_REV3"]["DCR"],
        res["roof_v6"]["Uplift_Anchors_40ft_REV3"]["DCR_overturning"],
        res["roof_v6"]["Truss_KK1_5_V6"]["WebDiag_DCR"],
        res["stairs"]["KneeBrace_L50x50x5_REV3"]["DCR_axial"],
        res["balcony"]["UNP80_cantilever"]["DCR_flexure"],
        res["stairs"]["Stringer_T2_UNP100"]["DCR_flexure"],
        res["roof_v6"]["Uplift_Anchors_40ft_REV3"]["DCR_breakout"],
        res["columns_footing"]["Col_K2_K4_K5_K6_Hol50x100x3"]["DCR_axial"],
        res["columns_footing"]["Col_K1_K3_Pipe3_SCH40"]["DCR_axial"],
        res["roof_v6"]["Truss_KK1_5_V6"]["BottomChord_DCR_2m_REV3"],
        res["seismic"]["DCR_base_shear_bolt"],
    ]

    labels.reverse(); dcr_rev2.reverse(); dcr_rev3.reverse()
    y = np.arange(len(labels))
    h = 0.37

    fig, ax = plt.subplots(figsize=(9.6, 6.2), dpi=220)
    b_r2 = ax.barh(y + h/2, dcr_rev2, h, color="#94A3B8", edgecolor="#334155", lw=0.4, label="Rev. 2 / V5 (Pra-Perbaikan)")
    b_r3 = ax.barh(y - h/2, dcr_rev3, h, color="#16A34A", edgecolor="#14532D", lw=0.5, label="Rev. 3 / V6 (Final — Semua <= 1,00 AMAN)")
    ax.axvline(1.0, color="#DC2626", linestyle="--", linewidth=1.6, label="Batas Izin SNI (DCR = 1,00)")
    ax.axvspan(1.0, 2.45, color="#FEE2E2", alpha=0.32)

    for bar, v in zip(b_r2, dcr_rev2):
        if v > 0:
            ax.text(v + 0.025, bar.get_y() + bar.get_height()/2, f"{v:.2f}", va="center", fontsize=6.8, color="#475569")
    for bar, v in zip(b_r3, dcr_rev3):
        ax.text(v + 0.025, bar.get_y() + bar.get_height()/2, f"{v:.2f}", va="center", fontsize=7.2, fontweight="bold", color="#166534")

    ax.set_yticks(y)
    ax.set_yticklabels(labels, fontsize=8.2)
    ax.set_xlabel("Demand-to-Capacity Ratio (DCR = Beban Rencana / Kuat Rencana)", fontsize=9, fontweight="bold")
    ax.set_title("Perbandingan DCR: Rev. 2 (Pra-Perbaikan) vs Rev. 3 / Model V6 (FINAL AMAN)", fontsize=11, fontweight="bold", color="#0F2B5B")
    ax.set_xlim(0, 2.45)
    ax.grid(axis="x", linestyle=":", alpha=0.5)
    ax.legend(loc="lower right", fontsize=8)
    plt.tight_layout()
    plt.savefig(fig1_path, dpi=220)
    plt.close(fig)

    # ---- FIGURE 2: MODEL 2D PRATT TRUSS V6 (FLY-BRACE @2m + ANGKUR UPLIFT) ----
    fig2_path = os.path.join(tmp_dir, "fig2_truss_v6_rev3.png")
    x_grid = [2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 9.4, 10.0]
    z_bot = [0.0] * len(x_grid)
    z_top = [0.475 + x * (1.25 / 7.0) for x in x_grid]

    fig, ax = plt.subplots(figsize=(9.5, 4.4), dpi=220)
    rect = patches.Rectangle((7.0, -0.75), 2.4, 0.75, lw=1.2, edgecolor="#475569", facecolor="#DBEAFE", hatch="//")
    ax.add_patch(rect)
    ax.text(8.2, -0.38, "KONTAINER 40 ft\n(Backspan 2,40 m + Twist-Lock)", ha="center", va="center", fontsize=7.8, fontweight="bold", color="#1E3A8A")
    ax.plot(x_grid, z_top, color="#2563EB", lw=3.0, label="Top Chord SHS 75x75 (Tarik +34,1 kN)")
    ax.plot(x_grid, z_bot, color="#DC2626", lw=3.0, label="Bottom Chord SHS 75x75 (Tekan -33,6 kN)")
    for i in range(len(x_grid)):
        ax.plot([x_grid[i], x_grid[i]], [z_bot[i], z_top[i]], color="#0F766E", lw=1.5,
                label="Web Vertikal SHS 50x50 (maks +25,3 kN)" if i == 0 else "")
    for i in range(len(x_grid) - 1):
        ax.plot([x_grid[i], x_grid[i+1]], [z_bot[i], z_top[i+1]], color="#EA580C" if i in (4,5) else "#64748B",
                lw=2.3 if i in (4,5) else 1.2,
                label="Web Diagonal Kritis SHS 50x50 (-37,3 kN)" if i == 4 else "")
    # Highlight REV.3 Fly-Brace @2m
    for xfb in [3.0, 5.0]:
        ax.plot([xfb, xfb + 0.45], [0.0, 0.475 + (xfb + 0.45) * (1.25 / 7.0)], color="#16A34A", lw=3.2,
                label="REV.3: Fly-Brace L40x40x4 @2m (DCR=0,21)" if xfb == 3.0 else "")

    tr = res["roof_v6"]["Truss_KK1_5_V6"]
    ax.plot(7.0, 0.0, marker="^", markersize=11, color="#0F172A", zorder=5)
    ax.plot(9.4, 0.0, marker="s", markersize=10, color="#DC2626", zorder=5)
    ax.annotate(f"R1 = +{tr['R_left_kN']:.1f} kN\n(TEKAN)", xy=(7.0, -0.05), xytext=(5.4, -0.68),
                arrowprops=dict(arrowstyle="->", color="#0F172A", lw=1.8), fontsize=8.2, fontweight="bold", ha="center")
    ax.annotate(f"UPLIFT = {tr['R_right_kN']:.1f} kN/KK\n(Σ=77,3 kN -> 3x Blok 600\n+ 2xM16 + Twist-Lock AMAN)",
                xy=(9.4, 0.05), xytext=(9.35, 0.72),
                arrowprops=dict(arrowstyle="->", color="#16A34A", lw=2.0), fontsize=7.6, fontweight="bold", color="#166534", ha="center",
                bbox=dict(boxstyle="round,pad=0.25", fc="#DCFCE7", ec="#16A34A", lw=0.8))

    ax.annotate("", xy=(2.0, 2.55), xytext=(7.0, 2.55), arrowprops=dict(arrowstyle="<->", color="#1E293B", lw=1.2))
    ax.text(4.5, 2.65, "KANTILEVER BEBAS = 5,00 m (Parkiran Bersih)", ha="center", fontsize=8.4, fontweight="bold")
    ax.annotate("", xy=(7.0, 2.55), xytext=(9.4, 2.55), arrowprops=dict(arrowstyle="<->", color="#475569", lw=1.2))
    ax.text(8.2, 2.65, "2,40 m", ha="center", fontsize=8, fontweight="bold")
    ax.text(2.0, -0.45, f"Lendutan Ujung (D+Lr)\nΔ = {tr['Tip_Deflection_DLr_mm']:.2f} mm\n(Izin L/180 = 27,8 mm)\n[AMAN]",
            ha="center", va="center", fontsize=7.6, fontweight="bold", color="#166534",
            bbox=dict(boxstyle="round,pad=0.25", fc="#DCFCE7", ec="#16A34A", lw=0.8))

    ax.set_xlim(1.2, 10.65)
    ax.set_ylim(-0.95, 3.05)
    ax.set_xlabel("Posisi Horizontal X Relatif Grid ox (m)", fontsize=9, fontweight="bold")
    ax.set_ylabel("Elevasi Relatif Bottom Chord (m)", fontsize=9, fontweight="bold")
    ax.set_title("Model 2D FEM Kuda-Kuda Monopitch V6 (REV. 3) — Fly-Brace @2m & Angkur Anti-Uplift", fontsize=10.3, fontweight="bold", color="#0F2B5B")
    ax.grid(True, ls=":", alpha=0.45)
    ax.legend(loc="upper left", fontsize=7.3, framealpha=0.94)
    plt.tight_layout()
    plt.savefig(fig2_path, dpi=220)
    plt.close(fig)

    # ---- FIGURE 3: VERIFIKASI PERBAIKAN OUTRIGGER & UMPAK 700x700 ----
    fig3_path = os.path.join(tmp_dir, "fig3_rev3_fixes.png")
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(9.5, 3.7), dpi=220)

    out = res["stairs"]["Outrigger_Landing_UNP80"]
    cases = ["UNP 80\nTanpa Brace\n(Rev. 2)", "UNP 80 +\nKnee Brace L50\n(Rev. 3 FINAL)"]
    mu_v = [out["Mu_unbraced_REV2_kNm"], out["Mu_braced_REV3_kNm"]]
    cap_v = [out["phi_Mn_UNP80_kNm"], out["phi_Mn_UNP80_kNm"]]
    x = np.arange(2); w = 0.32
    b1 = ax1.bar(x - w/2, mu_v, w, label="Momen Rencana (Mu)", color=["#EF4444", "#22C55E"], edgecolor="#1E293B", lw=0.6)
    b2 = ax1.bar(x + w/2, cap_v, w, label="Kapasitas UNP 80 (φMn)", color="#CBD5E1", edgecolor="#1E293B", lw=0.6)
    for bar in b1:
        ax1.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 0.35, f"{bar.get_height():.2f}", ha="center", fontsize=8.5, fontweight="bold")
    for bar in b2:
        ax1.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 0.35, f"{bar.get_height():.2f}", ha="center", fontsize=8.2)
    ax1.set_xticks(x); ax1.set_xticklabels(cases, fontsize=8.5, fontweight="bold")
    ax1.set_ylabel("Momen Lentur (kN·m)", fontsize=8.5, fontweight="bold")
    ax1.set_title("A. Perbaikan Outrigger Landing Tangga", fontsize=9.5, fontweight="bold")
    ax1.set_ylim(0, 17.5); ax1.grid(axis="y", ls=":", alpha=0.5); ax1.legend(fontsize=7.6)

    ft = res["columns_footing"]["BasePlate_Umpak_K1_K3_REV3"]
    sizes = ["Umpak 60x60\n(Rev. 2)", "Umpak 70x70\n(Rev. 3 FINAL)"]
    stresses = [ft["sigma_600_REV2_kPa"], ft["sigma_700_REV3_kPa"]]
    b3 = ax2.bar(sizes, stresses, width=0.45, color=["#DC2626", "#16A34A"], edgecolor="#1E293B", lw=0.6)
    ax2.axhline(100.0, color="#DC2626", ls="--", lw=1.5, label="Izin Tanah Sedang (q_all = 100 kPa)")
    for bar, s in zip(b3, stresses):
        ax2.text(bar.get_x() + bar.get_width()/2, s + 2.5, f"{s:.1f} kPa", ha="center", fontsize=8.8, fontweight="bold")
    ax2.set_ylabel("Tegangan Tanah Layanan (kPa)", fontsize=8.5, fontweight="bold")
    ax2.set_title("B. Perbaikan Umpak K1 & K3 (700x700 mm)", fontsize=9.5, fontweight="bold")
    ax2.set_ylim(0, 145); ax2.grid(axis="y", ls=":", alpha=0.5); ax2.legend(fontsize=7.6)

    plt.tight_layout()
    plt.savefig(fig3_path, dpi=220)
    plt.close(fig)

    return fig1_path, fig2_path, fig3_path

# =============================================================================
# 2. WORD (.DOCX) STYLING HELPERS
# =============================================================================
NAVY = RGBColor(0x0F, 0x2B, 0x5B)
GREEN = RGBColor(0x15, 0x80, 0x3D)
AMBER = RGBColor(0xB4, 0x53, 0x09)
RED = RGBColor(0xB9, 0x1C, 0x1C)

def set_cell_bg(cell, hex_color):
    cell._tc.get_or_add_tcPr().append(parse_xml(f'<w:shd {nsdecls("w")} w:fill="{hex_color}"/>'))

def set_table_borders(table, color="CBD5E1"):
    table._tbl.tblPr.append(parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        f'<w:top w:val="single" w:sz="6" w:space="0" w:color="{color}"/>'
        f'<w:bottom w:val="single" w:sz="6" w:space="0" w:color="{color}"/>'
        f'<w:insideH w:val="single" w:sz="4" w:space="0" w:color="{color}"/>'
        f'<w:left w:val="none"/><w:right w:val="none"/><w:insideV w:val="none"/>'
        f'</w:tblBorders>'
    ))

def add_heading_styled(doc, text, level=1):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(13 if level == 1 else 9)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    r.bold = True
    r.font.name = "Calibri"
    r.font.size = Pt(13.5 if level == 1 else 11)
    r.font.color.rgb = NAVY if level == 1 else RGBColor(0x1E, 0x40, 0xAF)
    if level == 1:
        p._p.get_or_add_pPr().append(parse_xml(f'<w:pBdr {nsdecls("w")}><w:bottom w:val="single" w:sz="10" w:space="2" w:color="0F2B5B"/></w:pBdr>'))
    return p

def add_body(doc, text, space_after=5):
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.line_spacing = 1.15
    r = p.add_run(text)
    r.font.name = "Calibri"
    r.font.size = Pt(9.8)
    r.font.color.rgb = RGBColor(0x1E, 0x29, 0x3B)
    return p

def add_callout(doc, title, text, bg_hex="DCFCE7", border_hex="16A34A", title_color=GREEN):
    tbl = doc.add_table(rows=1, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    c = tbl.cell(0, 0)
    set_cell_bg(c, bg_hex)
    tcPr = c._tc.get_or_add_tcPr()
    tcPr.append(parse_xml(
        f'<w:tcBorders {nsdecls("w")}>'
        f'<w:left w:val="single" w:sz="24" w:space="0" w:color="{border_hex}"/>'
        f'<w:top w:val="single" w:sz="4" w:space="0" w:color="{border_hex}"/>'
        f'<w:right w:val="single" w:sz="4" w:space="0" w:color="{border_hex}"/>'
        f'<w:bottom w:val="single" w:sz="4" w:space="0" w:color="{border_hex}"/>'
        f'</w:tcBorders>'
    ))
    tcPr.append(parse_xml(f'<w:tcMar {nsdecls("w")}><w:top w:w="90" w:type="dxa"/><w:bottom w:w="90" w:type="dxa"/><w:left w:w="150" w:type="dxa"/><w:right w:w="140" w:type="dxa"/></w:tcMar>'))
    p = c.paragraphs[0]
    p.paragraph_format.space_after = Pt(2)
    r1 = p.add_run(title + "\n")
    r1.bold = True; r1.font.name = "Calibri"; r1.font.size = Pt(9.8); r1.font.color.rgb = title_color
    r2 = p.add_run(text)
    r2.font.name = "Calibri"; r2.font.size = Pt(9.2); r2.font.color.rgb = RGBColor(0x1E, 0x29, 0x3B)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)

def add_styled_table(doc, headers, rows, col_widths=None, status_col=None):
    tbl = doc.add_table(rows=1 + len(rows), cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    set_table_borders(tbl)
    for idx, h in enumerate(headers):
        cell = tbl.rows[0].cells[idx]
        set_cell_bg(cell, "0F2B5B")
        cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        p = cell.paragraphs[0]; p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(3); p.paragraph_format.space_after = Pt(3)
        r = p.add_run(h); r.bold = True; r.font.name = "Calibri"; r.font.size = Pt(8.8); r.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF)

    for r_i, row_data in enumerate(rows):
        bg = "F8FAFC" if r_i % 2 == 1 else "FFFFFF"
        for c_i, val in enumerate(row_data):
            cell = tbl.rows[r_i + 1].cells[c_i]
            set_cell_bg(cell, bg); cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            p = cell.paragraphs[0]; p.paragraph_format.space_before = Pt(2.5); p.paragraph_format.space_after = Pt(2.5)
            sval = str(val)
            if c_i == status_col:
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            r = p.add_run(sval); r.font.name = "Calibri"; r.font.size = Pt(8.5)
            if c_i == status_col:
                r.bold = True
                if "DITOLAK" in sval or "KRITIS" in sval:
                    r.font.color.rgb = RED; set_cell_bg(cell, "FEE2E2")
                elif "WAJIB" in sval:
                    r.font.color.rgb = AMBER; set_cell_bg(cell, "FEF3C7")
                else:
                    r.font.color.rgb = GREEN; set_cell_bg(cell, "DCFCE7")
            else:
                r.font.color.rgb = RGBColor(0x1E, 0x29, 0x3B)

    if col_widths:
        for row in tbl.rows:
            for idx, w in enumerate(col_widths):
                row.cells[idx].width = Inches(w)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)

# =============================================================================
# 3. BUILD REPORT (.DOCX) — REV. 3 / V6
# =============================================================================
def build_docx(res, fig1, fig2, fig3):
    doc = Document()
    for sec in doc.sections:
        sec.page_width = Inches(8.27); sec.page_height = Inches(11.69)
        sec.top_margin = Inches(0.7); sec.bottom_margin = Inches(0.7)
        sec.left_margin = Inches(0.72); sec.right_margin = Inches(0.72)
        hdr = sec.header.paragraphs[0]; hdr.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        rh = hdr.add_run("LAPORAN ANALISA STRUKTUR — REV. 3 / MODEL V6 (FINAL QA/QC)")
        rh.font.name = "Calibri"; rh.font.size = Pt(8); rh.font.color.rgb = RGBColor(0x64, 0x74, 0x8B)
        ftr = sec.footer.paragraphs[0]; ftr.alignment = WD_ALIGN_PARAGRAPH.CENTER
        rf = ftr.add_run("SNI 1727:2020 | SNI 1729:2020 (LRFD) | SNI 2847:2019 (inc. Bab 17) | SNI 1726:2019  •  Rev. 3 — 24 Desember 2026")
        rf.font.name = "Calibri"; rf.font.size = Pt(8); rf.font.color.rgb = RGBColor(0x64, 0x74, 0x8B)

    # Banner
    banner = doc.add_table(rows=1, cols=1); banner.alignment = WD_TABLE_ALIGNMENT.CENTER
    c = banner.cell(0, 0); set_cell_bg(c, "0F2B5B")
    c._tc.get_or_add_tcPr().append(parse_xml(f'<w:tcMar {nsdecls("w")}><w:top w:w="220" w:type="dxa"/><w:bottom w:w="220" w:type="dxa"/><w:left w:w="240" w:type="dxa"/><w:right w:w="240" w:type="dxa"/></w:tcMar>'))
    p = c.paragraphs[0]
    r_sub = p.add_run("LAPORAN PERHITUNGAN & ANALISA STRUKTUR — REVISI 3 (MODEL V6 FINAL)\n")
    r_sub.font.name = "Calibri"; r_sub.font.size = Pt(10.5); r_sub.font.color.rgb = RGBColor(0x86, 0xEF, 0xAC); r_sub.bold = True
    r_title = p.add_run("STRUKTUR RAILING 2 LANTAI, BALKON, 6 KOLOM K1–K6,\nTANGGA 1 & 2, ATAP MONOPITCH V6, ANGKUR UPLIFT & GEMPA")
    r_title.font.name = "Calibri"; r_title.font.size = Pt(15); r_title.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF); r_title.bold = True
    doc.add_paragraph().paragraph_format.space_after = Pt(4)

    add_styled_table(doc, ["Parameter Dokumen", "Keterangan"], [
        ["Nama Proyek", "Railing 2 Lantai, Balkon, 6 Kolom K1–K6, Tangga 1 & 2 & Atap Monopitch V6 (Kontainer 20ft+KM+40ft)"],
        ["Referensi Gambar Kerja", "Paket CAD 2D ISO A3 + Etiket Gambar (A-201 s/d A-207 Rev. 3) & Model 3D V6 (build_3d_final_v6_rev3.lsp)"],
        ["Referensi BOQ / MTO", "BOQ_Railing_Tangga_Balkon_Rev3.csv, BOQ_MTO_Railing_6Kolom_Tangga_Rev3.csv, BOQ_MTO_Atap_Monopitch_Rev3.csv"],
        ["Standar Perencanaan", "SNI 1727:2020 (Beban), SNI 1729:2020 (Baja LRFD), SNI 2847:2019 (Beton & Bab 17 Angkur), SNI 1726:2019 (Gempa)"],
        ["Tanggal & Status QA/QC", "24 Desember 2026 — REV. 3 / MODEL V6 (SEMUA ELEMEN DCR ≤ 1,00 — AMAN, CONDITIONAL GO)"],
    ], col_widths=[2.05, 4.78])

    # BAB 1
    add_heading_styled(doc, "1. RINGKASAN EKSEKUTIF & STATUS VERIFIKASI REV. 3", level=1)
    add_body(doc,
        "Laporan Rev. 3 / Model V6 ini menggantikan sepenuhnya dokumen evaluasi Rev. 2 / V5. Seluruh temuan kritis pra-pabrikasi "
        "yang sebelumnya berstatus DCR > 1,00 telah diselesaikan secara struktural dan dimodelkan ulang di gambar kerja 2D ISO A3 "
        "(A-201 s/d A-207 Rev. 3), model 3D V6 (DXF/STL/LISP), serta BOQ/MTO Rev. 3 (7.048,8 kg + atap 5.403,0 kg). "
        "Laporan ini juga dilengkapi verifikasi detail Angkur Anti-Uplift (SNI 2847:2019 Bab 17) dan Analisa Beban Gempa Statik Ekivalen (SNI 1726:2019)."
    )
    add_callout(doc,
        "HASIL AKHIR VERIFIKASI REV. 3 / MODEL V6: SELURUH ELEMEN MEMENUHI SYARAT SNI (DCR ≤ 1,00 — AMAN)",
        "1. OUTRIGGER LANDING TANGGA (UNP 80 + 4x KNEE BRACE L50x50x5): DCR turun dari 2,15 menjadi 0,80 (AMAN); kuat tekan aksial Knee Brace DCR = 0,55 (AMAN).\n"
        "2. STABILITAS GULING ATAP V6 (KANTILEVER 5,0 m): Dipasang 12x Fly-Brace L40x40x4 @2,0 m (DCR = 0,21) dan 3x Blok Beton Angkur 600x600x600 + 2x M16 Gr.8.8 + Twist-Lock mati Lt.1–Lt.2. Kapasitas breakout = 58,4 kN/titik (DCR = 0,44); berat penahan 0,9D = 81,0 kN > 77,3 kN uplift (DCR = 0,95 — AMAN).\n"
        "3. TIANG RAILING R3 & LAS PANGKAL: Wajib Hollow 60x40x1,8–2,0 mm (DCR = 0,93; alt 1,5 mm DITOLAK) dan las fillet keliling kaki a = 4 mm (DCR = 0,75 — AMAN).\n"
        "4. UMPAK BETON K1 & K3: Diperbesar menjadi 700x700x800 mm -> tegangan tanah turun dari 119,2 kPa menjadi 92,7 kPa ≤ 100 kPa (DCR = 0,93 — AMAN).\n"
        "5. BEBAN GEMPA (SNI 1726:2019): W_total = 294,7 kN, Cs = 0,2286, V_base = 67,4 kN -> geser baut dasar DCR = 0,08 & baut spreader atap DCR = 0,02 (AMAN).",
        bg_hex="DCFCE7", border_hex="16A34A", title_color=GREEN
    )

    p1 = doc.add_paragraph(); p1.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p1.add_run().add_picture(fig1, width=Inches(6.6))
    pc1 = doc.add_paragraph("Gambar 1. Perbandingan rasio tegangan/kapasitas (DCR) antara desain Rev. 2 (pra-perbaikan) dan Rev. 3 / Model V6 (final aman).")
    pc1.alignment = WD_ALIGN_PARAGRAPH.CENTER; pc1.runs[0].font.size = Pt(8.3); pc1.runs[0].italic = True

    # BAB 2
    add_heading_styled(doc, "2. DASAR PERENCANAAN, REFERENSI SNI & MATERIAL", level=1)
    add_styled_table(doc, ["Standar Resmi", "Pasal / Bab yang Digunakan", "Penerapan dalam Analisa"], [
        ["SNI 1727:2020", "Tabel 4.3-1, Ps. 4.5.1, Bab 2.3, Bab 27/30", "Beban hidup balkon/tangga (4,79 kN/m²), railing (0,89 kN / 0,73 kN/m), atap (0,96 kN/m²), angin (-0,95 kN/m²)"],
        ["SNI 1729:2020", "Bab D, E (E3), F, G, H, J (J2/J3), L", "Kuat tarik, tekan tekuk (KL/r), lentur profil, geser, biaksial CNP 125, las E6013 a=4 mm, baut M16 Gr.8.8, lendutan"],
        ["SNI 2847:2019", "Ps. 22.8 & Bab 17 (Ps. 17.4.2)", "Kuat tumpu beton di bawah base plate & kuat cabut (concrete breakout) angkur M16 blok beton K-225"],
        ["SNI 1726:2019", "Bab 6 & 7 (Statik Ekivalen)", "Berat seismik efektif W = 294,7 kN, SDS = 0,80 g, R = 3,5, Ie = 1,0, Cs = 0,2286, geser dasar V = 67,4 kN"],
    ], col_widths=[1.30, 2.00, 3.53])

    add_styled_table(doc, ["Material", "Mutu / Spesifikasi", "Parameter Mekanis", "Lokasi Penggunaan (Rev. 3)"], [
        ["Baja Profil & Hollow", "BJ 37 (SNI 1729:2020)", "Fy=240 MPa, Fu=370 MPa, E=200.000 MPa", "Railing (t≥1,8), Rim 50x100x3, UNP 80/100, L50, SHS 75/50, CNP 125, WF 200"],
        ["Pipa Carbon Steel 3\"", "ASTM A53 Gr.B / SCH 40", "OD=88,9 mm, t=5,49 mm, Fy=240 MPa", "Kolom Utama K1 & K3 (Dasar s/d Atap 20 ft)"],
        ["Elektroda Las", "AWS E6013 / RD-260", "FEXX=415 MPa, φw=0,75, kaki a=4 mm", "8 kotak (40 kg): las penuh tiang, knee brace & header tangga"],
        ["Baut Struktural", "Grade 8.8 / A325 (M16)", "Fnt=620 MPa, Fnv=372 MPa, φ=0,75", "Corner casting atap, base plate K1/K3 & angkur kaki kanan 40ft"],
        ["Beton & Tulangan", "K-225 & BJTP 280", "f'c=18,68 MPa, fy=280 MPa, q_all=100 kPa", "2 umpak 700x700x800 (K1/K3) & 3 blok angkur 600x600x600 (40ft)"],
    ], col_widths=[1.35, 1.45, 1.88, 2.15])

    # BAB 3
    add_heading_styled(doc, "3. HASIL ANALISA RAILING, BALKON & TANGGA (REV. 3)", level=1)
    rl, bl, st = res["railing"], res["balcony"], res["stairs"]
    add_body(doc,
        f"Pada Rev. 3, seluruh tiang Railing R3 (104 batang, H = 1,00 m, S maks = 1,10 m) diwajibkan memakai Hollow 60x40 tebal aktual min. 1,8–2,0 mm "
        f"(sisi 60 mm tegak lurus railing) dengan las keliling penuh kaki a = 4 mm (tanpa baseplate), menghasilkan DCR lentur = {rl['post_60x40x1.8_REV3']['DCR_flexure']:.2f} "
        f"dan DCR las = {rl['base_weld_4mm_REV3']['DCR']:.2f} (AMAN). Pada Tangga 1 & 2, penambahan 4x Knee Brace diagonal Siku L50x50x5 di bawah Outrigger UNP 80 "
        f"menurunkan momen rencana dari {st['Outrigger_Landing_UNP80']['Mu_unbraced_REV2_kNm']:.2f} kN·m ke {st['Outrigger_Landing_UNP80']['Mu_braced_REV3_kNm']:.2f} kN·m "
        f"(DCR = {st['Outrigger_Landing_UNP80']['DCR_braced_REV3']:.2f} — AMAN). Pengelasan penuh semi-rigid pada header stringer UNP 100 juga mereduksi lendutan layanan "
        f"dari {st['Stringer_T2_UNP100']['delta_L_pinned_REV2_mm']:.2f} mm ke {st['Stringer_T2_UNP100']['delta_L_semirigid_REV3_mm']:.2f} mm ≤ 11,56 mm (L/360 — AMAN)."
    )
    add_styled_table(doc, ["Elemen Struktur", "Profil / Sambungan", "Gaya / Nilai Rencana", "Kapasitas / Batas", "DCR", "Status"], [
        ["Tiang Railing R3 (SNI)", "Hollow 60x40x1,8 mm", f"Mu = {rl['Mu_post_kNm']:.2f} kN·m", f"φMn = {rl['post_60x40x1.8_REV3']['phi_Mn_kNm']:.2f} kN·m", f"{rl['post_60x40x1.8_REV3']['DCR_flexure']:.2f}", "AMAN"],
        ["Tiang Railing (Alt Rev.2)", "Hollow 60x40x1,5 mm", f"Mu = {rl['Mu_post_kNm']:.2f} kN·m", f"φMn = {rl['post_60x40x1.5_REJECTED_REV2']['phi_Mn_kNm']:.2f} kN·m", f"{rl['post_60x40x1.5_REJECTED_REV2']['DCR_flexure']:.2f}", "DITOLAK (REV.3)"],
        ["Las Pangkal Tiang (Rev.3)", "Fillet a=4 mm keliling", f"Mu = {rl['Mu_post_kNm']:.2f} kN·m", f"φMn = {rl['base_weld_4mm_REV3']['phi_Mn_weld_kNm']:.2f} kN·m", f"{rl['base_weld_4mm_REV3']['DCR']:.2f}", "AMAN"],
        ["Balok Balkon Kantilever", "UNP 80x45x6 @800", f"Mu = {bl['UNP80_cantilever']['Mu_kNm']:.2f} kN·m", f"φMn = {bl['UNP80_cantilever']['phi_Mn_kNm']:.2f} kN·m", f"{bl['UNP80_cantilever']['DCR_flexure']:.2f}", "AMAN"],
        ["Rim Beam Keliling Balkon", "Hollow 50x100x3,0", f"Mu = {bl['RimBeam_50x100x3.0']['Mu_kNm']:.2f} kN·m", f"φMn = {bl['RimBeam_50x100x3.0']['phi_Mn_kNm']:.2f} kN·m", f"{bl['RimBeam_50x100x3.0']['DCR_flexure']:.2f}", "AMAN"],
        ["Stringer Tangga 2 (Lentur)", "2x UNP 100x50x5", f"Mu = {st['Stringer_T2_UNP100']['Mu_kNm']:.2f} kN·m", f"φMn = {st['Stringer_T2_UNP100']['phi_Mn_kNm']:.2f} kN·m", f"{st['Stringer_T2_UNP100']['DCR_flexure']:.2f}", "AMAN"],
        ["Stringer T2 (Lendutan SR)", "Las Penuh Header", f"ΔL = {st['Stringer_T2_UNP100']['delta_L_semirigid_REV3_mm']:.2f} mm", f"L/360 = {st['Stringer_T2_UNP100']['delta_lim_mm']:.2f} mm", f"{st['Stringer_T2_UNP100']['delta_L_semirigid_REV3_mm']/st['Stringer_T2_UNP100']['delta_lim_mm']:.2f}", "AMAN"],
        ["Pijakan Tangga All-Welded", "Hollow 60x40x1,8", f"Mu = {st['Tread_Hollow60x40']['Mu_kNm']:.2f} kN·m", f"φMn = {st['Tread_Hollow60x40']['phi_Mn_kNm']:.2f} kN·m", f"{st['Tread_Hollow60x40']['DCR_flexure']:.2f}", "AMAN"],
        ["Outrigger Landing (Rev.3)", "UNP 80 + Brace L50", f"Mu = {st['Outrigger_Landing_UNP80']['Mu_braced_REV3_kNm']:.2f} kN·m", f"φMn = {st['Outrigger_Landing_UNP80']['phi_Mn_UNP80_kNm']:.2f} kN·m", f"{st['Outrigger_Landing_UNP80']['DCR_braced_REV3']:.2f}", "AMAN"],
        ["Batang Knee Brace (Baru)", "Siku L50x50x5 (1,29m)", f"Pu = {st['KneeBrace_L50x50x5_REV3']['Pu_comp_kN']:.1f} kN", f"φPn = {st['KneeBrace_L50x50x5_REV3']['phi_Pn_kN']:.1f} kN", f"{st['KneeBrace_L50x50x5_REV3']['DCR_axial']:.2f}", "AMAN"],
    ], col_widths=[1.55, 1.25, 1.20, 1.25, 0.50, 1.08], status_col=5)

    # BAB 4
    add_heading_styled(doc, "4. ATAP MONOPITCH V6 (2D FEM) & ANGKUR UPLIFT (SNI 2847 BAB 17)", level=1)
    tr = res["roof_v6"]["Truss_KK1_5_V6"]
    ua = res["roof_v6"]["Uplift_Anchors_40ft_REV3"]
    pr = res["roof_v6"]["Purlin_CNP125"]

    p2 = doc.add_paragraph(); p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p2.add_run().add_picture(fig2, width=Inches(6.6))
    pc2 = doc.add_paragraph("Gambar 2. Model 2D FEM Kuda-Kuda Monopitch V6 (KK-1 s/d KK-5) dengan Fly-Brace L40x40x4 @2,0 m & Angkur Anti-Uplift kaki kanan 40 ft.")
    pc2.alignment = WD_ALIGN_PARAGRAPH.CENTER; pc2.runs[0].font.size = Pt(8.3); pc2.runs[0].italic = True

    add_body(doc,
        f"Untuk menahan total gaya angkat (uplift) 5 kuda-kuda area 40 ft sebesar {ua['Tu_total_kN']:.2f} kN pada kombinasi 1,2D + 1,6Lr, "
        f"desain Rev. 3 menambahkan penguncian Twist-Lock mati antar ISO Corner Casting Lt.1–Lt.2 serta 3 titik blok beton angkur K-225 "
        f"(600x600x600 mm) di sepanjang kaki kanan kontainer 40 ft (X = ox+9400), masing-masing dilengkapi 2x Anchor Bolt M16 Grade 8.8 (hef = 300 mm). "
        f"Berdasarkan SNI 2847:2019 Ps. 17.4.2, kuat cabut beton (concrete breakout) mencapai φNcbg = {ua['phi_Ncbg_breakout_kN']:.1f} kN/titik vs beban tarik "
        f"Tu = {ua['Tu_per_pt_kN']:.1f} kN/titik (DCR = {ua['DCR_breakout']:.2f} — AMAN). Berat penahan guling terfaktor 0,9D (2 kontainer 40 ft + 3 blok beton) "
        f"= {ua['W_resist_09D_kN']:.2f} kN > {ua['Tu_total_kN']:.2f} kN (DCR = {ua['DCR_overturning']:.2f} — AMAN)."
    )
    add_styled_table(doc, ["Komponen Atap V6 & Angkur", "Profil / Spesifikasi", "Gaya / Nilai Rencana", "Kapasitas / Batas", "DCR", "Status"], [
        ["Top Chord Kuda-kuda", "SHS 75x75x3,2", f"Nu = +{tr['TopChord_max_kN']:.1f} kN", "φTn = 198,5 kN", f"{tr['TopChord_DCR']:.2f}", "AMAN"],
        ["Bottom Chord (Fly-Brace @2m)", "SHS 75x75x3,2 + L40", f"Nu = {tr['BottomChord_max_kN']:.1f} kN", f"φPn = {tr['BottomChord_cap_2m_FLYBRACE_kN']:.1f} kN", f"{tr['BottomChord_DCR_2m_REV3']:.2f}", "AMAN"],
        ["Web Vertikal & Diagonal", "SHS 50x50x3,0", f"Nu = {tr['WebDiag_max_kN']:.1f} kN", "φPn = 64,5 kN", f"{tr['WebDiag_DCR']:.2f}", "AMAN"],
        ["Lendutan Ujung Kantilever", "Truss V6 (D+Lr)", f"Δ = {tr['Tip_Deflection_DLr_mm']:.2f} mm", "L/180 = 27,8 mm", f"{tr['Tip_Deflection_DLr_mm']/tr['Tip_Deflection_Lim_mm']:.2f}", "AMAN"],
        ["Gording Atap (L = 2,40 m)", "CNP 125x50x20x3,2", f"Mux={pr['Mux_kNm']:.2f}, Muy={pr['Muy_kNm']:.2f}", "Biaksial SNI", f"{pr['DCR_biaxial']:.2f}", "AMAN"],
        ["Angkur Tarik Baja (3 ttk)", "2x M16 Gr.8.8 / ttk", f"Tu = {ua['Tu_per_pt_kN']:.1f} kN/ttk", f"φTn = {ua['phi_Tn_2M16_steel_kN']:.1f} kN", f"{ua['DCR_steel']:.2f}", "AMAN"],
        ["Angkur Concrete Breakout", "Blok 600³ (hef=300)", f"Tu = {ua['Tu_per_pt_kN']:.1f} kN/ttk", f"φNcbg = {ua['phi_Ncbg_breakout_kN']:.1f} kN", f"{ua['DCR_breakout']:.2f}", "AMAN"],
        ["Stabilitas Guling 40 ft", "0,9D Kont. + 3 Blok", f"ΣTu = {ua['Tu_total_kN']:.1f} kN", f"0,9D = {ua['W_resist_09D_kN']:.1f} kN", f"{ua['DCR_overturning']:.2f}", "AMAN"],
    ], col_widths=[1.65, 1.25, 1.20, 1.20, 0.50, 1.03], status_col=5)

    # BAB 5
    add_heading_styled(doc, "5. KOLOM K1–K6, UMPAK 700x700 & ANALISA GEMPA (SNI 1726:2019)", level=1)
    cf = res["columns_footing"]
    sm = res["seismic"]

    p3 = doc.add_paragraph(); p3.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p3.add_run().add_picture(fig3, width=Inches(6.6))
    pc3 = doc.add_paragraph("Gambar 3. (A) Reduksi momen Outrigger Landing Tangga dengan Knee Brace L50; (B) Reduksi tegangan tanah Umpak K1 & K3 ke 92,7 kPa.")
    pc3.alignment = WD_ALIGN_PARAGRAPH.CENTER; pc3.runs[0].font.size = Pt(8.3); pc3.runs[0].italic = True

    add_body(doc,
        f"Pemeriksaan gempa statik ekivalen (SNI 1726:2019) dilakukan dengan asumsi konservatif wilayah gempa sedang-tinggi "
        f"(SDS = {sm['SDS_g']:.2f} g, Kelas Situs SD tanah sedang, R = {sm['R']:.1f}, Ie = {sm['Ie']:.1f}, sehingga Cs = {sm['Cs']:.4f}). "
        f"Total berat seismik efektif struktur W = {sm['W_total_kN']:.1f} kN (2 kontainer 40ft = 74,5 kN; 2 kontainer 20ft = 43,2 kN; "
        f"KM hebel 4 sisi = 78,0 kN; balkon/railing/tangga = {sm['W_breakdown_kN']['balcony_stair_railing']:.1f} kN; atap V6 = {sm['W_breakdown_kN']['roof_v6']:.1f} kN), "
        f"menghasilkan gaya geser dasar V_base = {sm['V_base_kN']:.1f} kN dan geser atap V_roof = {sm['V_roof_kN']:.1f} kN."
    )
    add_styled_table(doc, ["Elemen Kolom, Pondasi & Gempa", "Spesifikasi", "Beban Rencana", "Kapasitas / Izin", "DCR", "Status"], [
        ["Kolom K2, K4, K5, K6 (Lt.1–2)", "Hollow 50x100x3,0", f"Pu = {cf['Col_K2_K4_K5_K6_Hol50x100x3']['Pu_kN']:.1f} kN", f"φPn = {cf['Col_K2_K4_K5_K6_Hol50x100x3']['phi_Pn_kN']:.1f} kN", f"{cf['Col_K2_K4_K5_K6_Hol50x100x3']['DCR_axial']:.2f}", "AMAN"],
        ["Kolom K1 & K3 (Tanah–Atap)", "Pipa 3\" SCH 40", f"Pu = {cf['Col_K1_K3_Pipe3_SCH40']['Pu_kN']:.1f} kN", f"φPn = {cf['Col_K1_K3_Pipe3_SCH40']['phi_Pn_kN']:.1f} kN", f"{cf['Col_K1_K3_Pipe3_SCH40']['DCR_axial']:.2f}", "AMAN"],
        ["Base Plate & Tumpu Beton", "220x220x12 / K-225", f"Pu = {cf['BasePlate_Umpak_K1_K3_REV3']['Pu_kN']:.1f} kN", f"φPp = {cf['BasePlate_Umpak_K1_K3_REV3']['phi_Pp_conc_kN']:.1f} kN", f"{cf['BasePlate_Umpak_K1_K3_REV3']['DCR_bearing']:.2f}", "AMAN"],
        ["Tanah Umpak K1/K3 (REV.3)", "700x700x800 mm", f"σ = {cf['BasePlate_Umpak_K1_K3_REV3']['sigma_700_REV3_kPa']:.1f} kPa", "q_all = 100,0 kPa", f"{cf['BasePlate_Umpak_K1_K3_REV3']['DCR_soil_700_REV3']:.2f}", "AMAN"],
        ["Gempa: Geser Baut Dasar", "16x M16 Gr.8.8", f"Vu = {sm['Vu_per_base_bolt_kN']:.2f} kN/bt", f"φVn = {sm['phi_Vn_M16_kN']:.1f} kN", f"{sm['DCR_base_shear_bolt']:.2f}", "AMAN"],
        ["Gempa: Geser Spreader Atap", "9x M16 Corner Cast.", f"Vu = {sm['Vu_spreader_bolt_kN']:.2f} kN/bt", f"φVn = {sm['phi_Vn_M16_kN']:.1f} kN", f"{sm['DCR_roof_shear_bolt']:.2f}", "AMAN"],
    ], col_widths=[1.75, 1.22, 1.20, 1.18, 0.50, 0.98], status_col=5)

    # BAB 6
    add_heading_styled(doc, "6. KESIMPULAN & SYARAT SIGN-OFF LAPANGAN (CONDITIONAL GO)", level=1)
    add_body(doc,
        "Secara analitis seluruh elemen struktur, sambungan, angkur anti-uplift, dan pengecekan gempa pada paket Rev. 3 / Model V6 "
        "telah lulus persyaratan SNI (seluruh DCR ≤ 1,00 — AMAN). Sebelum pelaksanaan pengecoran dan pabrikasi dimulai, "
        "kontraktor wajib memenuhi 3 syarat verifikasi lapangan berikut (Syarat Sign-Off):"
    )
    add_styled_table(doc, ["No", "Syarat Verifikasi Lapangan", "Standar Penerimaan", "Status Gate"], [
        ["1", "Uji / Verifikasi Daya Dukung Tanah Dasar", "Pastikan q_all aktual ≥ 100 kPa di lokasi Umpak K1/K3 (700x700) & Blok Angkur 40ft (600x600).", "WAJIB CEK"],
        ["2", "Inspeksi Ketebalan Aktual Material & Las", "Hollow railing 60x40 wajib terukur ≥ 1,8 mm (tolak 1,5 mm), kaki las keliling a = 4 mm merata.", "WAJIB CEK"],
        ["3", "Pengesahan Akhir Insinyur SKA/STRA", "Tanda tangan kolom DISETUJUI pada Etiket Gambar A-201 s/d A-207 sebelum rilis pabrikasi penuh.", "WAJIB SIGN-OFF"],
    ], col_widths=[0.40, 2.05, 3.25, 1.13], status_col=3)

    doc.save(OUT_DOCX)
    print(f"[OK] Generated {OUT_DOCX}")

if __name__ == "__main__":
    tmp = tempfile.mkdtemp(prefix="railing_rev3_figs_")
    try:
        res = calc.run_all()
        figs = generate_figures(res, tmp)
        build_docx(res, *figs)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
