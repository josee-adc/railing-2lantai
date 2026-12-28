#!/usr/bin/env python3
"""
Generator File CAD 3D (.dxf + .stl) dan 2D (.dxf + .pdf ISO A3) untuk Revisi 4 (V6-Light SNI + Bracing Ø12).
- 3D: railing_3d_final_v6_rev4.dxf (dengan VPORT Isometrik + 15 dimensi DLI 3D-DIM)
      & railing_3d_final_v6_rev4.stl
- 2D: paket_A201_rev3.dxf s/d paket_A207_rev3.dxf + paket_A201_rev3.pdf s/d paket_A207_rev3.pdf
      (dievaluasi penuh menggunakan AutoLISP S-Expression Interpreter!)
"""

import math
import os
import struct
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import ezdxf
from ezdxf.enums import TextEntityAlignment
from ezdxf.addons.drawing import RenderContext, Frontend
from ezdxf.addons.drawing.matplotlib import MatplotlibBackend
from ezdxf.addons.drawing.config import Configuration, BackgroundPolicy

ART_DIR = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/0c724424-7860-4869-a5bb-db518062c7bf"


# =============================================================================
# 1. GENERATOR 3D DXF (VPORT ISOMETRIK + 15 DLI) & BINARY STL (MODEL V6 / REV.3)
# =============================================================================
class Builder3D:
    def __init__(self):
        self.doc = ezdxf.new("R2010")
        self.doc.header["$INSUNITS"] = 4  # mm
        self.msp = self.doc.modelspace()
        self.tris = []

    def mk_layer(self, name, color_int):
        if name not in self.doc.layers:
            self.doc.layers.add(name, color=color_int)

    def _add_quad(self, lay, p0, p1, p2, p3):
        self.msp.add_3dface([p0, p1, p2, p3], dxfattribs={"layer": lay})
        self.tris.append((p0, p1, p2))
        self.tris.append((p0, p2, p3))

    def _add_tri(self, lay, p0, p1, p2):
        self.msp.add_3dface([p0, p1, p2, p2], dxfattribs={"layer": lay})
        self.tris.append((p0, p1, p2))

    def box3d(self, lay, x1, y1, z1, x2, y2, z2):
        xa, xb = float(min(x1, x2)), float(max(x1, x2))
        ya, yb = float(min(y1, y2)), float(max(y1, y2))
        za, zb = float(min(z1, z2)), float(max(z1, z2))
        if (xb - xa) <= 1.0 or (yb - ya) <= 1.0 or (zb - za) <= 1.0:
            return
        v = [
            (xa, ya, za), (xb, ya, za), (xb, yb, za), (xa, yb, za),
            (xa, ya, zb), (xb, ya, zb), (xb, yb, zb), (xa, yb, zb),
        ]
        self._add_quad(lay, v[0], v[3], v[2], v[1])
        self._add_quad(lay, v[4], v[5], v[6], v[7])
        self._add_quad(lay, v[0], v[1], v[5], v[4])
        self._add_quad(lay, v[2], v[3], v[7], v[6])
        self._add_quad(lay, v[1], v[2], v[6], v[5])
        self._add_quad(lay, v[3], v[0], v[4], v[7])

    def cyl3d(self, lay, cx, cy, z1, z2, rad, segs=16):
        za, zb = float(min(z1, z2)), float(max(z1, z2))
        if (zb - za) <= 1.0 or rad <= 0.5:
            return
        pts_b, pts_t = [], []
        for i in range(segs):
            ang = 2.0 * math.pi * i / segs
            pts_b.append((float(cx) + rad * math.cos(ang), float(cy) + rad * math.sin(ang), za))
            pts_t.append((float(cx) + rad * math.cos(ang), float(cy) + rad * math.sin(ang), zb))
        cb, ct = (float(cx), float(cy), za), (float(cx), float(cy), zb)
        for i in range(segs):
            j = (i + 1) % segs
            self._add_quad(lay, pts_b[i], pts_b[j], pts_t[j], pts_t[i])
            self._add_tri(lay, cb, pts_b[j], pts_b[i])
            self._add_tri(lay, ct, pts_t[i], pts_t[j])

    def sloped_bar_xz(self, lay, x1, z1, x2, z2, y1, y2, h_v):
        ya, yb = float(min(y1, y2)), float(max(y1, y2))
        p = [
            (float(x1), ya, float(z1)), (float(x2), ya, float(z2)),
            (float(x2), ya, float(z2 + h_v)), (float(x1), ya, float(z1 + h_v)),
            (float(x1), yb, float(z1)), (float(x2), yb, float(z2)),
            (float(x2), yb, float(z2 + h_v)), (float(x1), yb, float(z1 + h_v)),
        ]
        self._add_quad(lay, p[0], p[1], p[2], p[3])
        self._add_quad(lay, p[4], p[7], p[6], p[5])
        self._add_quad(lay, p[0], p[4], p[5], p[1])
        self._add_quad(lay, p[3], p[2], p[6], p[7])
        self._add_quad(lay, p[1], p[5], p[6], p[2])
        self._add_quad(lay, p[0], p[3], p[7], p[4])

    def diag_web_xz(self, lay, x1, z1, x2, z2, y_c, w_y, t_p):
        dx, dz = float(x2 - x1), float(z2 - z1)
        L = math.hypot(dx, dz)
        if L <= 5.0:
            return
        nx, nz = -0.5 * t_p * (dz / L), 0.5 * t_p * (dx / L)
        ya, yb = float(y_c - 0.5 * w_y), float(y_c + 0.5 * w_y)
        p = [
            (x1 + nx, ya, z1 + nz), (x2 + nx, ya, z2 + nz),
            (x2 - nx, ya, z2 - nz), (x1 - nx, ya, z1 - nz),
            (x1 + nx, yb, z1 + nz), (x2 + nx, yb, z2 + nz),
            (x2 - nx, yb, z2 - nz), (x1 - nx, yb, z1 - nz),
        ]
        self._add_quad(lay, p[0], p[1], p[2], p[3])
        self._add_quad(lay, p[4], p[7], p[6], p[5])
        self._add_quad(lay, p[0], p[4], p[5], p[1])
        self._add_quad(lay, p[3], p[2], p[6], p[7])
        self._add_quad(lay, p[1], p[5], p[6], p[2])
        self._add_quad(lay, p[0], p[3], p[7], p[4])

    def diag_web_yz(self, lay, y1, z1, y2, z2, x_c, w_x, t_p):
        dy, dz = float(y2 - y1), float(z2 - z1)
        L = math.hypot(dy, dz)
        if L <= 5.0:
            return
        ny, nz = 0.5 * t_p * (dz / L), -0.5 * t_p * (dy / L)
        xa, xb = float(x_c - 0.5 * w_x), float(x_c + 0.5 * w_x)
        p = [
            (xa, y1 + ny, z1 + nz), (xa, y2 + ny, z2 + nz),
            (xa, y2 - ny, z2 - nz), (xa, y1 - ny, z1 - nz),
            (xb, y1 + ny, z1 + nz), (xb, y2 + ny, z2 + nz),
            (xb, y2 - ny, z2 - nz), (xb, y1 - ny, z1 - nz),
        ]
        self._add_quad(lay, p[0], p[1], p[2], p[3])
        self._add_quad(lay, p[4], p[7], p[6], p[5])
        self._add_quad(lay, p[0], p[4], p[5], p[1])
        self._add_quad(lay, p[3], p[2], p[6], p[7])
        self._add_quad(lay, p[1], p[5], p[6], p[2])
        self._add_quad(lay, p[0], p[3], p[7], p[4])

    def rod3d_tb(self, lay, p1, p2, r=11.0, add_tb=True):
        """Render solid 3D rod (4-sided prism using 3DFACE) + optional Turnbuckle box at midpoint."""
        x1, y1, z1 = float(p1[0]), float(p1[1]), float(p1[2])
        x2, y2, z2 = float(p2[0]), float(p2[1]), float(p2[2])
        dx, dy, dz = x2 - x1, y2 - y1, z2 - z1
        L = math.sqrt(dx*dx + dy*dy + dz*dz)
        if L <= 5.0:
            return
        ux, uy, uz = dx / L, dy / L, dz / L
        # Perpendicular vectors u1, u2
        ref = (0.0, 0.0, 1.0) if abs(uz) < 0.9 else (1.0, 0.0, 0.0)
        nx = uy * ref[2] - uz * ref[1]
        ny = uz * ref[0] - ux * ref[2]
        nz = ux * ref[1] - uy * ref[0]
        nl = math.sqrt(nx*nx + ny*ny + nz*nz) or 1.0
        v1 = (nx/nl * r, ny/nl * r, nz/nl * r)
        bx = uy * v1[2] - uz * v1[1]
        by = uz * v1[0] - ux * v1[2]
        bz = ux * v1[1] - uy * v1[0]
        bl = math.sqrt(bx*bx + by*by + bz*bz) or 1.0
        v2 = (bx/bl * r, by/bl * r, bz/bl * r)
        ring1 = [
            (x1 + v1[0], y1 + v1[1], z1 + v1[2]),
            (x1 + v2[0], y1 + v2[1], z1 + v2[2]),
            (x1 - v1[0], y1 - v1[1], z1 - v1[2]),
            (x1 - v2[0], y1 - v2[1], z1 - v2[2]),
        ]
        ring2 = [
            (x2 + v1[0], y2 + v1[1], z2 + v1[2]),
            (x2 + v2[0], y2 + v2[1], z2 + v2[2]),
            (x2 - v1[0], y2 - v1[1], z2 - v1[2]),
            (x2 - v2[0], y2 - v2[1], z2 - v2[2]),
        ]
        for i in range(4):
            j = (i + 1) % 4
            self._add_quad(lay, ring1[i], ring1[j], ring2[j], ring2[i])
        if add_tb:
            mx, my, mz = 0.5 * (x1 + x2), 0.5 * (y1 + y2), 0.5 * (z1 + z2)
            # Small Turnbuckle M12 sleeve centered at midpoint aligned along rod (~220 mm long)
            self.rod3d_tb(lay, (mx - ux*110.0, my - uy*110.0, mz - uz*110.0),
                          (mx + ux*110.0, my + uy*110.0, mz + uz*110.0), r=26.0, add_tb=False)

    def save_stl(self, path):
        with open(path, "wb") as f:
            header = b"MODEL 3D FINAL V6-LIGHT SNI (REV. 4) - FULL BRACING DIA 12"
            f.write(header.ljust(80, b"\0")[:80])
            f.write(struct.pack("<I", len(self.tris)))
            for (v1, v2, v3) in self.tris:
                ux, uy, uz = v2[0]-v1[0], v2[1]-v1[1], v2[2]-v1[2]
                vx, vy, vz = v3[0]-v1[0], v3[1]-v1[1], v3[2]-v1[2]
                nx, ny, nz = uy*vz - uz*vy, uz*vx - ux*vz, ux*vy - uy*vx
                nl = math.sqrt(nx*nx + ny*ny + nz*nz) or 1.0
                f.write(struct.pack("<12fH", nx/nl, ny/nl, nz/nl, *v1, *v2, *v3, 0))


