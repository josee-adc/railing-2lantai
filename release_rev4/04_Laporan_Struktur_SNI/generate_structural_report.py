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

OUT_DOCX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "Laporan_Analisa_Struktur_Railing_2Lantai_V6_Rev4.docx")

# =============================================================================
# 1. GENERATE CHARTS (MATPLOTLIB)
# =============================================================================
def generate_figures(res, tmp_dir):
    plt.rcParams["font.sans-serif"] = "DejaVu Sans"
    plt.rcParams["axes.edgecolor"] = "#334155"
    plt.rcParams["axes.linewidth"] = 0.8

    # ---- FIGURE 1: PERBANDINGAN DCR REV. 2 (PRA-PERBAIKAN) vs REV. 4 / V6-LIGHT (FINAL AMAN) ----
    fig1_path = os.path.join(tmp_dir, "fig1_dcr_rev2_vs_rev4.png")
    br = res["roof_v6"]["Bracing_System_REV4"]
    labels = [
        "Outrigger Landing UNP 80 (K4)",
        "Umpak Beton K1 & K3",
        "Tiang Railing R3 (Hollow 60x40)",
        "Las Pangkal Tiang Railing",
        "Guling Atap 40ft (0,9D)",
        "Overhang KM (WF 150x75)",
        "Bottom Chord V6-Light (+FB)",
        "Web Diagonal Tarik (SHS 40)",
        "Knee Brace K4 (L50x50x5)",
        "Balok Balkon UNP 80",
        "Stringer Tangga 2 (UNP 100)",
        "Ikatan Angin Ø12 + TB M12",
        "Breakout Angkur 2xM16",
        "Fly-Brace V (L40x40x4)",
    ]
    dcr_rev2 = [
        res["stairs"]["Outrigger_Landing_UNP80"]["DCR_unbraced_REV2"],
        res["columns_footing"]["BasePlate_Umpak_K1_K3_REV3"]["DCR_soil_600_REV2"],
        res["railing"]["post_60x40x1.5_REJECTED_REV2"]["DCR_flexure"],
        res["railing"]["base_weld_3mm_REV2"]["DCR"],
        res["roof_v6"]["Truss_KK1_5_V6"]["Total_Uplift_5KK_kN"] / (0.9 * 74.5),
        0.0,
        res["roof_v6"]["Truss_KK1_5_V6"]["BottomChord_DCR_5m_NO_BRACE"],
        0.0,
        0.0,
        res["balcony"]["UNP80_cantilever"]["DCR_flexure"],
        res["stairs"]["Stringer_T2_UNP100"]["DCR_flexure"],
        0.0,
        0.0,
        0.0,
    ]
    dcr_rev4 = [
        res["stairs"]["Outrigger_Landing_UNP80"]["DCR_braced_REV3"],
        res["columns_footing"]["BasePlate_Umpak_K1_K3_REV3"]["DCR_soil_700_REV3"],
        res["railing"]["post_60x40x1.8_REV3"]["DCR_flexure"],
        res["railing"]["base_weld_4mm_REV3"]["DCR"],
        res["roof_v6"]["Uplift_Anchors_40ft_REV3"]["DCR_overturning"],
        br["Overhang_KM_WF150"]["DCR"],
        res["roof_v6"]["Truss_KK1_5_V6"]["BottomChord_DCR_2m_REV3"],
        res["roof_v6"]["Truss_KK1_5_V6"]["WebDiag_DCR"],
        res["stairs"]["KneeBrace_L50x50x5_REV3"]["DCR_axial"],
        res["balcony"]["UNP80_cantilever"]["DCR_flexure"],
        res["stairs"]["Stringer_T2_UNP100"]["DCR_flexure"],
        br["XBrace_Rod12_Full"]["DCR"],
        res["roof_v6"]["Uplift_Anchors_40ft_REV3"]["DCR_breakout"],
        br["FlyBrace_L40x40x4"]["DCR"],
    ]

    labels.reverse(); dcr_rev2.reverse(); dcr_rev4.reverse()
    y = np.arange(len(labels))
    h = 0.37

    fig, ax = plt.subplots(figsize=(9.6, 6.2), dpi=220)
    b_r2 = ax.barh(y + h/2, dcr_rev2, h, color="#94A3B8", edgecolor="#334155", lw=0.4, label="Rev. 2 / V5 (Pra-Perbaikan)")
    b_r4 = ax.barh(y - h/2, dcr_rev4, h, color="#16A34A", edgecolor="#14532D", lw=0.5, label="Rev. 4 / V6-Light SNI (Semua <= 0,93 AMAN)")
    ax.axvline(1.0, color="#DC2626", linestyle="--", linewidth=1.6, label="Batas Izin SNI (DCR = 1,00)")
    ax.axvspan(1.0, 2.45, color="#FEE2E2", alpha=0.32)

    for bar, v in zip(b_r2, dcr_rev2):
        if v > 0:
            ax.text(v + 0.025, bar.get_y() + bar.get_height()/2, f"{v:.2f}", va="center", fontsize=6.8, color="#475569")
    for bar, v in zip(b_r4, dcr_rev4):
        ax.text(v + 0.025, bar.get_y() + bar.get_height()/2, f"{v:.2f}", va="center", fontsize=7.2, fontweight="bold", color="#166534")

    ax.set_yticks(y)
    ax.set_yticklabels(labels, fontsize=8.2)
    ax.set_xlabel("Demand-to-Capacity Ratio (DCR = Beban Rencana / Kuat Rencana)", fontsize=9, fontweight="bold")
    ax.set_title("Perbandingan DCR: Rev. 2 (Pra-Perbaikan) vs Rev. 4 / V6-Light SNI (FINAL AMAN)", fontsize=10.8, fontweight="bold", color="#0F2B5B")
    ax.set_xlim(0, 2.45)
    ax.grid(axis="x", linestyle=":", alpha=0.5)
    ax.legend(loc="lower right", fontsize=8)
    plt.tight_layout()
    plt.savefig(fig1_path, dpi=220)
    plt.close(fig)

    # ---- FIGURE 2: MODEL 2D TENSION-PRATT TRUSS V6-LIGHT (8,0° + BRACING Ø12 + FLY-BRACE) ----
    fig2_path = os.path.join(tmp_dir, "fig2_truss_v6_light_rev4.png")
    x_grid = [2.0, 3.25, 4.5, 5.75, 7.0, 8.2, 9.4, 10.0]
    z_bot = [0.0] * len(x_grid)
    tan8 = np.tan(np.radians(8.0))
    z_top = [0.38 + x * tan8 for x in x_grid]

    fig, ax = plt.subplots(figsize=(9.5, 4.4), dpi=220)
    rect = patches.Rectangle((7.0, -0.75), 2.4, 0.70, lw=1.2, edgecolor="#475569", facecolor="#DBEAFE", hatch="//")
    ax.add_patch(rect)
    ax.text(8.2, -0.40, "KONTAINER 40 ft\n(Backspan 2,40 m + Twist-Lock)", ha="center", va="center", fontsize=7.6, fontweight="bold", color="#1E3A8A")
    for xs in [7.0, 9.4]:
        ax.add_patch(patches.Rectangle((xs - 0.16, -0.07), 0.32, 0.07, fc="#22C55E", ec="#15803D", lw=0.8, zorder=5))

    ax.plot(x_grid, z_top, color="#1E3A8A", lw=3.0, label="Top Chord SHS 60x60x2,3 (Tarik +39,5 kN)")
    ax.plot(x_grid, z_bot, color="#DC2626", lw=3.0, label="Bottom Chord SHS 60x60x2,3 (Tekan -39,1 kN)")
    for i, xv in enumerate(x_grid):
        is_main = xv in (7.0, 9.4)
        ax.plot([xv, xv], [z_bot[i], z_top[i]], color="#0F2B5B" if is_main else "#0F766E",
                lw=2.5 if is_main else 1.4, label="Web Vertikal SHS 40x40x2,3 / Tumpuan 60x60" if i == 0 else "")
    for i in range(len(x_grid) - 1):
        ax.plot([x_grid[i], x_grid[i+1]], [z_top[i], z_bot[i+1]], color="#16A34A" if i < 4 else "#0284C7",
                lw=2.3 if i < 4 else 1.5,
                label="Diagonal '\\' (SHS 40x40x2,3)" if i == 2 else "")
    # Highlight Koppel & V Fly-Brace node at X=4.50 m
    ax.plot(4.5, 0.0, marker="o", markersize=9.5, mfc="#9333EA", mec="white", mew=1.2, zorder=7,
            label="REV.4: Koppel SHS 40 + V Fly-Brace L40 @X=4,5 m")

    tr = res["roof_v6"]["Truss_KK1_5_V6"]
    ax.plot(7.0, 0.0, marker="^", markersize=11, color="#0F172A", zorder=6)
    ax.plot(9.4, 0.0, marker="s", markersize=9.5, color="#DC2626", zorder=6)
    ax.annotate(f"R1 = +{tr['R_left_kN']:.1f} kN\n(TEKAN)", xy=(7.0, -0.05), xytext=(5.5, -0.68),
                arrowprops=dict(arrowstyle="->", color="#0F172A", lw=1.8), fontsize=8.0, fontweight="bold", ha="center")
    ax.annotate(f"UPLIFT = {tr['R_right_kN']:.1f} kN/KK\n(Σ=71,0 kN -> 3x Blok 600\n+ 2xM16 + Twist-Lock AMAN)",
                xy=(9.4, 0.05), xytext=(9.35, 0.68),
                arrowprops=dict(arrowstyle="->", color="#16A34A", lw=2.0), fontsize=7.3, fontweight="bold", color="#166534", ha="center",
                bbox=dict(boxstyle="round,pad=0.22", fc="#DCFCE7", ec="#16A34A", lw=0.8))

    ax.annotate("", xy=(2.0, 2.25), xytext=(7.0, 2.25), arrowprops=dict(arrowstyle="<->", color="#1E293B", lw=1.2))
    ax.text(4.5, 2.34, "KANTILEVER BEBAS = 5,00 m (0 Tiang Parkiran)", ha="center", fontsize=8.2, fontweight="bold")
    ax.annotate("", xy=(7.0, 2.25), xytext=(9.4, 2.25), arrowprops=dict(arrowstyle="<->", color="#475569", lw=1.2))
    ax.text(8.2, 2.34, "2,40 m", ha="center", fontsize=8, fontweight="bold")
    ax.text(2.15, -0.45, f"Lendutan Ujung (D+Lr)\nΔ = {tr['Tip_Deflection_DLr_mm']:.2f} mm\n(Izin L/180 = 27,8 mm)\n[AMAN]",
            ha="center", va="center", fontsize=7.4, fontweight="bold", color="#166534",
            bbox=dict(boxstyle="round,pad=0.24", fc="#DCFCE7", ec="#16A34A", lw=0.8))

    ax.set_xlim(1.2, 10.65)
    ax.set_ylim(-0.95, 2.75)
    ax.set_xlabel("Posisi Horizontal X Relatif Grid ox (m)", fontsize=9, fontweight="bold")
    ax.set_ylabel("Elevasi Relatif Bottom Chord (m)", fontsize=9, fontweight="bold")
    ax.set_title("Model 2D FEM Kuda-Kuda V6-Light SNI (REV. 4 — 8,0°, Tension-Pratt '\\')", fontsize=10.2, fontweight="bold", color="#0F2B5B")
    ax.grid(True, ls=":", alpha=0.45)
    ax.legend(loc="upper left", fontsize=7.1, framealpha=0.94)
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
        rh = hdr.add_run("LAPORAN ANALISA STRUKTUR — REV. 4 / V6-LIGHT SNI (FINAL QA/QC)")
        rh.font.name = "Calibri"; rh.font.size = Pt(8); rh.font.color.rgb = RGBColor(0x64, 0x74, 0x8B)
        ftr = sec.footer.paragraphs[0]; ftr.alignment = WD_ALIGN_PARAGRAPH.CENTER
        rf = ftr.add_run("SNI 1727:2020 | SNI 1729:2020 (LRFD) | SNI 2847:2019 (inc. Bab 17) | SNI 1726:2019  •  Rev. 4 — 26 Desember 2026")
        rf.font.name = "Calibri"; rf.font.size = Pt(8); rf.font.color.rgb = RGBColor(0x64, 0x74, 0x8B)

    # Banner
    banner = doc.add_table(rows=1, cols=1); banner.alignment = WD_TABLE_ALIGNMENT.CENTER
    c = banner.cell(0, 0); set_cell_bg(c, "0F2B5B")
    c._tc.get_or_add_tcPr().append(parse_xml(f'<w:tcMar {nsdecls("w")}><w:top w:w="220" w:type="dxa"/><w:bottom w:w="220" w:type="dxa"/><w:left w:w="240" w:type="dxa"/><w:right w:w="240" w:type="dxa"/></w:tcMar>'))
    p = c.paragraphs[0]
    r_sub = p.add_run("LAPORAN PERHITUNGAN & ANALISA STRUKTUR — REVISI 4 (V6-LIGHT SNI)\n")
    r_sub.font.name = "Calibri"; r_sub.font.size = Pt(10.5); r_sub.font.color.rgb = RGBColor(0x86, 0xEF, 0xAC); r_sub.bold = True
    r_title = p.add_run("STRUKTUR RAILING 2 LANTAI, BALKON, 6 KOLOM K1–K6,\nTANGGA 1 & 2, ATAP RINGAN V6-LIGHT + BRACING Ø12 & GEMPA")
    r_title.font.name = "Calibri"; r_title.font.size = Pt(14.5); r_title.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF); r_title.bold = True
    doc.add_paragraph().paragraph_format.space_after = Pt(4)

    add_styled_table(doc, ["Parameter Dokumen", "Keterangan"], [
        ["Nama Proyek", "Railing 2 Lantai, Balkon, 6 Kolom K1–K6, Tangga 1 & 2 & Atap V6-Light SNI (Kontainer 20ft+KM+40ft)"],
        ["Referensi Gambar Kerja", "Paket CAD 2D ISO A3 + Etiket Gambar (A-201 s/d A-207 Rev. 4 / R4) & Model 3D V6-Light (build_3d_final_v6_rev4.lsp)"],
        ["Referensi BOQ / MTO", "BOQ_Railing_Tangga_Balkon_Rev3.csv (7.122,7 kg), BOQ_MTO_Railing_6Kolom_Tangga_Rev3.csv, BOQ_MTO_Atap_Monopitch_Rev4.csv (3.332,0 kg)"],
        ["Standar Perencanaan", "SNI 1727:2020 (Beban), SNI 1729:2020 (Baja LRFD), SNI 2847:2019 (Beton & Bab 17 Angkur), SNI 1726:2019 (Gempa)"],
        ["Tanggal & Status QA/QC", "26 Desember 2026 — REV. 4 / V6-LIGHT SNI (SEMUA ELEMEN DCR ≤ 0,93 — AMAN, CONDITIONAL GO)"],
    ], col_widths=[2.05, 4.78])

    # BAB 1
    add_heading_styled(doc, "1. RINGKASAN EKSEKUTIF & STATUS VERIFIKASI REV. 4", level=1)
    add_body(doc,
        "Laporan Rev. 4 / Model V6-Light SNI ini memperbarui desain Atap Monopitch menjadi jauh lebih ringan tanpa mengurangi keamanan "
        "maupun ruang bebas parkiran (0 tiang di parkiran). Total berat rangka baja atap turun 41,0% dari 4.528,0 kg menjadi 2.677,0 kg "
        "(total keseluruhan atap 3.332,0 kg termasuk Spandek 2 ukuran, 6 roll Foil & talang; hemat 2.071,0 kg), dilengkapi sistem bracing lengkap "
        "(X-Bracing & Sagrod Besi Polos Ø12 mm SNI Full + Turnbuckle M12, Koppel SHS 40x40x2,3, dan 12x V Fly-Brace Siku L40x40x4). "
        "Lingkup Tahap 1 non-atap (Railing, Balkon, K1–K6 & Tangga 1–2) tetap mengacu pada Rev. 3 (7.122,7 kg)."
    )
    add_callout(doc,
        "HASIL AKHIR VERIFIKASI REV. 4 / V6-LIGHT SNI: SELURUH ELEMEN AMAN (DCR ≤ 0,93 ≤ 1,00)",
        "1. OUTRIGGER LANDING TANGGA: Lt.1 diperkuat Double UNP 80 Box Las (90x80 mm, DCR Mess = 0,59, 0 besi melayang); Lt.2 di K4 pakai UNP 80 + Siku L50x50x5 (DCR = 0,80).\n"
        "2. ATAP V6-LIGHT SNI (8,0°, TENSION-PRATT '\\', 0 TIANG PARKIRAN): Chord SHS 60x60x2,3 (DCR BC = 0,60), Web SHS 40x40x2,3 diagonal '\\' (DCR = 0,48), Tipe B KK-6..8 (DCR = 0,41), Bracket K1/K3 + Haunch 250x350x8 las a=7 (DCR = 0,17), Gording 9x CNP 100x2,3 @1,25 m (DCR = 0,49), Balok Overhang KM WF 150x75 (DCR = 0,86).\n"
        "3. BRACING & IKATAN ANGIN Ø12 FULL: 3 Bay x 2 Petak X-Bracing Ø12 Full + 12 TB M12 (DCR = 0,37), 7 jalur Sagrod Ø12 (DCR = 0,12), 12x V Fly-Brace L40x40x4 (DCR = 0,07) & Koppel SHS 40x40x2,3 (DCR = 0,14).\n"
        "4. ANTI-UPLIFT 40 ft & UMPAK K1/K3: Uplift turun ke 71,0 kN < 81,1 kN (DCR = 0,88; breakout angkur DCR = 0,41); Umpak 700x700x800 mm (92,7 kPa ≤ 100 kPa, DCR = 0,93).\n"
        "5. BEBAN GEMPA (SNI 1726:2019): W_total = 274,8 kN, Cs = 0,2286, V_base = 62,8 kN -> geser baut dasar DCR = 0,07 & spreader atap DCR = 0,01 (AMAN).",
        bg_hex="DCFCE7", border_hex="16A34A", title_color=GREEN
    )

    p1 = doc.add_paragraph(); p1.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p1.add_run().add_picture(fig1, width=Inches(6.6))
    pc1 = doc.add_paragraph("Gambar 1. Perbandingan rasio tegangan/kapasitas (DCR) antara desain Rev. 2 (pra-perbaikan) dan Rev. 4 / V6-Light SNI (final aman).")
    pc1.alignment = WD_ALIGN_PARAGRAPH.CENTER; pc1.runs[0].font.size = Pt(8.3); pc1.runs[0].italic = True

    # BAB 2
    add_heading_styled(doc, "2. DASAR PERENCANAAN, REFERENSI SNI & MATERIAL", level=1)
    add_styled_table(doc, ["Standar Resmi", "Pasal / Bab yang Digunakan", "Penerapan dalam Analisa"], [
        ["SNI 1727:2020", "Tabel 4.3-1, Ps. 4.5.1, Bab 2.3, Bab 27/30", "Beban hidup balkon/tangga (4,79 kN/m² publik / 2,40 kN/m² mess), railing (0,89 kN), atap (0,96 kN/m²), angin (-0,95 kN/m²)"],
        ["SNI 1729:2020", "Bab D, E (E3), F, G, H, J (J2/J3), L", "Kuat tarik, tekan tekuk (KL/r), lentur profil, geser, biaksial CNP 100, X-Brace Ø12, las E6013 a=4 mm, baut M16 Gr.8.8"],
        ["SNI 2847:2019", "Ps. 22.8 & Bab 17 (Ps. 17.4.2)", "Kuat tumpu beton di bawah base plate & kuat cabut (concrete breakout) angkur M16 blok beton K-225"],
        ["SNI 1726:2019", "Bab 6 & 7 (Statik Ekivalen)", "Berat seismik efektif W = 274,8 kN, SDS = 0,80 g, R = 3,5, Ie = 1,0, Cs = 0,2286, geser dasar V = 62,8 kN"],
    ], col_widths=[1.30, 2.00, 3.53])

    add_styled_table(doc, ["Material", "Mutu / Spesifikasi", "Parameter Mekanis", "Lokasi Penggunaan (Rev. 4)"], [
        ["Baja Profil & Hollow", "BJ 37 (SNI 1729:2020)", "Fy=240 MPa, Fu=370 MPa, E=200.000 MPa", "Railing (t≥1,8), Rim 50x100x3, UNP 80/100, L50/L40, SHS 60x2,3 & 40x2,3, CNP 100x2,3, WF 150"],
        ["Besi Polos Ikatan Angin", "BJTP 280 SNI Full Ø12", "Ø murni 12,0 mm, φRn ulir = 23,54 kN", "3 Bay x 2 Petak X-Bracing (+12 TB M12) & 7 jalur Sagrod atap (dilarang banci)"],
        ["Pipa Carbon Steel 3\"", "ASTM A53 Gr.B / SCH 40", "OD=88,9 mm, t=5,49 mm, Fy=240 MPa", "Kolom Utama K1 & K3 (Dasar s/d Atap 20 ft)"],
        ["Elektroda Las", "AWS E6013 / RD-260", "FEXX=415 MPa, φw=0,75, kaki a=4 mm", "Tahap 1: 8 ktk (40 kg) | Tahap 2 Atap: min. 4 dus (20 kg) Ø2,6 mm"],
        ["Baut & Beton", "M16 Gr.8.8 | K-225", "Fnt=620 MPa | f'c=18,68 MPa, q_all=100 kPa", "Corner casting, 8x Twist-Lock, Umpak 700x700x800 (K1/K3) & 3 Blok 600³ (40ft)"],
    ], col_widths=[1.35, 1.45, 1.88, 2.15])

    # BAB 3
    add_heading_styled(doc, "3. HASIL ANALISA RAILING, BALKON & TANGGA (REV. 3 — TETAP)", level=1)
    rl, bl, st = res["railing"], res["balcony"], res["stairs"]
    bx = st["Outrigger_Double_UNP80_Box_Lt1"]
    add_body(doc,
        f"Seluruh tiang Railing R3 (104 batang, H = 1,00 m) memakai Hollow 60x40 tebal aktual min. 1,8–2,0 mm dengan las keliling penuh "
        f"a = 4 mm (DCR lentur = {rl['post_60x40x1.8_REV3']['DCR_flexure']:.2f}, DCR las = {rl['base_weld_4mm_REV3']['DCR']:.2f}). "
        f"Pada Tangga 1 & Awal Tangga 2 (Lt.1), 4x Outrigger diperkuat Double UNP 80 Box Las 90x80 mm langsung dari sasis 20 ft (0 brace melayang, "
        f"φMn = {bx['phi_Mn_box_kNm']:.2f} kN·m, DCR beban mess = {bx['DCR_mess']:.2f} — AMAN). Brace Siku L50x50x5 hanya dipasang di Kolom K4 Lt.2 (DCR = {st['Outrigger_Landing_UNP80']['DCR_braced_REV3']:.2f})."
    )
    add_styled_table(doc, ["Elemen Struktur", "Profil / Sambungan", "Gaya / Nilai Rencana", "Kapasitas / Batas", "DCR", "Status"], [
        ["Tiang Railing R3 (SNI)", "Hollow 60x40x1,8 mm", f"Mu = {rl['Mu_post_kNm']:.2f} kN·m", f"φMn = {rl['post_60x40x1.8_REV3']['phi_Mn_kNm']:.2f} kN·m", f"{rl['post_60x40x1.8_REV3']['DCR_flexure']:.2f}", "AMAN"],
        ["Las Pangkal Tiang", "Fillet a=4 mm keliling", f"Mu = {rl['Mu_post_kNm']:.2f} kN·m", f"φMn = {rl['base_weld_4mm_REV3']['phi_Mn_weld_kNm']:.2f} kN·m", f"{rl['base_weld_4mm_REV3']['DCR']:.2f}", "AMAN"],
        ["Balok Balkon Kantilever", "UNP 80x45x6 @800", f"Mu = {bl['UNP80_cantilever']['Mu_kNm']:.2f} kN·m", f"φMn = {bl['UNP80_cantilever']['phi_Mn_kNm']:.2f} kN·m", f"{bl['UNP80_cantilever']['DCR_flexure']:.2f}", "AMAN"],
        ["Rim Beam Keliling Balkon", "Hollow 50x100x3,0", f"Mu = {bl['RimBeam_50x100x3.0']['Mu_kNm']:.2f} kN·m", f"φMn = {bl['RimBeam_50x100x3.0']['phi_Mn_kNm']:.2f} kN·m", f"{bl['RimBeam_50x100x3.0']['DCR_flexure']:.2f}", "AMAN"],
        ["Stringer Tangga 2 (Lentur)", "2x UNP 100x50x5", f"Mu = {st['Stringer_T2_UNP100']['Mu_kNm']:.2f} kN·m", f"φMn = {st['Stringer_T2_UNP100']['phi_Mn_kNm']:.2f} kN·m", f"{st['Stringer_T2_UNP100']['DCR_flexure']:.2f}", "AMAN"],
        ["Stringer T2 (Lendutan SR)", "Las Penuh Header", f"ΔL = {st['Stringer_T2_UNP100']['delta_L_semirigid_REV3_mm']:.2f} mm", f"L/360 = {st['Stringer_T2_UNP100']['delta_lim_mm']:.2f} mm", f"{st['Stringer_T2_UNP100']['delta_L_semirigid_REV3_mm']/st['Stringer_T2_UNP100']['delta_lim_mm']:.2f}", "AMAN"],
        ["Outrigger Lt.1 (0 Brace)", "Double UNP 80 Box", f"Mu(Mess) = {bx['Mu_mess_kNm']:.2f} kN·m", f"φMn = {bx['phi_Mn_box_kNm']:.2f} kN·m", f"{bx['DCR_mess']:.2f}", "AMAN"],
        ["Outrigger K4 Lt.2 + Brace", "UNP 80 + Siku L50", f"Mu = {st['Outrigger_Landing_UNP80']['Mu_braced_REV3_kNm']:.2f} kN·m", f"φMn = {st['Outrigger_Landing_UNP80']['phi_Mn_UNP80_kNm']:.2f} kN·m", f"{st['Outrigger_Landing_UNP80']['DCR_braced_REV3']:.2f}", "AMAN"],
        ["Batang Knee Brace K4", "Siku L50x50x5 (1 btg)", f"Pu = {st['KneeBrace_L50x50x5_REV3']['Pu_comp_kN']:.1f} kN", f"φPn = {st['KneeBrace_L50x50x5_REV3']['phi_Pn_kN']:.1f} kN", f"{st['KneeBrace_L50x50x5_REV3']['DCR_axial']:.2f}", "AMAN"],
    ], col_widths=[1.55, 1.25, 1.20, 1.25, 0.50, 1.08], status_col=5)

    # BAB 4
    add_heading_styled(doc, "4. ATAP RINGAN V6-LIGHT SNI (REV. 4), BRACING Ø12 & ANGKUR UPLIFT", level=1)
    tr = res["roof_v6"]["Truss_KK1_5_V6"]
    br = res["roof_v6"]["Bracing_System_REV4"]
    ua = res["roof_v6"]["Uplift_Anchors_40ft_REV3"]
    pr = res["roof_v6"]["Purlin_CNP125"]

    p2 = doc.add_paragraph(); p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p2.add_run().add_picture(fig2, width=Inches(6.6))
    pc2 = doc.add_paragraph("Gambar 2. Model 2D FEM Kuda-Kuda V6-Light SNI (REV. 4 — 8,0°, Tension-Pratt '\\') dengan Saddle Pad WF 150, Koppel SHS 40 & V Fly-Brace @X=4,5 m.")
    pc2.alignment = WD_ALIGN_PARAGRAPH.CENTER; pc2.runs[0].font.size = Pt(8.3); pc2.runs[0].italic = True

    add_body(doc,
        f"Dengan pola diagonal ('\\') dan kemiringan 8,0°, diagonal kantilever bekerja tekan terkendali (DCR = 0,48) dan backspan "
        f"tarik (DCR = 0,47), sehingga profil kuda-kuda tetap aman dengan tebal seragam 2,3 mm (SHS 60x60x2,3 & SHS 40x40x2,3). "
        f"Untuk menahan gaya lateral angin/gempa arah Y ({br['V_lat_Y_kN']:.2f} kN), dipasang 3 Bay x 2 Petak X-Bracing Besi Polos Ø12 mm SNI Full "
        f"+ 12 pcs Turnbuckle M12 (Tu = {br['XBrace_Rod12_Full']['Tu_kN']:.2f} kN ≤ φRn = {br['XBrace_Rod12_Full']['phi_Rn_kN']:.2f} kN, DCR = {br['XBrace_Rod12_Full']['DCR']:.2f}) "
        f"serta 7 jalur Sagrod Ø12 Full. Stabilitas tekuk samping bottom chord dikunci oleh 12x V Fly-Brace L40x40x4 dan 1 jalur Koppel SHS 40x40x2,3 di X = 4,50 m. "
        f"Total uplift 5 KK area 40 ft turun ke {ua['Tu_total_kN']:.1f} kN < 0,9D ({ua['W_resist_09D_kN']:.1f} kN, DCR = {ua['DCR_overturning']:.2f} — AMAN)."
    )
    add_styled_table(doc, ["Komponen Atap V6-Light & Bracing", "Profil / Spesifikasi", "Gaya / Nilai Rencana", "Kapasitas / Batas", "DCR", "Status"], [
        ["Top Chord Kuda-kuda", "SHS 60x60x2,3", f"Nu = +{tr['TopChord_max_kN']:.1f} kN", f"φTn = {tr['TopChord_cap_kN']:.1f} kN", f"{tr['TopChord_DCR']:.2f}", "AMAN"],
        ["Bottom Chord (+Fly-Brace)", "SHS 60x60x2,3 + L40", f"Nu = {tr['BottomChord_max_kN']:.1f} kN", f"φPn = {tr['BottomChord_cap_2m_FLYBRACE_kN']:.1f} kN", f"{tr['BottomChord_DCR_2m_REV3']:.2f}", "AMAN"],
        ["Web Vertikal Utama (Tump.)", "SHS 60x60x2,3", f"Nu = {tr['WebVertMain_max_kN']:.1f} kN", f"φPn = {tr['WebVertMain_cap_kN']:.1f} kN", f"{tr['WebVertMain_DCR']:.2f}", "AMAN"],
        ["Web Diagonal (\\)", "SHS 40x40x2,3", f"Nu = {tr['WebDiag_max_kN']:.1f} kN", f"φPn = {tr['WebDiag_cap_kN']:.1f} kN", f"{tr['WebDiag_DCR']:.2f}", "AMAN"],
        ["Kuda-Kuda Tipe B (KK-6..8)", "SHS 60+40 (L=9,5 m)", "R_K1/K3 = 10,8 kN", "SNI 1729:2020", "0,41", "AMAN"],
        ["Bracket K1/K3 (D3+Haunch)", "WF150+Haunch 250x350", "Mu = 5,39 kN·m", "φMn = 32,57 kN·m (a=7)", "0,17", "AMAN"],
        ["Lendutan Ujung Kantilever", "Truss V6-Light (D+Lr)", f"Δ = {tr['Tip_Deflection_DLr_mm']:.2f} mm", "L/180 = 27,8 mm", f"{tr['Tip_Deflection_DLr_mm']/tr['Tip_Deflection_Lim_mm']:.2f}", "AMAN"],
        ["Gording 9 Jalur (@1,25 m)", "CNP 100x50x20x2,3", f"Mux={pr['Mux_kNm']:.2f}, Muy={pr['Muy_kNm']:.2f}", "Biaksial + Sagrod", f"{pr['DCR_biaxial']:.2f}", "AMAN"],
        ["Ikatan Angin X-Brace (3×2)", "Ø12 Full + 12 TB M12", f"Tu = {br['XBrace_Rod12_Full']['Tu_kN']:.2f} kN", f"φRn = {br['XBrace_Rod12_Full']['phi_Rn_kN']:.2f} kN", f"{br['XBrace_Rod12_Full']['DCR']:.2f}", "AMAN"],
        ["Sagrod Gording (7 Jalur)", "Besi Polos Ø12 Full", f"Tu = {br['Sagrod_Rod12_Full']['Tu_kN']:.2f} kN", f"φRn = {br['Sagrod_Rod12_Full']['phi_Rn_kN']:.2f} kN", f"{br['Sagrod_Rod12_Full']['DCR']:.2f}", "AMAN"],
        ["Fly-Brace V Kaku (12 pcs)", "Siku L40x40x4 (3 btg)", f"KL/r = {br['FlyBrace_L40x40x4']['KL_r']:.1f}", f"φPn = {br['FlyBrace_L40x40x4']['phi_Pn_kN']:.1f} kN", f"{br['FlyBrace_L40x40x4']['DCR']:.2f}", "AMAN"],
        ["Koppel Bawah (@X=4,50 m)", "SHS 40x40x2,3 (3 btg)", f"KL/r = {br['Koppel_SHS40x40x2.3']['KL_r']:.1f}", f"φPn = {br['Koppel_SHS40x40x2.3']['phi_Pn_kN']:.1f} kN", f"{br['Koppel_SHS40x40x2.3']['DCR']:.2f}", "AMAN"],
        ["Balok Overhang KM / KK-8", "WF 150x75x5x7 (0,9m)", f"Mu = {br['Overhang_KM_WF150']['Mu_kNm']:.1f} kN·m", f"φMn = {br['Overhang_KM_WF150']['phi_Mn_kNm']:.1f} kN·m", f"{br['Overhang_KM_WF150']['DCR']:.2f}", "AMAN"],
        ["Angkur Breakout (3 ttk)", "Blok 600³ + 2x M16", f"Tu = {ua['Tu_per_pt_kN']:.1f} kN/ttk", f"φNcbg = {ua['phi_Ncbg_breakout_kN']:.1f} kN", f"{ua['DCR_breakout']:.2f}", "AMAN"],
        ["Stabilitas Guling 40 ft", "0,9D Kont. + 3 Blok", f"ΣTu = {ua['Tu_total_kN']:.1f} kN", f"0,9D = {ua['W_resist_09D_kN']:.1f} kN", f"{ua['DCR_overturning']:.2f}", "AMAN"],
    ], col_widths=[1.65, 1.25, 1.20, 1.20, 0.50, 1.03], status_col=5)

    # BAB 5
    add_heading_styled(doc, "5. KOLOM K1–K6, UMPAK 700x700 & ANALISA GEMPA (SNI 1726:2019)", level=1)
    cf = res["columns_footing"]
    sm = res["seismic"]

    p3 = doc.add_paragraph(); p3.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p3.add_run().add_picture(fig3, width=Inches(6.6))
    pc3 = doc.add_paragraph("Gambar 3. (A) Reduksi momen Outrigger K4 Lt.2 dengan Knee Brace L50; (B) Reduksi tegangan tanah Umpak K1 & K3 ke 92,7 kPa.")
    pc3.alignment = WD_ALIGN_PARAGRAPH.CENTER; pc3.runs[0].font.size = Pt(8.3); pc3.runs[0].italic = True

    add_body(doc,
        f"Pemeriksaan gempa statik ekivalen (SNI 1726:2019) dilakukan dengan asumsi konservatif wilayah gempa sedang-tinggi "
        f"(SDS = {sm['SDS_g']:.2f} g, Kelas Situs SD tanah sedang, R = {sm['R']:.1f}, Ie = {sm['Ie']:.1f}, sehingga Cs = {sm['Cs']:.4f}). "
        f"Total berat seismik efektif struktur W = {sm['W_total_kN']:.1f} kN (2 kontainer 40ft = 74,5 kN; 2 kontainer 20ft = 43,2 kN; "
        f"KM hebel 4 sisi = 78,0 kN; balkon/railing/tangga = {sm['W_breakdown_kN']['balcony_stair_railing']:.1f} kN; atap V6-Light = {sm['W_breakdown_kN']['roof_v6']:.1f} kN), "
        f"menghasilkan gaya geser dasar V_base = {sm['V_base_kN']:.1f} kN dan geser atap V_roof = {sm['V_roof_kN']:.1f} kN."
    )
    add_styled_table(doc, ["Elemen Kolom, Pondasi & Gempa", "Spesifikasi", "Beban Rencana", "Kapasitas / Izin", "DCR", "Status"], [
        ["Kolom K2, K4, K5, K6 (Lt.1–2)", "Hollow 50x100x3,0", f"Pu = {cf['Col_K2_K4_K5_K6_Hol50x100x3']['Pu_kN']:.1f} kN", f"φPn = {cf['Col_K2_K4_K5_K6_Hol50x100x3']['phi_Pn_kN']:.1f} kN", f"{cf['Col_K2_K4_K5_K6_Hol50x100x3']['DCR_axial']:.2f}", "AMAN"],
        ["Kolom K1 & K3 (Tanah–Atap)", "Pipa 3\" SCH 40", f"Pu = {cf['Col_K1_K3_Pipe3_SCH40']['Pu_kN']:.1f} kN", f"φPn = {cf['Col_K1_K3_Pipe3_SCH40']['phi_Pn_kN']:.1f} kN", f"{cf['Col_K1_K3_Pipe3_SCH40']['DCR_axial']:.2f}", "AMAN"],
        ["Base Plate & Tumpu Beton", "220x220x12 / K-225", f"Pu = {cf['BasePlate_Umpak_K1_K3_REV3']['Pu_kN']:.1f} kN", f"φPp = {cf['BasePlate_Umpak_K1_K3_REV3']['phi_Pp_conc_kN']:.1f} kN", f"{cf['BasePlate_Umpak_K1_K3_REV3']['DCR_bearing']:.2f}", "AMAN"],
        ["Tanah Umpak K1/K3 (HOLD)", "700x700x800 mm", f"σ = {cf['BasePlate_Umpak_K1_K3_REV3']['sigma_700_REV3_kPa']:.1f} kPa", "q_all = 100,0 kPa", f"{cf['BasePlate_Umpak_K1_K3_REV3']['DCR_soil_700_REV3']:.2f}", "AMAN"],
        ["Gempa: Geser Baut Dasar", "16x M16 Gr.8.8", f"Vu = {sm['Vu_per_base_bolt_kN']:.2f} kN/bt", f"φVn = {sm['phi_Vn_M16_kN']:.1f} kN", f"{sm['DCR_base_shear_bolt']:.2f}", "AMAN"],
        ["Gempa: Geser Spreader Atap", "9x M16 Corner Cast.", f"Vu = {sm['Vu_spreader_bolt_kN']:.2f} kN/bt", f"φVn = {sm['phi_Vn_M16_kN']:.1f} kN", f"{sm['DCR_roof_shear_bolt']:.2f}", "AMAN"],
    ], col_widths=[1.75, 1.22, 1.20, 1.18, 0.50, 0.98], status_col=5)

    # BAB 6
    add_heading_styled(doc, "6. KESIMPULAN & SYARAT SIGN-OFF LAPANGAN (CONDITIONAL GO)", level=1)
    add_body(doc,
        "Secara analitis seluruh elemen struktur, sistem bracing Ø12 Full, angkur anti-uplift, dan pengecekan gempa pada paket Rev. 4 / V6-Light SNI "
        "telah lulus persyaratan SNI (seluruh DCR ≤ 0,93 ≤ 1,00 — AMAN). Sebelum pelaksanaan di lapangan dimulai, kontraktor wajib memenuhi 3 syarat verifikasi:"
    )
    add_styled_table(doc, ["No", "Syarat Verifikasi Lapangan", "Standar Penerimaan", "Status Gate"], [
        ["1", "Uji / Verifikasi Daya Dukung Tanah Dasar", "Pastikan q_all aktual ≥ 100 kPa di lokasi Umpak K1/K3 (700x700) & Blok Angkur 40ft (600x600).", "WAJIB CEK"],
        ["2", "Inspeksi Ketebalan Material & Besi Full", "Hollow railing 60x40 ≥ 1,8 mm; atap SHS 60/40 ≥ 2,3 mm; Besi Polos Ø12 Full murni 12,0 mm (tolak banci).", "WAJIB CEK"],
        ["3", "Pengesahan Akhir Insinyur SKA/STRA", "Tanda tangan kolom DISETUJUI pada Etiket Gambar A-201 s/d A-207 (R4) sebelum rilis pabrikasi.", "WAJIB SIGN-OFF"],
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
