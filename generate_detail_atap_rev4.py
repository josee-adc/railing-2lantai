#!/usr/bin/env python3
"""
PAKET GAMBAR DETAIL ATAP V6-LIGHT SNI (REV. 4 / R4) — LEMBAR A-301 s/d A-308 (ISO A3)
==============================================================================
Melengkapi lembar ringkas A-206 dengan gambar kerja atap sedetail mungkin:
  A-301  Denah Rangka Atap (Bidang Atas & Bidang Bawah) + Grid & Jarak KK-1..KK-8
  A-302  Denah Penutup Spandek 24 Lembar, Talang & Pipa + Potongan A-A Bangunan
  A-303  Kuda-Kuda Tipe A (KK-1..KK-5) & Tipe B (KK-6..KK-8) + Daftar Potong (Cutting List)
  A-304  Detail Sambungan I  : Tumpuan Saddle, Balok KM, Kepala K1/K3, Sambungan Chord, Buhul
  A-305  Detail Sambungan II : Gording-Cleat, Ikatan Angin Ø12+Turnbuckle, Sagrod, Fly-Brace, Uplift
  A-306  Detail Penutup Atap : Spandek+Foil+SDS, Talang, Tepi Tinggi, Tepi Samping, Outlet Pipa
  A-307  Metode Pemasangan 12 Langkah + Toleransi + K3
  A-308  Daftar Material Atap (MTO Rev.4 TIDAK DIUBAH) + Rujukan Detail + Item Konfirmasi Lapangan

Seluruh angka geometri diambil dari model 3D Rev.4 (build_3d_final_v6_rev4.lsp) dan
BOQ_MTO_Atap_Monopitch_Rev4.csv (dibaca saja — TIDAK diubah).
Satuan gambar: mm. Lembar A3 = 42000 x 29700 unit (1 unit = 0,01 mm kertas).
Faktor skala tampilan: f = 100 / skala  (1:100 -> f=1, 1:20 -> f=5, 1:10 -> f=10, 1:5 -> f=20).
"""

import math
import os
import shutil
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.backends.backend_pdf import PdfPages
import ezdxf
from ezdxf.enums import TextEntityAlignment
from ezdxf.addons.drawing import RenderContext, Frontend
from ezdxf.addons.drawing.matplotlib import MatplotlibBackend
from ezdxf.addons.drawing.config import Configuration, BackgroundPolicy

ROOT = "/home/antigravity/josee-adc/railing-2lantai"
ART_DIR = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/0c724424-7860-4869-a5bb-db518062c7bf"

# =============================================================================
# 0. GEOMETRI ATAP REV. 4 (SUMBER: build_3d_final_v6_rev4.lsp)
# =============================================================================
SLOPE = 0.1405408                      # tan(8,0°)
ANG = math.degrees(math.atan(SLOPE))   # 8,0°
COS = math.cos(math.atan(SLOPE))
EL_BC = 7400                           # elevasi sisi bawah bottom chord (+7,40 m dari muka tanah)
EL_CTOP = 7200                         # elevasi atap kontainer Lt.2 / dinding KM (+7,20 m)
EL_F1, EL_F2 = 2000, 4600              # lantai kontainer Lt.1 / Lt.2


def h(x):
    """Tinggi sisi atas top chord di atas sisi bawah bottom chord pada posisi X (mm dari as K1/K3)."""
    return 380.0 + SLOPE * x


NODES_A = [2000, 3250, 4500, 5750, 7000, 8200, 9400, 10000]   # KK-1..KK-5 (zona 40 ft, L=8.000)
NODES_B = [500] + NODES_A                                     # KK-6..KK-8 (zona 20 ft, L=9.500)
SUP60 = (7000, 9400)                                          # vertikal SHS 60 (tiang tumpuan)
KK = [("KK-1", 0, "A"), ("KK-2", 2400, "A"), ("KK-3", 4800, "A"), ("KK-4", 7200, "A"),
      ("KK-5", 9600, "A"), ("KK-6", 12000, "B"), ("KK-7", 14250, "B"), ("KK-8", 16500, "B")]
GORDING_X = [500, 2000, 3250, 4500, 5750, 7000, 8200, 9400, 10000]
BRACE_BAYS = [(0, 2400, "BAY 1"), (9600, 12000, "BAY 5"), (14250, 16500, "BAY 7")]
SAGROD_Y = [1200, 3600, 6000, 8400, 10800, 13125, 15375]
SPLICE_X = 4500                                               # sambungan chord (momen kecil)


def member_list(nodes):
    """Daftar batang 1 unit kuda-kuda: (kode, profil, panjang potong mm, jumlah)."""
    x0, x1 = nodes[0], nodes[-1]
    out = []
    out.append(("BC-1", "SHS 60x60x2,3", SPLICE_X - x0, 1))
    out.append(("BC-2", "SHS 60x60x2,3", x1 - SPLICE_X, 1))
    out.append(("TC-1", "SHS 60x60x2,3", (SPLICE_X - x0) / COS, 1))
    out.append(("TC-2", "SHS 60x60x2,3", (x1 - SPLICE_X) / COS, 1))
    for i, x in enumerate(nodes, 1):
        prof = "SHS 60x60x2,3" if x in SUP60 else "SHS 40x40x2,3"
        out.append((f"V{i}", prof, h(x) - 120.0, 1))
    for i, (xa, xb) in enumerate(zip(nodes[:-1], nodes[1:]), 1):
        wa = 30 if xa in SUP60 else 20
        wb = 30 if xb in SUP60 else 20
        dx = (xb - wb) - (xa + wa)
        dz = (h(xa) - 60.0) - 60.0
        out.append((f"D{i}", "SHS 40x40x2,3", math.hypot(dx, dz), 1))
    return out


def r5(v):
    return int(round(v / 5.0) * 5)


def fmt(v):
    return f"{int(round(v)):,}".replace(",", ".")


# =============================================================================
# 1. LEMBAR ISO A3 + ETIKET GAMBAR (SAMA DENGAN A-201..A-207 REV. 4)
# =============================================================================
LAYERS = {
    "0-BORDER": 7, "A-TXT": 7, "A-TBL": 7, "A-DIM": 5, "A-NOTE": 1, "A-REV": 94,
    "S-TRUSS": 5, "S-WEB": 150, "S-PURLIN": 94, "S-BRACE": 1, "S-SAGROD": 130,
    "S-KOPPEL": 6, "S-FLY": 96, "S-WF": 30, "S-PLATE": 250, "S-BOLT": 1, "S-WELD": 1,
    "S-PIPE": 6, "A-SHEET": 8, "A-FOIL": 40, "A-GUTTER": 140, "A-EXIST": 252,
    "A-KM": 42, "A-CONC": 252, "A-HATCH": 8, "A-CENTER": 1, "A-TEMP": 30,
}


class Sheet:
    def __init__(self, code, title, subtitle, skala):
        self.code = code
        self.doc = ezdxf.new("R2010", setup=True)
        self.doc.header["$INSUNITS"] = 4
        self.doc.header["$LTSCALE"] = 30.0
        self.msp = self.doc.modelspace()
        for n, c in LAYERS.items():
            lt = "DASHED" if n in ("A-EXIST", "A-TEMP") else ("CENTER" if n == "A-CENTER" else "Continuous")
            self.doc.layers.add(n, color=c, linetype=lt)
        self._frame(title, subtitle, skala)

    # ---------------- primitif ----------------
    def L(self, lay, p1, p2):
        self.msp.add_line((float(p1[0]), float(p1[1])), (float(p2[0]), float(p2[1])), dxfattribs={"layer": lay})

    def PL(self, lay, pts, closed=False, width=0.0):
        att = {"layer": lay}
        if width:
            att["const_width"] = float(width)
        self.msp.add_lwpolyline([(float(x), float(y)) for x, y in pts], close=closed, dxfattribs=att)

    def R(self, lay, x1, y1, x2, y2):
        self.PL(lay, [(x1, y1), (x2, y1), (x2, y2), (x1, y2)], closed=True)

    def C(self, lay, c, r):
        self.msp.add_circle((float(c[0]), float(c[1])), float(r), dxfattribs={"layer": lay})

    def ARC(self, lay, c, r, a0, a1):
        self.msp.add_arc((float(c[0]), float(c[1])), float(r), a0, a1, dxfattribs={"layer": lay})

    def H(self, lay, pts, color=None):
        hatch = self.msp.add_hatch(color=color if color is not None else LAYERS.get(lay, 8), dxfattribs={"layer": lay})
        hatch.paths.add_polyline_path([(float(x), float(y)) for x, y in pts], is_closed=True)

    def T(self, lay, txt, p, hgt, align="L", rot=0.0):
        amap = {"L": TextEntityAlignment.LEFT, "C": TextEntityAlignment.CENTER, "R": TextEntityAlignment.RIGHT,
                "M": TextEntityAlignment.MIDDLE, "ML": TextEntityAlignment.MIDDLE_LEFT,
                "MR": TextEntityAlignment.MIDDLE_RIGHT, "TL": TextEntityAlignment.TOP_LEFT,
                "TC": TextEntityAlignment.TOP_CENTER}
        txt_clean = str(txt).replace("Ø", "Dia.")
        t = self.msp.add_text(txt_clean, height=float(hgt), rotation=float(rot), dxfattribs={"layer": lay, "style": "LiberationSans"})
        t.set_placement((float(p[0]), float(p[1])), align=amap.get(align, TextEntityAlignment.LEFT))

    def TB(self, lay, lines, p, hgt, gap=1.55):
        """Blok teks multi-baris rata kiri (baris pertama di atas)."""
        x, y = p
        for i, ln in enumerate(lines):
            if isinstance(ln, tuple):
                self.T(ln[0], ln[1], (x, y - i * hgt * gap), hgt, "L")
            else:
                self.T(lay, ln, (x, y - i * hgt * gap), hgt, "L")

    def leader(self, lay, pts, txt, hgt=110, side="R", tlay=None):
        """Garis penunjuk material: pts[0] = ujung panah di objek, pts[-1] = siku teks."""
        self.PL(lay, pts)
        x0, y0 = pts[0]
        x1, y1 = pts[1]
        a = math.atan2(y1 - y0, x1 - x0)
        s = hgt * 0.55
        self.H(lay, [(x0, y0), (x0 + s * math.cos(a + 0.35), y0 + s * math.sin(a + 0.35)),
                     (x0 + s * math.cos(a - 0.35), y0 + s * math.sin(a - 0.35))])
        xe, ye = pts[-1]
        lines = txt if isinstance(txt, list) else [txt]
        for i, ln in enumerate(lines):
            yy = ye + hgt * 0.35 - i * hgt * 1.48
            if side == "R":
                self.T(tlay or "A-TXT", ln, (xe + hgt * 0.4, yy), hgt, "L")
            else:
                self.T(tlay or "A-TXT", ln, (xe - hgt * 0.4, yy), hgt, "R")

    def dim(self, p1, p2, off, label, hgt=110, lay="A-DIM"):
        """Dimensi sejajar p1-p2, digeser 'off' (unit lembar) ke kiri arah p1->p2."""
        dx, dy = p2[0] - p1[0], p2[1] - p1[1]
        ln = math.hypot(dx, dy) or 1.0
        ux, uy = dx / ln, dy / ln
        nx, ny = -uy, ux
        q1 = (p1[0] + nx * off, p1[1] + ny * off)
        q2 = (p2[0] + nx * off, p2[1] + ny * off)
        ext = hgt * 0.45 * (1 if off >= 0 else -1)
        self.L(lay, p1, (q1[0] + nx * ext, q1[1] + ny * ext))
        self.L(lay, p2, (q2[0] + nx * ext, q2[1] + ny * ext))
        self.L(lay, q1, q2)
        tk = hgt * 0.42
        for q in (q1, q2):
            self.L(lay, (q[0] - (ux + nx) * tk, q[1] - (uy + ny) * tk), (q[0] + (ux + nx) * tk, q[1] + (uy + ny) * tk))
        ang = math.degrees(math.atan2(dy, dx))
        if ang > 90.01 or ang < -89.99:
            ang += 180.0
        mx, my = (q1[0] + q2[0]) / 2, (q1[1] + q2[1]) / 2
        sgn = 1 if off >= 0 else -1
        tp = (mx + nx * hgt * 0.40 * sgn, my + ny * hgt * 0.40 * sgn)
        if sgn < 0:
            tp = (mx + nx * hgt * 1.50 * sgn, my + ny * hgt * 1.50 * sgn)
        self.T("A-TXT", label, tp, hgt, "C", rot=ang)

    def table(self, x, ytop, colw, rows, rowh=360, hgt=100, head_lay="A-DIM", lays=None):
        """Tabel sederhana. rows[0] = header. Teks otomatis mengecil bila mendekati lebar kolom."""
        W = sum(colw)
        n = len(rows)
        self.R("A-TBL", x, ytop - n * rowh, x + W, ytop)
        for i in range(1, n):
            self.L("A-TBL", (x, ytop - i * rowh), (x + W, ytop - i * rowh))
        cx = x
        for w in colw[:-1]:
            cx += w
            self.L("A-TBL", (cx, ytop), (cx, ytop - n * rowh))
        for i, row in enumerate(rows):
            cx = x
            for j, cell in enumerate(row):
                lay = head_lay if i == 0 else (lays[i][j] if lays and lays[i] and lays[i][j] else "A-TXT")
                yy = ytop - i * rowh - rowh / 2
                s = str(cell)
                raw = s[1:] if s.startswith("#") else s
                raw_len = max(1, len(raw.replace("Ø", "Dia.")))
                avail = max(120, colw[j] - (80 if s.startswith("#") else 130))
                ch = min(float(hgt), avail / (raw_len * 0.57))
                ch = min(ch, rowh * 0.62)
                if s.startswith("#"):
                    self.T(lay, s[1:], (cx + colw[j] / 2, yy), ch, "M")
                else:
                    self.T(lay, s, (cx + 70, yy), ch, "ML")
                cx += colw[j]
        return ytop - n * rowh

    def panel(self, x1, y1, x2, y2, title, sub=None, th=165):
        self.R("A-TBL", x1, y1, x2, y2)
        self.T("A-TXT", title, (x1 + 220, y2 - 330), th, "L")
        if sub:
            self.T("A-DIM", sub, (x1 + 220, y2 - 330 - th * 1.55), th * 0.68, "L")

    def view(self, ox, oy, f):
        return View(self, ox, oy, f)

    # ---------------- etiket gambar ----------------
    def _frame(self, title, subtitle, skala):
        self.R("0-BORDER", 0, 0, 42000, 29700)
        self.R("0-BORDER", 900, 900, 41100, 28800)
        self.R("0-BORDER", 1100, 1100, 40900, 28600)
        self.T("A-TXT", title, (1500, 27880), 330, "L")
        self.T("A-DIM", subtitle, (1500, 27330), 160, "L")
        self.R("A-REV", 37600, 27200, 40700, 28350)
        self.T("A-REV", "STATUS: REV. 4", (39150, 27960), 150, "M")
        self.T("A-TXT", "DETAIL ATAP V6-LIGHT", (39150, 27500), 115, "M")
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
            self.T("A-DIM", txt, (x, 4480), 86, "M")
        revs = [("R1", "21/12/26", "Desain Awal 2 Lt", "A-TXT"), ("R2", "23/12/26", "Atap Monopitch V5", "A-TXT"),
                ("R3", "24/12/26", "Perbaikan SNI V6", "A-TXT"), ("R4", "26/12/26", "Detail Atap+Metode", "A-REV")]
        for i, (r, d, u, lay) in enumerate(revs):
            y = 4020 - i * 480
            self.T(lay, r, (24250, y), 84, "M")
            self.T(lay, d, (25600, y), 80, "M")
            self.T(lay, u, (27850, y), 78, "M")
        self.T("A-DIM", "STATUS DOKUMEN:", (26500, 1990), 92, "M")
        self.T("A-REV", "REV. 4 - UNTUK FABRIKASI*", (26500, 1480), 112, "M")
        self.L("0-BORDER", (29200, 4150), (36700, 4150))
        self.L("0-BORDER", (29200, 3050), (36700, 3050))
        self.L("A-TBL", (29200, 2650), (36700, 2650))
        self.L("A-TBL", (29200, 1550), (36700, 1550))
        self.L("A-TBL", (31700, 1100), (31700, 3050))
        self.L("A-TBL", (34200, 1100), (34200, 3050))
        self.T("A-DIM", "PROYEK / LOKASI:", (29400, 4950), 88, "ML")
        self.T("A-TXT", "RAILING 2 LT, BALKON, 6 KOLOM K1-K6, TANGGA", (29400, 4620), 105, "ML")
        self.T("A-TXT", "& ATAP V6-LIGHT SNI (KONTAINER 20ft+KM+40ft)", (29400, 4330), 96, "ML")
        self.T("A-DIM", "JUDUL GAMBAR:", (29400, 3920), 88, "ML")
        self.T("A-TXT", title[:52], (29400, 3500), 92, "ML")
        for txt, x in (("DIGAMBAR", 30450), ("DIPERIKSA", 32950), ("DISETUJUI", 35450)):
            self.T("A-DIM", txt, (x, 2850), 92, "M")
        self.T("A-TXT", "CAD / Struct", (30450, 2050), 100, "M")
        self.T("A-TXT", "PM / QA-QC", (32950, 2050), 100, "M")
        self.T("A-TXT", "Ahli SKA/STRA", (35450, 2050), 98, "M")
        self.T("A-DIM", "26-12-2026", (30450, 1325), 88, "M")
        self.T("A-DIM", "26-12-2026", (32950, 1325), 88, "M")
        self.T("A-NOTE", "Wajib Sign-Off", (35450, 1325), 85, "M")
        self.L("0-BORDER", (36700, 4150), (40900, 4150))
        self.L("0-BORDER", (36700, 3050), (40900, 3050))
        self.L("0-BORDER", (36700, 1950), (40900, 1950))
        self.L("A-TBL", (38800, 1950), (38800, 4150))
        self.L("A-TBL", (39200, 1100), (39200, 1950))
        self.T("A-DIM", "STANDAR & PROYEKSI", (38800, 4960), 85, "M")
        self.T("A-TXT", "SNI 1729 & 1727:2020", (38100, 4560), 90, "M")
        self.PL("A-TXT", [(39650, 4440), (40150, 4350), (40150, 4750), (39650, 4660)], closed=True)
        self.C("A-TXT", (40480, 4550), 110)
        self.C("A-TXT", (40480, 4550), 200)
        self.T("A-DIM", "SKALA (A3)", (37750, 3900), 85, "M")
        self.T("A-TXT", skala, (37750, 3430), 100 if len(skala) < 12 else 84, "M")
        self.T("A-DIM", "SATUAN", (39850, 3900), 85, "M")
        self.T("A-TXT", "mm", (39850, 3430), 135, "M")
        self.T("A-DIM", "TANGGAL", (37750, 2820), 85, "M")
        self.T("A-TXT", "26 DES 2026", (37750, 2360), 102, "M")
        self.T("A-DIM", "UKURAN", (39850, 2820), 85, "M")
        self.T("A-TXT", "ISO A3", (39850, 2360), 118, "M")
        self.T("A-DIM", "NO. LEMBAR", (37950, 1770), 80, "M")
        self.T("A-TXT", self.code, (37950, 1380), 180, "M")
        self.T("A-DIM", "REV.", (40050, 1770), 80, "M")
        self.T("A-REV", "R4", (40050, 1380), 180, "M")

    def notes(self, title, lines, hgt=104):
        self.T("A-NOTE", title, (1500, 4700), 150, "L")
        self.TB("A-TXT", lines, (1500, 4250), hgt, gap=1.62)