def build_3d_v6_rev3():
    b = Builder3D()
    layers = [
        ("3D-CONTAINER", 140), ("3D-CONT-DARK", 250), ("3D-KM-WALL", 51), ("3D-DOOR", 34),
        ("3D-EXST-COL", 250), ("3D-UNP-EXST", 144), ("3D-DECK", 94), ("3D-RIM-BEAM", 40),
        ("3D-COL-NEW", 1), ("3D-COL-PIPE3", 6), ("3D-CONC", 252), ("3D-RAIL-MAIN", 250),
        ("3D-RAIL-POST", 30), ("3D-RAIL-MESH", 254), ("3D-STAIR-STR", 5), ("3D-STAIR-TREAD", 4),
        ("3D-GROUND", 96), ("3D-ROOF-BEAM", 162), ("3D-ROOF-TRUSS", 5), ("3D-ROOF-WEB", 140),
        ("3D-ROOF-PURLIN", 92), ("3D-ROOF-BRACE", 1), ("3D-ROOF-GUTTER", 4), ("3D-ROOF-FASCIA", 250),
        ("3D-ROOF-SHEET", 8), ("3D-REV3-BRACE", 3), ("3D-REV3-UMPAK", 4), ("3D-REV3-ANCHOR", 1), ("3D-ROOF-SAGROD", 4), ("3D-REV4-KOPPEL", 6),
        ("3D-DIM", 2),
    ]
    for name, col in layers:
        b.mk_layer(name, col)

    ox, oy = 1000.0, 1000.0
    z_g, z_f1, z_f2, z_ctop, z_rb = 800.0, 2800.0, 5400.0, 8000.0, 8200.0

    def roof_z_mono(x):
        return z_rb + 380.0 + (x - ox) * 0.1405408

    b.box3d("3D-GROUND", 0, 0, z_g - 40, 11800, 19000, z_g)

    for (x1, y1, x2, y2) in [
        (1000, 13000, 1200, 13200), (6900, 13000, 7100, 13200),
        (1000, 15400, 1200, 15600), (6900, 15400, 7100, 15600),
        (7000, 0, 7200, 200), (9200, 0, 9400, 200),
        (7000, 6000, 7200, 6200), (9200, 6000, 9400, 6200),
    ]:
        b.box3d("3D-EXST-COL", ox + x1, oy + y1, z_g, ox + x2, oy + y2, z_f1)

    b.box3d("3D-KM-WALL", ox + 9250, oy + 12000, z_g, ox + 9400, oy + 15600, z_ctop)
    b.box3d("3D-KM-WALL", ox + 7000, oy + 15450, z_g, ox + 9400, oy + 15600, z_ctop)
    b.box3d("3D-KM-WALL", ox + 7000, oy + 12000, z_g, ox + 9400, oy + 12150, z_ctop)
    b.box3d("3D-KM-WALL", ox + 7000, oy + 13000, z_g, ox + 7150, oy + 15450, z_ctop)
    for z0 in [z_g, z_f1, z_f2]:
        b.box3d("3D-KM-WALL", ox + 7000, oy + 12150, z0 + 2000, ox + 7150, oy + 13000, z0 + 2600 if z0 > z_g else z_f1)
        b.box3d("3D-DOOR", ox + 7020, oy + 12200, z0, ox + 7080, oy + 12950, z0 + 1980)

    b.box3d("3D-CONTAINER", ox + 1000, oy + 13000, z_f1, ox + 7000, oy + 15600, z_f1 + 2600)
    b.box3d("3D-CONTAINER", ox + 1000, oy + 13000, z_f2, ox + 7000, oy + 15600, z_ctop)
    b.box3d("3D-CONT-DARK", ox + 7000, oy, z_f1, ox + 9400, oy + 12000, z_f1 + 950)
    b.box3d("3D-CONTAINER", ox + 7000, oy, z_f1 + 950, ox + 9400, oy + 12000, z_f1 + 2600)
    b.box3d("3D-CONTAINER", ox + 7000, oy, z_f2, ox + 9400, oy + 12000, z_ctop)

    for zf in [z_f1, z_f2]:
        b.box3d("3D-DOOR", ox + 1600, oy + 12960, zf, ox + 2400, oy + 13010, zf + 2000)
        b.box3d("3D-DOOR", ox + 4200, oy + 12960, zf + 950, ox + 5000, oy + 13010, zf + 1850)
    for (y1, y2, z1, z2) in [
        (600, 1400, z_f1, z_f1+2000), (4600, 5400, z_f1+1050, z_f1+1900), (8800, 9600, z_f1, z_f1+2000),
        (900, 1700, z_f2, z_f2+2000), (3900, 4700, z_f2+1050, z_f2+1900), (6500, 7300, z_f2, z_f2+2000), (9300, 10100, z_f2, z_f2+2000),
    ]:
        b.box3d("3D-DOOR", ox + 6960, oy + y1, z1, ox + 7010, oy + y2, z2)

    def rail_seg(axis, pos, a1, a2, z0, pts):
        if axis == "X":
            b.box3d("3D-RAIL-MAIN", a1, pos - 30, z0 + 960, a2, pos + 30, z0 + 1000)
            b.box3d("3D-RAIL-MAIN", a1, pos - 30, z0 + 100, a2, pos + 30, z0 + 140)
            b.box3d("3D-RAIL-MAIN", a1, pos - 20, z0 + 840, a2, pos + 20, z0 + 860)
            for p in pts:
                b.box3d("3D-RAIL-POST", p - 20, pos - 30, z0, p + 20, pos + 30, z0 + 960)
            for i in range(len(pts) - 1):
                xL, xR = pts[i] + 20, pts[i+1] - 20
                n = max(2, int((xR - xL) / 180.0))
                for k in range(1, n):
                    sx = xL + k * (xR - xL) / n
                    b.box3d("3D-RAIL-MESH", sx - 4, pos - 4, z0 + 140, sx + 4, pos + 4, z0 + 840)
        else:
            b.box3d("3D-RAIL-MAIN", pos - 30, a1, z0 + 960, pos + 30, a2, z0 + 1000)
            b.box3d("3D-RAIL-MAIN", pos - 30, a1, z0 + 100, pos + 30, a2, z0 + 140)
            b.box3d("3D-RAIL-MAIN", pos - 20, a1, z0 + 840, pos + 20, a2, z0 + 860)
            for p in pts:
                b.box3d("3D-RAIL-POST", pos - 30, p - 20, z0, pos + 30, p + 20, z0 + 960)
            for i in range(len(pts) - 1):
                yL, yR = pts[i] + 20, pts[i+1] - 20
                n = max(2, int((yR - yL) / 180.0))
                for k in range(1, n):
                    sy = yL + k * (yR - yL) / n
                    b.box3d("3D-RAIL-MESH", pos - 4, sy - 4, z0 + 140, pos + 4, sy + 4, z0 + 840)

    for (z0, mode) in [(z_f1, "LT1"), (z_f2, "LT2")]:
        for x in [0, 800, 1600, 2400, 3200, 4000, 4800, 5600, 6400, 7100]:
            b.box3d("3D-UNP-EXST", ox + x - 25, oy + 15600, z0 - 100, ox + x + 25, oy + 16600, z0)
        for y in [15800, 15000, 14200, 13400, 12600, 12000]:
            b.box3d("3D-UNP-EXST", ox, oy + y - 25, z0 - 100, ox + 1000, oy + y + 25, z0)
        for x in [800, 1600, 2400, 3200, 4000, 4800, 5600, 6000]:
            b.box3d("3D-UNP-EXST", ox + x - 25, oy + 12000, z0 - 100, ox + x + 25, oy + 13000, z0)
        for y in range(0, 11201, 800):
            b.box3d("3D-UNP-EXST", ox + 6000, oy + y - 25, z0 - 100, ox + 7000, oy + y + 25, z0)
        b.box3d("3D-DECK", ox + 200, oy + 15600, z0 - 20, ox + 7100, oy + 16400, z0)
        b.box3d("3D-DECK", ox + 200, oy + 13000, z0 - 20, ox + 1000, oy + 15600, z0)
        b.box3d("3D-DECK", ox + 200, oy + 12200, z0 - 20, ox + 7000, oy + 13000, z0)
        b.box3d("3D-DECK", ox + 6200, oy, z0 - 20, ox + 7000, oy + 12200, z0)
        b.box3d("3D-RIM-BEAM", ox, oy + 16575, z0 - 100, ox + 7125, oy + 16625, z0)
        b.box3d("3D-RIM-BEAM", ox + 7075, oy + 15600, z0 - 100, ox + 7125, oy + 16625, z0)
        b.box3d("3D-RIM-BEAM", ox - 25, oy + 12000, z0 - 100, ox + 25, oy + 16625, z0)
        b.box3d("3D-RIM-BEAM", ox, oy + 11975, z0 - 100, ox + 6025, oy + 12025, z0)
        b.box3d("3D-RIM-BEAM", ox + 5975, oy - 25, z0 - 100, ox + 6025, oy + 12025, z0)
        b.box3d("3D-RIM-BEAM", ox + 5975, oy - 25, z0 - 100, ox + 7000, oy + 25, z0)

        if mode == "LT1":
            rail_seg("X", oy + 16600, ox, ox + 3700, z0, [ox + v for v in [0, 800, 1600, 2400, 3200, 3700]])
            rail_seg("X", oy + 16600, ox + 4500, ox + 7100, z0, [ox + v for v in [4500, 5600, 6400, 7100]])
            rail_seg("X", oy + 12000, ox, ox + 800, z0, [ox, ox + 800])
            rail_seg("X", oy + 12000, ox + 1750, ox + 6000, z0, [ox + v for v in [1750, 2400, 3200, 4000, 4800, 5600, 6000]])
        else:
            rail_seg("X", oy + 16600, ox, ox + 7100, z0, [ox + v for v in [0, 800, 1600, 2400, 3200, 4000, 4800, 5600, 6400, 7100]])
            rail_seg("X", oy + 12000, ox, ox + 5000, z0, [ox + v for v in [0, 800, 1600, 2400, 3200, 4000, 5000]])
        rail_seg("Y", ox, oy + 12000, oy + 16600, z0, [oy + v for v in [12000, 12600, 13400, 14200, 15000, 15800, 16600]])
        rail_seg("Y", ox + 6000, oy, oy + 12000, z0, [oy + v for v in range(0, 12001, 800)])
        rail_seg("X", oy, ox + 6000, ox + 7000, z0, [ox + 6000, ox + 7000])
        rail_seg("Y", ox + 7100, oy + 15600, oy + 16600, z0, [oy + 15600, oy + 16600])

    for (cx, cy) in [(ox, oy + 16600), (ox, oy + 12000)]:
        b.box3d("3D-REV3-UMPAK", cx - 350, cy - 350, 0, cx + 350, cy + 350, z_g)
        b.box3d("3D-RIM-BEAM", cx - 110, cy - 110, z_g, cx + 110, cy + 110, z_g + 14)
        b.cyl3d("3D-COL-PIPE3", cx, cy, z_g + 14, z_rb, 44.45)
        b.cyl3d("3D-COL-PIPE3", cx, cy, z_f1 - 120, z_f1 - 60, 60.0)
        b.cyl3d("3D-COL-PIPE3", cx, cy, z_f2 - 120, z_f2 - 60, 60.0)
        b.box3d("3D-ROOF-BEAM", cx - 100, cy - 100, z_rb - 14, cx + 100, cy + 100, z_rb)
        b.box3d("3D-ROOF-BEAM", cx, cy - 150, z_rb - 150, cx + 550, cy + 60, z_rb)

    for (cx, cy, orient) in [
        (ox + 7100, oy + 16600, "Y"), (ox + 6000, oy + 12000, "X"),
        (ox + 6000, oy + 6400, "X"), (ox + 6000, oy, "X")
    ]:
        dx, dy = (50.0, 25.0) if orient == "X" else (25.0, 50.0)
        b.box3d("3D-COL-NEW", cx - dx, cy - dy, z_f1 - 100, cx + dx, cy + dy, z_f2 - 100)

    def build_stair_x(y_ref, x_s, z_s, x_e, z_e, n_risers, tread_a, n_posts):
        r_h = (z_e - z_s) / n_risers
        dx = x_e - x_s
        dir_x = 1.0 if dx > 0 else -1.0
        y1, y2 = float(y_ref), float(y_ref) + 800.0
        b.sloped_bar_xz("3D-STAIR-STR", x_s, z_s - 125, x_e, z_e - 125, y1, y1 + 50, 115)
        b.sloped_bar_xz("3D-STAIR-STR", x_s, z_s - 125, x_e, z_e - 125, y2 - 50, y2, 115)
        for i in range(1, n_risers):
            px0 = x_s + dir_x * (i - 1) * tread_a
            pz0 = z_s + i * r_h
            b.box3d("3D-STAIR-TREAD", px0, y1 + 50, pz0 - 44, px0 + dir_x * tread_a, y2 - 50, pz0)
        for yr in [y1, y2 - 60.0]:
            b.sloped_bar_xz("3D-RAIL-MAIN", x_s, z_s + 960, x_e, z_e + 960, yr, yr + 60, 40)
            b.sloped_bar_xz("3D-RAIL-MAIN", x_s, z_s + 840, x_e, z_e + 840, yr + 10, yr + 50, 20)
            b.sloped_bar_xz("3D-RAIL-MAIN", x_s, z_s + 100, x_e, z_e + 100, yr, yr + 60, 40)
            for z_off in [280, 460, 650]:
                b.sloped_bar_xz("3D-RAIL-MESH", x_s, z_s + z_off, x_e, z_e + z_off, yr + 26, yr + 34, 8)
            for i in range(n_posts + 1):
                frac = i / n_posts
                px = x_s + frac * dx
                pz = z_s + frac * (z_e - z_s)
                b.box3d("3D-RAIL-POST", px - 20, yr, pz - 40, px + 20, yr + 60, pz + 960)

    build_stair_x(oy + 16650, ox + 7000, z_g, ox + 4500, z_f1, 11, 250, 3)
    b.box3d("3D-STAIR-TREAD", ox + 3700, oy + 16650, z_f1 - 100, ox + 4500, oy + 17450, z_f1)
    # Railing penutup Landing Atas Tangga 1 (sisi belakang + kiri)
    rail_seg("X", oy + 17420, ox + 3700, ox + 4500, z_f1, [ox + 3700, ox + 4500])
    rail_seg("Y", ox + 3730, oy + 16650, oy + 17450, z_f1, [oy + 16650, oy + 17450])
    # REV.3: Outrigger Double UNP 80 Box Las (90x80 mm, 0 tiang, 0 brace melayang)
    b.box3d("3D-REV3-BRACE", ox + 3680, oy + 15600, z_f1 - 100, ox + 3770, oy + 17450, z_f1 - 20)
    b.box3d("3D-REV3-BRACE", ox + 4430, oy + 15600, z_f1 - 100, ox + 4520, oy + 17450, z_f1 - 20)

    b.box3d("3D-STAIR-TREAD", ox + 800, oy + 11200, z_f1 - 100, ox + 1750, oy + 12000, z_f1)
    # Railing penutup Landing Bawah / Awal Tangga 2 (sisi depan + kiri)
    rail_seg("X", oy + 11230, ox + 800, ox + 1750, z_f1, [ox + 800, ox + 1750])
    rail_seg("Y", ox + 830, oy + 11200, oy + 12000, z_f1, [oy + 11200, oy + 12000])
    # REV.3: Outrigger Double UNP 80 Box Las (90x80 mm, 0 brace melayang!)
    b.box3d("3D-REV3-BRACE", ox + 780, oy + 11200, z_f1 - 100, ox + 870, oy + 13000, z_f1 - 20)
    b.box3d("3D-REV3-BRACE", ox + 1680, oy + 11200, z_f1 - 100, ox + 1770, oy + 13000, z_f1 - 20)

    build_stair_x(oy + 11200, ox + 1750, z_f1, ox + 5000, z_f2, 14, 250, 4)
    b.box3d("3D-STAIR-TREAD", ox + 5000, oy + 11200, z_f2 - 100, ox + 6000, oy + 12000, z_f2)
    # Railing penutup Landing Atas Tangga 2 (sisi depan + kanan)
    rail_seg("X", oy + 11230, ox + 5000, ox + 6000, z_f2, [ox + 5000, ox + 6000])
    rail_seg("Y", ox + 5970, oy + 11200, oy + 12000, z_f2, [oy + 11200, oy + 12000])
    b.box3d("3D-STAIR-STR", ox + 5000, oy + 11200, z_f2 - 100, ox + 5050, oy + 13000, z_f2)
    b.box3d("3D-STAIR-STR", ox + 5950, oy + 11200, z_f2 - 100, ox + 6000, oy + 13000, z_f2)
    b.diag_web_xz("3D-COL-NEW", ox + 5050, z_f2 - 100, ox + 5975, z_f2 - 750, oy + 11975, 50.0, 55.0)
    b.diag_web_yz("3D-COL-NEW", oy + 11250, z_f2 - 100, oy + 12000, z_f2 - 750, ox + 5975, 50.0, 55.0)

    # 8A. Tumpuan Efisien WF 150x75x5x7 (11x Saddle Pad + 2x Balok Transfer KM)
    for y_sp in [0, 2400, 4800, 7200, 9600]:
        y_a = oy if y_sp == 0 else oy + y_sp - 575
        y_b = oy + 1150 if y_sp == 0 else oy + y_sp + 575
        for x_sp in [7000, 9400]:
            b.box3d("3D-ROOF-BEAM", ox + x_sp - 37.5, y_a, z_ctop, ox + x_sp + 37.5, y_b, z_rb)
    b.box3d("3D-ROOF-BEAM", ox + 962.5, oy + 13675, z_ctop, ox + 1037.5, oy + 14825, z_rb)
    b.box3d("3D-ROOF-BEAM", ox + 6962.5, oy + 11800, z_ctop, ox + 7037.5, oy + 16600, z_rb)
    b.box3d("3D-ROOF-BEAM", ox + 9362.5, oy + 11800, z_ctop, ox + 9437.5, oy + 16600, z_rb)

    # 8B. 8 Kuda-kuda Tension-Pratt (SHS 60x60x2.3 + web SHS 40x40x2.3, Diagonal '' TARIK MURNI)
    def draw_truss(yc, xL, xR):
        b.box3d("3D-ROOF-TRUSS", xL, yc - 30.0, z_rb, xR, yc + 30.0, z_rb + 60.0)
        b.sloped_bar_xz("3D-ROOF-TRUSS", xL, roof_z_mono(xL) - 60.0, xR, roof_z_mono(xR) - 60.0, yc - 30.0, yc + 30.0, 60.0)
        for xo in [500, 2000, 3250, 4500, 5750, 7000, 8200, 9400, 10000]:
            x1 = ox + xo
            if xL - 1 <= x1 <= xR + 1:
                if xo in (7000, 9400):
                    b.box3d("3D-ROOF-TRUSS", x1 - 30.0, yc - 30.0, z_rb + 60.0, x1 + 30.0, yc + 30.0, roof_z_mono(x1) - 60.0)
                else:
                    b.box3d("3D-ROOF-WEB", x1 - 20.0, yc - 20.0, z_rb + 60.0, x1 + 20.0, yc + 20.0, roof_z_mono(x1) - 60.0)
        for xa, xb in [(500,2000),(2000,3250),(3250,4500),(4500,5750),(5750,7000),(7000,8200),(8200,9400),(9400,10000)]:
            x1, x2 = ox + xa, ox + xb
            if x1 >= xL - 1 and x2 <= xR + 1:
                b.diag_web_xz("3D-ROOF-WEB", x1, roof_z_mono(x1) - 52.0, x2, z_rb + 52.0, yc, 40.0, 40.0)

    for y in [0, 2400, 4800, 7200, 9600]:
        draw_truss(oy + y, ox + 2000, ox + 10000)
    for y in [12000, 14250, 16500]:
        draw_truss(oy + y, ox + 500, ox + 10000)

    # 8C. 9 Jalur Gording CNP 100x50x20x2.3 @1250 mm (tepat di titik buhul)
    xp, zp = ox + 500, roof_z_mono(ox + 500)
    b.box3d("3D-ROOF-PURLIN", xp - 25, oy + 12000, zp, xp + 25, oy + 17500, zp + 100)
    for dx in [2000, 3250, 4500, 5750, 7000, 8200, 9400, 10000]:
        xp, zp = ox + dx, roof_z_mono(ox + dx)
        b.box3d("3D-ROOF-PURLIN", xp - 25, oy - 200, zp, xp + 25, oy + 17500, zp + 100)

    # 8D. REV. 4: 3 Bay x 2 Petak X-Bracing Besi Polos Ø12 Full + 12x Turnbuckle M12
    for y_a, y_b in [(0, 2400), (9600, 12000), (14250, 16500)]:
        y1, y2 = oy + y_a, oy + y_b
        for xa, xb in [(2000, 4500), (4500, 7000)]:
            x1, x2 = ox + xa, ox + xb
            z1, z2 = roof_z_mono(x1) - 30.0, roof_z_mono(x2) - 30.0
            b.rod3d_tb("3D-ROOF-BRACE", (x1, y1, z1), (x2, y2, z2), r=11.0, add_tb=True)
            b.rod3d_tb("3D-ROOF-BRACE", (x2, y1, z2), (x1, y2, z1), r=11.0, add_tb=True)

    # 8E. REV. 4: 7 Jalur Sagrod Ø12 Full tengah bay gording
    for ys in [1200, 3600, 6000, 8400, 10800, 13125, 15375]:
        x_start = ox + (2000 if ys < 12000 else 500)
        x_end = ox + 10000
        b.rod3d_tb("3D-ROOF-SAGROD", (x_start, oy + ys, roof_z_mono(x_start) + 45.0),
                   (x_end, oy + ys, roof_z_mono(x_end) + 45.0), r=9.5, add_tb=False)

    # 8F. Talang & Downspout PVC Ø4"
    zL40, zL20 = roof_z_mono(ox + 2000), roof_z_mono(ox + 500)
    b.box3d("3D-ROOF-GUTTER", ox + 1820, oy - 200, zL40, ox + 2000, oy + 12000, zL40 + 130)
    b.box3d("3D-ROOF-GUTTER", ox + 320, oy + 12000, zL20, ox + 500, oy + 17500, zL20 + 130)
    b.box3d("3D-ROOF-GUTTER", ox + 45, oy + 11960, zL20 - 90, ox + 430, oy + 12070, zL20 + 20)
    b.box3d("3D-ROOF-GUTTER", ox + 45, oy + 11960, z_g, ox + 155, oy + 12070, zL20 + 20)
    b.box3d("3D-ROOF-GUTTER", ox + 1820, oy - 120, zL40 - 90, ox + 7000, oy - 10, zL40 + 20)
    b.box3d("3D-ROOF-GUTTER", ox + 6890, oy - 120, z_g, ox + 7000, oy - 10, zL40 + 20)

    # 8G. Penutup Spandek 0.40 mm BMT (flush di atas CNP 100!)
    b.sloped_bar_xz("3D-ROOF-SHEET", ox + 2000, roof_z_mono(ox + 2000) + 100, ox + 10000, roof_z_mono(ox + 10000) + 100, oy - 250, oy + 12000, 40)
    b.sloped_bar_xz("3D-ROOF-SHEET", ox + 500, roof_z_mono(ox + 500) + 100, ox + 10000, roof_z_mono(ox + 10000) + 100, oy + 12000, oy + 17600, 40)
    b.sloped_bar_xz("3D-ROOF-FASCIA", ox + 500, roof_z_mono(ox + 500) - 10, ox + 2000, roof_z_mono(ox + 2000) - 10, oy + 11965, oy + 12005, 145)

    # 9A. REV. 4: Koppel Memanjang SHS 40x40x2.3 @ X=ox+4500 (Y=0..16500)
    b.box3d("3D-REV4-KOPPEL", ox + 4480, oy, z_rb + 10, ox + 4520, oy + 16500, z_rb + 50)
    # 9B. REV. 4: 12x V Fly-Brace Siku L40x40x4 @ X=ox+4500
    z_p_4500 = roof_z_mono(ox + 4500)
    for y_kk in [2400, 4800, 7200, 9600, 12000]:
        b.diag_web_yz("3D-REV3-BRACE", oy + y_kk + 30, z_rb + 40, oy + y_kk + 520, z_p_4500, ox + 4500, 40.0, 40.0)
        b.diag_web_yz("3D-REV3-BRACE", oy + y_kk - 30, z_rb + 40, oy + y_kk - 520, z_p_4500, ox + 4500, 40.0, 40.0)
    b.diag_web_yz("3D-REV3-BRACE", oy + 30, z_rb + 40, oy + 520, z_p_4500, ox + 4500, 40.0, 40.0)
    b.diag_web_xz("3D-REV3-BRACE", ox + 4500, z_rb + 40, ox + 5000, roof_z_mono(ox + 5000), oy, 40.0, 40.0)

    # 9C. Angkur Mati & Twist-Lock Anti-Uplift Kaki Kanan 40ft (71.0 kN, DCR=0.88)
    for y_anc in [0, 6000, 12000]:
        b.box3d("3D-REV3-ANCHOR", ox + 9150, oy + y_anc - 80, z_g - 40, ox + 9450, oy + y_anc + 280, z_g + 120)
        b.box3d("3D-REV3-ANCHOR", ox + 9180, oy + y_anc - 20, z_f2 - 90, ox + 9420, oy + y_anc + 220, z_f2 + 90)

    # 10. Dimensi Linear 3D (DLI) di layer 3D-DIM
    b.doc.dimstyles.new("DIM_3D_V6", dxfattribs={
        "dimscale": 1.0, "dimtxt": 280.0, "dimasz": 180.0, "dimexo": 100.0,
        "dimexe": 150.0, "dimgap": 100.0, "dimdec": 0, "dimclrd": 2, "dimclre": 2, "dimclrt": 2,
    })
    xy_dims = [
        ((ox + 500, oy - 900), (ox + 6000, oy), (ox + 7000, oy), 0, "1000 (Balkon)"),
        ((ox + 500, oy - 900), (ox + 7000, oy), (ox + 9400, oy), 0, "2400 (40ft)"),
        ((ox - 900, oy + 6000), (ox + 6000, oy), (ox + 6000, oy + 12000), 90, "12000 (40ft)"),
        ((ox - 1200, oy + 14300), (ox, oy + 12000), (ox, oy + 16600), 90, "4600 (20ft+Balkon)"),
        ((ox + 4000, oy + 18300), (ox + 1000, oy + 16600), (ox + 7000, oy + 16600), 0, "6000 (20ft)"),
        ((ox + 3500, oy + 19000), (ox, oy + 16600), (ox + 7100, oy + 16600), 0, "7100 (Total 20ft)"),
        ((ox - 350, oy + 17300), (ox - 350, oy + 16600), (ox + 350, oy + 16600), 0, "700 (Umpak REV.3)"),
    ]
    for base, p1, p2, ang, txt in xy_dims:
        d = b.msp.add_linear_dim(
            base=(base[0], base[1], 800.0), p1=(p1[0], p1[1], 800.0), p2=(p2[0], p2[1], 800.0),
            angle=ang, dimstyle="DIM_3D_V6", override={"dimtxt": 240.0}, dxfattribs={"layer": "3D-DIM"},
        )
        d.dimension.dxf.text = txt
        d.render()

    for p1x, p2x, off_y, txt in [
        (ox + 2000, ox + 7000, oy - 600, "5000 (Kantilever Atap)"),
        (ox + 7000, ox + 9400, oy - 600, "2400 (Backspan)"),
        (ox + 2000, ox + 10000, oy - 1300, "8000 (Lebar Atap 40ft)"),
        (ox + 500,  ox + 10000, oy + 18000, "9500 (Lebar Atap 20ft)"),
    ]:
        y_pos = oy + (18000 if "9500" in txt else 0)
        d = b.msp.add_linear_dim(
            base=(p1x, off_y, 8200.0), p1=(p1x, y_pos, 8200.0), p2=(p2x, y_pos, 8200.0),
            angle=0, dimstyle="DIM_3D_V6", dxfattribs={"layer": "3D-DIM"},
        )
        d.dimension.dxf.text = txt
        d.render()

    for z1, z2, off_x, txt in [
        (800.0, 2800.0, ox - 700, "2000 (Dasar->Lt.1)"),
        (2800.0, 5400.0, ox - 700, "2600 (Lt.1->Lt.2)"),
        (5400.0, 8200.0, ox - 700, "2800 (Lt.2->Atap)"),
        (800.0, 8200.0, ox - 1500, "7400 (Tinggi K1/K3)"),
    ]:
        y_w = oy + 12000.0
        d = b.msp.add_linear_dim(
            base=(off_x, z1, -y_w), p1=(ox, z1, -y_w), p2=(ox, z2, -y_w),
            angle=90, dimstyle="DIM_3D_V6", dxfattribs={"layer": "3D-DIM", "extrusion": (0, -1, 0)},
        )
        d.dimension.dxf.text = txt
        d.render()

    # Set default camera VPORT ke 3D Isometrik
    vp = b.doc.viewports.get("*Active")[0]
    vp.dxf.direction = (-1.3, -1.2, 0.48)
    vp.dxf.target = (5500.0, 9500.0, 5000.0)
    vp.dxf.center = (0.0, 0.0)
    vp.dxf.height = 22000.0

    b.doc.saveas("railing_3d_final_v6_rev4.dxf")
    b.save_stl("railing_3d_final_v6_rev4.stl")
    print("[OK] Generated railing_3d_final_v6_rev4.dxf (3D Isometrik + 15 DLI) & railing_3d_final_v6_rev4.stl")


