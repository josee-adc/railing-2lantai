#!/usr/bin/env python3
"""
Generate Model 3D REALISTIS Detail Perkuatan Tumpuan UNP 80 pada Area Bolong Kontainer 20 ft:
- Dinding kontainer bergelombang (trapezoidal ribs) nyata
- Top Rail, Bottom Side Rail (Sasis Bawah t=4,5 mm), Corner Post & ISO Corner Casting terpisah jelas
- Profil UNP 80 C-channel nyata (web + 2 sayap)
- Knee Brace L50x50x5 turun ke BOTTOM SIDE RAIL / SASIS BAWAH Lt.1 (TIDAK di dinding bergelombang!)
"""

import os, struct, math
import ezdxf
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.patches as patches
from matplotlib.backends.backend_pdf import PdfPages
from mpl_toolkits.mplot3d.art3d import Poly3DCollection

ROOT = "/home/antigravity/josee-adc/railing-2lantai"
ART_DIR = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/0c724424-7860-4869-a5bb-db518062c7bf"


def add_box(msp, layer, x0, y0, z0, x1, y1, z1, stl_tris):
    v = [
        (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
        (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1),
    ]
    quads = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (0, 4, 7, 3), (1, 2, 6, 5)]
    for a, b, c, d in quads:
        msp.add_3dface([v[a], v[b], v[c], v[d]], dxfattribs={"layer": layer})
        stl_tris.append((v[a], v[b], v[c]))
        stl_tris.append((v[a], v[c], v[d]))


def add_trapezoid_z(msp, layer, x0, x1, x2, x3, y_back, y_front, z0, z1, stl_tris):
    """Vertical trapezoidal corrugation rib from z0 to z1 (outward normals)."""
    v = [
        (x0, y_back, z0), (x1, y_front, z0), (x2, y_front, z0), (x3, y_back, z0),
        (x0, y_back, z1), (x1, y_front, z1), (x2, y_front, z1), (x3, y_back, z1),
    ]
    quads = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    for a, b, c, d in quads:
        msp.add_3dface([v[a], v[b], v[c], v[d]], dxfattribs={"layer": layer})
        stl_tris.append((v[a], v[b], v[c]))
        stl_tris.append((v[a], v[c], v[d]))


def add_unp80_x(msp, layer, x0, x1, y0, z0, stl_tris):
    """Real C-channel UNP 80 running along X (H=80, B=45, t=6), web at y0, flanges toward +Y."""
    add_box(msp, layer, x0, y0, z0, x1, y0 + 6, z0 + 80, stl_tris)         # web
    add_box(msp, layer, x0, y0, z0, x1, y0 + 45, z0 + 6, stl_tris)         # bottom flange
    add_box(msp, layer, x0, y0, z0 + 74, x1, y0 + 45, z0 + 80, stl_tris)   # top flange


def add_unp80_y(msp, layer, x_c, y0, y1, z0, stl_tris):
    """Real C-channel UNP 80 running along +Y (H=80, B=45, t=6), web centered at x_c."""
    add_box(msp, layer, x_c - 22, y0, z0, x_c - 16, y1, z0 + 80, stl_tris)     # web
    add_box(msp, layer, x_c - 22, y0, z0, x_c + 23, y1, z0 + 6, stl_tris)      # bottom flange
    add_box(msp, layer, x_c - 22, y0, z0 + 74, x_c + 23, y1, z0 + 80, stl_tris) # top flange


def add_prism_diag(msp, layer, p0, p1, half_w_x, half_t_yz, stl_tris):
    x_c = p0[0]
    dy, dz = p1[1] - p0[1], p1[2] - p0[2]
    ln = math.hypot(dy, dz)
    ny, nz = -dz / ln * half_t_yz, dy / ln * half_t_yz
    v = [
        (x_c - half_w_x, p0[1] - ny, p0[2] - nz),
        (x_c + half_w_x, p0[1] - ny, p0[2] - nz),
        (x_c + half_w_x, p0[1] + ny, p0[2] + nz),
        (x_c - half_w_x, p0[1] + ny, p0[2] + nz),
        (x_c - half_w_x, p1[1] - ny, p1[2] - nz),
        (x_c + half_w_x, p1[1] - ny, p1[2] - nz),
        (x_c + half_w_x, p1[1] + ny, p1[2] + nz),
        (x_c - half_w_x, p1[1] + ny, p1[2] + nz),
    ]
    quads = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (0, 4, 7, 3), (1, 2, 6, 5)]
    for a, b, c, d in quads:
        msp.add_3dface([v[a], v[b], v[c], v[d]], dxfattribs={"layer": layer})
        stl_tris.append((v[a], v[b], v[c]))
        stl_tris.append((v[a], v[c], v[d]))