class View:
    """Tampilan berskala: koordinat model (mm) -> koordinat lembar."""

    def __init__(self, sh, ox, oy, f):
        self.s, self.ox, self.oy, self.f = sh, ox, oy, f

    def p(self, x, y):
        return (self.ox + x * self.f, self.oy + y * self.f)

    def L(self, lay, a, b):
        self.s.L(lay, self.p(*a), self.p(*b))

    def PL(self, lay, pts, closed=False, width=0.0):
        self.s.PL(lay, [self.p(x, y) for x, y in pts], closed, width * self.f if width else 0.0)

    def R(self, lay, x1, y1, x2, y2):
        self.s.R(lay, *self.p(x1, y1), *self.p(x2, y2))

    def C(self, lay, c, r):
        self.s.C(lay, self.p(*c), r * self.f)

    def ARC(self, lay, c, r, a0, a1):
        self.s.ARC(lay, self.p(*c), r * self.f, a0, a1)

    def H(self, lay, pts, color=None):
        self.s.H(lay, [self.p(x, y) for x, y in pts], color)

    def HR(self, lay, x1, y1, x2, y2, color=None):
        self.H(lay, [(x1, y1), (x2, y1), (x2, y2), (x1, y2)], color)

    def T(self, lay, txt, at, hgt, align="L", rot=0.0):
        self.s.T(lay, txt, self.p(*at), hgt, align, rot)

    def dim(self, a, b, off, label=None, hgt=110):
        if label is None:
            label = fmt(math.hypot(b[0] - a[0], b[1] - a[1]))
        self.s.dim(self.p(*a), self.p(*b), off, label, hgt)

    def chain_h(self, xs, y, off, hgt=105, labels=None):
        for i, (a, b) in enumerate(zip(xs[:-1], xs[1:])):
            self.dim((a, y), (b, y), off, labels[i] if labels else fmt(b - a), hgt)

    def chain_v(self, ys, x, off, hgt=105, labels=None):
        for i, (a, b) in enumerate(zip(ys[:-1], ys[1:])):
            self.dim((x, a), (x, b), -off, labels[i] if labels else fmt(b - a), hgt)

    def leader(self, lay, tip, sheet_pts, txt, hgt=110, side="R", tlay=None):
        """tip = titik objek (koordinat model); sheet_pts = titik siku/teks (koordinat lembar)."""
        self.s.leader(lay, [self.p(*tip)] + list(sheet_pts), txt, hgt, side, tlay)

    def lm(self, lay, pts, txt, hgt=110, side="R", tlay=None):
        """Leader dengan seluruh titik dalam koordinat model."""
        self.s.leader(lay, [self.p(*q) for q in pts], txt, hgt, side, tlay)

    def tag(self, at, num, r=200):
        """Tag kunci material (nomor dalam lingkaran) pada koordinat model."""
        x, y = self.p(*at)
        self.s.C("A-NOTE", (x, y), r)
        self.s.T("A-NOTE", str(num), (x, y), r * 0.95, "M")

    def weld(self, at, txt="a4", hgt=95, side="R"):
        """Simbol las sudut (segitiga) + keterangan."""
        x, y = self.p(*at)
        s = hgt * 1.4
        dx = s * 2.2 if side == "R" else -s * 2.2
        self.s.L("S-WELD", (x, y), (x + dx, y + s * 1.6))
        self.s.L("S-WELD", (x + dx, y + s * 1.6), (x + dx * 2.2, y + s * 1.6))
        xm = x + dx * 1.6
        self.s.H("S-WELD", [(xm - s * 0.35, y + s * 1.6), (xm + s * 0.35, y + s * 1.6), (xm - s * 0.35, y + s * 2.3)])
        self.s.T("S-WELD", txt, (x + dx * 2.25 + (60 if side == "R" else -60), y + s * 1.6), hgt, "ML" if side == "R" else "MR")


# ---------------- simbol profil (potongan melintang) ----------------
def shs(v, cx, cy, b, t, lay="S-TRUSS", fill=True):
    v.R(lay, cx - b / 2, cy - b / 2, cx + b / 2, cy + b / 2)
    v.R(lay, cx - b / 2 + t, cy - b / 2 + t, cx + b / 2 - t, cy + b / 2 - t)
    if fill:
        o, i = b / 2, b / 2 - t
        v.H(lay, [(cx - o, cy - o), (cx + o, cy - o), (cx + o, cy - i), (cx - o, cy - i)])
        v.H(lay, [(cx - o, cy + i), (cx + o, cy + i), (cx + o, cy + o), (cx - o, cy + o)])
        v.H(lay, [(cx - o, cy - i), (cx - i, cy - i), (cx - i, cy + i), (cx - o, cy + i)])
        v.H(lay, [(cx + i, cy - i), (cx + o, cy - i), (cx + o, cy + i), (cx + i, cy + i)])


def wf(v, cx, ybot, H=150, B=75, tw=5, tf=7, lay="S-WF"):
    pts = [(cx - B / 2, ybot), (cx + B / 2, ybot), (cx + B / 2, ybot + tf), (cx + tw / 2, ybot + tf),
           (cx + tw / 2, ybot + H - tf), (cx + B / 2, ybot + H - tf), (cx + B / 2, ybot + H),
           (cx - B / 2, ybot + H), (cx - B / 2, ybot + H - tf), (cx - tw / 2, ybot + H - tf),
           (cx - tw / 2, ybot + tf), (cx - B / 2, ybot + tf)]
    v.PL(lay, pts, closed=True)
    v.H(lay, pts)


def cnp(v, x0, y0, rot=0.0, H=100, B=50, C=20, t=2.3, lay="S-PURLIN", mirror=False):
    """Kanal C lip (CNP) potongan melintang; titik acuan = sudut bawah-luar badan."""
    sg = -1 if mirror else 1
    pts = [(sg * B, H - C), (sg * B, H), (0, H), (0, 0), (sg * B, 0), (sg * B, C)]
    inner = [(sg * (B - t), C), (sg * (B - t), t), (sg * t, t), (sg * t, H - t), (sg * (B - t), H - t), (sg * (B - t), H - C)]
    poly = pts + inner
    a = math.radians(rot)
    rp = [(x0 + x * math.cos(a) - y * math.sin(a), y0 + x * math.sin(a) + y * math.cos(a)) for x, y in poly]
    v.PL(lay, rp, closed=True)
    v.H(lay, rp)
    return rp


def angle_sec(v, x0, y0, b=50, t=5, lay="S-PLATE", rot=0.0, sx=1, sy=1):
    pts = [(0, 0), (sx * b, 0), (sx * b, sy * t), (sx * t, sy * t), (sx * t, sy * b), (0, sy * b)]
    a = math.radians(rot)
    rp = [(x0 + x * math.cos(a) - y * math.sin(a), y0 + x * math.sin(a) + y * math.cos(a)) for x, y in pts]
    v.PL(lay, rp, closed=True)
    v.H(lay, rp)
    return rp


def bolt(v, cx, cy, d=16, length=80, vertical=True, lay="S-BOLT"):
    """Baut tampak samping: kepala heksagon + batang + mur + ring."""
    if vertical:
        v.R(lay, cx - d * 0.8, cy + length / 2, cx + d * 0.8, cy + length / 2 + d * 0.65)
        v.R(lay, cx - d / 2, cy - length / 2, cx + d / 2, cy + length / 2)
        v.R(lay, cx - d * 0.8, cy - length / 2 - d * 0.8, cx + d * 0.8, cy - length / 2)
        v.L("A-CENTER", (cx, cy - length / 2 - d * 1.2), (cx, cy + length / 2 + d))
    else:
        v.R(lay, cx + length / 2, cy - d * 0.8, cx + length / 2 + d * 0.65, cy + d * 0.8)
        v.R(lay, cx - length / 2, cy - d / 2, cx + length / 2, cy + d / 2)
        v.R(lay, cx - length / 2 - d * 0.8, cy - d * 0.8, cx - length / 2, cy + d * 0.8)


def rot_pts(pts, cx, cy, deg):
    a = math.radians(deg)
    return [(cx + (x - cx) * math.cos(a) - (y - cy) * math.sin(a), cy + (x - cx) * math.sin(a) + (y - cy) * math.cos(a)) for x, y in pts]


def break_line(v, a, b, lay="A-TXT"):
    """Garis putus (break) zig-zag."""
    (x1, y1), (x2, y2) = a, b
    mx, my = (x1 + x2) / 2, (y1 + y2) / 2
    dx, dy = x2 - x1, y2 - y1
    ln = math.hypot(dx, dy)
    nx, ny = -dy / ln, dx / ln
    k = ln * 0.06
    v.PL(lay, [(x1, y1), (mx - dx * 0.05, my - dy * 0.05), (mx - dx * 0.02 + nx * k, my - dy * 0.02 + ny * k),
               (mx + dx * 0.02 - nx * k, my + dy * 0.02 - ny * k), (mx + dx * 0.05, my + dy * 0.05), (x2, y2)])


def tag(sh, at, txt, r=230, lay="A-NOTE"):
    sh.C(lay, at, r)
    sh.T(lay, txt, at, r * 0.78, "M")


# =============================================================================
# 2. KUNCI MATERIAL (NOMOR TAG DIPAKAI KONSISTEN DI SEMUA LEMBAR A-301..A-308)
# =============================================================================
MAT = [
    (1, "Hollow SHS 60x60x2,3 mm (BJ 37)", "F1", "Top/bottom chord & tiang tumpuan V@7.000/9.400"),
    (2, "Hollow SHS 40x40x2,3 mm (BJ 37)", "F2", "Web vertikal & diagonal (\\) - DCR 0,48 AMAN"),
    (3, "CNP 100x50x20x2,3 mm (BJ 37)", "F3", "Gording 9 jalur di titik buhul"),
    (4, "WF 150x75x5x7 L=1.150 (Saddle Pad)", "F4", "Dudukan KK di atas kontainer (11 unit)"),
    (5, "WF 150x75x5x7 L=4.800 (Balok KM)", "F4", "Balok transfer di atas dinding KM (2 btg)"),
    (6, "Bracket WF150+Haunch 250x350x8+HP14", "F4", "Kepala kolom K1 & K3 (2 set, las a7)"),
    (7, "Besi polos Ø12 mm FULL (BJTP 280)", "F5", "Ikatan angin silang 3 bay x 2 petak"),
    (8, "Turnbuckle M12 (spanskrup)", "F5", "Penegang ikatan angin (12 pcs)"),
    (9, "Besi polos Ø12 mm FULL + mur M12", "F5", "Sagrod 7 jalur (potong per bay, 6 btg)"),
    (10, "Koppel Hollow SHS 40x40x2,3 mm", "F6", "Pengaku memanjang bottom chord X=4.500"),
    (11, "Siku L40x40x4 mm (Fly-Brace V)", "F6", "Penahan tekuk samping bottom chord (12 pcs)"),
    (12, "Siku L50x50x5 mm (Cleat)", "F7", "Dudukan gording & koppel (L=100/120)"),
    (13, "Plat buhul / telinga / haunch t=6-8", "F7", "Telinga X-brace, sambung chord & haunch D3"),
    (14, "Plat dudukan / base plate t=10-12 mm", "F7", "Dudukan KK, landasan saddle, ganjal setel"),
    (15, "Baut 36 M16 Gr.8.8 + 144 M12 + 126 Mur", "F7", "Tumpuan KK (M16), cleat & sagrod (M12)"),
    (16, "Twist-lock & angkur uplift kaki kanan 40 ft", "F7", "Pengunci Lt.1-Lt.2 (8x) + 3 titik angkur"),
    (17, "Spandek galvalum AZ 0,40 mm (RD-760)", "G1", "Penutup atap 16 lbr @8,4 m + 8 lbr @9,9 m"),
    (18, "Bubble foil 4 mm (6 roll @1,2x25 m)", "G1", "Peredam panas di atas gording (152,7 m2+ovlp)"),
    (19, "Sekrup SDS 12-24x50 + ring EPDM", "G1", "Pengikat spandek ke gording (~900 pcs)"),
    (20, "Talang plat galvalum 0,40 mm", "G2", "Talang sisi rendah 18 m (2 segmen)"),
    (21, "Pipa PVC AW Ø4\" + knee + klem", "G2", "Pipa turun 2 jalur (O1 & O2)"),
    (22, "Pipa carbon steel 3\" SCH 40 (K1/K3)", "Thp-1", "Kolom tanah K1 & K3 s/d atap"),
]