# =============================================================================
# 2. FULL AUTOLISP S-EXPRESSION INTERPRETER -> EZDXF (A-201 s/d A-207 REV.3)
# =============================================================================
class Sym(str):
    pass


class DottedPair:
    def __init__(self, head, tail):
        self.head = head
        self.tail = tail


class QuoteExpr:
    def __init__(self, expr):
        self.expr = expr


def lisp_tokenize(src):
    tokens = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c.isspace():
            i += 1
        elif c == ";":
            while i < n and src[i] != "\n":
                i += 1
        elif c in ("(", ")", "'"):
            tokens.append(c)
            i += 1
        elif c == '"':
            j = i + 1
            buf = []
            while j < n and src[j] != '"':
                if src[j] == "\\" and j + 1 < n:
                    nxt = src[j + 1]
                    buf.append("\n" if nxt == "n" else nxt)
                    j += 2
                else:
                    buf.append(src[j])
                    j += 1
            tokens.append(("STR", "".join(buf)))
            i = j + 1
        else:
            j = i
            while j < n and not src[j].isspace() and src[j] not in ("(", ")", ";", '"', "'"):
                j += 1
            raw = src[i:j]
            if raw == ".":
                tokens.append(("DOT", "."))
            else:
                try:
                    if "." in raw or "e" in raw.lower():
                        tokens.append(("NUM", float(raw)))
                    else:
                        tokens.append(("NUM", int(raw)))
                except ValueError:
                    tokens.append(("SYM", Sym(raw.upper())))
            i = j
    return tokens