def write_stl(path, tris):
    with open(path, "wb") as f:
        f.write(b"Kontainer 20ft Cutout Reinforcement 3D Rev4".ljust(80, b"\x00"))
        f.write(struct.pack("<I", len(tris)))
        for p1, p2, p3 in tris:
            f.write(struct.pack("<3f", 0.0, 0.0, 0.0))
            for p in (p1, p2, p3):
                f.write(struct.pack("<3f", p[0], p[1], p[2]))
            f.write(struct.pack("<H", 0))


def build_3d():
    doc = ezdxf.new("R2010")
    msp = doc.modelspace()
    layer_colors = {
        "3D-CONT-WALL": 252,
        "3D-CONT-FRAME": 250,
        "3D-CUTOUT-GAP": 1,
        "3D-DOUBLER": 30,
        "3D-BRIDGE-UNP80": 5,
        "3D-BALKON-UNP80": 3,
        "3D-KNEE-BRACE": 6,
        "3D-GUSSET": 30,
        "3D-KALSIFLOOR": 9,
        "3D-DECK-RAIL": 8,
        "3D-RAIL-MESH": 251,
    }
    for ln, col in layer_colors.items():
        if ln not in doc.layers:
            doc.layers.add(ln, color=col)

    tris = []
    # 1. Kontainer Lt. 1 (Z=0..1150) & Lt. 2 (Z=1450..2800), depth Y=-700..0
    # Subdivide backing wall & trapezoidal corrugated front ribs per 165 mm bay (16 bays: 180..2820)
    # so painter's algorithm (zsort='average') renders EVERY single rib cleanly!
    bay_w = 165
    for bx in range(180, 2820, bay_w):
        # Backing wall strip per bay (Y=-700..-36)
        add_box(msp, "3D-CONT-WALL", bx, -700, 160, bx + bay_w, -36, 1030, tris)
        add_box(msp, "3D-CONT-WALL", bx, -700, 1570, bx + bay_w, -36, 2680, tris)
        # Trapezoidal corrugated rib protruding in front (Y=-36..-4)
        add_trapezoid_z(msp, "3D-CONT-WALL", bx + 25, bx + 48, bx + 117, bx + 140, -36, -4, 160, 1030, tris)
        add_trapezoid_z(msp, "3D-CONT-WALL", bx + 25, bx + 48, bx + 117, bx + 140, -36, -4, 1570, 2680, tris)

    # Heavy Bottom Side Rail / Sasis Bawah & Top Side Rail (subdivided into 4 segments for clean sort)
    for sx in range(180, 2820, 660):
        for z0, z1 in ((0, 160), (1030, 1150), (1450, 1570), (2680, 2800)):
            add_box(msp, "3D-CONT-FRAME", sx, -700, z0, sx + 660, 0, z1, tris)

    # Corner Posts & ISO Corner Castings (0..180 & 2820..3000)
    for cx in (0, 2820):
        add_box(msp, "3D-CONT-FRAME", cx, -700, 0, cx + 180, 0, 1150, tris)
        add_box(msp, "3D-CONT-FRAME", cx, -700, 1450, cx + 180, 0, 2800, tris)
        for cz in (0, 1010, 1450, 2660):
            add_box(msp, "3D-CONT-FRAME", cx - 6, -180, cz, cx + 186, 6, cz + 140, tris)

    # 2. Zona Bolong / Celah di tengah (X=350..2650, Z=1150..1450)
    for gx in range(350, 2650, 575):
        add_box(msp, "3D-CUTOUT-GAP", gx, -55, 1150, gx + 575, 0, 1450, tris)

    # 3. Plat Doubler t=6 mm (X=180..620, Z=1380..1550)
    add_box(msp, "3D-DOUBLER", 180, 0, 1380, 620, 12, 1550, tris)

    # 4. Balok Jembatan C-Channel UNP 80 (X=0..3000, Y=0..45, Z=1180..1260)
    add_unp80_x(msp, "3D-BRIDGE-UNP80", 0, 3000, 0, 1180, tris)

    # 5. 2x Outrigger Balkon C-Channel UNP 80 (L=1000 mm, Y=45..1045) + Knee Brace L50x50x5 turun ke BOTTOM RAIL LT.1 (Z=80)!
    for ux in (900, 2100):
        add_unp80_y(msp, "3D-BALKON-UNP80", ux, 45, 1045, 1180, tris)
        add_prism_diag(msp, "3D-KNEE-BRACE", (ux, 25, 80), (ux, 960, 1180), 25, 25, tris)
        add_box(msp, "3D-GUSSET", ux - 4, 0, 20, ux + 4, 200, 220, tris)
        add_box(msp, "3D-GUSSET", ux - 4, 780, 1030, ux + 4, 1000, 1180, tris)

    # 6. Lantai Kalsifloor (transparan ringan di render, terbagi 3 panel) & Rim Beam 50x100 & Railing R3
    for kx0, kx1 in ((0, 1000), (1000, 2000), (2000, 3000)):
        add_box(msp, "3D-KALSIFLOOR", kx0 + 4, 45, 1262, kx1 - 4, 995, 1292, tris)
    add_box(msp, "3D-DECK-RAIL", 0, 995, 1180, 3000, 1045, 1262, tris)
    for rx in (0, 900, 2100, 3000):
        add_box(msp, "3D-DECK-RAIL", rx - 20, 995, 1292, rx + 20, 1045, 2295, tris)
    add_box(msp, "3D-DECK-RAIL", 0, 990, 2255, 3000, 1050, 2295, tris)
    add_box(msp, "3D-DECK-RAIL", 0, 995, 1380, 3000, 1045, 1410, tris)

    # Expanded Metal / Jeruji Kisi Railing R3 (vertical balusters + mid horizontal rail)
    add_box(msp, "3D-RAIL-MESH", 20, 1012, 1820, 2980, 1028, 1838, tris)
    for mx in range(150, 2950, 150):
        if mx in (900, 2100):
            continue
        add_box(msp, "3D-RAIL-MESH", mx - 7, 1012, 1410, mx + 7, 1028, 2255, tris)

    dxf_out = os.path.join(ROOT, "kontainer_bolong_perkuatan_3d_rev4.dxf")
    stl_out = os.path.join(ROOT, "kontainer_bolong_perkuatan_3d_rev4.stl")
    doc.saveas(dxf_out)
    aud = doc.audit()
    write_stl(stl_out, tris)
    print(f"[OK] 3D Cutout DXF: {dxf_out} ({len(msp)} entities, audit_err={len(aud.errors)})")
    print(f"[OK] 3D Cutout STL: {stl_out} ({len(tris)} tris)")
    return doc