def mat_legend(sh, x, ytop, nums, title="KUNCI MATERIAL (NO. TAG = BOQ_MTO_Atap_Rev4)", rowh=430, hgt=102, w=(700, 5300, 900, 6400)):
    sh.T("A-TXT", title, (x, ytop + 260), 150, "L")
    rows = [["#NO", "MATERIAL & SPESIFIKASI", "#MTO", "FUNGSI / LOKASI"]]
    for n, m, k, f in MAT:
        if n in nums:
            rows.append([f"#{n}", m, f"#{k}", f])
    yb = sh.table(x, ytop, list(w), rows, rowh=rowh, hgt=hgt)
    for i in range(1, len(rows)):
        cy = ytop - i * rowh - rowh / 2
        sh.C("A-NOTE", (x + w[0] / 2, cy), rowh * 0.38)
    return yb


def roof_outline(v, lay="A-SHEET"):
    v.PL(lay, [(2000, -250), (10000, -250), (10000, 17600), (500, 17600), (500, 12000), (2000, 12000)], closed=True)


def containers_plan(v, labels=True, hgt=110):
    v.R("A-EXIST", 7000, 0, 9400, 12000)
    v.R("A-EXIST", 1000, 13000, 7000, 15600)
    v.R("A-KM", 7000, 12000, 9400, 15600)
    v.R("A-KM", 7150, 12150, 9250, 15450)
    if labels:
        v.T("A-EXIST", "KONTAINER 40 ft (Lt.1+Lt.2)", (8200, 3200), hgt, "M", rot=90)
        v.T("A-EXIST", "KONTAINER 20 ft (Lt.1+Lt.2)", (4000, 13400), hgt * 0.92, "M")
        v.T("A-KM", "KM 4 SISI", (8200, 13400), hgt * 0.92, "M")


def k_columns(v, hgt=110):
    for name, y in (("K1", 16600), ("K3", 12000)):
        v.C("S-PIPE", (0, y), 44.45)
        v.C("S-PIPE", (0, y), 110)
        v.T("S-PIPE", name, (-220, y), hgt, "MR")


def kk_dims_right(v, x=10000, off1=560, off2=1220, hgt=94):
    ys = [-250, 0, 2400, 4800, 7200, 9600, 12000, 14250, 16500, 17600]
    v.chain_v(ys, x, off1, hgt)
    v.dim((x, -250), (x, 17600), -off2, "17.850 (TEPI ATAP)", hgt)


def kk_labels(sh, v, x_sheet):
    for name, y, t in KK:
        sh.T("S-TRUSS", name, (x_sheet, v.p(0, y)[1]), 105, "ML")


# =============================================================================
# 3. LEMBAR A-301 — DENAH RANGKA ATAP (BIDANG ATAS & BAWAH) + JARAK KK
# =============================================================================
def sheet_a301():
    sh = Sheet("A-301", "DENAH RANGKA ATAP V6-LIGHT & JARAK KUDA-KUDA",
               "8 KK (KK-1..KK-8) | 5 x 2.400 + 2 x 2.250 | GORDING 9 JALUR | IKATAN ANGIN Dia.12 | KOPPEL & FLY-BRACE | mm",
               "1:110")
    f = 0.90  # skala 1:110 agar dimensi atas & bawah aman di dalam frame A3
    # ---------------- PANEL 1: BIDANG ATAS ----------------
    v = sh.view(2600, 7450, f)
    sh.T("A-TXT", "1. DENAH BIDANG ATAS: GORDING, IKATAN ANGIN Dia.12 & SAGROD", (1500, 26350), 170, "L")
    sh.T("A-DIM", "SKALA 1:110 | dilihat dari atas, penutup spandek tidak digambar", (1500, 26000), 108, "L")
    containers_plan(v, labels=False)
    roof_outline(v)
    for name, y, t in KK:
        xl = 2000 if t == "A" else 500
        v.R("S-TRUSS", xl, y - 30, 10000, y + 30)
    for x in GORDING_X:
        ys = 12000 if x == 500 else -200
        v.R("S-PURLIN", x - 25, ys, x + 25, 17500)
    for y1, y2, nm in BRACE_BAYS:
        for xa, xb in ((2000, 4500), (4500, 7000)):
            v.L("S-BRACE", (xa, y1), (xb, y2))
            v.L("S-BRACE", (xb, y1), (xa, y2))
            for (p, q) in (((xa, y1), (xb, y2)), ((xb, y1), (xa, y2))):
                m = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)
                v.R("S-BRACE", m[0] - 70, m[1] - 70, m[0] + 70, m[1] + 70)
        v.T("S-BRACE", nm + " (X-Dia.12)", (4500, (y1 + y2) / 2 + 420), 96, "M")
    for ys in SAGROD_Y:
        xs = 2000 if ys < 12000 else 500
        v.L("S-SAGROD", (xs, ys), (10000, ys))
    v.R("A-GUTTER", 1650, -250, 2000, 12000)
    v.R("A-GUTTER", 150, 12000, 500, 17600)
    v.C("S-PIPE", (1825, -150), 55)
    v.C("S-PIPE", (325, 12100), 55)
    k_columns(v)
    v.tag((2625, 16200), 3, 180)
    v.tag((3250, 1200 + 420), 7, 180)
    v.tag((5100, 10200), 8, 180)
    v.tag((8800, 8400 + 260), 9, 180)
    v.tag((6100, 4800 + 260), 1, 180)
    v.tag((1450, 6000), 20, 180)
    v.tag((1450, -700), 21, 180)
    v.tag((-480, 14300), 22, 180)
    v.T("A-DIM", "<- TURUN 8,0° (ARAH AIR)", (5200, 6600), 108, "M")
    kk_dims_right(v)
    kk_labels(sh, v, v.p(10000, 0)[0] + 1520)
    v.chain_h([2000, 3250, 4500, 5750, 7000, 8200, 9400, 10000], -250, -480, 92)
    v.dim((2000, -250), (10000, -250), -1020, "8.000 (KK TIPE A)", 98)
    v.chain_h([0, 500, 2000], 17600, 460, 92)
    v.dim((500, 17600), (10000, 17600), 980, "9.500 (KK TIPE B)", 98)
    v.T("A-DIM", "G1..G9 = gording (X dari as K1/K3)", (5250, 19250), 92, "M")

    # ---------------- PANEL 2: BIDANG BAWAH ----------------
    v = sh.view(14700, 7450, f)
    sh.T("A-TXT", "2. DENAH BIDANG BAWAH: KK, TUMPUAN, KOPPEL & FLY-BRACE", (13700, 26350), 170, "L")
    sh.T("A-DIM", "SKALA 1:110 | bottom chord, saddle WF150, balok KM, bracket K1/K3, angkur uplift", (13700, 26000), 108, "L")
    containers_plan(v)
    roof_outline(v, "A-EXIST")
    for name, y, t in KK:
        xl = 2000 if t == "A" else 500
        v.R("S-TRUSS", xl, y - 30, 10000, y + 30)
        v.H("S-TRUSS", [(xl, y - 30), (10000, y - 30), (10000, y + 30), (xl, y + 30)])
    for y in (0, 2400, 4800, 7200, 9600):
        for x in (7000, 9400):
            y1, y2 = (0, 1150) if y == 0 else (y - 575, y + 575)
            v.R("S-WF", x - 37.5, y1, x + 37.5, y2)
            v.H("S-WF", [(x - 37.5, y1), (x + 37.5, y1), (x + 37.5, y2), (x - 37.5, y2)])
    v.R("S-WF", 962.5, 13675, 1037.5, 14825)
    v.H("S-WF", [(962.5, 13675), (1037.5, 13675), (1037.5, 14825), (962.5, 14825)])
    for x in (7000, 9400):
        v.R("S-WF", x - 37.5, 11800, x + 37.5, 16600)
    for y in (12000, 16600):
        v.R("S-WF", 0, y - 150, 550, y + 60)
    k_columns(v)
    v.R("S-KOPPEL", 4480, 0, 4520, 16500)
    v.H("S-KOPPEL", [(4480, 0), (4520, 0), (4520, 16500), (4480, 16500)])
    for y in (2400, 4800, 7200, 9600, 12000):
        v.L("S-FLY", (4580, y + 30), (4580, y + 520))
        v.L("S-FLY", (4580, y - 30), (4580, y - 520))
        v.L("S-FLY", (4640, y + 30), (4640, y + 520))
        v.L("S-FLY", (4640, y - 30), (4640, y - 520))
    v.L("S-FLY", (4580, 30), (4580, 520))
    v.L("S-FLY", (4640, 30), (4640, 520))
    v.L("S-FLY", (4520, -60), (5000, -60))
    v.L("S-FLY", (4520, -110), (5000, -110))
    for i, y in enumerate((0, 6000, 12000), 1):
        v.R("S-BOLT", 9150, y - 80, 9450, y + 280)
        v.H("S-BOLT", [(9150, y - 80), (9450, y - 80), (9450, y + 280), (9150, y + 280)])
        v.T("S-BOLT", f"A{i}", (9650, y + 100), 100, "ML")
    v.T("S-WF", "S1", (7000, -560), 100, "M")
    v.T("S-WF", "S2", (9400, -560), 100, "M")
    for name, y, t in KK:
        v.L("A-NOTE", (4430, y + 90), (4430, y + 200))
    v.T("A-NOTE", "SP = sambungan chord di X=4.500 (A-304 D4)", (4800, 18450), 94, "M")
    v.T("S-KOPPEL", "KOPPEL X=4.500", (4250, 6000), 98, "M", rot=90)
    v.tag((7000, 3600 - 650), 4, 180)
    v.tag((7400, 16950), 5, 180)
    v.tag((900, 16100), 6, 180)
    v.tag((3950, 3300), 10, 180)
    v.tag((5150, 7900), 11, 180)
    v.tag((8800, 600), 16, 180)
    v.tag((3200, 9600 + 350), 1, 180)
    kk_dims_right(v)
    kk_labels(sh, v, v.p(10000, 0)[0] + 1520)
    v.chain_h([0, 1000, 2000, 4500, 7000, 9400, 10000], -250, -800, 92)
    v.dim((2000, -250), (7000, -250), -1360, "KANTILEVER 5.000 (0 TIANG PARKIR)", 96)

    # ---------------- PANEL 3: KUNCI MATERIAL + DATA ----------------
    x0 = 27600
    yb = mat_legend(sh, x0, 26150, [1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 16, 20, 21, 22], rowh=420, hgt=90,
                    w=(600, 5000, 800, 6700))
    sh.T("A-TXT", "JARAK & TUMPUAN KUDA-KUDA", (x0, yb - 420), 148, "L")
    rows = [["#KK", "#Y (mm)", "#JARAK", "#TIPE", "TITIK TUMPUAN"]]
    sup = {"A": "Saddle S1 (X=7.000) + S2 (X=9.400)"}
    for i, (name, y, t) in enumerate(KK):
        nxt = KK[i + 1][1] - y if i < len(KK) - 1 else None
        if name == "KK-6":
            s = "Bracket K3 + Balok KM S1 & S2"
        elif name == "KK-7":
            s = "Saddle X=1.000 + Balok KM S1 & S2"
        elif name == "KK-8":
            s = "Bracket K1 + Balok KM S1 & S2"
        else:
            s = sup["A"]
        rows.append([f"#{name}", f"#{fmt(y)}", f"#{fmt(nxt)}" if nxt else "#-", f"#{t}", s])
    sh.table(x0, yb - 620, [950, 1150, 1050, 750, 9200], rows, rowh=360, hgt=92)
    sh.notes("CATATAN DENAH A-301:", [
        "1. Jarak KK: KK-1..KK-6 = 5 x 2.400 mm (sepanjang kontainer 40 ft), KK-6..KK-8 = 2 x 2.250 mm (zona 20 ft + KM). Overstek: depan 250, belakang 1.100.",
        "2. Elevasi: bawah bottom chord +7,40 | puncak top chord tepi rendah 40 ft +8,06 / 20 ft +7,85 | tepi tinggi +9,19 | spandek +/- +9,33 (+/-0,00 = muka tanah).",
        "3. Ikatan angin Dia.12 FULL hanya di BAY 1, BAY 5 & BAY 7 (12 turnbuckle). Sagrod Dia.12 di tengah setiap bentang gording (7 jalur, menerus X=2.000/500 s/d 10.000).",
        "4. Koppel SHS 40 & 12 fly-brace L40 di X=4.500 WAJIB terpasang sebelum perancah sementara kantilever dibongkar (lihat A-307 langkah 8).",
    ], hgt=98)
    return sh


# =============================================================================
# 4. LEMBAR A-302 — DENAH PENUTUP SPANDEK, TALANG & PIPA + POTONGAN A-A / B-B
# =============================================================================
def draw_truss(v, nodes, lay_c="S-TRUSS", lay_w="S-WEB", fill=True, labels=False, hgt=90):
    x0, x1 = nodes[0], nodes[-1]
    v.R(lay_c, x0, 0, x1, 60)
    tc = [(x0, h(x0) - 60), (x1, h(x1) - 60), (x1, h(x1)), (x0, h(x0))]
    v.PL(lay_c, tc, closed=True)
    if fill:
        v.HR(lay_c, x0, 0, x1, 60)
        v.H(lay_c, tc)
    for i, x in enumerate(nodes, 1):
        w = 30 if x in SUP60 else 20
        lay = lay_c if x in SUP60 else lay_w
        v.R(lay, x - w, 60, x + w, h(x) - 60)
        if labels:
            v.T("A-TXT", f"V{i}", (x + w + 25, 60 + (h(x) - 120) * 0.30), hgt, "L", rot=90)
    for i, (xa, xb) in enumerate(zip(nodes[:-1], nodes[1:]), 1):
        wa = 30 if xa in SUP60 else 20
        wb = 30 if xb in SUP60 else 20
        pa = (xa + wa, h(xa) - 60)
        pb = (xb - wb, 60)
        dx, dz = pb[0] - pa[0], pb[1] - pa[1]
        ln = math.hypot(dx, dz)
        nx, nz = -dz / ln * 20, dx / ln * 20
        poly = [(pa[0] + nx, pa[1] + nz), (pb[0] + nx, pb[1] + nz), (pb[0] - nx, pb[1] - nz), (pa[0] - nx, pa[1] - nz)]
        v.PL(lay_w, poly, closed=True)
        if labels:
            mx, mz = (pa[0] + pb[0]) / 2, (pa[1] + pb[1]) / 2
            ang = math.degrees(math.atan2(dz, dx))
            v.T("A-TXT", f"D{i}", (mx + 60, mz + 60), hgt, "M", rot=ang)