def lisp_parse_all(tokens):
    pos = [0]

    def parse_expr():
        tok = tokens[pos[0]]
        pos[0] += 1
        if tok == "'":
            return [Sym("QUOTE"), parse_expr()]
        if tok == "(":
            items = []
            while tokens[pos[0]] != ")":
                if isinstance(tokens[pos[0]], tuple) and tokens[pos[0]][0] == "DOT":
                    pos[0] += 1
                    tail = parse_expr()
                    assert tokens[pos[0]] == ")", "Expected ')' after dotted pair"
                    pos[0] += 1
                    assert len(items) == 1, "Only simple dotted pairs supported"
                    return DottedPair(items[0], tail)
                items.append(parse_expr())
            pos[0] += 1
            return items
        if isinstance(tok, tuple):
            return tok[1]
        raise SyntaxError(f"Unexpected token: {tok}")

    exprs = []
    while pos[0] < len(tokens):
        exprs.append(parse_expr())
    return exprs


def is_true(val):
    if val is None or val is False:
        return False
    if isinstance(val, list) and len(val) == 0:
        return False
    return True


def cad_text_clean(s):
    return (s.replace("%%c", "Ø").replace("%%C", "Ø")
             .replace("%%d", "°").replace("%%D", "°")
             .replace("%%p", "±").replace("%%P", "±")
             .replace("%%u", "").replace("%%U", ""))


