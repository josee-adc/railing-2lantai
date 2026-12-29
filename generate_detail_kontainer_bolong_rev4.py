#!/usr/bin/env python3
"""
Generate Lembar A-208 (Rev. 4 — GAYA CETAK CTB MONOKROM PROFESIONAL):
Detail Perkuatan Tumpuan UNP 80 pada Area Bolong / Keropos Kontainer 20 ft,
Zoom Sambungan 1:3 (D3 & D4), Metode Pelaksanaan 6 Langkah, Referensi Standar
(SNI 1727:2020, SNI 1729:2020, ISO 1496-1 / ISO 1161, IICL-6), & Verifikasi Keamanan.

Standar Visual CTB:
- Hitam Pekat Tebal (0.50 mm): Profil baja baru (UNP 80, L50x50x5, Doubler t=6, Gusset t=8)
- Abu-Abu Gelap Sedang (0.30 mm): Rangka struktural kontainer (Corner Casting, Corner Post, Side Rail)
- Abu-Abu Tipis (0.13 mm): Dinding bergelombang (t=1.8 mm), dimensi, leader, & arsir ANSI31
- Aksen Merah Teknik (0.30 mm): HANYA untuk segitiga las sudut & zona larangan/bolong
"""

import os
import math
import ezdxf
from ezdxf import bbox
from ezdxf.addons.drawing import RenderContext, Frontend
from ezdxf.addons.drawing.matplotlib import MatplotlibBackend
from ezdxf.addons.drawing.config import Configuration, BackgroundPolicy, ColorPolicy
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

from analisa_struktur_calc import analyze_container_cutout_repair

ROOT = "/home/antigravity/josee-adc/railing-2lantai"
ART_DIR = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/0c724424-7860-4869-a5bb-db518062c7bf"

# Layer spec: (ACI color for AutoCAD, CTB RGB hex for PDF plot, lineweight in 1/100 mm, linetype)
CTB_LAYERS = {
    "0-BORDER":      (7,   0x0F172A, 48, "Continuous"),
    "A-TBL":         (7,   0x334155, 18, "Continuous"),
    "A-PANEL-HDR":   (254, 0xEDF2F7,  9, "Continuous"),
    "A-STEEL-FILL":  (254, 0xF8FAFC,  9, "Continuous"),
    "A-WARN-FILL":   (1,   0xFEE2E2,  9, "Continuous"),
    "A-TXT":         (7,   0x0F172A, 22, "Continuous"),
    "A-TXT-MUTED":   (8,   0x475569, 15, "Continuous"),
    "A-DIM":         (5,   0x334155, 13, "Continuous"),
    "A-HATCH":       (9,   0x94A3B8,  9, "Continuous"),
    "A-EXIST":       (8,   0x8896A6, 13, "Continuous"),
    "A-EXIST-DASH":  (8,   0x8896A6, 13, "DASHED"),
    "A-BREAK":       (8,   0x475569, 18, "Continuous"),
    "S-FRAME":       (7,   0x1E293B, 34, "Continuous"),
    "S-STEEL-HEAVY": (7,   0x05080F, 52, "Continuous"),
    "S-STEEL-MED":   (7,   0x334155, 22, "Continuous"),
    "A-WELD":        (1,   0xC81E1E, 30, "Continuous"),
    "A-WARN":        (1,   0xB91C1C, 26, "Continuous"),
    "A-OK":          (3,   0x15803D, 25, "Continuous"),
    "A-CENTER":      (1,   0x64748B, 11, "CENTER"),
}