def purlins_on_truss(v, nodes, sheet=True, lay="S-PURLIN"):
    for x in nodes:
        z = h(x)
        pts = rot_pts([(x - 25, z), (x + 25, z), (x + 25, z + 100), (x - 25, z + 100)], x, z, ANG)
        v.PL(lay, pts, closed=True)
        v.H(lay, pts)
    if sheet:
        xa, xb = nodes[0] - 120, nodes[-1] + 200
        v.PL("A-SHEET", [(xa, h(xa) + 105), (xb, h(xb) + 105)])
        v.PL("A-SHEET", [(xa, h(xa) + 140), (xb, h(xb) + 140)])


def elev_mark(sh, v, x, z, label, side="R", hgt=96, y_off=0):
    px, py = v.p(x, z)
    py_t = py + y_off
    s = 100
    sh.PL("A-DIM", [(px, py), (px - s * 0.6, py + s), (px + s * 0.6, py + s)], closed=True)
    if y_off != 0:
        sh.L("A-DIM", (px, py), (px, py_t + s))
    sh.L("A-DIM", (px - s * 0.6, py_t + s), (px + (900 if side == "R" else -900), py_t + s))
    sh.T("A-TXT", label, (px + (100 if side == "R" else -100), py_t + s + 65), hgt, "L" if side == "R" else "R")


def section_aa(sh, v, kind="A"):
    """Potongan bangunan melintang melalui KK-3 (A) atau KK-7 (B). Koordinat z = elevasi dari muka tanah."""
    zb = EL_BC
    v.L("A-TXT", (-600, 0), (10500, 0))
    for i in range(23):
        xg = -500 + i * 480
        v.L("A-HATCH", (xg, 0), (xg - 200, -200))
    if kind == "A":
        for x in (7000, 9200):
            v.R("A-EXIST", x, 0, x + 200, EL_F1)
        v.R("A-EXIST", 7000, EL_F1, 9400, EL_F2)
        v.R("A-EXIST", 7000, EL_F2, 9400, EL_CTOP)
        v.T("A-EXIST", "KONTAINER 40 ft Lt.2", (8200, 5900), 96, "M")
        v.T("A-EXIST", "KONTAINER 40 ft Lt.1", (8200, 3300), 96, "M")
        for zf in (EL_F1, EL_F2):
            v.R("A-EXIST", 6000, zf - 120, 7000, zf)
            v.R("S-PLATE", 6000, zf, 6060, zf + 1000)
            v.L("S-PLATE", (6000, zf + 1000), (7000, zf + 1000))
        v.T("A-TXT", "BALKON + RAILING", (5800, EL_F2 + 1250), 86, "R")
        for x in (7000, 9400):
            wf(v, x, EL_CTOP + 12, H=150, B=75)
            v.HR("S-PLATE", x - 75, EL_CTOP, x + 75, EL_CTOP + 12)
            v.HR("S-PLATE", x - 75, EL_CTOP + 162, x + 75, EL_CTOP + 200)
        nodes = NODES_A
        v.T("A-TXT", "AREA PARKIR - BEBAS TIANG", (3400, 1200), 115, "M")
        v.dim((4300, 0), (4300, zb), -250, "TINGGI BEBAS 7.400", 94)
        v.L("S-PIPE", (1825, zb + 300), (1825, zb - 300))
        v.T("S-PIPE", "P1 -> kolom sudut 40 ft", (1950, zb - 450), 86, "L")
    else:
        for x in (1000, 6900):
            v.R("A-EXIST", x, 0, x + 200, EL_F1)
        v.R("A-EXIST", 1000, EL_F1, 7000, EL_F2)
        v.R("A-EXIST", 1000, EL_F2, 7000, EL_CTOP)
        v.T("A-EXIST", "KONTAINER 20 ft Lt.2", (4000, 5900), 96, "M")
        v.T("A-EXIST", "KONTAINER 20 ft Lt.1", (4000, 3300), 96, "M")
        for xa in (7000, 9250):
            v.R("A-KM", xa, 0, xa + 150, EL_CTOP)
            for zz in range(300, EL_CTOP, 600):
                v.L("A-KM", (xa, zz), (xa + 150, zz + 150))
        v.T("A-KM", "KM 4 SISI", (8200, 3600), 96, "M")
        for x in (7075, 9325):
            wf(v, x, EL_CTOP + 12, H=150, B=75)
            v.HR("S-PLATE", x - 75, EL_CTOP, x + 75, EL_CTOP + 12)
            v.HR("S-PLATE", x - 75, EL_CTOP + 162, x + 75, EL_CTOP + 200)
        wf(v, 1000, EL_CTOP + 12, H=150, B=75)
        v.HR("S-PLATE", 925, EL_CTOP + 162, 1075, EL_CTOP + 200)
        v.L("S-PIPE", (-44, 0), (-44, zb))
        v.L("S-PIPE", (44, 0), (44, zb))
        v.T("S-PIPE", "K1/K3 3\" (luar bidang)", (-260, 4800), 86, "M", rot=90)
        nodes = NODES_B
        v.L("S-PIPE", (325, zb + 300), (325, 0))
        v.T("S-PIPE", "P2", (440, 2400), 90, "L")
    vv = View(sh, v.ox, v.oy + zb * v.f, v.f)
    draw_truss(vv, nodes)
    purlins_on_truss(vv, nodes)
    x_t = nodes[0]
    v.R("A-GUTTER", x_t - 350, zb + h(x_t) - 60, x_t, zb + h(x_t) + 90)
    return nodes


def sheet_a302():
    sh = Sheet("A-302", "DENAH PENUTUP ATAP, TALANG, PIPA & POTONGAN",
               "SPANDEK AZ 0,40 RD-760 (24 LBR) | BUBBLE FOIL 4 mm | SDS 12-24x50 | TALANG 18 m | PIPA PVC Dia.4\" 2 JALUR | mm",
               "1:110 / 1:100")
    f = 0.90
    v = sh.view(2600, 7450, f)
    sh.T("A-TXT", "1. DENAH PENUTUP SPANDEK & TALANG", (1500, 26350), 170, "L")
    sh.T("A-DIM", "SKALA 1:110 | lebar efektif 760 mm | arah pasang dari KK-1 ke KK-8", (1500, 26000), 108, "L")
    for x in GORDING_X:
        ys = 12000 if x == 500 else -200
        v.L("A-EXIST", (x, ys), (x, 17500))
    for i in range(16):
        y1 = -250 + 760 * i
        v.R("A-SHEET", 1880, y1, 10200, y1 + 760)
        v.T("A-TXT", str(i + 1), (6100, y1 + 380), 105, "M")
    for j in range(8):
        y1 = 11910 + 760 * j
        y2 = min(y1 + 760, 17600)
        xl = 390
        if j == 0:
            v.PL("A-SHEET", [(2000, y1), (10200, y1), (10200, y2), (390, y2), (390, 12000), (2000, 12000)], closed=True)
        else:
            v.R("A-SHEET", xl, y1, 10200, y2)
        v.T("A-TXT", str(17 + j), (6100, (y1 + y2) / 2), 105, "M")
    v.L("A-NOTE", (5000, -250), (5000, 17600))
    v.PL("A-NOTE", [(4850, 17200), (5000, 17550), (5150, 17200)])
    v.T("A-NOTE", "ARAH PASANG LEMBAR 1 -> 24", (4750, 9000), 98, "M", rot=90)
    v.R("A-GUTTER", 1650, -250, 2000, 12000)
    v.R("A-GUTTER", 150, 12000, 500, 17600)
    v.T("A-GUTTER", "T1 TALANG 40 ft (12,25 m) i=1:200 ->O1", (1470, 6000), 90, "M", rot=90)
    v.T("A-GUTTER", "T2 (5,60 m) ->O2", (30, 14800), 90, "M", rot=90)
    v.C("S-PIPE", (1825, -150), 55)
    v.C("S-PIPE", (325, 12100), 55)
    v.T("S-PIPE", "O1", (1825, -520), 96, "M")
    v.T("S-PIPE", "O2", (650, 12250), 96, "L")
    v.PL("S-PIPE", [(1825, -150), (1825, -120), (7100, -120)])
    v.T("S-PIPE", "P1 PVC Dia.4\" i=1% di bawah KK-1 -> kolom sudut 40 ft", (5200, -650), 86, "M")
    k_columns(v)
    tag(sh, v.p(6100, 5000), "D11", 230)
    tag(sh, v.p(1150, 2500), "D12", 230)
    tag(sh, v.p(10650, 6000), "D13", 230)
    tag(sh, v.p(8700, -1100), "D14", 230)
    tag(sh, v.p(1300, -1100), "D15", 230)
    v.T("A-NOTE", "No.17: coak 90x1.610 di sudut tangga", (1200, 18050), 90, "L")
    v.T("A-NOTE", "No.24: dibelah, lebar efektif 370", (1200, 18420), 90, "L")
    v.tag((8800, 9000), 17, 180)
    v.tag((8800, 15000), 17, 180)
    v.tag((1450, 9000), 20, 180)
    v.tag((2300, -650), 21, 180)
    v.dim((1880, -250), (10200, -250), -1350, "8.400 (LEMBAR 40 ft)", 96)
    v.dim((390, 17600), (10200, 17600), 1250, "9.900 (LEMBAR 20 ft)", 96)
    v.chain_v([-250, 11910, 17600], 10200, 600, 94, labels=["16 x 760 = 12.160", "7,5 x 760"])

    # ---------------- POTONGAN A-A (KK-3) & B-B (KK-7) ----------------
    sh.T("A-TXT", "2. POTONGAN A-A (MELALUI KK-3, ZONA 40 ft)", (14800, 16650), 155, "L")
    sh.T("A-DIM", "SKALA 1:105", (14800, 16350), 100, "L")
    va = sh.view(16000, 6500, 0.94)
    section_aa(sh, va, "A")
    for z, lb, yo in ((0, "+/-0,00 TANAH", 0), (EL_F1, "+2,00 LT.1", 0), (EL_F2, "+4,60 LT.2", 0),
                      (EL_CTOP, "+7,20 ATAP KONT.", -220), (EL_BC, "+7,40 BAWAH BC", 160)):
        elev_mark(sh, va, 10400, z, lb, y_off=yo)
    elev_mark(sh, va, 2000, EL_BC + h(2000), "+8,06", side="L")
    elev_mark(sh, va, 10000, EL_BC + h(10000) + 140, "+9,33 SPANDEK")
    va.chain_h([2000, 7000, 9400, 10000], 0, -400, 92)

    sh.T("A-TXT", "3. POTONGAN B-B (MELALUI KK-7, ZONA 20 ft + KM)", (28200, 16650), 155, "L")
    sh.T("A-DIM", "SKALA 1:105", (28200, 16350), 100, "L")
    vb = sh.view(29400, 6500, 0.94)
    section_aa(sh, vb, "B")
    elev_mark(sh, vb, 500, EL_BC + h(500), "+7,85", side="L")
    elev_mark(sh, vb, 10000, EL_BC + h(10000) + 140, "+9,33 SPANDEK")
    vb.chain_h([0, 1000, 7000, 9400, 10000], 0, -400, 92, labels=["500+500", "6.000", "2.400", "600"])

    # ---------------- TABEL KANAN ATAS (2 KOLOM RAPI, ZERO TABRAKAN) ----------------
    x0 = 14800
    sh.T("A-TXT", "JADWAL LEMBAR SPANDEK (TAG 17)", (x0, 26350), 145, "L")
    rows = [["ZONA", "#NO. LBR", "#JML", "#PJG", "CATATAN"],
            ["40 ft (KK-1..KK-6)", "#1 - 16", "#16", "#8.400", "overstek talang 120 / tinggi 200"],
            ["20 ft + KM (KK-6..KK-8)", "#17 - 24", "#8", "#9.900", "No.17 dicoak | No.24 dibelah"],
            ["TOTAL", "#", "#24", "#213,6 m1", "tumpang samping 1 gelombang"]]
    yb = sh.table(x0, 26100, [3000, 1400, 750, 1400, 5650], rows, rowh=360, hgt=92)
    sh.T("A-TXT", "POLA SEKRUP SDS (TAG 19)", (x0, yb - 320), 145, "L")
    rows = [["ZONA", "#LBR", "#GORDING", "#SDS/LBR/GORD", "#JUMLAH"],
            ["40 ft", "#16", "#8 (G2..G9)", "#4", "#512"],
            ["20 ft + KM", "#8", "#9 (G1..G9)", "#4", "#288"],
            ["Cadangan", "#", "#", "#", "#100"],
            ["TOTAL (= MTO G1)", "#", "#", "#", "#900"]]
    yb2 = sh.table(x0, yb - 540, [3000, 1100, 2200, 2500, 3400], rows, rowh=340, hgt=92)
    sh.T("A-TXT", "RUJUKAN DETAIL PENUTUP ATAP (LEMBAR A-306):", (x0, yb2 - 340), 132, "L")
    sh.TB("A-TXT", [
        "D11 Potongan spandek + foil + SDS    |  D14 Tepi samping KK-1 / KK-8",
        "D12 Talang tepi rendah & penggantung |  D15 Outlet talang + pipa PVC Dia.4\"",
        "D13 Tepi tinggi X=10.000 (stop-end)",
    ], (x0, yb2 - 660), 96, gap=1.55)

    x1 = 27500
    sh.T("A-TXT", "TALANG & PIPA TURUN (TAG 20 / 21)", (x1, 26350), 145, "L")
    rows = [["KODE", "LOKASI", "#PJG", "KETERANGAN"],
            ["T1", "Sisi rendah 40 ft X=1.650-2.000", "#12,25 m", "miring 1:200 ke O1"],
            ["T2", "Sisi rendah 20 ft X=150-500", "#5,60 m", "miring 1:200 ke O2"],
            ["O1/P1", "Sudut depan 40 ft", "#+/-12,6 m", "horiz. 5,3 m + turun 7,3 m"],
            ["O2/P2", "Samping kolom K3", "#+/-7,9 m", "turun menempel K3"],
            ["TOTAL", "Talang 17,85 m | Pipa +/-20,5 m", "#", "= MTO G2 (18 m / 2 jalur)"]]
    yb3 = sh.table(x1, 26100, [1100, 4400, 1500, 6200], rows, rowh=350, hgt=92)
    mat_legend(sh, x1, yb3 - 480, [17, 18, 19, 20, 21], title="KUNCI MATERIAL PENUTUP ATAP", rowh=380, hgt=88,
               w=(650, 5000, 800, 6750))

    sh.notes("CATATAN PENUTUP ATAP A-302:", [
        "1. Spandek dipasang dari lembar No.1 (depan KK-1) ke No.24; sambungan samping tumpang 1 gelombang menutup arah angin dominan (cek lapangan).",
        "2. Bubble foil dibentang tegak lurus gording, tumpang 100 mm, sisi alufoil mengkilap menghadap ke bawah; spandek langsung di atas foil.",
        "3. SDS hanya di PUNCAK gelombang, 4 bh/lembar/gording, kencang sampai ring EPDM rata (jangan penyok). Lubang meleset ditutup sealant.",
        "4. Talang: kemiringan min. 1:200 ke outlet O1/O2, sambungan talang dikeling + sealant, saringan daun di setiap outlet.",
    ], hgt=98)
    return sh