class AutoLispRunner:
    def __init__(self):
        self.doc = None
        self.msp = None
        self.funcs = {}
        self.env_stack = [{}]
        self.reset_doc()

    def reset_doc(self):
        self.doc = ezdxf.new("R2010", setup=True)
        self.doc.header["$INSUNITS"] = 4
        self.msp = self.doc.modelspace()

    def get_var(self, name):
        key = str(name).upper()
        if key == "T":
            return Sym("T")
        if key == "NIL":
            return None
        for frame in reversed(self.env_stack):
            if key in frame:
                return frame[key]
        return None

    def set_var(self, name, val):
        key = str(name).upper()
        for frame in reversed(self.env_stack[1:]):
            if key in frame:
                frame[key] = val
                return val
        self.env_stack[0][key] = val
        return val

    def entmake(self, alist):
        if not isinstance(alist, list):
            return None
        d = {}
        pts10 = []
        for item in alist:
            if isinstance(item, DottedPair):
                code, val = int(item.head), item.tail
            elif isinstance(item, list) and len(item) >= 2:
                code, val = int(item[0]), item[1:]
            else:
                continue
            if code == 10:
                pts10.append(val)
            d[code] = val
        etype = str(d.get(0, "")).upper()
        if etype == "LAYER":
            lname = str(d[2])
            col = int(d.get(62, 7))
            lt = str(d.get(6, "Continuous"))
            if lt not in self.doc.linetypes:
                lt = "Continuous"
            if lname not in self.doc.layers:
                self.doc.layers.add(lname, color=col, linetype=lt)
            return True
        lay = str(d.get(8, "0"))
        if lay not in self.doc.layers:
            self.doc.layers.add(lay, color=7)
        if etype == "LINE":
            p1, p2 = d[10], d[11]
            self.msp.add_line((float(p1[0]), float(p1[1])), (float(p2[0]), float(p2[1])), dxfattribs={"layer": lay})
        elif etype == "LWPOLYLINE":
            pts = [(float(p[0]), float(p[1])) for p in pts10]
            closed = bool(int(d.get(70, 0)) & 1)
            attribs = {"layer": lay}
            if 43 in d:
                attribs["const_width"] = float(d[43])
            self.msp.add_lwpolyline(pts, close=closed, dxfattribs=attribs)
        elif etype == "CIRCLE":
            c = d[10]
            r = float(d[40])
            self.msp.add_circle((float(c[0]), float(c[1])), r, dxfattribs={"layer": lay})
        elif etype == "TEXT":
            txt = cad_text_clean(str(d.get(1, "")))
            h = float(d.get(40, 150.0))
            pt10 = d[10]
            pt11 = d.get(11, pt10)
            hj = int(d.get(72, 0))
            vj = int(d.get(73, 0))
            t = self.msp.add_text(txt, height=h, dxfattribs={"layer": lay})
            amap = {
                (0, 0): TextEntityAlignment.LEFT,
                (1, 0): TextEntityAlignment.CENTER,
                (2, 0): TextEntityAlignment.RIGHT,
                (1, 2): TextEntityAlignment.MIDDLE,
                (0, 2): TextEntityAlignment.MIDDLE_LEFT,
                (2, 2): TextEntityAlignment.MIDDLE_RIGHT,
            }
            align = amap.get((hj, vj), TextEntityAlignment.LEFT)
            target_pt = pt10 if (hj == 0 and vj == 0) else pt11
            t.set_placement((float(target_pt[0]), float(target_pt[1])), align=align)
        return True

    def call_user_fn(self, fn_def, arg_vals):
        params, locals_, body = fn_def
        frame = {}
        for idx, p in enumerate(params):
            frame[str(p).upper()] = arg_vals[idx] if idx < len(arg_vals) else None
        for lv in locals_:
            frame[str(lv).upper()] = None
        self.env_stack.append(frame)
        try:
            res = None
            for expr in body:
                res = self.eval(expr)
            return res
        finally:
            self.env_stack.pop()

    def eval(self, expr):
        if isinstance(expr, Sym):
            return self.get_var(expr)
        if not isinstance(expr, list):
            return expr
        if len(expr) == 0:
            return None

        head = expr[0]
        args = expr[1:]
        if isinstance(head, Sym):
            op = str(head).upper()
            if op == "QUOTE":
                return args[0]
            if op == "DEFUN":
                fname = str(args[0]).upper()
                raw_params = args[1] if isinstance(args[1], list) else []
                params, locals_ = [], []
                seen_slash = False
                for sym in raw_params:
                    if str(sym) == "/":
                        seen_slash = True
                    elif seen_slash:
                        locals_.append(sym)
                    else:
                        params.append(sym)
                self.funcs[fname] = (params, locals_, args[2:])
                return Sym(fname)
            if op == "LAMBDA":
                raw_params = args[0] if isinstance(args[0], list) else []
                return ("LAMBDA", raw_params, args[1:])
            if op == "SETQ":
                res = None
                for i in range(0, len(args), 2):
                    res = self.set_var(args[i], self.eval(args[i + 1]))
                return res
            if op == "IF":
                if is_true(self.eval(args[0])):
                    return self.eval(args[1])
                return self.eval(args[2]) if len(args) > 2 else None
            if op == "PROGN":
                res = None
                for e in args:
                    res = self.eval(e)
                return res
            if op == "COND":
                for clause in args:
                    if is_true(self.eval(clause[0])):
                        res = Sym("T")
                        for e in clause[1:]:
                            res = self.eval(e)
                        return res
                return None
            if op == "WHILE":
                res = None
                guard = 0
                while is_true(self.eval(args[0])):
                    guard += 1
                    assert guard < 100000, "Infinite loop detected in AutoLISP while"
                    for e in args[1:]:
                        res = self.eval(e)
                return res
            if op == "FOREACH":
                sym = args[0]
                lst = self.eval(args[1])
                res = None
                if isinstance(lst, list):
                    key = str(sym).upper()
                    for item in lst:
                        self.env_stack.append({key: item})
                        try:
                            for e in args[2:]:
                                res = self.eval(e)
                        finally:
                            self.env_stack.pop()
                return res
            if op == "AND":
                for e in args:
                    if not is_true(self.eval(e)):
                        return None
                return Sym("T")
            if op == "OR":
                for e in args:
                    if is_true(self.eval(e)):
                        return Sym("T")
                return None
            # Built-in no-op CAD environment calls
            if op in ("VL-LOAD-COM", "SETVAR", "GETVAR", "COMMAND-S", "SSGET", "PRINC"):
                return None
            if op == "TBLSEARCH":
                tname = str(self.eval(args[0])).upper()
                ename = str(self.eval(args[1]))
                if tname == "LAYER":
                    return Sym("T") if ename in self.doc.layers else None
                if tname == "LTYPE":
                    return Sym("T") if (ename in self.doc.linetypes or ename.upper() in self.doc.linetypes) else None
                return None
            if op == "ENTMAKE":
                return self.entmake(self.eval(args[0]))
            if op == "MAPCAR":
                fn = self.eval(args[0])
                lists = [self.eval(a) for a in args[1:]]
                out = []
                for tup in zip(*lists):
                    if isinstance(fn, tuple) and fn[0] == "LAMBDA":
                        out.append(self.call_user_fn((fn[1], [], fn[2]), list(tup)))
                    elif isinstance(fn, Sym) and str(fn).upper() in self.funcs:
                        out.append(self.call_user_fn(self.funcs[str(fn).upper()], list(tup)))
                return out
            # Evaluate arguments for strict functions
            vals = [self.eval(a) for a in args]
            if op in self.funcs:
                return self.call_user_fn(self.funcs[op], vals)
            if op == "+":
                return sum(vals)
            if op == "-":
                if len(vals) == 1:
                    return -vals[0]
                return vals[0] - sum(vals[1:])
            if op == "*":
                p = 1
                for v in vals:
                    p *= v
                return p
            if op == "/":
                r = vals[0]
                for v in vals[1:]:
                    if isinstance(r, int) and isinstance(v, int):
                        r = r // v
                    else:
                        r = float(r) / float(v)
                return r
            if op == "1+":
                return vals[0] + 1
            if op == "1-":
                return vals[0] - 1
            if op == "=":
                return Sym("T") if vals[0] == vals[1] else None
            if op == "/=":
                return Sym("T") if vals[0] != vals[1] else None
            if op == "<":
                return Sym("T") if vals[0] < vals[1] else None
            if op == ">":
                return Sym("T") if vals[0] > vals[1] else None
            if op == "<=":
                return Sym("T") if vals[0] <= vals[1] else None
            if op == ">=":
                return Sym("T") if vals[0] >= vals[1] else None
            if op == "NOT":
                return Sym("T") if not is_true(vals[0]) else None
            if op == "MIN":
                return min(vals)
            if op == "MAX":
                return max(vals)
            if op == "ABS":
                return abs(vals[0])
            if op == "FLOAT":
                return float(vals[0])
            if op == "FIX":
                return int(vals[0])
            if op == "SQRT":
                return math.sqrt(vals[0])
            if op == "ITOA":
                return str(int(vals[0]))
            if op == "STRCAT":
                return "".join(str(v) for v in vals)
            if op == "SUBSTR":
                s = str(vals[0])
                start = max(1, int(vals[1])) - 1
                if len(vals) > 2:
                    return s[start:start + int(vals[2])]
                return s[start:]
            if op == "LIST":
                return list(vals)
            if op == "CONS":
                if isinstance(vals[1], list):
                    return [vals[0]] + vals[1]
                if vals[1] is None:
                    return [vals[0]]
                return DottedPair(vals[0], vals[1])
            if op == "APPEND":
                out = []
                for v in vals:
                    if isinstance(v, list):
                        out.extend(v)
                return out
            if op == "CAR":
                v = vals[0]
                if isinstance(v, DottedPair):
                    return v.head
                return v[0] if isinstance(v, list) and v else None
            if op == "CDR":
                v = vals[0]
                if isinstance(v, DottedPair):
                    return v.tail
                return v[1:] if isinstance(v, list) and v else None
            if op == "CADR":
                return vals[0][1] if isinstance(vals[0], list) and len(vals[0]) > 1 else None
            if op == "CADDR":
                return vals[0][2] if isinstance(vals[0], list) and len(vals[0]) > 2 else None
            if op == "NTH":
                idx = int(vals[0])
                return vals[1][idx] if isinstance(vals[1], list) and idx < len(vals[1]) else None
            if op == "LENGTH":
                return len(vals[0]) if isinstance(vals[0], (list, str)) else 0
            raise NotImplementedError(f"Unsupported AutoLISP function: {op}")
        raise ValueError(f"Cannot call non-symbol head: {head}")