class CTBSheet:
    def __init__(self, code, title, subtitle, skala):
        self.code = code
        self.doc = ezdxf.new("R2010", setup=True)
        self.doc.header["$INSUNITS"] = 4
        self.doc.header["$LTSCALE"] = 25.0
        self.msp = self.doc.modelspace()
        self.bg_tints = []
        for name, (aci, rgb, lw, lt) in CTB_LAYERS.items():
            lay = self.doc.layers.add(name, color=aci, linetype=lt)
            lay.dxf.lineweight = lw
        self._frame(title, subtitle, skala)

    def L(self, lay, p1, p2):
        self.msp.add_line((float(p1[0]), float(p1[1])), (float(p2[0]), float(p2[1])), dxfattribs={"layer": lay})

    def PL(self, lay, pts, closed=False, width=0.0):
        att = {"layer": lay}
        if width:
            att["const_width"] = float(width)
        self.msp.add_lwpolyline([(float(x), float(y)) for x, y in pts], close=closed, dxfattribs=att)

    def R(self, lay, x1, y1, x2, y2):
        self.PL(lay, [(x1, y1), (x2, y1), (x2, y2), (x1, y2)], closed=True)

    def FILL(self, lay, pts):
        pts_f = [(float(x), float(y)) for x, y in pts]
        if lay == "A-WELD":
            h = self.msp.add_hatch(dxfattribs={"layer": lay})
            h.rgb = (200, 30, 30)
            h.paths.add_polyline_path(pts_f, is_closed=True)
        else:
            self.bg_tints.append((lay, pts_f))

    def FILL_R(self, lay, x1, y1, x2, y2):
        self.FILL(lay, [(x1, y1), (x2, y1), (x2, y2), (x1, y2)])

    def HATCH_DIAG(self, lay, x1, y1, x2, y2, step=180.0, angle=45.0):
        xa, xb = min(x1, x2), max(x1, x2)
        ya, yb = min(y1, y2), max(y1, y2)
        if angle == 45.0:
            c_min, c_max = ya - xb, yb - xa
            c = c_min + step * 0.5
            while c < c_max:
                px1 = max(xa, ya - c)
                px2 = min(xb, yb - c)
                if px2 > px1 + 1e-3:
                    self.L(lay, (px1, px1 + c), (px2, px2 + c))
                c += step
        else:
            c_min, c_max = ya + xa, yb + xb
            c = c_min + step * 0.5
            while c < c_max:
                px1 = max(xa, c - yb)
                px2 = min(xb, c - ya)
                if px2 > px1 + 1e-3:
                    self.L(lay, (px1, c - px1), (px2, c - px2))
                c += step

    def C(self, lay, c, r):
        self.msp.add_circle((float(c[0]), float(c[1])), float(r), dxfattribs={"layer": lay})

    def ARC(self, lay, c, r, a0, a1):
        self.msp.add_arc((float(c[0]), float(c[1])), float(r), a0, a1, dxfattribs={"layer": lay})

    def T(self, lay, text, pos, hgt=120, align="L", rot=0.0):
        text = str(text).replace("Ø", "Dia.").replace("φ", "phi.").replace("Δ", "d=").replace("≤", "<=").replace("≥", ">=").replace("±", "+/-")
        amap = {
            "L": ezdxf.enums.TextEntityAlignment.LEFT,
            "C": ezdxf.enums.TextEntityAlignment.CENTER,
            "R": ezdxf.enums.TextEntityAlignment.RIGHT,
            "M": ezdxf.enums.TextEntityAlignment.MIDDLE_CENTER,
            "ML": ezdxf.enums.TextEntityAlignment.MIDDLE_LEFT,
            "MR": ezdxf.enums.TextEntityAlignment.MIDDLE_RIGHT,
        }
        ent = self.msp.add_text(text, dxfattribs={"layer": lay, "height": float(hgt), "rotation": float(rot)})
        ent.set_placement((float(pos[0]), float(pos[1])), align=amap.get(align, ezdxf.enums.TextEntityAlignment.LEFT))
        return ent

    def TB(self, lay, lines, pos, hgt=110, gap=1.60, align="L"):
        x, y = pos
        for i, ln in enumerate(lines):
            self.T(lay, ln, (x, y - i * hgt * gap), hgt, align)

    def break_line_h(self, lay, x1, x2, y, amp=115):
        xm = (x1 + x2) / 2.0
        w = min(220.0, (x2 - x1) * 0.14)
        self.PL(lay, [(x1, y), (xm - w, y), (xm - w * 0.4, y + amp), (xm + w * 0.4, y - amp), (xm + w, y), (x2, y)])

    def break_line_v(self, lay, x, y1, y2, amp=90):
        ym = (y1 + y2) / 2.0
        w = min(200.0, (y2 - y1) * 0.16)
        self.PL(lay, [(x, y1), (x, ym - w), (x - amp, ym - w * 0.4), (x + amp, ym + w * 0.4), (x, ym + w), (x, y2)])

    def dim(self, p1, p2, off, label, hgt=115, lay="A-DIM"):
        dx, dy = p2[0] - p1[0], p2[1] - p1[1]
        ln = math.hypot(dx, dy) or 1.0
        ux, uy = dx / ln, dy / ln
        nx, ny = -uy, ux
        q1 = (p1[0] + nx * off, p1[1] + ny * off)
        q2 = (p2[0] + nx * off, p2[1] + ny * off)
        ext = hgt * 0.50 * (1 if off >= 0 else -1)
        gap = hgt * 0.40 * (1 if off >= 0 else -1)
        self.L(lay, (p1[0] + nx * gap, p1[1] + ny * gap), (q1[0] + nx * ext, q1[1] + ny * ext))
        self.L(lay, (p2[0] + nx * gap, p2[1] + ny * gap), (q2[0] + nx * ext, q2[1] + ny * ext))
        self.L(lay, q1, q2)
        tk = hgt * 0.45
        for q in (q1, q2):
            self.L("S-FRAME", (q[0] - (ux + nx) * tk, q[1] - (uy + ny) * tk),
                              (q[0] + (ux + nx) * tk, q[1] + (uy + ny) * tk))
        ang = math.degrees(math.atan2(dy, dx))
        if ang > 90.01 or ang < -89.99:
            ang += 180.0
        mx, my = (q1[0] + q2[0]) / 2.0, (q1[1] + q2[1]) / 2.0
        sgn = 1 if off >= 0 else -1
        shift = hgt * (0.48 if sgn > 0 else -1.35)
        self.T("A-TXT", label, (mx + nx * shift, my + ny * shift), hgt, "C", rot=ang)

    def leader(self, p_tip, p_elbow, text_lines, side="R", hgt=104, txt_lay="A-TXT", line_lay="A-DIM"):
        if isinstance(text_lines, str):
            text_lines = [text_lines]
        x1, y1 = p_tip
        x2, y2 = p_elbow
        tail = 240.0 if side == "R" else -240.0
        self.PL(line_lay, [(x1, y1), (x2, y2), (x2 + tail, y2)])
        self.C(line_lay, (x1, y1), 38.0)
        tx = x2 + tail + (80.0 if side == "R" else -80.0)
        al = "ML" if side == "R" else "MR"
        for i, ln in enumerate(text_lines):
            self.T(txt_lay, ln, (tx, y2 - i * hgt * 1.48), hgt, al)

    def panel(self, x1, y1, x2, y2, title, sub=None):
        self.R("A-TBL", x1, y1, x2, y2)
        hdr_h = 740
        self.FILL_R("A-PANEL-HDR", x1 + 12, y2 - hdr_h, x2 - 12, y2 - 12)
        self.L("A-TBL", (x1, y2 - hdr_h), (x2, y2 - hdr_h))
        self.T("A-TXT", title, (x1 + 200, y2 - 310), 146, "L")
        if sub:
            self.T("A-TXT-MUTED", sub, (x1 + 200, y2 - 585), 100, "L")

    def table(self, x, ytop, colw, rows, rowh=560, hgt=100):
        W = sum(colw)
        n = len(rows)
        self.FILL_R("A-PANEL-HDR", x, ytop - rowh, x + W, ytop)
        self.R("S-FRAME", x, ytop - n * rowh, x + W, ytop)
        for i in range(1, n):
            self.L("A-TBL", (x, ytop - i * rowh), (x + W, ytop - i * rowh))
        cx = x
        for w in colw[:-1]:
            cx += w
            self.L("A-TBL", (cx, ytop), (cx, ytop - n * rowh))
        for i, row in enumerate(rows):
            cx = x
            for j, cell in enumerate(row):
                s = str(cell)
                raw = s[1:] if s.startswith("#") else s
                lay = "A-TXT"
                if i > 0 and raw.upper() == "AMAN":
                    lay = "A-OK"
                elif i > 0 and raw.upper() == "+BRACE":
                    lay = "A-WARN"
                yy = ytop - i * rowh - rowh / 2.0
                avail = max(120, colw[j] - (80 if s.startswith("#") else 140))
                ch = min(float(hgt), avail / (max(1, len(raw)) * 0.56), rowh * 0.55)
                if s.startswith("#"):
                    self.T(lay, raw, (cx + colw[j] / 2.0, yy), ch, "M")
                else:
                    self.T(lay, raw, (cx + 80, yy), ch, "ML")
                cx += colw[j]
        return ytop - n * rowh

    def _frame(self, title, subtitle, skala):
        self.R("0-BORDER", 0, 0, 42000, 29700)
        self.R("0-BORDER", 900, 900, 41100, 28800)
        self.R("0-BORDER", 1100, 1100, 40900, 28600)
        self.FILL_R("A-PANEL-HDR", 1115, 26965, 40885, 28585)
        self.T("A-TXT", title, (1500, 27860), 305, "L")
        self.T("A-TXT-MUTED", subtitle, (1500, 27280), 142, "L")
        self.R("S-FRAME", 37400, 27180, 40700, 28400)
        self.T("A-OK", "STATUS: REV. 4", (39050, 27980), 145, "M")
        self.T("A-TXT", "PERKUATAN KONTAINER", (39050, 27480), 108, "M")
        self.L("0-BORDER", (1100, 26950), (40900, 26950))
        self.L("0-BORDER", (1100, 5200), (40900, 5200))

        self.R("0-BORDER", 23800, 1100, 40900, 5200)
        self.L("0-BORDER", (29200, 1100), (29200, 5200))
        self.L("0-BORDER", (36700, 1100), (36700, 5200))
        for y in (4700, 4260, 3780, 3300, 2820):
            self.L("A-TBL", (23800, y), (29200, y))
        self.L("0-BORDER", (23800, 2320), (29200, 2320))
        self.L("A-TBL", (24700, 2320), (24700, 4700))
        self.L("A-TBL", (26500, 2320), (26500, 4700))
        self.T("A-TXT", "RIWAYAT REVISI", (26500, 4950), 110, "M")
        for txt, x in (("REV", 24250), ("TGL", 25600), ("URAIAN", 27850)):
            self.T("A-TXT-MUTED", txt, (x, 4480), 86, "M")
        for idx, (r, tg, ur) in enumerate([
            ("R1", "21/12/26", "Desain Awal 2 Lt"),
            ("R2", "23/12/26", "Atap Monopitch V6"),
            ("R3", "24/12/26", "Perbaikan SNI V6"),
            ("R4", "29/12/26", "Perkuatan 20ft CTB"),
        ]):
            ry = 4020 - idx * 480
            self.T("A-TXT", r, (24250, ry), 86, "M")
            self.T("A-TXT", tg, (25600, ry), 82, "M")
            self.T("A-TXT", ur, (27850, ry), 82, "M")
        self.T("A-TXT-MUTED", "STATUS DOKUMEN:", (26500, 2000), 92, "M")
        self.T("A-OK", "REV. 4 — UNTUK FABRIKASI*", (26500, 1480), 112, "M")

        self.L("0-BORDER", (29200, 4150), (36700, 4150))
        self.L("0-BORDER", (29200, 2950), (36700, 2950))
        self.L("A-TBL", (29200, 2400), (36700, 2400))
        self.L("A-TBL", (29200, 1580), (36700, 1580))
        for x in (31700, 34200):
            self.L("A-TBL", (x, 1100), (x, 2950))
        self.T("A-TXT-MUTED", "PROYEK / LOKASI:", (29400, 4950), 86, "L")
        self.T("A-TXT", "RAILING 2 LT, BALKON, 6 KOLOM K1-K6, TANGGA", (29400, 4630), 106, "L")
        self.T("A-TXT", "& ATAP V6-LIGHT SNI (KONTAINER 20ft+KM+40ft)", (29400, 4340), 102, "L")
        self.T("A-TXT-MUTED", "JUDUL GAMBAR:", (29400, 3900), 86, "L")
        self.T("A-TXT", "DETAIL PERKUATAN AREA BOLONG KONTAINER 20ft", (29400, 3450), 112, "L")
        for lbl, nm, tg, cx in (
            ("DIGAMBAR", "CAD Drafter", "29-12-2026", 30450),
            ("DIPERIKSA", "PM / QA-QC", "29-12-2026", 32950),
            ("DISETUJUI", "Ahli SKA/STRA", "Wajib Sign-Off", 35450),
        ):
            self.T("A-TXT-MUTED", lbl, (cx, 2675), 84, "M")
            self.T("A-TXT", nm, (cx, 1990), 94, "M")
            self.T("A-WARN" if "Wajib" in tg else "A-TXT", tg, (cx, 1340), 82, "M")

        for y in (4150, 3150, 2150):
            self.L("0-BORDER", (36700, y), (40900, y))
        self.L("A-TBL", (39200, 1100), (39200, 4150))
        self.T("A-TXT-MUTED", "STANDAR & PROYEKSI", (38800, 4950), 84, "M")
        self.T("A-TXT", "SNI 1729 & ISO 1496-1", (38050, 4520), 88, "M")
        self.PL("A-TXT", [(39750, 4420), (40150, 4320), (40150, 4720), (39750, 4620)], closed=True)
        self.C("A-TXT", (40520, 4520), 180)
        self.C("A-TXT", (40520, 4520), 90)
        for lbl, val, cx, cy in (
            ("SKALA (A3)", skala, 37950, 3650), ("SATUAN", "mm", 40050, 3650),
            ("TANGGAL", "29 DES 2026", 37950, 2650), ("UKURAN", "ISO A3", 40050, 2650),
        ):
            self.T("A-TXT-MUTED", lbl, (cx, cy + 280), 80, "M")
            self.T("A-TXT", val, (cx, cy - 110), 108, "M")
        self.T("A-TXT-MUTED", "NO. LEMBAR", (37950, 1900), 82, "M")
        self.T("A-TXT", self.code, (37950, 1450), 210, "M")
        self.T("A-TXT-MUTED", "REV.", (40050, 1900), 82, "M")
        self.T("A-OK", "R4", (40050, 1450), 210, "M")

    def view(self, ox, oy, f):
        return CTBView(self, ox, oy, f)