# =============================================================================
# 5. LEMBAR A-303 — KUDA-KUDA TIPE A & TIPE B + DAFTAR POTONG (CUTTING LIST)
# =============================================================================
def sheet_a303():
    sh = Sheet("A-303", "DETAIL KUDA-KUDA TIPE A & B + DAFTAR POTONG",
               "TIPE A (KK-1..KK-5, L=8.000) & TIPE B (KK-6..KK-8, L=9.500) | POLA DIAGONAL (\\) 8,0° | DAFTAR POTONG",
               "1:40 / 1:50")

    # ---------------- PANEL 1: TIPE A (SKALA 1:40 -> f=2.40) ----------------
    sh.T("A-TXT", "1. ELEVASI KUDA-KUDA TIPE A (KK-1 s/d KK-5, L = 8.000 mm)", (1500, 26350), 170, "L")
    sh.T("A-DIM", "SKALA 1:42 | 5 unit | Zona 40 ft | Diagonal \\ (Tekan kantilever DCR 0,48 / Tarik backspan DCR 0,47 — AMAN)", (1500, 26000), 100, "L")
    va = sh.view(-800, 17400, 2.35)  # X=2000..10000 -> sheet 3900..22700
    draw_truss(va, NODES_A, labels=True, hgt=84)
    for xt in (7000, 9400):
        wf(va, xt, -162, H=150, B=75)
        va.HR("S-PLATE", xt - 75, -12, xt + 75, 0)
    for x in NODES_A:
        z = h(x)
        pts = rot_pts([(x - 25, z), (x + 25, z), (x + 25, z + 100), (x - 25, z + 100)], x, z, ANG)
        va.PL("S-PURLIN", pts, closed=True)
    va.tag((3250, -280), 1, 170)
    va.tag((5000, 880), 2, 170)
    va.tag((5750, h(5750) + 280), 3, 170)
    va.tag((7000, -340), 4, 170)
    va.tag((4500, 230), 13, 170)
    tag(sh, va.p(7000, -60), "D1", 210)
    tag(sh, va.p(4500, -60), "D4", 210)
    tag(sh, va.p(5750, h(5750)), "D5", 210)
    # Semua leader di ruang kosong ATAS kuda-kuda (tidak menabrak dimensi bawah!)
    va.leader("A-TXT", (3250, h(3250)), [(4200, 24900)], "Top Chord SHS 60x60x2,3 (Tag 1)", 94, "R")
    va.leader("A-TXT", (4500, 60), [(9600, 23600)], "Sambungan Chord X=4.500 (D4)", 94, "R")
    va.leader("A-TXT", (7000, 950), [(13600, 24900)], "V5 Tiang Tumpuan SHS 60x60 (Tag 1)", 94, "R")
    va.chain_h(NODES_A, 0, -560, 92)
    va.dim((2000, 0), (10000, 0), -1180, "8.000 (KANTILEVER 5.000 + TUMPUAN 2.400 + 600)", 98)
    va.dim((2000, 0), (2000, h(2000)), 480, f"{r5(h(2000))}", 96)
    va.dim((10000, 0), (10000, h(10000)), -550, f"{r5(h(10000))}", 96)

    # ---------------- PANEL 2: TIPE B (SKALA 1:48 -> f=2.10) ----------------
    sh.T("A-TXT", "2. ELEVASI KUDA-KUDA TIPE B (KK-6 s/d KK-8, L = 9.500 mm)", (1500, 14450), 170, "L")
    sh.T("A-DIM", "SKALA 1:48 | 3 unit | Zona kontainer 20 ft + KM (ujung kiri hingga X=500)", (1500, 14100), 106, "L")
    vb = sh.view(2700, 7450, 2.10)  # X=500..10000 -> sheet 3750..23700
    draw_truss(vb, NODES_B, labels=True, hgt=80)
    vb.R("S-PIPE", -44, -850, 44, -200)
    vb.R("S-WF", 0, -180, 550, 0)
    wf(vb, 1000, -162, H=150, B=75)
    for xt in (7000, 9400):
        wf(vb, xt, -162, H=150, B=75)
    for x in NODES_B:
        z = h(x)
        pts = rot_pts([(x - 25, z), (x + 25, z), (x + 25, z + 100), (x - 25, z + 100)], x, z, ANG)
        vb.PL("S-PURLIN", pts, closed=True)
    vb.tag((1250, -280), 1, 170)
    vb.tag((500, h(500) + 280), 3, 170)
    vb.tag((7000, -340), 5, 170)
    vb.tag((240, -380), 6, 170)
    tag(sh, vb.p(0, -100), "D3", 205)
    tag(sh, vb.p(7000, -60), "D2", 205)
    vb.chain_h([500, 2000, 3250, 4500, 5750, 7000, 8200, 9400, 10000], 0, -560, 88)
    vb.dim((500, 0), (10000, 0), -1160, "9.500 (KK TIPE B)", 96)
    vb.dim((500, 0), (500, h(500)), 440, f"{r5(h(500))}", 92)
    vb.dim((10000, 0), (10000, h(10000)), -540, f"{r5(h(10000))}", 92)

    # ---------------- PANEL 3: CUTTING LIST TIPE A & TIPE B + KUNCI MATERIAL ----------------
    x0 = 24900
    sh.T("A-TXT", "3. DAFTAR POTONG (CUTTING LIST) PER UNIT KK", (x0, 26350), 150, "L")
    sh.T("A-DIM", "Panjang potong net (mm); cek fisik di mal jig sebelum las massal", (x0, 26000), 96, "L")
    rows_a = [["#KODE", "PROFIL", "#PJG (mm)", "#QTY", "#TOT 5"]]
    for k, prof, ln, q in member_list(NODES_A):
        rows_a.append([f"#{k}", prof, f"#{r5(ln)}", f"#{q}", f"#{q*5}"])
    sh.T("A-TXT", "A. TIPE A (5 UNIT: KK-1..5)", (x0, 25550), 114, "L")
    yb = sh.table(x0, 25350, [900, 2550, 1250, 950, 1050], rows_a, rowh=310, hgt=82)

    rows_b = [["#KODE", "PROFIL", "#PJG (mm)", "#QTY", "#TOT 3"]]
    for k, prof, ln, q in member_list(NODES_B):
        rows_b.append([f"#{k}", prof, f"#{r5(ln)}", f"#{q}", f"#{q*3}"])
    sh.T("A-TXT", "B. TIPE B (3 UNIT: KK-6..8)", (x0, yb - 300), 114, "L")
    sh.table(x0, yb - 500, [900, 2550, 1250, 950, 1050], rows_b, rowh=305, hgt=80)

    mat_legend(sh, 31900, 25350, [1, 2, 3, 4, 5, 6, 13, 14, 15], title="KUNCI MATERIAL", rowh=430, hgt=84,
               w=(550, 3500, 650, 4150))
    sh.notes("CATATAN FABRIKASI KUDA-KUDA A-303:", [
        "1. Seluruh ujung profil Hollow SHS 60x60x2,3 & SHS 40x40x2,3 wajib ditutup plat / las rapat (kedap air agar tidak berkarat dari dalam).",
        "2. Buat 1 mal (jig) kuda-kuda di lantai rata; periksa diagonal X=4.500..7.000 & panjang total sebelum las penuh. Las sudut keliling a >= 4 mm (E6013 Dia.2,6 mm).",
        "3. Diagonal \\ (Tipe A: D1..D7, Tipe B: D1..D8): di kantilever bekerja tekan (DCR 0,48) & di backspan bekerja tarik (DCR 0,47) — sudah aman SNI. Dilarang membalik!",
        "4. Sambungan chord D4 hanya di X=4.500 (titik momen kecil), menggunakan plat simpul 4 sisi t=6 mm las penuh.",
    ], hgt=98)
    return sh


# =============================================================================
# 6. LEMBAR A-304 — DETAIL SAMBUNGAN I (D1..D5)
# =============================================================================
def sheet_a304():
    sh = Sheet("A-304", "DETAIL SAMBUNGAN STRUKTUR I (D1 s/d D5)",
               "D1 SADDLE KONTAINER | D2 BALOK KM | D3 KEPALA KOLOM K1/K3 | D4 SAMBUNGAN CHORD | D5 BUHUL & WEB",
               "1:5 / 1:10")
    sh.panel(1200, 16000, 14100, 26750, "D1. DETAIL TUMPUAN SADDLE PAD ATAS KONTAINER",
             "SKALA 1:10 | 11 unit di atas dinding 40 ft & 20 ft (celah 186-200 mm)")
    sh.panel(14300, 16000, 27200, 26750, "D2. DETAIL TUMPUAN ATAS BALOK TRANSFER KM",
             "SKALA 1:10 | 2 btg WF 150x75x5x7 L=4.800 di atas dinding KM")
    sh.panel(27400, 16000, 40800, 26750, "D3. DETAIL KEPALA KOLOM PIPA K1 & K3 KE KK-6/KK-8",
             "SKALA 1:10 | Pipa 3\" SCH40 + Head Plate t=14 + Bracket WF 150")
    sh.panel(1200, 5350, 14100, 15800, "D4. DETAIL SAMBUNGAN CHORD DI X=4.500 (SPLICE)",
             "SKALA 1:6 | Plat bungkus 4 sisi t=6 mm las keliling + plat buhul")
    sh.panel(14300, 5350, 27200, 15800, "D5. DETAIL BUHUL TOP & BOTTOM CHORD (WEB \\)",
             "SKALA 1:6 | Titik temu SHS 60x60 + web vertikal & diagonal 40x40")
    sh.panel(27400, 5350, 40800, 15800, "KUNCI MATERIAL & RINGKASAN LAS / BAUT (D1..D5)",
             "Semua baut struktural = M16 Gr.8.8 | Semua las = E6013 a >= 4 mm")

    # ---- D1: Saddle Pad atas kontainer (kotak 1200..14100, 16000..26750 -> gambar 1650..13800, 16400..25300) ----
    v = sh.view(5500, 19300, 10.0)
    v.R("A-EXIST", -260, -230, 260, 0)
    v.T("A-EXIST", "TOP RAIL / DINDING KONTAINER", (0, -125), 88, "M")
    v.R("S-PLATE", -95, 0, 95, 12)
    v.HR("S-PLATE", -95, 0, 95, 12)
    wf(v, 0, 12, H=150, B=75)
    v.R("S-PLATE", -110, 162, 110, 174)
    v.HR("S-PLATE", -110, 162, 110, 174)
    v.R("S-PLATE", -110, 174, 110, 186)
    v.R("S-TRUSS", -220, 186, 220, 246)
    v.R("S-TRUSS", -30, 246, 30, 500)
    bolt(v, -75, 174, d=16, length=60)
    bolt(v, 75, 174, d=16, length=60)
    v.weld((-50, 12), "a4 keliling", 84, "L")
    v.weld((30, 246), "a4 keliling", 84, "R")
    v.tag((-150, 420), 1, 155)
    v.tag((-110, 90), 4, 155)
    v.tag((165, 15), 14, 155)
    v.tag((145, 210), 15, 155)
    v.leader("A-TXT", (37, 80), [(8400, 23800)], ["WF 150x75x5x7 (Tag 4)", "L=1.150 mm searah dinding"], 88, "R")
    v.leader("A-TXT", (95, 6), [(8400, 21800)], ["Plat landas 190x150x12 (Tag 14)", "las penuh ke kontainer"], 88, "R")
    v.leader("A-TXT", (75, 200), [(8400, 19800)], ["2x Baut M16 Gr.8.8 (Tag 15)", "+ plat ganjal setel t=10"], 88, "R")
    v.dim((-110, 0), (-110, 186), 300, "CELAH 186", 86)

    # ---- D2: Balok Transfer KM (kotak 14300..27200, 16000..26750) ----
    v = sh.view(18100, 19300, 10.0)
    v.R("A-KM", -160, -230, 160, 0)
    v.T("A-KM", "DINDING KM (150)", (0, -135), 86, "M")
    v.R("S-PLATE", -170, -75, -160, 0)
    v.R("S-PLATE", 160, -75, 170, 0)
    v.R("S-BOLT", -178, -44, 178, -32)
    v.R("S-PLATE", -95, 0, 95, 12)
    v.HR("S-PLATE", -95, 0, 95, 12)
    wf(v, 0, 12, H=150, B=75)
    v.R("S-PLATE", -110, 162, 110, 174)
    v.R("S-TRUSS", -220, 174, 220, 234)
    v.R("S-TRUSS", -30, 234, 30, 490)
    bolt(v, -75, 168, d=16, length=55)
    bolt(v, 75, 168, d=16, length=55)
    bolt(v, -65, -40, d=12, length=120)
    bolt(v, 65, -40, d=12, length=120)
    v.tag((-120, 90), 5, 155)
    v.tag((165, 10), 14, 155)
    v.tag((145, 195), 15, 155)
    v.leader("A-TXT", (37, 85), [(21200, 23800)], ["WF 150x75x5x7 (Tag 5)", "L=4.800 mm (overhang 0,9m)"], 86, "R")
    v.leader("A-TXT", (75, 190), [(21200, 21700)], ["2x Baut M16 Gr.8.8 (Tag 15)", "ikat bottom chord KK-6..8"], 86, "R")
    v.leader("A-TXT", (65, -40), [(21200, 18200)], ["Opsi A: Dynabolt ke RING BALK BETON", "Opsi B (Hebel): Through-Bolt M12 + Pelipit"], 82, "R")

    # ---- D3: Kepala kolom K1/K3 (kotak 27400..40800, 16000..26750) ----
    v = sh.view(29400, 18800, 8.8)
    v.R("S-PIPE", -44.45, -220, 44.45, 0)
    v.R("S-PLATE", -100, 0, 100, 14)
    v.HR("S-PLATE", -100, 0, 100, 14)
    v.PL("S-PLATE", [(44.45, 0), (394, 0), (44.45, -250)], closed=True)
    v.R("S-WF", -50, 14, 550, 164)
    v.L("S-WF", (-50, 21), (550, 21))
    v.L("S-WF", (-50, 157), (550, 157))
    v.R("S-PLATE", 44.45, 14, 52, 164)
    v.R("S-TRUSS", 300, 164, 580, 224)
    v.R("S-TRUSS", 470, 224, 530, 500)
    bolt(v, 360, 164, d=16, length=50)
    bolt(v, 440, 164, d=16, length=50)
    v.weld((44.45, 0), "a7 keliling + haunch", 80, "R")
    v.tag((-130, -120), 22, 155)
    v.tag((230, 90), 6, 155)
    v.tag((635, 380), 1, 155)
    v.leader("A-TXT", (250, 164), [(35200, 23800)], ["Bracket WF150+Haunch 250x350x8 (Tag 6)", "+ stiffener web t=8 mm"], 82, "R")
    v.leader("A-TXT", (100, 7), [(35200, 21800)], ["Head Plate 200x200x14 (Tag 6)", "di ujung atas pipa K1/K3"], 86, "R")
    v.leader("A-TXT", (440, 185), [(35200, 19800)], ["2x Baut M16 (Tag 15)", "ke ujung bawah KK-6 / KK-8"], 86, "R")

    # ---- D4: Sambungan chord X=4.500 (kotak 1200..14100, 5350..15800) ----
    v = sh.view(5300, 9400, 12.0)
    v.R("S-TRUSS", -300, -30, -2, 30)
    v.R("S-TRUSS", 2, -30, 300, 30)
    v.L("A-CENTER", (0, -120), (0, 230))
    v.R("S-PLATE", -150, -36, 150, -30)
    v.R("S-PLATE", -150, 30, 150, 36)
    v.R("S-PLATE", -150, -24, 150, 24)
    v.HR("S-PLATE", -150, -36, 150, -30)
    v.HR("S-PLATE", -150, 30, 150, 36)
    v.R("S-WEB", -20, 36, 20, 220)
    v.weld((-150, 30), "a4 keliling", 86, "L")
    v.weld((150, -30), "a4 keliling", 86, "R")
    v.tag((-230, 0), 1, 155)
    v.tag((0, -170), 13, 155)
    v.dim((-150, -36), (150, -36), -300, "PLAT BUNGKUS L=300", 88)
    v.leader("A-TXT", (80, 24), [(9100, 13400)], ["Plat sambung 4 sisi t=6 (Tag 13)", "300 x 52 x 6 mm las penuh"], 88, "R")
    v.leader("A-TXT", (0, 150), [(9100, 11400)], ["Las pada posisi X=4.500", "(dekat fly-brace, momen kecil)"], 88, "R")

    # ---- D5: Buhul Top/Bottom Chord + Web Diagonal (\) (kotak 14300..27200, 5350..15800) ----
    v = sh.view(18200, 8200, 12.0)
    v.R("S-TRUSS", -240, 0, 260, 60)
    v.R("S-WEB", -20, 60, 20, 310)
    pa, pb = (-220, 280), (-20, 60)
    dx, dy = pb[0] - pa[0], pb[1] - pa[1]
    ln = math.hypot(dx, dy)
    nx, ny = -dy / ln * 20, dx / ln * 20
    v.PL("S-WEB", [(pa[0] + nx, pa[1] + ny), (pb[0] + nx, pb[1] + ny), (pb[0] - nx, pb[1] - ny), (pa[0] - nx, pa[1] - ny)], closed=True)
    v.PL("S-PLATE", [(-60, 60), (45, 60), (45, 145), (-60, 145)], closed=True)
    v.weld((-20, 110), "a4 keliling", 86, "L")
    v.tag((160, 30), 1, 155)
    v.tag((-150, 220), 2, 155)
    v.tag((25, 110), 13, 155)
    v.leader("A-TXT", (-20, 220), [(21800, 13400)], ["Web V & Diagonal \\ (Tag 2)", "SHS 40x40x2,3 potong siku 8,0°"], 88, "R")
    v.leader("A-TXT", (45, 100), [(21800, 11600)], ["Plat buhul t=6 (Tag 13)", "dipasang bila sudut temu rapat"], 88, "R")
    v.leader("A-TXT", (180, 60), [(21800, 9800)], ["Bottom Chord SHS 60x60x2,3 (Tag 1)", "pola diagonal \\ (DCR 0,48 AMAN)"], 86, "R")

    # ---- PANEL 6: KUNCI MATERIAL D1..D5 ----
    mat_legend(sh, 27650, 14350, [1, 2, 4, 5, 6, 13, 14, 15, 22], title="MATERIAL DETAIL D1 s/d D5", rowh=480, hgt=90,
               w=(650, 5100, 800, 6350))
    sh.notes("CATATAN SAMBUNGAN A-304:", [
        "1. D1 & D2: seluruh kontainer dan dinding KM diukur elevasinya dengan waterpass laser sebelum mengelas Saddle Pad (pakai plat ganjal 14 bila selisih > 3 mm).",
        "2. D3: cek posisi as K1 & K3 terhadap garis KK-6 & KK-8; bracket WF 150 harus rata (waterpass) dengan atas Saddle Pad.",
        "3. D4: dilarang menyambung chord di bentang kantilever X=2.000..4.000 atau tepat di atas tumpuan X=7.000.",
        "4. D5: semua potongan miring diagonal harus rapat (celah <= 2 mm sebelum dilas); las keliling a >= 4 mm.",
    ], hgt=98)
    return sh