def plot_dxf_to_pdf_and_png(dxf_path, pdf_path, png_path=None):
    doc = ezdxf.readfile(dxf_path)
    # Darken very light ACI colors slightly ONLY in memory for crisp print on white paper
    print_color_map = {
        51: 42,   # Krem KM -> emas hangat jelas terbaca di kertas putih
        251: 252, # Mesh abu -> abu medium
        4: 140,   # Cyan -> biru-teal lebih tajam
        3: 94,    # Hijau terang REV.3 -> hijau tua kontras
    }
    for layer in doc.layers:
        if layer.color in print_color_map:
            layer.color = print_color_map[layer.color]

    msp = doc.modelspace()
    fig = plt.figure(figsize=(16.535, 11.693), dpi=150)  # ISO A3 landscape (420 x 297 mm)
    ax = fig.add_axes([0, 0, 1, 1])
    ctx = RenderContext(doc)
    out = MatplotlibBackend(ax)
    cfg = Configuration(background_policy=BackgroundPolicy.WHITE)
    Frontend(ctx, out, config=cfg).draw_layout(msp, finalize=True)
    ax.set_xlim(-200, 42200)
    ax.set_ylim(-200, 29900)
    ax.set_aspect("equal")
    ax.axis("off")
    fig.savefig(pdf_path, format="pdf")
    if png_path:
        # Save full sheet + zoomed Etiket Gambar side-by-side preview
        fig.savefig(png_path + ".full.tmp.png", dpi=130)
    plt.close(fig)

    if png_path:
        # Also render zoom of Etiket Gambar (X=23400..41300, Y=800..5500)
        fig2 = plt.figure(figsize=(14, 4.0), dpi=160)
        ax2 = fig2.add_axes([0.01, 0.02, 0.98, 0.96])
        ctx2 = RenderContext(doc)
        out2 = MatplotlibBackend(ax2)
        Frontend(ctx2, out2, config=cfg).draw_layout(msp, finalize=True)
        ax2.set_xlim(23600, 41100)
        ax2.set_ylim(950, 5350)
        ax2.set_aspect("equal")
        ax2.axis("off")
        fig2.savefig(png_path + ".zoom.tmp.png", dpi=160)
        plt.close(fig2)

        import matplotlib.image as mpimg
        im_full = mpimg.imread(png_path + ".full.tmp.png")
        im_zoom = mpimg.imread(png_path + ".zoom.tmp.png")
        fig_c, (ax_top, ax_bot) = plt.subplots(
            2, 1, figsize=(13, 12.2), dpi=150,
            gridspec_kw={"height_ratios": [2.8, 1.0]}
        )
        ax_top.imshow(im_full)
        ax_top.axis("off")
        ax_top.set_title("LEMBAR A-206 (REV. 4 / V6-LIGHT) — ATAP RINGAN & BRACING Ø12 FULL", fontsize=12, fontweight="bold", color="#0F2B5B")
        ax_bot.imshow(im_zoom)
        ax_bot.axis("off")
        ax_bot.set_title("ZOOM ETIKET GAMBAR (TITLE BLOCK ISO 7200 / SNI — REV. 4 / R4)", fontsize=11, fontweight="bold", color="#15803D")
        plt.tight_layout()
        fig_c.savefig(png_path, dpi=150)
        plt.close(fig_c)
        os.remove(png_path + ".full.tmp.png")
        os.remove(png_path + ".zoom.tmp.png")