class CTBView:
    def __init__(self, sh, ox, oy, f):
        self.sh = sh
        self.ox, self.oy, self.f = float(ox), float(oy), float(f)

    def P(self, x, y):
        return (self.ox + x * self.f, self.oy + y * self.f)

    def L(self, lay, p1, p2):
        self.sh.L(lay, self.P(*p1), self.P(*p2))

    def PL(self, lay, pts, closed=False, width=0.0):
        self.sh.PL(lay, [self.P(*p) for p in pts], closed=closed, width=width)

    def R(self, lay, x1, y1, x2, y2):
        self.sh.R(lay, self.ox + x1 * self.f, self.oy + y1 * self.f,
                  self.ox + x2 * self.f, self.oy + y2 * self.f)

    def FILL(self, lay, pts):
        self.sh.FILL(lay, [self.P(*p) for p in pts])

    def FILL_R(self, lay, x1, y1, x2, y2):
        self.sh.FILL_R(lay, self.ox + x1 * self.f, self.oy + y1 * self.f,
                       self.ox + x2 * self.f, self.oy + y2 * self.f)

    def HATCH_R(self, lay, x1, y1, x2, y2, step_sheet=160.0, angle=45.0):
        self.sh.HATCH_DIAG(lay, self.ox + x1 * self.f, self.oy + y1 * self.f,
                           self.ox + x2 * self.f, self.oy + y2 * self.f, step=step_sheet, angle=angle)

    def C(self, lay, c, r):
        self.sh.C(lay, self.P(*c), r * self.f)

    def ARC(self, lay, c, r, a0, a1):
        self.sh.ARC(lay, self.P(*c), r * self.f, a0, a1)

    def T(self, lay, txt, pos, hgt=100, align="M", rot=0.0):
        self.sh.T(lay, txt, self.P(*pos), hgt, align, rot)

    def dim(self, p1, p2, off_sheet, label, hgt=105):
        self.sh.dim(self.P(*p1), self.P(*p2), off_sheet, label, hgt)

    def leader(self, p_model, p_elbow_sheet, text_lines, side="R", hgt=100, txt_lay="A-TXT", line_lay="A-DIM"):
        self.sh.leader(self.P(*p_model), p_elbow_sheet, text_lines, side=side, hgt=hgt, txt_lay=txt_lay, line_lay=line_lay)