# =============================================================================
# 7. LEMBAR A-305 — DETAIL SAMBUNGAN II (D6..D10)
# =============================================================================
def sheet_a305():
    sh = Sheet("A-305", "DETAIL SAMBUNGAN STRUKTUR II (D6 s/d D10)",
               "D6 GORDING-CLEAT | D7 IKATAN ANGIN Dia.12+TB | D8 SAGROD Dia.12 | D9 V FLY-BRACE & KOPPEL | D10 ANGKUR UPLIFT",
               "1:5 / 1:10")
    sh.panel(1200, 16000, 14100, 26750, "D6. DETAIL GORDING CNP 100 & CLEAT SIKU L50",
             "SKALA 1:5 | Dudukan di titik buhul top chord, miring 8,0°")
    sh.panel(14300, 16000, 27200, 26750, "D7. DETAIL IKATAN ANGIN Dia.12 FULL + TURNBUCKLE M12",
             "SKALA 1:7 | 3 Bay x 2 Petak | Plat telinga t=6 mm | DCR=0,37")
    sh.panel(27400, 16000, 40800, 26750, "D8. DETAIL SAGROD Dia.12 FULL ANTAR GORDING",
             "SKALA 1:5 | 7 Jalur menerus di tengah bentang gording | DCR=0,12")
    sh.panel(1200, 5350, 14100, 15800, "D9. DETAIL V FLY-BRACE L40 & KOPPEL SHS 40 (X=4.500)",
             "SKALA 1:15 | Bracing kaku tekan-tarik pengunci bottom chord")
    sh.panel(14300, 5350, 27200, 15800, "D10. DETAIL ANGKUR UPLIFT & TWIST-LOCK 40 ft",
             "SKALA 1:45 | 3 Titik kaki kanan 40 ft (tahan uplift 71,0 kN)")
    sh.panel(27400, 5350, 40800, 15800, "KUNCI MATERIAL & KONTROL KUALITAS (D6..D10)",
             "WAJIB SIGMAT: Dia.12 = 12,0 mm (tolak banci 10,5 mm!)")

    # ---- D6: Gording + Cleat (f=19) ----
    v = sh.view(4600, 19800, 19.0)
    tc = rot_pts([(-140, -60), (140, -60), (140, 0), (-140, 0)], 0, 0, ANG)
    v.PL("S-TRUSS", tc, closed=True)
    angle_sec(v, 0, 0, b=55, t=6, lay="S-PLATE", rot=ANG, sx=1, sy=1)
    cnp(v, -50, -50 * SLOPE, rot=ANG, H=100, B=50, C=20, t=2.3, lay="S-PURLIN", mirror=False)
    bolt(v, -25, 50, d=12, length=65, vertical=False)
    v.weld((55, 5), "a4", 88, "R")
    v.tag((-95, 55), 3, 155)
    v.tag((50, 25), 12, 155)
    v.tag((-80, -35), 1, 155)
    v.leader("A-TXT", (-30, 95), [(8300, 23800)], ["CNP 100x50x20x2,3 (Tag 3)", "hadapkan bibir ke arah atas"], 88, "R")
    v.leader("A-TXT", (30, 35), [(8300, 21800)], ["Cleat L50x50x5 L=100 (Tag 12)", "las ke top chord + 2x baut M12"], 88, "R")
    v.leader("A-TXT", (90, -20), [(8300, 19800)], ["Top Chord SHS 60x60x2,3 (Tag 1)", "tepat di titik buhul web"], 88, "R")

    # ---- D7: Ikatan Angin + Turnbuckle (f=13.5, di kotak 14300..27200) ----
    v = sh.view(20750, 21200, 13.5)
    v.R("S-TRUSS", -330, -40, -270, 80)
    v.R("S-TRUSS", 270, -40, 330, 80)
    v.PL("S-PLATE", [(-270, -15), (-205, 5), (-205, 35), (-270, 55)], closed=True)
    v.PL("S-PLATE", [(270, -15), (205, 5), (205, 35), (270, 55)], closed=True)
    v.C("A-TXT", (-225, 20), 10)
    v.C("A-TXT", (225, 20), 10)
    v.R("S-BRACE", -225, 14, -70, 26)
    v.R("S-BRACE", 70, 14, 225, 26)
    v.R("A-TXT", -70, 0, 70, 40)
    v.R("A-EXIST", -50, 12, 50, 28)
    v.weld((-270, 55), "a4 keliling", 84, "L")
    v.tag((-145, 20), 7, 155)
    v.tag((0, 75), 8, 155)
    v.tag((-235, -35), 13, 155)
    v.leader("A-TXT", (0, 40), [(19600, 24000)], ["Turnbuckle M12 (Tag 8) — 12 pcs", "kencangkan + mur pengunci"], 88, "R")
    v.leader("A-TXT", (-145, 14), [(18300, 18200)], ["Besi Polos Dia.12 FULL (Tag 7)", "ulir ujung + kait mata + las"], 88, "L")
    v.leader("A-TXT", (230, 5), [(21800, 18200)], ["Plat telinga t=6 (Tag 13)", "lubang Dia.14"], 88, "R")

    # ---- D8: Sagrod Dia.12 (f=19, kotak 27400..40800) ----
    v = sh.view(31000, 20600, 19.0)
    cnp(v, 0, 0, rot=ANG, H=100, B=50, C=20, t=2.3, lay="S-PURLIN", mirror=False)
    v.R("S-SAGROD", -55, 44, 130, 56)
    v.R("S-BOLT", -16, 40, -2, 60)
    v.R("S-BOLT", 4, 40, 18, 60)
    v.T("A-TXT", "<- BAWAH", (-55, 78), 80, "R")
    v.T("A-TXT", "ATAS ->", (135, 78), 80, "L")
    v.tag((75, 50), 9, 155)
    v.tag((25, 115), 3, 155)
    v.leader("A-TXT", (95, 50), [(34600, 24000)], ["Sagrod Dia.12 FULL (Tag 9)", "lubang badan CNP Dia.14"], 88, "R")
    v.leader("A-TXT", (12, 60), [(34600, 22100)], ["Mur M12 GANDA + ring datar", "di kiri-kanan badan CNP"], 88, "R")
    v.leader("A-TXT", (25, 0), [(34600, 19400)], ["7 jalur menerus (X=500/2.000..10.000)", "6 btg @12m potong per bay + mur ganda"], 84, "R")

    # ---- D9: V Fly-Brace & Koppel (f=5.8, kotak 1200..14100) ----
    v = sh.view(5250, 8600, 5.8)
    cnp(v, -620, 420, rot=0, H=100, B=50, C=20, t=2.3, lay="S-PURLIN", mirror=False)
    cnp(v, 620, 420, rot=0, H=100, B=50, C=20, t=2.3, lay="S-PURLIN", mirror=True)
    v.R("S-TRUSS", -30, 0, 30, 420)
    shs(v, 0, -30, 60, 2.3, "S-TRUSS")
    v.R("S-KOPPEL", -640, -20, -30, 20)
    v.R("S-KOPPEL", 30, -20, 640, 20)
    for sx in (-1, 1):
        v.PL("S-FLY", [(sx * 30, 15), (sx * 540, 420), (sx * 580, 420), (sx * 30, -20)], closed=True)
    v.R("S-PLATE", -50, -35, 50, 50)
    v.weld((30, 10), "a4", 84, "R")
    v.tag((0, -105), 1, 155)
    v.tag((-350, -65), 10, 155)
    v.tag((-320, 250), 11, 155)
    v.tag((590, 490), 3, 155)
    v.leader("A-TXT", (300, 220), [(9250, 13600)], ["V Fly-Brace L40x40x4 (Tag 11)", "12 pcs di KK-1..KK-6 @X=4.500"], 86, "R")
    v.leader("A-TXT", (300, 0), [(9250, 11700)], ["Koppel SHS 40x40x2,3 (Tag 10)", "menerus Y=0..16.500"], 86, "R")
    v.leader("A-TXT", (30, -45), [(9250, 9800)], ["Bottom Chord SHS 60x60x2,3", "(Tag 1) + plat gusset t=6"], 86, "R")

    # ---- D10: Angkur Uplift & Twist-Lock 40 ft (f=2.0, kotak 14300..27200) ----
    v = sh.view(17800, 7600, 2.0)
    v.L("A-TXT", (-500, 0), (1300, 0))
    v.R("A-CONC", 150, -600, 750, 0)
    v.T("A-CONC", "BLOK 600³", (370, -300), 82, "M")
    v.R("A-EXIST", -200, 100, 600, 1400)
    v.R("A-EXIST", -200, 1500, 600, 2800)
    v.T("A-EXIST", "40 ft Lt.1", (200, 750), 84, "M")
    v.T("A-EXIST", "40 ft Lt.2", (200, 2150), 84, "M")
    v.R("S-BOLT", -160, 1380, -40, 1520)
    v.R("S-BOLT", 440, 1380, 560, 1520)
    v.R("S-PLATE", 450, 0, 680, 120)
    bolt(v, 580, -60, d=22, length=380)
    v.tag((580, 320), 16, 155)
    v.leader("A-TXT", (560, 1450), [(20800, 13200)], ["Twist-Lock Lt.1-Lt.2 (Tag 16)", "8 pcs dikunci mati semua sudut!"], 88, "R")
    v.leader("A-TXT", (580, 60), [(20800, 11000)], ["3 Titik Angkur Kaki Kanan 40 ft", "(Y=0, 6.000, 12.000) | 2x M16"], 88, "R")
    v.leader("A-TXT", (350, -300), [(20800, 8800)], ["Blok Beton K-225 600x600x600", "(HOLD - menunggu persetujuan klien)"], 88, "R")

    mat_legend(sh, 27650, 14350, [1, 3, 7, 8, 9, 10, 11, 12, 13, 16], title="MATERIAL DETAIL D6 s/d D10", rowh=450, hgt=88,
               w=(650, 5100, 800, 6350))
    sh.notes("CATATAN BRACING & UPLIFT A-305:", [
        "1. D7 & D8: besi Dia.12 WAJIB Dia.12 FULL SNI (ukur dengan sigmat = 12,0 mm; TOLAK besi banci 10,5 mm karena kapasitas turun -23%).",
        "2. D7: atur putaran 12 turnbuckle M12 sampai X-bracing tegang merata (tidak kendur) sebelum memasang spandek.",
        "3. D9: dilarang keras mengganti Koppel SHS 40x2,3 atau V Fly-Brace L40x40x4 dengan besi bulat Dia.12 karena keduanya memikul gaya tekan penahan tekuk.",
        "4. D10: gaya tarik angkat angin/kantilever total 71,0 kN; Twist-Lock Lt.1-Lt.2 + 3 blok angkur wajib terpasang sebelum pemasangan spandek.",
    ], hgt=98)
    return sh