def build_all_2d_rev3():
    jobs = [
        ("build_paket_2d_lengkap_rev4.lsp", [
            ("C:SHEET_A201", "paket_A201_rev4.dxf", "paket_A201_rev4.pdf"),
            ("C:SHEET_A202", "paket_A202_rev4.dxf", "paket_A202_rev4.pdf"),
            ("C:SHEET_A203", "paket_A203_rev4.dxf", "paket_A203_rev4.pdf"),
        ]),
        ("build_paket_2d_a204_a205_rev4.lsp", [
            ("C:SHEET_A204", "paket_A204_rev4.dxf", "paket_A204_rev4.pdf"),
            ("C:SHEET_A205", "paket_A205_rev4.dxf", "paket_A205_rev4.pdf"),
        ]),
        ("build_paket_2d_a206_rev4.lsp", [
            ("C:SHEET_A206", "paket_A206_rev4.dxf", "paket_A206_rev4.pdf"),
        ]),
        ("build_paket_2d_a207_rev4.lsp", [
            ("C:SHEET_A207", "paket_A207_rev4.dxf", "paket_A207_rev4.pdf"),
        ]),
    ]

    for lsp_file, sheets in jobs:
        with open(lsp_file, "r", encoding="utf-8") as f:
            src_l = f.read()
        tokens = lisp_tokenize(src_l)
        exprs = lisp_parse_all(tokens)
        runner = AutoLispRunner()
        for e in exprs:
            runner.eval(e)
        for fn_name, dxf_out, pdf_out in sheets:
            runner.reset_doc()
            runner.env_stack = [{}]
            runner.call_user_fn(runner.funcs[fn_name], [])
            runner.doc.saveas(dxf_out)
            n_ent = len(runner.msp)
            png_out = os.path.join(ART_DIR, "detail_2d_a206_atap_ringan_rev4.png") if fn_name == "C:SHEET_A206" else None
            plot_dxf_to_pdf_and_png(dxf_out, pdf_out, png_out)
            print(f"[OK] {dxf_out:22s} ({n_ent:3d} entities) -> {pdf_out} ({os.path.getsize(pdf_out):,} B)")