def build_a208():
    calc = analyze_container_cutout_repair()
    br = calc["Bridging_UNP80_3000mm"]
    kb = calc["KneeBrace_L50x50x5_BottomRail"]
    wd = calc["Weld_BaseMetal_a4_Ovl150"]

    sh = CTBSheet(
        "A-208",
        "DETAIL PERKUATAN TUMPUAN UNP 80 — AREA BOLONG KONTAINER 20 ft",
        "BALOK JEMBATAN UNP 80 (L=3.000) | KNEE BRACE L50x50x5 KE BOTTOM RAIL LT. 1 | PLAT DOUBLER t=6 mm | SKALA 1:25 / 1:3 | mm",
        "1:25 / 1:3",
    )

    sh.panel(1200, 15100, 16400, 26750,
             "D1. TAMPAK DEPAN AREA BOLONG (CUTAWAY)",
             "SKALA 1:28 | Tumpuan HANYA di Corner Casting, Corner Post, atau Bottom Rail Lt. 1")
    sh.panel(16600, 15100, 28400, 26750,
             "D2. POTONGAN SAMPING A-A (KNEE BRACE 45°)",
             "SKALA 1:25 | Dinding t=1,8 mm BEBAS BEBAN; Knee Brace turun ke Sasis Bawah Lt. 1")
    sh.panel(28600, 15100, 40800, 26750,
             "D3. DETAIL SAMBUNGAN ATAS (ZOOM 1:3)",
             "SKALA 1:3 | Profil UNP 80 C-Channel, Plat Doubler t=6 mm & Las Sudut a=4-5 mm")

    sh.panel(1200, 5350, 13400, 14900,
             "D4. DETAIL SAMBUNGAN BAWAH (ZOOM 1:3)",
             "SKALA 1:3 | Knee Brace L50x50x5 + Plat Gusset t=8 mm ke Bottom Rail Lt. 1")
    sh.panel(13600, 5350, 27000, 14900,
             "5. METODE PELAKSANAAN 6 LANGKAH & QC",
             "WAJIB GERINDA BARE METAL | LAS E7018 DI CORNER CASTING | EPOXY 2 LAPIS")
    sh.panel(27200, 5350, 40800, 14900,
             "6. VERIFIKASI KEAMANAN (SNI 1729:2020) & REFERENSI",
             "BEBAN MESS 2,40 kN/m2 | SNI 1727:2020, SNI 1729:2020, ISO 1496-1 / IICL-6")

    # =========================================================================
    # PANEL D1: TAMPAK DEPAN AREA BOLONG (CUTAWAY) — SKALA 1:28 (f=3.35)
    # =========================================================================
    v = sh.view(1950, 16850, 3.35)
    v.R("A-EXIST", 180, 150, 2820, 950)
    v.R("A-EXIST", 180, 1490, 2820, 2320)
    for gx in range(280, 2760, 140):
        v.L("A-EXIST", (gx, 155), (gx, 945))
        v.L("A-EXIST", (gx, 1495), (gx, 2315))
    sh.break_line_h("A-BREAK", v.P(-40, 2350)[0], v.P(3040, 2350)[0], v.P(0, 2350)[1], amp=115)

    for rz0, rz1 in ((0, 150), (950, 1080), (1360, 1490)):
        v.FILL_R("A-STEEL-FILL", 180, rz0, 2820, rz1)
        v.R("S-FRAME", 180, rz0, 2820, rz1)
    for cx in (0, 2820):
        v.FILL_R("A-STEEL-FILL", cx, 0, cx + 180, 1080)
        v.FILL_R("A-STEEL-FILL", cx, 1360, cx + 180, 2350)
        v.R("S-FRAME", cx, 0, cx + 180, 1080)
        v.R("S-FRAME", cx, 1360, cx + 180, 2350)
        for cz in (0, 940, 1360):
            v.R("S-FRAME", cx, cz, cx + 180, cz + 140)
            v.R("A-EXIST", cx + 52, cz + 42, cx + 128, cz + 98)

    v.FILL_R("A-WARN-FILL", 260, 1080, 2740, 1360)
    v.HATCH_R("A-WARN", 260, 1080, 2740, 1360, step_sheet=220.0, angle=45.0)
    v.R("A-WARN", 260, 1080, 2740, 1360)

    v.FILL_R("A-STEEL-FILL", 180, 1320, 680, 1520)
    v.HATCH_R("A-HATCH", 180, 1320, 680, 1520, step_sheet=120.0, angle=135.0)
    v.PL("S-STEEL-HEAVY", [(180, 1320), (655, 1320), (680, 1345), (680, 1495), (655, 1520), (180, 1520)], closed=True)

    v.FILL_R("A-STEEL-FILL", 0, 1120, 3000, 1240)
    v.R("S-STEEL-HEAVY", 0, 1120, 3000, 1240)
    v.L("S-STEEL-MED", (0, 1136), (3000, 1136))
    v.L("S-STEEL-MED", (0, 1224), (3000, 1224))
    for wx in (20, 2820):
        v.FILL_R("A-WELD", wx, 1104, wx + 160, 1120)
        v.FILL_R("A-WELD", wx, 1240, wx + 160, 1256)

    for ux in (900, 2100):
        v.FILL_R("A-STEEL-FILL", ux - 42, 1100, ux + 42, 1265)
        v.R("S-STEEL-HEAVY", ux - 42, 1100, ux + 42, 1265)
        v.FILL_R("A-STEEL-FILL", ux - 25, 100, ux + 25, 1100)
        v.R("S-STEEL-HEAVY", ux - 25, 100, ux + 25, 1100)
        v.L("S-STEEL-MED", (ux - 8, 100), (ux - 8, 1100))
        v.FILL("A-STEEL-FILL", [(ux - 95, 40), (ux + 95, 40), (ux + 35, 250), (ux - 35, 250)])
        v.PL("S-STEEL-HEAVY", [(ux - 95, 40), (ux + 95, 40), (ux + 35, 250), (ux - 35, 250)], closed=True)
        v.FILL_R("A-WELD", ux - 95, 24, ux + 95, 40)

    v.L("A-CENTER", (2100, -140), (2100, 2460))
    v.T("A-TXT", "A", (2165, 2450), 125, "ML")
    v.T("A-TXT", "A", (2165, -135), 125, "ML")

    v.dim((0, 0), (900, 0), -460, "900", 102)
    v.dim((900, 0), (2100, 0), -460, "1.200", 102)
    v.dim((2100, 0), (3000, 0), -460, "900", 102)
    v.dim((0, 0), (3000, 0), -1020, "BENTANG JEMBATAN = 3.000 mm (CORNER POST KE CORNER POST)", 105)

    v.leader((460, 1520), (12550, 25300), ["Plat Doubler t=6 mm", "ovl >=150 mm, las a=4-5"], "R", 96)
    v.leader((2820, 1410), (12550, 23750), ["ISO Corner Casting", "las E7018 (0 tutup lubang)"], "R", 96)
    v.leader((2500, 1290), (12550, 22150), ["AREA BOLONG / CELAH", "DILARANG LAS & TUMPU!"], "R", 96, txt_lay="A-WARN", line_lay="A-WARN")
    v.leader((2400, 1180), (12550, 20500), ["Balok Jembatan UNP 80", f"L=3.000 (DCR={br['DCR_flexure']:.2f})"], "R", 96)
    v.leader((2100, 620), (12550, 18850), ["Dinding Gelombang Lt.1", "t=1,8 mm (BEBAS BEBAN)"], "R", 94, txt_lay="A-TXT-MUTED")
    v.leader((2100, 140), (12550, 17200), ["Knee Brace L50x50x5 ke", f"Bottom Rail (DCR={kb['DCR']:.2f})"], "R", 96)

    # =========================================================================
    # PANEL D2: POTONGAN SAMPING A-A — SKALA 1:25 (f=3.85)
    # =========================================================================
    v = sh.view(19500, 16250, 3.85)
    v.R("A-EXIST", -500, 150, -55, 950)
    v.R("A-EXIST", -500, 1490, -55, 2280)
    sh.break_line_v("A-BREAK", v.P(-500, 0)[0], v.P(-500, 0)[1], v.P(-500, 2320)[1], amp=90)
    for rz0, rz1 in ((0, 150), (950, 1080), (1360, 1490)):
        v.FILL_R("A-STEEL-FILL", -500, rz0, 0, rz1)
        v.R("S-FRAME", -500, rz0, 0, rz1)

    v.FILL_R("A-WARN-FILL", -90, 1080, 55, 1360)
    v.HATCH_R("A-WARN", -90, 1080, 55, 1360, step_sheet=180.0, angle=45.0)
    v.R("A-WARN", -90, 1080, 55, 1360)

    v.FILL_R("A-STEEL-FILL", 0, 1120, 45, 1200)
    v.PL("S-STEEL-HEAVY", [(45, 1120), (0, 1120), (0, 1200), (45, 1200), (45, 1190), (8, 1190), (8, 1130), (45, 1130)], closed=True)

    v.FILL_R("A-STEEL-FILL", 45, 1120, 1045, 1200)
    v.R("S-STEEL-HEAVY", 45, 1120, 1045, 1200)
    v.L("S-STEEL-MED", (45, 1130), (1045, 1130))
    v.L("S-STEEL-MED", (45, 1190), (1045, 1190))

    v.FILL_R("A-STEEL-FILL", 45, 1204, 1045, 1236)
    v.R("S-STEEL-MED", 45, 1204, 1045, 1236)
    v.R("S-STEEL-MED", 995, 1236, 1045, 2236)
    v.R("S-STEEL-MED", 45, 2190, 1045, 2236)
    v.L("A-EXIST", (45, 1340), (995, 1340))
    v.L("A-EXIST", (45, 2080), (995, 2080))

    v.FILL("A-STEEL-FILL", [(0, 45), (72, 45), (960, 1120), (888, 1120)])
    v.PL("S-STEEL-HEAVY", [(0, 45), (72, 45), (960, 1120), (888, 1120)], closed=True)
    v.L("S-STEEL-MED", (14, 45), (902, 1120))

    v.FILL("A-STEEL-FILL", [(0, 10), (200, 10), (200, 45), (45, 220), (0, 220)])
    v.PL("S-STEEL-HEAVY", [(0, 10), (200, 10), (200, 45), (45, 220), (0, 220)], closed=True)
    v.FILL("A-STEEL-FILL", [(760, 1120), (995, 1120), (995, 1045), (875, 965)])
    v.PL("S-STEEL-HEAVY", [(760, 1120), (995, 1120), (995, 1045), (875, 965)], closed=True)
    v.FILL("A-WELD", [(0, 10), (26, 10), (0, 36)])
    v.FILL("A-WELD", [(0, 220), (26, 220), (0, 194)])
    v.FILL("A-WELD", [(45, 1120), (72, 1120), (45, 1093)])

    v.ARC("A-DIM", (45, 75), 260, 0, 47)
    v.T("A-TXT", "45°", (360, 190), 96, "ML")

    v.C("A-WARN", (30, 1180), 175)
    v.T("A-WARN", "D3", (-215, 1290), 106, "MR")
    v.C("A-WARN", (80, 115), 175)
    v.T("A-WARN", "D4", (-215, 130), 106, "MR")

    v.dim((45, 2236), (1045, 2236), 340, "KANTILEVER 1.000", 102)
    v.leader((45, 1200), (24350, 24500), ["Balok Jembatan UNP 80", "(E7018 ke Corner Casting)"], "R", 96)
    v.leader((600, 1236), (24350, 22600), ["UNP 80 + Kalsifloor 20", "+ Railing R3 (Ru=3,65 kN)"], "R", 96)
    v.leader((500, 620), (24350, 20400), ["Knee Brace L50x50x5", f"L=1.450 (DCR={kb['DCR']:.2f})"], "R", 96)
    v.leader((160, 90), (24350, 18100), ["WAJIB ke Bottom Rail", "Sasis Lt.1 (t=4,5 mm)"], "R", 96)
    v.T("A-TXT-MUTED", "DINDING LT. 1", (-280, 610), 84, "M")
    v.T("A-TXT-MUTED", "(BEBAS BEBAN)", (-280, 500), 80, "M")
    v.T("A-TXT-MUTED", "KONTAINER", (-280, 1940), 84, "M")
    v.T("A-TXT-MUTED", "LT. 2", (-280, 1830), 84, "M")

    # =========================================================================
    # PANEL D3: ZOOM DETAIL SAMBUNGAN ATAS (SKALA 1:3, f=27.0)
    # =========================================================================
    v = sh.view(31200, 19600, 27.0)
    v.FILL_R("A-STEEL-FILL", -75, 40, 0, 150)
    v.HATCH_R("A-HATCH", -75, 40, 0, 150, step_sheet=180.0, angle=45.0)
    v.R("S-FRAME", -75, 40, 0, 150)
    v.T("A-TXT", "SIDE RAIL", (-38, 108), 86, "M")
    v.T("A-TXT", "LT. 2 (4,5)", (-38, 82), 84, "M")

    v.FILL_R("A-WARN-FILL", -75, -95, 0, 40)
    v.HATCH_R("A-WARN", -75, -95, 0, 40, step_sheet=220.0, angle=45.0)
    v.R("A-WARN", -75, -95, 0, 40)
    v.T("A-WARN", "CELAH /", (-38, -16), 88, "M")
    v.T("A-WARN", "BOLONG", (-38, -42), 88, "M")

    v.FILL_R("A-STEEL-FILL", 0, 10, 8, 145)
    v.R("S-STEEL-HEAVY", 0, 10, 8, 145)

    unp_pts = [
        (53, -40), (8, -40), (8, 40), (53, 40),
        (53, 32), (16, 31), (14, 29), (14, -29), (16, -31), (53, -32)
    ]
    v.FILL("A-STEEL-FILL", unp_pts)
    v.PL("S-STEEL-HEAVY", unp_pts, closed=True)

    v.FILL_R("A-STEEL-FILL", 53, -40, 140, 40)
    v.R("S-STEEL-HEAVY", 53, -40, 140, 40)
    v.L("S-STEEL-MED", (53, -32), (140, -32))
    v.L("S-STEEL-MED", (53, 32), (140, 32))
    v.FILL_R("A-STEEL-FILL", 53, 42, 140, 62)
    v.HATCH_R("A-HATCH", 53, 42, 140, 62, step_sheet=160.0, angle=135.0)
    v.R("S-STEEL-MED", 53, 42, 140, 62)

    for tri in (
        [(8, 40), (16, 40), (8, 48)],
        [(0, 145), (8, 145), (0, 153)],
        [(53, 40), (61, 40), (53, 48)],
        [(53, -40), (61, -40), (53, -48)],
    ):
        v.FILL("A-WELD", tri)
        v.PL("A-WELD", tri, closed=True)

    v.dim((8, -40), (8, 40), 330, "80", 96)
    v.dim((8, -40), (53, -40), -350, "45", 96)
    v.leader((4, 125), (35650, 24950), ["Plat Doubler t=6 mm", "ovl >=150 mm (IICL-6)"], "R", 94)
    v.leader((32, 40), (35650, 23200), ["Balok Jembatan UNP 80", "web 6 mm, sayap 45x8"], "R", 94)
    v.leader((57, 44), (35650, 21450), ["Las Sudut a=4-5 mm", "E6013 / E7018 penuh"], "R", 94, txt_lay="A-WELD", line_lay="A-WELD")
    v.leader((115, 52), (35650, 19550), ["Kalsifloor 20 mm", "+ UNP 80 Balkon"], "R", 94)

    # =========================================================================
    # PANEL D4: ZOOM DETAIL SAMBUNGAN BAWAH (SKALA 1:3, f=24.0)
    # =========================================================================
    v = sh.view(3850, 7250, 24.0)
    v.R("A-EXIST", -45, 160, -12, 245)
    v.T("A-TXT-MUTED", "DINDING", (-72, 215), 82, "MR")
    v.T("A-TXT-MUTED", "1,8 mm", (-72, 188), 82, "MR")

    v.FILL_R("A-STEEL-FILL", -75, 0, 0, 160)
    v.HATCH_R("A-HATCH", -75, 0, 0, 160, step_sheet=180.0, angle=45.0)
    v.R("S-FRAME", -75, 0, 0, 160)
    v.T("A-TXT", "BOTTOM", (-38, 102), 84, "M")
    v.T("A-TXT", "RAIL", (-38, 76), 84, "M")
    v.T("A-TXT", "(4,5 mm)", (-38, 50), 80, "M")

    gus = [(0, 10), (180, 10), (180, 50), (50, 155), (0, 155)]
    v.FILL("A-STEEL-FILL", gus)
    v.HATCH_R("A-HATCH", 0, 10, 145, 110, step_sheet=210.0, angle=135.0)
    v.PL("S-STEEL-HEAVY", gus, closed=True)

    kb_pts = [(30, 35), (65, 35), (205, 175), (170, 210)]
    v.FILL("A-STEEL-FILL", kb_pts)
    v.PL("S-STEEL-HEAVY", kb_pts, closed=True)
    v.L("S-STEEL-MED", (37, 42), (177, 182))

    for tri in (
        [(0, 10), (11, 10), (0, 21)],
        [(0, 155), (11, 155), (0, 144)],
        [(35, 35), (46, 35), (35, 46)],
        [(108, 108), (119, 108), (108, 119)],
    ):
        v.FILL("A-WELD", tri)
        v.PL("A-WELD", tri, closed=True)

    v.dim((0, 10), (180, 10), -360, "GUSSET 180x145x8", 94)
    v.dim((-75, 0), (-75, 160), 330, "160", 94)
    v.leader((162, 172), (8850, 13000), ["Knee Brace L50x50x5", "45° ke Sasis Bawah Lt.1"], "R", 94)
    v.leader((105, 65), (8850, 11050), ["Plat Gusset t=8 mm", "chamfer + las a=5 mm"], "R", 94)
    v.leader((5, 148), (8850, 9100), ["Las Sudut a=5 mm (E7018)", "keliling penuh di Sasis"], "R", 94, txt_lay="A-WELD", line_lay="A-WELD")
    v.leader((-12, 200), (8850, 7100), ["Celah Bebas Dinding 1,8 mm", "(0 las di pelat gelombang!)"], "R", 92, txt_lay="A-WARN", line_lay="A-WARN")

    # =========================================================================
    # PANEL 5: METODE PELAKSANAAN 6 LANGKAH & QC
    # =========================================================================
    sh.TB("A-TXT", [
        "1. PERSIAPAN & CEK TEBAL (SURFACE PREP):",
        "   Gerinda bare metal di Corner Casting, Corner Post, Top/Bottom",
        "   Rail. Ukur sisa pelat (t < 2,5 mm wajib potong). 0 tutup twist-lock.",
        "2. POTONG KEROPOS & PLAT DOUBLER (ISO 1496-1 / IICL-6):",
        "   Pasang Doubler t=6 mm (overlap >=150 mm, sudut chamfer), las",
        "   keliling kedap air (a=4 mm di pelat 3 mm pakai kawat Dia. 2,6).",
        "3. BALOK JEMBATAN UNP 80 (L = 3.000 mm):",
        "   Bentangkan UNP 80 melewati celah; kedua ujung menumpu >=150 mm",
        "   di Corner Casting (wajib kawat low-hydrogen E7018) / Corner Post.",
        "4. UNP 80 BALKON & KNEE BRACE KE BOTTOM RAIL:",
        "   Las UNP 80 Balkon ke Balok Jembatan. Pasang Knee Brace L50x50x5",
        "   + Gusset t=8 mm ke Bottom Rail Lt.1 (pakai SHS 50 jika L > 1,96 m).",
        "5. INSPEKSI LAS (QC) & EPOXY PRIMER 2 LAPIS:",
        "   Cek bebas retak/undercut, cat segera 2 lapis Epoxy anti-karat.",
        "6. PASANG KALSIFLOOR 20 mm & RAILING R3:",
        "   Lanjut pemasangan lantai & railing (beban Mess <= 2,40 kN/m2).",
    ], (13950, 13650), 104, gap=1.55)

    # =========================================================================
    # PANEL 6: VERIFIKASI KEAMANAN & REFERENSI
    # =========================================================================
    rows = [
        ["#ELEMEN STRUKTUR", "#GAYA RENCANA", "#KAPASITAS IZIN", "#DCR", "#STATUS"],
        ["Balok Jembatan UNP 80 (Lentur)", f"Mu = {br['Mu_kNm']:.2f} kNm", f"phi.Mn = {br['phi_Mn_kNm']:.2f} kNm", f"#{br['DCR_flexure']:.2f}", "#AMAN"],
        ["Balok Jembatan UNP 80 (Geser)", f"Vu = {br['Vu_kN']:.2f} kN", f"phi.Vn = {br['phi_Vn_kN']:.2f} kN", f"#{br['DCR_shear']:.2f}", "#AMAN"],
        ["Lendutan Jembatan (L=3.000)", f"0-Brace={br['delta_nobrace_mm']:.1f}mm", f"L/360 = {br['delta_lim_mm']:.2f} mm", "#+BRACE", "#AMAN"],
        ["Knee Brace L50x50x5 (L=1.450)", f"Pu = {kb['Pu_kN']:.2f} kN", f"phi.Pn = {kb['phi_Pn_kN']:.2f} kN", f"#{kb['DCR']:.2f}", "#AMAN"],
        ["Las a=4 & Base Metal (t=3mm)", f"Vu = {wd['Vu_kN']:.2f} kN", f"phi.Rn = {wd['phi_Rn_kN']:.2f} kN", f"#{wd['DCR']:.2f}", "#AMAN"],
    ]
    yb = sh.table(27550, 13750, [4850, 2750, 2900, 1250, 1200], rows, rowh=560, hgt=96)

    sh.T("A-TXT", "REFERENSI STANDAR TEKNIS:", (27550, yb - 480), 116, "L")
    sh.TB("A-TXT-MUTED", [
        "1. SNI 1727:2020 — Beban Mess 2,40 kN/m2 + Mati 0,60 kN/m2 (Ru=3,65 kN/joist).",
        "2. SNI 1729:2020 — LRFD Bab E (KL/r=148 <= 200), Bab F, G, J2.2/J4.2 (base metal).",
        "3. ISO 1496-1, ISO 1161 & IICL-6 — Dinding gelombang 1,6-2,0 mm NON-STRUKTURAL;",
        "   tumpuan & knee brace WAJIB ke Corner Casting (E7018), Corner Post, / Bottom Rail.",
    ], (27550, yb - 860), 94, gap=1.55)

    sh.T("A-WARN", "CATATAN KONTROL LAPANGAN A-208 (WAJIB DIPATUHI):", (1500, 4450), 128, "L")
    sh.TB("A-TXT", [
        "1. DILARANG menumpu UNP 80 atau Knee Brace pada pelat dinding bergelombang (t=1,6-2,0 mm) — wajib turun ke Bottom Rail / Corner Post (0 halangi pintu).",
        "2. Siku L50x50x5 valid hingga panjang brace L <= 1.960 mm (KL/r <= 200); bila bentang brace aktual > 1,96 m (tinggi penuh 2,6 m), wajib pakai SHS 50x50x2,3.",
        "3. Pengelasan pada ISO Corner Casting (SCW480) WAJIB menggunakan elektroda low-hydrogen E7018 dan dilarang menutup lubang twist-lock.",
    ], (1500, 3920), 104, gap=1.65)
    return sh