# =============================================================================
# 8. LEMBAR A-306 — DETAIL PENUTUP ATAP, TALANG & PIPA (D11..D15)
# =============================================================================
def sheet_a306():
    sh = Sheet("A-306", "DETAIL PENUTUP ATAP, TALANG & PIPA TURUN (D11..D15)",
               "D11 SPANDEK+FOIL+SDS | D12 TALANG TEPI RENDAH | D13 TEPI TINGGI | D14 TEPI SAMPING | D15 OUTLET & PIPA",
               "1:4 / 1:8")
    sh.panel(1200, 16000, 14100, 26750, "D11. DETAIL SUSUNAN SPANDEK, FOIL & SEKRUP SDS",
             "SKALA 1:4 | Urutan dari bawah: CNP 100 -> Bubble Foil -> Spandek -> SDS 50")
    sh.panel(14300, 16000, 27200, 26750, "D12. DETAIL TALANG SISI RENDAH & PENGGANTUNG",
             "SKALA 1:7 | X=1.650-2.000 (40 ft) & X=150-500 (20 ft) | i=1:200")
    sh.panel(27400, 16000, 40800, 26750, "D13. DETAIL TEPI TINGGI X=10.000 (PENUTUP/STOP-END)",
             "SKALA 1:6 | Overstek 200 mm + tekuk ke atas anti-tampias")
    sh.panel(1200, 5350, 14100, 15800, "D14. DETAIL TEPI SAMPING (KK-1 & KK-8) + LISPLANG",
             "SKALA 1:8 | Overstek samping 250 mm (depan) / 1.100 mm (belakang)")
    sh.panel(14300, 5350, 27200, 15800, "D15. DETAIL OUTLET TALANG & PIPA PVC AW Dia.4\"",
             "SKALA 1:8 | O1 (sudut 40 ft) & O2 (samping K3) + saringan daun")
    sh.panel(27400, 5350, 40800, 15800, "KUNCI MATERIAL PENUTUP ATAP & TALANG (D11..D15)",
             "Spandek 2 ukuran (16x8,4 m + 8x9,9 m) hemat sisa potong")

    # ---- D11: Spandek + Foil + SDS (f=20 -> lebar 350*20=7000, kotak 1200..14100) ----
    v = sh.view(4900, 19800, 20.0)
    cnp(v, -30, -100, rot=0, H=100, B=50, C=20, t=2.3, lay="S-PURLIN", mirror=False)
    v.R("A-FOIL", -130, 1, 160, 7)
    pts_sp = []
    for k in range(-2, 3):
        xc = k * 70
        pts_sp += [(xc - 35, 8), (xc - 20, 8), (xc - 14, 34), (xc + 14, 34), (xc + 20, 8), (xc + 35, 8)]
    v.PL("A-SHEET", pts_sp)
    v.R("S-BOLT", -3, -15, 3, 42)
    v.R("S-BOLT", -9, 34, 9, 39)
    v.R("S-BOLT", -8, 42, 8, 48)
    v.tag((0, -50), 3, 155)
    v.tag((-105, 4), 18, 155)
    v.tag((70, 25), 17, 155)
    v.tag((0, 68), 19, 155)
    v.leader("A-TXT", (3, 44), [(8700, 23800)], ["Sekrup SDS 12-24x50 + EPDM (Tag 19)", "WAJIB puncak gelombang (4/lbr/gording)"], 86, "R")
    v.leader("A-TXT", (85, 30), [(8700, 22000)], ["Spandek AZ 0,40 mm RD-760 (Tag 17)", "tumpang samping 1 gelombang"], 86, "R")
    v.leader("A-TXT", (120, 4), [(8700, 20200)], ["Bubble Foil 4 mm (Tag 18)", "tumpang 100 mm, mengkilap ke bawah"], 86, "R")
    v.leader("A-TXT", (20, -50), [(8700, 18400)], ["Gording CNP 100x50x20x2,3 (Tag 3)"], 86, "R")

    # ---- D12: Talang tepi rendah (f=13.5 -> x=-360 di 19500-4860=14640 > 14300) ----
    v = sh.view(19500, 20200, 13.5)
    v.R("S-TRUSS", 0, -60, 200, 0)
    cnp(v, 0, 0, rot=ANG, H=100, B=50, C=20, t=2.3, lay="S-PURLIN", mirror=False)
    v.PL("A-SHEET", [(-120, 105 - 120 * SLOPE), (180, 105 + 180 * SLOPE)])
    v.PL("A-SHEET", [(-120, 130 - 120 * SLOPE), (180, 130 + 180 * SLOPE)])
    v.PL("A-GUTTER", [(-350, 90), (-350, -40), (-30, -40), (-30, 80)], width=4)
    v.PL("S-PLATE", [(-360, 95), (-360, -52), (-20, -52), (-20, 105), (40, 105)])
    v.tag((-180, -45), 20, 155)
    v.tag((90, 145), 17, 155)
    v.tag((30, 50), 3, 155)
    v.leader("A-TXT", (-30, 20), [(22400, 23800)], ["Talang Plat Galvalum 0,40 (Tag 20)", "350x130 mm, kemiringan 1:200"], 86, "R")
    v.leader("A-TXT", (-120, 95), [(22400, 21800)], ["Overstek spandek 120 mm", "masuk ke tengah talang + tekuk 15°"], 86, "R")
    v.leader("A-TXT", (-20, -52), [(22400, 18000)], ["Penggantung plat strip 30x3 @800", "dibaut ke ujung gording / chord"], 86, "R")

    # ---- D13: Tepi tinggi X=10.000 (f=15, kotak 27400..40800) ----
    v = sh.view(31000, 20200, 15.0)
    v.R("S-TRUSS", -200, -60, 0, 0)
    cnp(v, -50, -50 * SLOPE, rot=ANG, H=100, B=50, C=20, t=2.3, lay="S-PURLIN", mirror=False)
    v.PL("A-SHEET", [(-180, 105 - 180 * SLOPE), (200, 105 + 200 * SLOPE)])
    v.PL("A-SHEET", [(-180, 135 - 180 * SLOPE), (200, 135 + 200 * SLOPE), (200, 175 + 200 * SLOPE)])
    v.PL("A-GUTTER", [(170, 175 + 200 * SLOPE), (210, 175 + 200 * SLOPE), (210, 40), (170, 40)], width=4)
    v.R("S-BOLT", -25, 95, -19, 148)
    v.tag((55, 165), 17, 155)
    v.tag((250, 95), 20, 155)
    v.tag((-25, 50), 3, 155)
    v.leader("A-TXT", (200, 175), [(35200, 23800)], ["Ujung atas spandek ditekuk ke atas", "(stop-end) + flashing penutup tepi"], 86, "R")
    v.leader("A-TXT", (-22, 145), [(35200, 21800)], ["Sekrup SDS setiap puncak gelombang", "pada gording tepi atas (G9)"], 86, "R")
    v.leader("A-TXT", (0, -30), [(35200, 19400)], ["Overstek ujung tinggi 200 mm", "dari as gording G9 (X=10.000)"], 86, "R")

    # ---- D14: Tepi samping KK-1 / KK-8 (f=12, kotak 1200..14100, 5350..15800) ----
    v = sh.view(5100, 9400, 12.0)
    v.R("S-TRUSS", -30, -140, 30, 0)
    v.R("S-PURLIN", -300, 0, 250, 100)
    v.R("A-FOIL", -300, 100, 250, 106)
    v.PL("A-SHEET", [(-300, 130), (260, 130), (260, 106), (-300, 106)], closed=True)
    v.PL("A-GUTTER", [(190, 140), (270, 140), (270, -30), (245, -30)], width=4)
    v.tag((0, -85), 1, 155)
    v.tag((-120, 50), 3, 155)
    v.tag((120, 145), 17, 155)
    v.tag((310, 45), 20, 155)
    v.dim((0, 0), (250, 0), -260, "OVERSTEK 250 (KK-1)", 86)
    v.leader("A-TXT", (270, 80), [(8800, 13400)], ["Flashing tepi samping (lisplang)", "dikeling @400 mm ke puncak spandek"], 86, "R")
    v.leader("A-TXT", (-180, 100), [(8800, 11400)], ["Overstek gording:", "depan KK-1 = 250 | blkg KK-8 = 1.100"], 86, "R")

    # ---- D15: Outlet & Pipa PVC (f=11.5, oy=11600 -> pipa bawah -420 = 6770 >> 5350!) ----
    v = sh.view(17500, 11600, 11.5)
    v.R("A-GUTTER", -220, 0, 220, 140)
    v.R("A-GUTTER", -210, 10, 210, 140)
    v.ARC("S-BOLT", (0, 10), 75, 0, 180)
    v.R("S-PIPE", -57, -140, 57, 10)
    v.R("S-PIPE", -62, -260, 62, -140)
    v.R("S-PIPE", -57, -420, 57, -260)
    v.R("S-PLATE", -85, -340, 85, -320)
    v.tag((-140, 75), 20, 155)
    v.tag((0, -340), 21, 155)
    v.leader("A-TXT", (40, 55), [(21400, 13800)], ["Saringan daun kawat/PVC", "di setiap lubang outlet O1 & O2"], 86, "R")
    v.leader("A-TXT", (57, -70), [(21400, 11400)], ["Corong outlet + lem PVC + sealant", "ke pipa PVC AW Dia.4\" (Tag 21)"], 86, "R")
    v.leader("A-TXT", (85, -330), [(21400, 8800)], ["Klem pipa galvanis @1.500 mm", "ke kolom K3 / kolom sudut 40 ft"], 86, "R")

    mat_legend(sh, 27650, 14350, [1, 3, 17, 18, 19, 20, 21], title="MATERIAL DETAIL D11 s/d D15", rowh=480, hgt=90,
               w=(650, 5100, 800, 6350))
    sh.notes("CATATAN PENUTUP ATAP A-306:", [
        "1. D11: gunakan obeng/bor dengan pembatas torsi agar ring karet EPDM tidak pecah atau terlalu penyok.",
        "2. D12: cek aliran air talang dengan selang uji sebelum serah terima; pastikan tidak ada genangan di sambungan.",
        "3. D13: tekuk ujung atas spandek (+/-25 mm) memakai tang penekuk sebelum flashing dipasang agar air hujan terdorong angin tidak masuk.",
        "4. D15: pipa P1 memiliki jalur mendatar i=1% di bawah KK-1 menuju kolom sudut 40 ft; pasang klem tiap 1.500 mm.",
    ], hgt=98)
    return sh


# =============================================================================
# 9. LEMBAR A-307 — METODE PEMASANGAN (12 LANGKAH) + TOLERANSI + K3
# =============================================================================
def step_box(sh, x, y, w, hgt, num, title, detail, mat_str):
    sh.R("A-TBL", x, y - hgt, x + w, y)
    sh.R("S-TRUSS", x, y - 550, x + w, y)
    sh.T("A-REV", f"TAHAP {num}", (x + 150, y - 275), 115, "ML")
    sh.T("A-TXT", title, (x + 1450, y - 275), 115, "ML")
    sh.TB("A-TXT", detail, (x + 180, y - 820), 94, gap=1.48)
    sh.T("A-DIM", f"Material: {mat_str}", (x + 180, y - hgt + 210), 86, "L")


def sheet_a307():
    sh = Sheet("A-307", "METODE PEMASANGAN ATAP V6-LIGHT SNI (12 LANGKAH)",
               "URUTAN KERJA FABRIKASI & ERECTION | PERANCAH SEMENTARA | TOLERANSI | SYARAT K3",
               "SKEMA")
    # Diagram alur 4 fase di atas
    phases = [
        ("FASE 1: PERSIAPAN & FABRIKASI", "Langkah 1 - 3 | Di bengkel / bawah", "A-DIM"),
        ("FASE 2: TUMPUAN & ANGKAT KK", "Langkah 4 - 6 | Perancah aktif", "S-WF"),
        ("FASE 3: GORDING & BRACING", "Langkah 7 - 9 | Kunci sebelum bongkar", "S-BRACE"),
        ("FASE 4: PENUTUP & UJI AIR", "Langkah 10 - 12 | Serah terima", "A-GUTTER"),
    ]
    for i, (t1, t2, lay) in enumerate(phases):
        x = 1500 + i * 9850
        sh.R(lay, x, 25450, x + 9200, 26550)
        sh.T(lay, t1, (x + 4600, 26150), 118, "M")
        sh.T("A-TXT", t2, (x + 4600, 25720), 96, "M")
        if i < 3:
            sh.L("A-TXT", (x + 9200, 26000), (x + 9850, 26000))

    steps = [
        (1, "CEK MATERIAL (SIGMAT) & KONTAINER",
         ["- Ukur tebal besi: SHS >= 2,3 mm, CNP = 2,3 mm SNI",
          "  aktual, Dia.12 = 12,0 mm penuh (tolak banci!).",
          "- Ukur elevasi atap 40 ft, 20 ft, KM & K1/K3."], "Tag 1..22"),
        (2, "FABRIKASI 8 UNIT KUDA-KUDA DI MAL",
         ["- Buat 1 mal rata, pasang chord & diagonal (\\).",
          "- Cek panjang & tinggi tiap titik buhul.",
          "- Tutup semua ujung hollow, las a >= 4 mm."], "Tag 1, 2, 13"),
        (3, "PRIMER ANTI-KARAT & CAT AWAL",
         ["- Gerinda halus bekas las + bersihkan debu/oli.",
          "- Cat 2 lapis primer epoxy / zinc chromate di bawah",
          "  sebelum kuda-kuda diangkat ke atap."], "Epoxy + Cat"),
        (4, "TWIST-LOCK & ANGKUR UPLIFT 40 ft",
         ["- Kunci mati 8x Twist-Lock antara Lt.1 & Lt.2.",
          "- Pasang 3 titik angkur kaki kanan 40 ft (A1..A3)",
          "  (blok beton 600³ bila sudah disetujui klien)."], "Tag 16"),
        (5, "PASANG SADDLE, BALOK KM & BRACKET",
         ["- Las plat landas + 11 Saddle Pad (ganjal waterpass).",
          "- Pasang 2 Balok Transfer KM + dynabolt M12.",
          "- Pasang Bracket WF 150 di kepala kolom K1 & K3."], "Tag 4, 5, 6, 14"),
        (6, "PASANG PERANCAH & ANGKAT KK-1..KK-8",
         ["- Dirikan perancah sementara di area kantilever.",
          "- Angkat KK-1..KK-8, baut M16 sementara di tumpuan,",
          "  luruskan as sesuai jarak 2.400 / 2.250 mm."], "Tag 1, 2, 15"),
        (7, "PASANG 9 GORDING & 7 JALUR SAGROD",
         ["- Las cleat L50 di titik buhul, baut CNP 100.",
          "- Pasang 7 jalur sagrod Ø12 tengah bay gording,",
          "  kencangkan mur ganda kiri-kanan badan CNP."], "Tag 3, 9, 12"),
        (8, "PASANG KOPPEL, FLY-BRACE & X-BRACE",
         ["- Las Koppel SHS 40 menerus di X=4.500 + 12 V Fly-Brace.",
          "- Pasang X-Brace Ø12 di Bay 1, 5, 7 + 12 turnbuckle.",
          "- Baru BONGKAR perancah setelah semua kencang!"], "Tag 7, 8, 10, 11"),
        (9, "KENCANGKAN BAUT, LAS FINAL & TOUCH-UP",
         ["- Kencangkan seluruh baut M16 Gr.8.8 (ring per rata).",
          "- Lakukan las penuh sambungan lapangan.",
          "- Touch-up cat primer & cat akhir semua bekas las."], "Tag 15 + Cat"),
        (10, "PASANG BUBBLE FOIL & SPANDEK (24 LBR)",
         ["- Bentang bubble foil tegak lurus gording, tumpang 100.",
          "- Pasang Spandek No.1 -> 24, coak No.17, belah No.24.",
          "- Sekrup SDS 4 bh/lbr/gording di PUNCAK gelombang."], "Tag 17, 18, 19"),
        (11, "PASANG TALANG, FLASHING & PIPA Ø4\"",
         ["- Pasang talang T1 & T2 kemiringan min. 1:200 ke O1/O2.",
          "- Pasang flashing tepi tinggi (stop-end) & samping.",
          "- Pasang corong, saringan daun & pipa PVC Ø4\"."], "Tag 20, 21"),
        (12, "UJI SIRAM AIR & SERAH TERIMA",
         ["- Uji siram atap & talang dengan selang min. 15 menit.",
          "- Cek kebocoran sekrup, kelurusan tepi & kencang baut.",
          "- Bersihkan gram besi di atas spandek (cegah karat!)."], "Checklist QA"),
    ]
    for idx, (num, tit, det, ms) in enumerate(steps):
        col = idx % 4
        row = idx // 4
        x = 1500 + col * 9850
        y = 25050 - row * 4850
        step_box(sh, x, y, 9350, 4450, num, tit, det, ms)

    # Tabel toleransi & K3 di bagian bawah
    rows_tol = [["PEMERIKSAAN", "TOLERANSI MAKS.", "ALAT UKUR"],
                ["Kelurusan as KK & jarak (2.400 / 2.250)", "± 5 mm", "Meteran + benang"],
                ["Kerataan atas tumpuan Saddle / KM / K1-K3", "± 3 mm", "Waterpass laser"],
                ["Kelendutan kantilever awal setelah lepas perancah", "<= 12 mm", "Benang / waterpass"],
                ["Tebal leher las sudut (fillet)", ">= 4 mm", "Welding gauge"]]
    sh.T("A-TXT", "TOLERANSI PEMASANGAN & QC", (1500, 10200), 145, "L")
    sh.table(1500, 9950, [6800, 2800, 3800], rows_tol, rowh=430, hgt=96)

    sh.T("A-TXT", "SYARAT KESELAMATAN KERJA (K3) DI ATAS KETINGGIAN (+7,4 s/d +9,3 m)", (15600, 10200), 145, "L")
    sh.TB("A-TXT", [
        "1. Wajib full body harness + lanyard terikat ke lifeline di atas kuda-kuda selama erection & pasang spandek.",
        "2. Area parkir di bawah kantilever wajib dipasang barikade / garis pengaman (dilarang ada orang melintas saat angkat beban).",
        "3. Hentikan pekerjaan di atas atap saat angin kencang atau hujan (spandek licin dan berbahaya saat diangkat).",
        "4. Gunakan kaca mata gerinda, kedok las, sarung tangan kulit, serta APAR/karung basah di sekitar area pengelasan kontainer.",
        "5. WAJIB bersihkan seluruh sisa potongan baut, paku, dan serbuk gerinda (gram) dari permukaan spandek setiap akhir hari kerja.",
    ], (15600, 9800), 102, gap=1.65)

    sh.notes("URUTAN KRITIS ANTI-GAGAL (WAJIB DIPATUHI MANDOR):", [
        "1. DILARANG melepas perancah sementara di kantilever (X=2.000..4.500) sebelum Koppel SHS 40 + 12 V Fly-Brace + 3 Bay X-Bracing Ø12 + Gording terpasang penuh.",
        "2. DILARANG menumpuk bundel spandek di satu titik kantilever; bagikan merata di atas zona tumpuan kontainer (X=7.000..9.400).",
    ], hgt=102)
    return sh