def render_3d_dxf_preview_rev4():
    """Render 2-panel 3D preview directly from 3DFACE entities inside railing_3d_final_v6_rev4.dxf."""
    from mpl_toolkits.mplot3d.art3d import Poly3DCollection
    import matplotlib.patches as patches

    doc = ezdxf.readfile("railing_3d_final_v6_rev4.dxf")
    msp = doc.modelspace()

    cmap = {
        "3D-GROUND": ("#E2E8F0", 0.35),
        "3D-CONTAINER": ("#4B6A88", 0.92),
        "3D-CONT-DARK": ("#1E293B", 0.92),
        "3D-KM-WALL": ("#FCD34D", 0.95),
        "3D-DOOR": ("#78350F", 0.95),
        "3D-EXST-COL": ("#64748B", 0.90),
        "3D-UNP-EXST": ("#64748B", 0.85),
        "3D-DECK": ("#CBD5E1", 0.85),
        "3D-RIM-BEAM": ("#F59E0B", 0.92),
        "3D-COL-NEW": ("#EF4444", 0.95),
        "3D-COL-PIPE3": ("#C026D3", 0.96),
        "3D-RAIL-MAIN": ("#334155", 0.92),
        "3D-RAIL-POST": ("#EA580C", 0.92),
        "3D-RAIL-MESH": ("#94A3B8", 0.55),
        "3D-STAIR-STR": ("#2563EB", 0.92),
        "3D-STAIR-TREAD": ("#38BDF8", 0.88),
        "3D-ROOF-BEAM": ("#D97706", 0.98),
        "3D-ROOF-TRUSS": ("#1E3A8A", 0.95),
        "3D-ROOF-WEB": ("#3B82F6", 0.92),
        "3D-ROOF-PURLIN": ("#84CC16", 0.88),
        "3D-ROOF-BRACE": ("#DC2626", 1.00),
        "3D-ROOF-SAGROD": ("#06B6D4", 1.00),
        "3D-ROOF-GUTTER": ("#0284C7", 0.90),
        "3D-ROOF-FASCIA": ("#475569", 0.95),
        "3D-ROOF-SHEET": ("#CBD5E1", 0.24),
        "3D-REV3-BRACE": ("#16A34A", 1.00),
        "3D-REV3-UMPAK": ("#06B6D4", 0.92),
        "3D-REV3-ANCHOR": ("#DC2626", 0.98),
        "3D-REV4-KOPPEL": ("#9333EA", 1.00),
    }

    faces_by_lay = {}
    for e in msp.query("3DFACE"):
        lay = e.dxf.layer
        pts = [(p.x / 1000.0, p.y / 1000.0, p.z / 1000.0) for p in (e.dxf.vtx0, e.dxf.vtx1, e.dxf.vtx2, e.dxf.vtx3)]
        faces_by_lay.setdefault(lay, []).append(pts)

    fig = plt.figure(figsize=(16.0, 7.6), dpi=190, facecolor="white")
    # Panel 1: Full Building Isometric
    ax1 = fig.add_subplot(121, projection="3d")
    for lay, polys in faces_by_lay.items():
        if lay == "3D-RAIL-MESH":
            continue
        col, alpha = cmap.get(lay, ("#94A3B8", 0.7))
        lw = 0.25 if lay in ("3D-ROOF-BRACE", "3D-REV4-KOPPEL", "3D-REV3-BRACE") else 0.12
        ax1.add_collection3d(Poly3DCollection(polys, facecolors=col, edgecolors="#0F172A" if alpha > 0.6 else "#64748B", linewidths=lw, alpha=alpha))
    ax1.set_xlim(-0.2, 12.0); ax1.set_ylim(-0.5, 19.2); ax1.set_zlim(0.0, 11.2)
    ax1.set_box_aspect([12.2, 19.7, 11.2])
    ax1.view_init(elev=22, azim=-134)
    ax1.set_xlabel("X (m)"); ax1.set_ylabel("Y (m)"); ax1.set_zlabel("Z (m)")
    ax1.set_title("A. MODEL 3D V6-LIGHT SNI (REV. 4) — BANGUNAN UTUH\n(Atap 8,0° + 0 Tiang Parkiran + Kontras KM vs Kontainer)", fontsize=10.5, fontweight="bold", color="#0F2B5B")

    # Panel 2: Zoom Roof Skeleton & Bracing WITHOUT sheet!
    ax2 = fig.add_subplot(122, projection="3d")
    roof_lays = {"3D-ROOF-BEAM", "3D-ROOF-TRUSS", "3D-ROOF-WEB", "3D-ROOF-PURLIN", "3D-ROOF-BRACE",
                 "3D-ROOF-SAGROD", "3D-REV3-BRACE", "3D-REV4-KOPPEL", "3D-COL-PIPE3", "3D-ROOF-GUTTER"}
    for lay, polys in faces_by_lay.items():
        if lay not in roof_lays:
            continue
        polys_z = [poly for poly in polys if max(pt[2] for pt in poly) >= 7.4 and min(pt[2] for pt in poly) >= 7.35]
        if not polys_z:
            continue
        col, alpha = cmap.get(lay, ("#94A3B8", 0.85))
        if lay == "3D-ROOF-PURLIN":
            alpha = 0.35
        lw = 0.30 if lay in ("3D-ROOF-BRACE", "3D-REV4-KOPPEL", "3D-REV3-BRACE", "3D-ROOF-SAGROD") else 0.14
        ax2.add_collection3d(Poly3DCollection(polys_z, facecolors=col, edgecolors="#0F172A", linewidths=lw, alpha=alpha))
    ax2.set_xlim(0.5, 11.5); ax2.set_ylim(0.0, 18.8); ax2.set_zlim(7.4, 10.6)
    ax2.set_box_aspect([11.0, 18.8, 4.8])
    ax2.view_init(elev=36, azim=-126)
    ax2.set_xlabel("X (m)"); ax2.set_ylabel("Y (m)"); ax2.set_zlabel("Z (m)")
    ax2.set_title("B. ZOOM RANGKA ATAP & BRACING Ø12 (TANPA PENUTUP)\n(Tampak Jelas Diagonal \\, X-Brace Ø12, Sagrod, Koppel & Fly-Brace)", fontsize=10.5, fontweight="bold", color="#15803D")

    legend_handles = [
        patches.Patch(fc="#DC2626", ec="#7F1D1D", label="X-Brace Ø12 Full + 12 TB M12 (3 Bay×2 Petak)"),
        patches.Patch(fc="#06B6D4", ec="#0E7490", label="7 Jalur Sagrod Ø12 Full (Tengah Gording)"),
        patches.Patch(fc="#9333EA", ec="#4C1D95", label="Koppel Bawah SHS 40x2,3 (@X=4,50 m)"),
        patches.Patch(fc="#16A34A", ec="#14532D", label="12x V Fly-Brace L40x40x4 + 4x Double UNP80 Box"),
        patches.Patch(fc="#D97706", ec="#92400E", label="11x Saddle Pad + 2x Balok KM WF 150x75"),
        patches.Patch(fc="#1E3A8A", ec="#0F172A", label="8 Kuda-kuda Tension-Pratt (SHS 60+40, 8,0°)"),
    ]
    fig.legend(handles=legend_handles, loc="lower center", ncol=3, fontsize=8.3, frameon=True,
               facecolor="#F8FAFC", edgecolor="#CBD5E1", bbox_to_anchor=(0.5, 0.015))
    plt.tight_layout(rect=[0.0, 0.085, 1.0, 0.99])
    out_png = os.path.join(ART_DIR, "railing_3d_v6_rev4_atap_bracing_views.png")
    fig.savefig(out_png, dpi=190, facecolor="white")
    plt.close(fig)
    print(f"[OK] Rendered 3D DXF preview: {out_png} ({os.path.getsize(out_png):,} B)")


def audit_all_dxfs_rev4():
    files = ["railing_3d_final_v6_rev4.dxf"] + [f"paket_A{n}_rev4.dxf" for n in range(201, 208)]
    total_err = 0
    for fn in files:
        doc = ezdxf.readfile(fn)
        aud = doc.audit()
        n_ent = len(doc.modelspace())
        print(f"[AUDIT] {fn:32s} | entities={n_ent:5d} | errors={len(aud.errors)} | fixes={len(aud.fixes)}")
        total_err += len(aud.errors)
    assert total_err == 0, f"DXF audit found {total_err} errors!"


if __name__ == "__main__":
    build_3d_v6_rev3()
    build_all_2d_rev3()
    render_3d_dxf_preview_rev4()
    audit_all_dxfs_rev4()