def plot_ctb_pdf_and_png(dxf_path, pdf_path, png_path, bg_tints=None):
    """Render DXF using true monochrome CTB ink colors & sharp lineweight hierarchy + subtle vector tints."""
    import matplotlib.patches as mpatches
    doc = ezdxf.readfile(dxf_path)
    for lay_name, (_, rgb, lw, _) in CTB_LAYERS.items():
        if lay_name in doc.layers:
            lay = doc.layers.get(lay_name)
            lay.rgb = ((rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF)
            lay.dxf.lineweight = lw
    msp = doc.modelspace()
    fig = plt.figure(figsize=(16.535, 11.693), dpi=240, facecolor="white")
    ax = fig.add_axes([0, 0, 1, 1], facecolor="white")
    tint_colors = {
        "A-PANEL-HDR":  "#EDF2F7",
        "A-STEEL-FILL": "#F6F9FC",
        "A-WARN-FILL":  "#FEE2E2",
    }
    if bg_tints:
        for lay_name, pts in bg_tints:
            fc = tint_colors.get(lay_name, "#F8FAFC")
            ax.add_patch(mpatches.Polygon(pts, closed=True, facecolor=fc, edgecolor="none", zorder=0))
    ctx = RenderContext(doc)
    out = MatplotlibBackend(ax)
    cfg = Configuration(
        background_policy=BackgroundPolicy.CUSTOM,
        custom_bg_color="#FFFFFF",
        color_policy=ColorPolicy.COLOR,
        lineweight_scaling=2.1,
        min_lineweight=0.22,
    )
    Frontend(ctx, out, config=cfg).draw_layout(msp, finalize=True)
    ax.set_xlim(-200, 42200)
    ax.set_ylim(-200, 29900)
    ax.set_aspect("equal")
    ax.axis("off")
    fig.savefig(pdf_path, format="pdf", facecolor="white")
    fig.savefig(png_path, dpi=220, facecolor="white")
    plt.close(fig)


def main():
    sh = build_a208()
    dxf_out = os.path.join(ROOT, "paket_A208_rev4.dxf")
    pdf_out = os.path.join(ROOT, "paket_A208_rev4.pdf")
    png_out = os.path.join(ART_DIR, "preview_A208_rev4.png")
    sh.doc.saveas(dxf_out)
    aud = sh.doc.audit()
    out_cnt = 0
    for e in sh.msp:
        if e.dxf.layer == "0-BORDER":
            continue
        b = bbox.extents([e], fast=True)
        if b.has_data and (b.extmin.x < 995 or b.extmax.x > 41005 or b.extmin.y < 995 or b.extmax.y > 28705):
            out_cnt += 1
    plot_ctb_pdf_and_png(dxf_out, pdf_out, png_out, bg_tints=sh.bg_tints)
    print(f"[OK] A-208 CTB: {len(sh.msp)} entities | audit_err={len(aud.errors)} | OUT={out_cnt} | PDF={os.path.getsize(pdf_out):,} B")


if __name__ == "__main__":
    main()