# =============================================================================
# 10. LEMBAR A-308 — REKAP MATERIAL ATAP, RUJUKAN DETAIL & KONFIRMASI LAPANGAN
# =============================================================================
def sheet_a308():
    sh = Sheet("A-308", "DAFTAR MATERIAL ATAP (MTO REV.4) & RUJUKAN DETAIL",
               "SINKRON 100% DENGAN BOQ_MTO_Atap_Monopitch_Rev4.csv | BAJA 2.677 kg | TOTAL 3.332 kg",
               "TABEL")
    sh.T("A-TXT", "1. REKAP LENGKAP MATERIAL ATAP V6-LIGHT SNI & RUJUKAN GAMBAR DETAIL (A-301 s/d A-306)", (1500, 26350), 155, "L")
    rows = [["#NO", "#KODE", "MATERIAL & SPESIFIKASI SNI", "#QTY ORDER", "#BERAT", "LOKASI / DETAIL GAMBAR"]]
    data = [
        ("#1", "#F1", "Hollow SHS 60x60x2,3 mm (BJ 37, panjang 6 m)", "#30 btg", "#750,1", "Chord & tiang V@7.000/9.400 (A-303, D1-D5)"),
        ("#2", "#F2", "Hollow SHS 40x40x2,3 mm (BJ 37, panjang 6 m)", "#29 btg", "#473,7", "Web vertikal & diagonal \\ (A-303, D5)"),
        ("#3", "#F3", "CNP 100x50x20x2,3 mm (9 jalur @1.250 mm, 6 m)", "#27 btg", "#675,1", "Gording di titik buhul (A-301, D6, D11)"),
        ("#4", "#F4", "WF 150x75x5x7 (11 Saddle Pad L=1.150 mm)", "#2 btg@12m", "#364,0", "Tumpuan atas kontainer 40 ft & 20 ft (D1)"),
        ("#5", "#F4", "WF 150x75x5x7 (2 Balok Transfer KM L=4.800)", "#(dlm F4)", "#(dlm F4)", "Di atas dinding KM (Ring Balk / Pelipit, D2)"),
        ("#6", "#F4", "Bracket WF 150 + Haunch 250x350x8 + Head Plate", "#2 set", "#(dlm F4)", "Ujung atas kolom K1 & K3, las a=7 (A-303, D3)"),
        ("#7", "#F5", "Besi polos Dia.12 mm FULL (BJTP 280, panjang 12 m)", "#4 btg@12m", "#114,1", "X-Bracing Bay 1, 5, 7 (A-301, D7)"),
        ("#8", "#F5", "Turnbuckle M12 (spanskrup) + mur pengunci", "#12 pcs", "#(dlm F5)", "Penegang X-Bracing 3 Bay x 2 Petak (D7)"),
        ("#9", "#F5", "Besi polos Dia.12 mm FULL + mur ganda M12 (12 m)", "#6 btg@12m", "#(dlm F5)", "7 jalur Sagrod tengah bay gording (D8)"),
        ("#10", "#F6", "Koppel Hollow SHS 40x40x2,3 mm (panjang 6 m)", "#3 btg", "#92,6", "Pengaku memanjang bottom chord X=4.500 (D9)"),
        ("#11", "#F6", "Siku L40x40x4 mm (12x V Fly-Brace, panjang 6 m)", "#3 btg", "#(dlm F6)", "Penahan tekuk di KK-1..KK-6 @X=4.500 (D9)"),
        ("#12", "#F7", "Siku L50x50x5 mm (Cleat gording & koppel, 6 m)", "#3 btg", "#207,4", "Dudukan gording & koppel (D6)"),
        ("#13", "#F7", "Plat buhul / telinga / plat sambung chord t=6 mm", "#(dlm F7)", "#(dlm F7)", "Buhul X-brace, fly-brace & splice X=4.500 (D4, D7)"),
        ("#14", "#F7", "Plat dudukan / base plate t=10-12 mm", "#(dlm F7)", "#(dlm F7)", "Alas saddle, kepala KK, plat setel (D1, D2)"),
        ("#15", "#F7", "Baut M16 (36 set) + Baut M12 (144) + Mur M12 (126)", "#36+144", "#(dlm F7)", "Tumpuan KK, cleat gording & sagrod (D1-D3, D6, D8)"),
        ("#16", "#F7", "8x Twist-Lock Lt.1-Lt.2 + 3 titik angkur 40 ft", "#1 lot", "#(dlm F7)", "Penahan uplift kaki kanan 40 ft (D10)"),
        ("#17", "#G1", "Spandek Galvalum AZ 0,40 RD-760 (16x8,4 + 8x9,9 m)", "#24 lbr", "#590,0", "Penutup atap 2 ukuran (A-302, D11-D14)"),
        ("#18", "#G1", "Bubble Foil 4 mm (alufoil 2 sisi, roll 1,2x25 m)", "#6 roll", "#(dlm G1)", "Di atas gording sebelum spandek (D11)"),
        ("#19", "#G1", "Sekrup SDS 12-24x50 mm + ring karet EPDM", "#~900 pcs", "#(dlm G1)", "4 bh/lbr/gording di puncak gelombang (D11)"),
        ("#20", "#G2", "Talang Galvalum / UPVC 350-400 mm + flashing", "#18 m", "#65,0", "Talang sisi rendah T1 & T2 + flashing (D12-D14)"),
        ("#21", "#G2", "Pipa PVC AW Dia.4\" + knee + saringan + klem", "#2 jalur", "#(dlm G2)", "Downspout O1 & O2 ke tanah (A-302, D15)"),
        ("#22", "#EX", "Kolom Pipa 3\" SCH 40 eksisting (K1 & K3)", "#2 btg", "#(eks)", "Penopang ujung bawah KK-6 & KK-8 (A-301, D3)"),
    ]
    rows.extend(data)
    yb = sh.table(1500, 26000, [800, 1200, 10200, 2400, 1700, 11200], rows, rowh=475, hgt=94)
    for i in range(1, len(rows)):
        cy = 26000 - i * 475 - 237.5
        sh.C("A-NOTE", (1500 + 400, cy), 165)

    # Ringkasan kanan: Indeks Lembar & Konfirmasi Lapangan
    x1 = 30000
    sh.T("A-TXT", "2. INDEKS LEMBAR DETAIL ATAP (A-301..A-308)", (x1, 26350), 150, "L")
    idx_rows = [["#LEMBAR", "ISI GAMBAR"],
                ["#A-301", "Denah rangka atas/bawah + jarak KK 1..8"],
                ["#A-302", "Denah spandek 24 lbr, talang, pipa + Pot. A-A/B-B"],
                ["#A-303", "Kuda-kuda Tipe A & B + Daftar Potong (Cut List)"],
                ["#A-304", "Detail D1..D5: Tumpuan, K1/K3, Chord, Buhul"],
                ["#A-305", "Detail D6..D10: Cleat, X-Brace, Sagrod, Fly-Brace, Uplift"],
                ["#A-306", "Detail D11..D15: Spandek, Talang, Flashing, Pipa"],
                ["#A-307", "Metode pemasangan 12 langkah, toleransi & K3"],
                ["#A-308", "Daftar material MTO Rev.4 & item konfirmasi"]]
    yb2 = sh.table(x1, 26000, [1600, 9200], idx_rows, rowh=450, hgt=95)

    sh.T("A-TXT", "3. ITEM YANG PERLU DIKONFIRMASI DI LAPANGAN", (x1, yb2 - 420), 145, "L")
    sh.TB("A-NOTE", [
        "- Elevasi aktual atas kontainer 40 ft, 20 ft, dan dinding KM.",
        "- Posisi eksisting kolom sudut & ketersediaan Twist-Lock Lt.1-Lt.2.",
        "- Status persetujuan klien untuk 3 blok angkur beton 600³ (HOLD).",
        "- Arah angin dominan lokasi (untuk arah tumpang samping spandek).",
        "- Arah buangan air akhir dari pipa turun P1 & P2 di muka tanah.",
        "- Cek ketebalan aktual material di toko memakai sigmat sebelum potong.",
    ], (x1, yb2 - 800), 96, gap=1.60)

    sh.T("A-TXT", "4. REKAP BERAT & CONSUMABLES TAHAP 2", (x1, 13400), 145, "L")
    sh.TB("A-TXT", [
        "- Total Baja Rangka Atap (F1..F7) : 2.677,0 kg (-41% dr Rev.3)",
        "- Total Penutup & Talang (G1..G2) :   655,0 kg",
        "- GRAND TOTAL BERAT ATAP REV. 4   : 3.332,0 kg",
        "- Kawat Las Tahap 2 (disarankan) : 4 dus (20 kg) E6013 Dia.2,6 mm",
        "- Cat Tahap 2 (disarankan)       : Epoxy Primer + Cat Akhir",
        "- Jadwal                         : Tahap 2 (di luar jadwal 2 minggu Railing)",
    ], (x1, 13000), 96, gap=1.60)

    sh.notes("CATATAN REFERENSI MTO A-308:", [
        "1. Daftar material pada tabel ini identik 100% dengan BOQ_MTO_Atap_Monopitch_Rev4.csv.",
        "2. Nomor Tag (1 s/d 22) pada kolom paling kiri merujuk langsung ke lingkaran bernomor pada seluruh lembar gambar detail A-301 s/d A-306.",
    ], hgt=102)
    return sh


# =============================================================================
# 11. RENDER PDF, AUDIT DXF, PREVIEW PNG & SINKRONISASI RILIS
# =============================================================================
def _draw_dxf_on_fig(dxf_path, dpi=180):
    doc = ezdxf.readfile(dxf_path)
    color_swap = {51: 42, 251: 252, 4: 140, 3: 94, 40: 32, 130: 140, 96: 94}
    for lay in doc.layers:
        if lay.color in color_swap:
            lay.color = color_swap[lay.color]
    msp = doc.modelspace()
    fig = plt.figure(figsize=(16.535, 11.693), dpi=dpi)
    ax = fig.add_axes([0, 0, 1, 1])
    ctx = RenderContext(doc)
    out = MatplotlibBackend(ax)
    cfg = Configuration(background_policy=BackgroundPolicy.WHITE)
    Frontend(ctx, out, config=cfg).draw_layout(msp, finalize=True)
    ax.set_xlim(-200, 42200)
    ax.set_ylim(-200, 29900)
    ax.set_aspect("equal")
    ax.axis("off")
    return fig


def plot_pdf_and_png(dxf_path, pdf_path, png_path=None):
    fig = _draw_dxf_on_fig(dxf_path, dpi=220)
    fig.savefig(pdf_path, format="pdf")
    if png_path:
        fig.savefig(png_path, dpi=220, facecolor="white")
    plt.close(fig)


def main():
    builders = [sheet_a301, sheet_a302, sheet_a303, sheet_a304, sheet_a305, sheet_a306, sheet_a307, sheet_a308]
    os.makedirs(ART_DIR, exist_ok=True)
    rel_2d = os.path.join(ROOT, "release_rev4", "02_Gambar_2D_ISO_A3")
    os.makedirs(rel_2d, exist_ok=True)

    total_err = 0
    pngs_for_montage = []
    dxf_list = []
    for fn in builders:
        sh = fn()
        code_clean = sh.code.replace("-", "")
        dxf_out = os.path.join(ROOT, f"paket_{code_clean}_rev4.dxf")
        pdf_out = os.path.join(ROOT, f"paket_{code_clean}_rev4.pdf")
        png_out = os.path.join(ART_DIR, f"preview_{code_clean}_rev4.png")
        sh.doc.saveas(dxf_out)
        aud = sh.doc.audit()
        total_err += len(aud.errors)
        plot_pdf_and_png(dxf_out, pdf_out, png_out)
        shutil.copy2(dxf_out, os.path.join(rel_2d, os.path.basename(dxf_out)))
        shutil.copy2(pdf_out, os.path.join(rel_2d, os.path.basename(pdf_out)))
        pngs_for_montage.append((sh.code, png_out))
        dxf_list.append(dxf_out)
        print(f"[OK] {sh.code}: {len(sh.msp):4d} entities | audit_err={len(aud.errors)} | PDF={os.path.getsize(pdf_out):,} B")

    # Gabung 8 lembar menjadi 1 PDF VEKTOR ASLI (tajam di segala zoom!)
    bundle_pdf = os.path.join(ROOT, "Paket_Detail_Atap_V6_Light_Rev4.pdf")
    with PdfPages(bundle_pdf) as pdf:
        for dxf_p in dxf_list:
            fig_v = _draw_dxf_on_fig(dxf_p, dpi=220)
            pdf.savefig(fig_v)
            plt.close(fig_v)
    shutil.copy2(bundle_pdf, os.path.join(rel_2d, os.path.basename(bundle_pdf)))
    print(f"[OK] Combined Vector PDF: {bundle_pdf} ({os.path.getsize(bundle_pdf):,} B)")

    # Buat 2 gambar montage (4 lembar per gambar) agar mudah dicek visualnya
    import matplotlib.image as mpimg
    for idx, grp in enumerate([pngs_for_montage[:4], pngs_for_montage[4:]], 1):
        fig, axes = plt.subplots(2, 2, figsize=(16, 11.4), dpi=160, facecolor="white")
        for ax, (code, ppath) in zip(axes.flat, grp):
            ax.imshow(mpimg.imread(ppath))
            ax.set_title(f"LEMBAR {code} (REV. 4)", fontsize=11, fontweight="bold", color="#0F2B5B")
            ax.axis("off")
        plt.tight_layout()
        mpath = os.path.join(ART_DIR, f"montage_detail_atap_bagian{idx}_rev4.png")
        fig.savefig(mpath, dpi=160, facecolor="white")
        plt.close(fig)
        print(f"[OK] Montage {idx}: {mpath}")

    print(f"ALL DONE | Total ezdxf audit errors = {total_err}")


if __name__ == "__main__":
    main()