def _face_shade_color(pts, base_hex, alpha):
    """Apply directional lighting based on outward face normal so 3D volumes have crisp depth."""
    p0, p1, p2 = pts[0], pts[1], pts[2]
    ax, ay, az = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
    bx, by, bz = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
    nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
    ln = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
    nx, ny, nz = nx / ln, ny / ln, nz / ln
    # Light from top-front-right
    lx, ly, lz = 0.35, 0.55, 0.76
    dot = max(0.0, nx * lx + ny * ly + nz * lz)
    shade = min(1.12, 0.58 + 0.54 * dot)
    r, g, b = matplotlib.colors.to_rgb(base_hex)
    return (min(1.0, r * shade), min(1.0, g * shade), min(1.0, b * shade), alpha)


def render_pdf(doc):
    cmap = {
        "3D-CONT-WALL":    ("#64748B", "#334155", 0.18, 1.0),
        "3D-CONT-FRAME":   ("#1E293B", "#0F172A", 0.30, 1.0),
        "3D-CUTOUT-GAP":   ("#FCA5A5", "#DC2626", 0.45, 0.38),
        "3D-DOUBLER":      ("#F59E0B", "#78350F", 0.35, 1.0),
        "3D-BRIDGE-UNP80": ("#0284C7", "#0C4A6E", 0.40, 1.0),
        "3D-BALKON-UNP80": ("#16A34A", "#14532D", 0.40, 1.0),
        "3D-KNEE-BRACE":   ("#7C3AED", "#4C1D95", 0.40, 1.0),
        "3D-GUSSET":       ("#F59E0B", "#78350F", 0.35, 1.0),
        "3D-KALSIFLOOR":   ("#E2E8F0", "#64748B", 0.25, 0.28),
        "3D-DECK-RAIL":    ("#CBD5E1", "#475569", 0.30, 0.92),
        "3D-RAIL-MESH":    ("#94A3B8", "#475569", 0.20, 0.85),
    }
    msp = doc.modelspace()
    polys, fcols, ecols, lws = [], [], [], []
    for e in msp.query("3DFACE"):
        lay = e.dxf.layer
        pts = [(p.x / 1000.0, p.y / 1000.0, p.z / 1000.0) for p in (e.dxf.vtx0, e.dxf.vtx1, e.dxf.vtx2, e.dxf.vtx3)]
        fc, ec, lw, al = cmap.get(lay, ("#94A3B8", "#334155", 0.25, 1.0))
        polys.append(pts)
        fcols.append(_face_shade_color(pts, fc, al))
        ecols.append(ec)
        lws.append(lw)

    from analisa_struktur_calc import analyze_container_cutout_repair
    _c = analyze_container_cutout_repair()
    _dcr_br = _c["Bridging_UNP80_3000mm"]["DCR_flexure"]
    _dcr_kb = _c["KneeBrace_L50x50x5_BottomRail"]["DCR"]

    legend_handles = [
        patches.Patch(fc="#1E293B", ec="#0F172A", label="Corner Casting / Top & Bottom Rail (Tebal)"),
        patches.Patch(fc="#64748B", ec="#334155", label="Dinding Bergelombang (t=1,8 mm — Bebas Beban)"),
        patches.Patch(fc="#FCA5A5", ec="#DC2626", label="Area Bolong / Celah (Dilarang Las & Tumpu)"),
        patches.Patch(fc="#F59E0B", ec="#78350F", label="Plat Doubler t=6 mm & Gusset t=8 mm"),
        patches.Patch(fc="#0284C7", ec="#0C4A6E", label=f"Balok Jembatan UNP 80 (DCR {_dcr_br:.2f})"),
        patches.Patch(fc="#16A34A", ec="#14532D", label="2x UNP 80 Balkon (Terlihat di Bawah Kalsifloor)"),
        patches.Patch(fc="#7C3AED", ec="#4C1D95", label=f"Knee Brace L50x50x5 ke Bottom Rail (DCR {_dcr_kb:.2f})"),
        patches.Patch(fc="#CBD5E1", ec="#475569", label="Kalsifloor (Transparan) & Railing R3 + Kisi"),
    ]

    out_pdf = os.path.join(ROOT, "Paket_3D_Detail_Kontainer_Bolong_Rev4.pdf")
    views = [
        (20, 128, "1. PERSPEKTIF 3D DEPAN-KIRI\nGelombang Dinding, Balok Jembatan & Doubler"),
        (14, 52,  "2. PERSPEKTIF 3D DEPAN-KANAN\nKnee Brace 45° Turun ke Bottom Rail Lt.1"),
        (6,  0,   "3. TAMPAK SAMPING 3D\nDinding Tipis Bebas Beban (Tumpu ke Sasis)"),
    ]
    with PdfPages(out_pdf) as pdf:
        fig = plt.figure(figsize=(15.5, 7.0), dpi=180, facecolor="white")
        for idx, (el, az, ttl) in enumerate(views, 1):
            ax = fig.add_subplot(1, 3, idx, projection="3d")
            coll = Poly3DCollection(polys, facecolors=fcols, edgecolors=ecols, linewidths=lws, zsort="average")
            ax.add_collection3d(coll)
            ax.set_xlim(-0.2, 3.2); ax.set_ylim(-0.8, 1.3); ax.set_zlim(0.0, 2.8)
            ax.set_box_aspect([3.4, 2.1, 2.8])
            ax.view_init(elev=el, azim=az)
            ax.set_axis_off()
            ax.set_title(ttl, fontsize=9.2, fontweight="bold", color="#0F2B5B", pad=6)
        fig.suptitle("MODEL 3D REALISTIS PERKUATAN TUMPUAN UNP 80 PADA AREA BOLONG KONTAINER 20 ft (REV. 4)",
                     fontsize=12.0, fontweight="bold", color="#0F172A", y=0.97)
        fig.legend(handles=legend_handles, loc="lower center", ncol=4, fontsize=7.8, frameon=True,
                   facecolor="#F8FAFC", edgecolor="#CBD5E1", bbox_to_anchor=(0.5, 0.02))
        plt.tight_layout(rect=[0.01, 0.12, 0.99, 0.90])
        pdf.savefig(fig, facecolor="white")
        fig.savefig(os.path.join(ART_DIR, "preview_3D_Kontainer_Bolong_Rev4.png"), dpi=160, facecolor="white")
        plt.close(fig)
    print(f"[OK] 3D Cutout PDF: {out_pdf} ({os.path.getsize(out_pdf):,} B)")


if __name__ == "__main__":
    doc = build_3d()
    render_pdf(doc)
