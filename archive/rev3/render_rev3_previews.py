#!/usr/bin/env python3
"""
Render 3D Isometric Model V6 (Rev. 3) dan 2D Denah/Potongan Rev. 3
untuk verifikasi visual langsung sebelum kompilasi DWG di AutoCAD.
"""

import os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.patches as patches
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
import numpy as np

ART_DIR = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/0c724424-7860-4869-a5bb-db518062c7bf"
OUT_3D = os.path.join(ART_DIR, "railing_3d_v6_rev3_preview.png")
OUT_2D = os.path.join(ART_DIR, "paket_2d_rev3_preview.png")

def add_box(ax, x1, y1, z1, x2, y2, z2, fc, ec="#1E293B", alpha=0.92, lw=0.4):
    xa, xb = min(x1, x2), max(x1, x2)
    ya, yb = min(y1, y2), max(y1, y2)
    za, zb = min(z1, z2), max(z1, z2)
    v = np.array([
        [xa, ya, za], [xb, ya, za], [xb, yb, za], [xa, yb, za],
        [xa, ya, zb], [xb, ya, zb], [xb, yb, zb], [xa, yb, zb]
    ])
    faces = [
        [v[0], v[1], v[2], v[3]], [v[4], v[5], v[6], v[7]],
        [v[0], v[1], v[5], v[4]], [v[2], v[3], v[7], v[6]],
        [v[1], v[2], v[6], v[5]], [v[4], v[7], v[3], v[0]],
    ]
    ax.add_collection3d(Poly3DCollection(faces, facecolors=fc, edgecolors=ec, linewidths=lw, alpha=alpha))

def roof_z(x):
    return 8.75 + x * (1.25 / 7.0)

def render_3d():
    fig = plt.figure(figsize=(11.5, 7.2), dpi=220)
    ax = fig.add_subplot(111, projection="3d")
    plt.rcParams["font.sans-serif"] = "DejaVu Sans"

    # Ground slab (m)
    add_box(ax, -1.0, -1.0, 0.76, 10.8, 18.0, 0.80, "#E2E8F0", ec="#94A3B8", alpha=0.6)

    # Kontainer 20 ft (Lt.1 & Lt.2) -> Biru Baja (#64748B / #475569)
    add_box(ax, 1.0, 13.0, 2.8, 7.0, 15.6, 5.4, "#4B6A88", ec="#1E293B", alpha=0.95)
    add_box(ax, 1.0, 13.0, 5.4, 7.0, 15.6, 8.0, "#6482A0", ec="#1E293B", alpha=0.95)

    # Kontainer 40 ft (Lt.1 & Lt.2) -> Biru Baja + Bawah Gelap
    add_box(ax, 7.0, 0.0, 2.8, 9.4, 12.0, 3.75, "#334155", ec="#0F172A", alpha=0.95)
    add_box(ax, 7.0, 0.0, 3.75, 9.4, 12.0, 5.4, "#4B6A88", ec="#1E293B", alpha=0.95)
    add_box(ax, 7.0, 0.0, 5.4, 9.4, 12.0, 8.0, "#6482A0", ec="#1E293B", alpha=0.95)

    # Kamar Mandi 4 Sisi Penuh (Z = 0.8 .. 8.0) -> Krem Hangat (#FDE68A) KONTRAS JELAS!
    add_box(ax, 7.0, 12.0, 0.8, 9.4, 15.6, 8.0, "#FCD34D", ec="#92400E", alpha=0.96, lw=0.7)
    # Pintu KM
    for z_d in [0.8, 2.8, 5.4]:
        add_box(ax, 6.96, 12.2, z_d, 7.02, 12.95, z_d + 1.98, "#78350F", ec="#451A03")

    # Balkon Lt.1 (2.8m) & Lt.2 (5.4m) + Rim Beam
    for zf in [2.8, 5.4]:
        add_box(ax, 0.2, 15.6, zf - 0.04, 7.1, 16.4, zf, "#94A3B8", alpha=0.85)
        add_box(ax, 0.2, 13.0, zf - 0.04, 1.0, 15.6, zf, "#94A3B8", alpha=0.85)
        add_box(ax, 0.2, 12.2, zf - 0.04, 7.0, 13.0, zf, "#94A3B8", alpha=0.85)
        add_box(ax, 6.2, 0.0, zf - 0.04, 7.0, 12.2, zf, "#94A3B8", alpha=0.85)
        # Railing R3 wireframe
        for (x1, y1, x2, y2) in [(0, 16.6, 7.1, 16.6), (0, 12.0, 0, 16.6), (0, 12.0, 6.0, 12.0), (6.0, 0.0, 6.0, 12.0), (6.0, 0.0, 7.0, 0.0)]:
            ax.plot([x1, x2], [y1, y2], [zf + 1.0, zf + 1.0], color="#EA580C", lw=1.8)
            ax.plot([x1, x2], [y1, y2], [zf + 0.12, zf + 0.12], color="#EA580C", lw=1.2)

    # 6 Kolom Kritis K1-K6
    # K1 & K3 (Pipa 3" SCH 40, Magenta)
    for (kx, ky) in [(0.0, 16.6), (0.0, 12.0)]:
        ax.plot([kx, kx], [ky, ky], [0.8, 8.2], color="#D946EF", lw=3.8)
        # REV.3 Umpak 700x700 (Cyan Terang #06B6D4)
        add_box(ax, kx - 0.35, ky - 0.35, 0.0, kx + 0.35, ky + 0.35, 0.8, "#06B6D4", ec="#0E7490", lw=1.0)
    # K2, K4, K5, K6 (Lt.1 -> Lt.2, Merah)
    for (kx, ky) in [(7.1, 16.6), (6.0, 12.0), (6.0, 6.4), (6.0, 0.0)]:
        ax.plot([kx, kx], [ky, ky], [2.7, 5.3], color="#EF4444", lw=3.2)

    # Tangga 1 (Belakang 20ft) & Tangga 2 (Depan 20ft)
    ax.plot([7.0, 4.5], [16.65, 16.65], [0.8, 2.8], color="#2563EB", lw=2.5)
    ax.plot([7.0, 4.5], [17.45, 17.45], [0.8, 2.8], color="#2563EB", lw=2.5)
    add_box(ax, 3.7, 16.65, 2.7, 4.5, 17.45, 2.8, "#38BDF8", alpha=0.85)

    add_box(ax, 0.8, 11.2, 2.7, 1.75, 12.0, 2.8, "#38BDF8", alpha=0.85)
    ax.plot([1.75, 5.0], [11.2, 11.2], [2.8, 5.4], color="#2563EB", lw=2.5)
    ax.plot([1.75, 5.0], [12.0, 12.0], [2.8, 5.4], color="#2563EB", lw=2.5)
    add_box(ax, 5.0, 11.2, 5.3, 6.0, 12.0, 5.4, "#38BDF8", alpha=0.85)

    # REV. 3: 4x Knee Brace Outrigger T1 & Awal T2 Lt.1 (HIJAU TERANG #22C55E)
    for xkb in [3.72, 4.48]:
        ax.plot([xkb, xkb], [15.6, 16.65], [2.05, 2.70], color="#16A34A", lw=3.5)
    for xkb in [0.82, 1.72]:
        ax.plot([xkb, xkb], [13.0, 12.0], [2.05, 2.70], color="#16A34A", lw=3.5)

    # Atap Monopitch V6 (8 Kuda-kuda + Penutup semi-transparan)
    for yk in [0.0, 2.4, 4.8, 7.2, 9.6]:
        ax.plot([2.0, 10.0], [yk, yk], [8.2, 8.2], color="#1D4ED8", lw=1.6)
        ax.plot([2.0, 10.0], [yk, yk], [roof_z(2.0), roof_z(10.0)], color="#1D4ED8", lw=1.8)
        # REV. 3: Fly-Brace @2m (Hijau Terang)
        for dx_fb in [3.0, 5.0]:
            ax.plot([dx_fb, dx_fb + 0.45], [yk, yk], [8.23, roof_z(dx_fb + 0.45)], color="#16A34A", lw=2.4)
    for yk in [12.0, 14.25, 16.5]:
        ax.plot([0.5, 10.0], [yk, yk], [8.2, 8.2], color="#1D4ED8", lw=1.6)
        ax.plot([0.5, 10.0], [yk, yk], [roof_z(0.5), roof_z(10.0)], color="#1D4ED8", lw=1.8)

    # Penutup Atap (semi-transparan)
    for (xL, y1, y2) in [(2.0, -0.25, 12.0), (0.5, 12.0, 17.6)]:
        v = np.array([[xL, y1, roof_z(xL)+0.12], [10.0, y1, roof_z(10.0)+0.12], [10.0, y2, roof_z(10.0)+0.12], [xL, y2, roof_z(xL)+0.12]])
        ax.add_collection3d(Poly3DCollection([v], facecolors="#94A3B8", edgecolors="#475569", linewidths=0.8, alpha=0.28))

    # REV. 3: Angkur Mati & Twist-Lock Anti-Uplift 40ft (MERAH TERANG #DC2626)
    for y_anc in [0.0, 6.0, 12.0]:
        add_box(ax, 9.15, y_anc - 0.1, 0.76, 9.45, y_anc + 0.25, 0.92, "#DC2626", ec="#7F1D1D", lw=1.0)
        add_box(ax, 9.18, y_anc - 0.02, 5.31, 9.42, y_anc + 0.22, 5.49, "#DC2626", ec="#7F1D1D", lw=1.0)

    # Legend
    legend_handles = [
        patches.Patch(fc="#4B6A88", ec="#1E293B", label="Kontainer 20ft & 40ft (Biru Baja)"),
        patches.Patch(fc="#FCD34D", ec="#92400E", label="Kamar Mandi 4 Sisi (Krem Kontras)"),
        patches.Patch(fc="#16A34A", label="REV.3: 4x Knee Brace Lt.1 & 12x Fly-Brace Atap (Hijau)"),
        patches.Patch(fc="#06B6D4", ec="#0E7490", label="REV.3: Umpak K1/K3 Diperbesar 700x700 (Cyan)"),
        patches.Patch(fc="#DC2626", ec="#7F1D1D", label="REV.3: Twist-Lock & Angkur Uplift 40ft (Merah)"),
    ]
    ax.legend(handles=legend_handles, loc="upper left", fontsize=8, framealpha=0.94)
    ax.set_xlim(-1.0, 11.0)
    ax.set_ylim(-1.0, 18.0)
    ax.set_zlim(0.0, 11.5)
    ax.set_box_aspect([12, 19, 11.5])
    ax.view_init(elev=22, azim=-132)
    ax.set_xlabel("X (m)"); ax.set_ylabel("Y (m)"); ax.set_zlabel("Z (m)")
    ax.set_title("MODEL 3D FINAL V6 (REV. 3) — KONTRAS KM vs KONTAINER & HIGHLIGHT PERUBAHAN SNI", fontsize=11, fontweight="bold", color="#0F2B5B")
    plt.tight_layout()
    plt.savefig(OUT_3D, dpi=220)
    plt.close(fig)

def render_2d():
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(11.5, 5.6), dpi=220, gridspec_kw={"width_ratios": [1.15, 1.0]})
    plt.rcParams["font.sans-serif"] = "DejaVu Sans"

    # --- PANEL A: DENAH LT.1 & LT.2 (REV.3) ---
    ax1.set_xlim(-1.2, 10.8)
    ax1.set_ylim(-1.5, 18.5)
    ax1.set_aspect("equal")
    ax1.set_title("A. DENAH LANTAI 1 & LOKASI PERBAIKAN REV. 3", fontsize=10, fontweight="bold", color="#0F2B5B")
    ax1.set_xlabel("X (m)"); ax1.set_ylabel("Y (m)")
    ax1.grid(True, ls=":", alpha=0.45)

    # Kontainer
    ax1.add_patch(patches.Rectangle((1.0, 13.0), 6.0, 2.6, fc="#DBEAFE", ec="#1E40AF", lw=1.4))
    ax1.text(4.0, 14.3, "KONTAINER 20 ft\n(Biru Baja)", ha="center", va="center", fontsize=8, fontweight="bold", color="#1E3A8A")
    ax1.add_patch(patches.Rectangle((7.0, 0.0), 2.4, 12.0, fc="#DBEAFE", ec="#1E40AF", lw=1.4))
    ax1.text(8.2, 6.0, "KONTAINER 40 ft\n(Biru Baja)", ha="center", va="center", fontsize=8, fontweight="bold", color="#1E3A8A", rotation=90)

    # Kamar Mandi (Krem Kontras)
    ax1.add_patch(patches.Rectangle((7.0, 12.0), 2.4, 3.6, fc="#FEF08A", ec="#B45309", lw=1.8))
    ax1.text(8.2, 13.8, "KAMAR\nMANDI\n(Krem)", ha="center", va="center", fontsize=8, fontweight="bold", color="#92400E")

    # Balkon
    for (x, y, w, h) in [(0, 15.6, 7.1, 1.0), (0, 12.0, 1.0, 3.6), (1.0, 12.0, 6.0, 1.0), (6.0, 0.0, 1.0, 12.0)]:
        ax1.add_patch(patches.Rectangle((x, y), w, h, fc="#E2E8F0", ec="#475569", lw=0.8, alpha=0.7))

    # Tangga 1 & 2
    ax1.add_patch(patches.Rectangle((4.5, 16.65), 2.5, 0.8, fc="#BAE6FD", ec="#0284C7", lw=1.0))
    ax1.add_patch(patches.Rectangle((3.7, 16.65), 0.8, 0.8, fc="#7DD3FC", ec="#0284C7", lw=1.2))
    ax1.text(5.4, 17.7, "Tangga 1 (Belakang 20ft)", ha="center", fontsize=7.5, fontweight="bold", color="#0369A1")

    ax1.add_patch(patches.Rectangle((0.8, 11.2), 0.95, 0.8, fc="#7DD3FC", ec="#0284C7", lw=1.2))
    ax1.add_patch(patches.Rectangle((1.75, 11.2), 3.25, 0.8, fc="#BAE6FD", ec="#0284C7", lw=1.0))
    ax1.text(3.3, 10.75, "Tangga 2 (Depan 20ft)", ha="center", fontsize=7.5, fontweight="bold", color="#0369A1")

    # REV.3 Highlights
    # Umpak 700x700 K1 & K3
    for (kx, ky, lbl) in [(0.0, 16.6, "K1"), (0.0, 12.0, "K3")]:
        ax1.add_patch(patches.Rectangle((kx-0.35, ky-0.35), 0.7, 0.7, fc="#06B6D4", ec="#0E7490", lw=1.4, zorder=5))
        ax1.text(kx-0.5, ky, f"{lbl}\n700x700", ha="right", va="center", fontsize=7.2, fontweight="bold", color="#0E7490")
    # Knee Brace Lt.1
    for (xkb, ykb) in [(3.72, 16.1), (4.48, 16.1), (0.82, 12.5), (1.72, 12.5)]:
        ax1.plot([xkb, xkb], [ykb-0.5, ykb+0.5], color="#16A34A", lw=3.0, zorder=6)
    ax1.annotate("REV.3: 4x Knee Brace\nL50x50x5 (Lt.1)", xy=(4.1, 16.1), xytext=(4.1, 14.9),
                 arrowprops=dict(arrowstyle="->", color="#16A34A", lw=1.4), ha="center", fontsize=7.2, fontweight="bold", color="#166534",
                 bbox=dict(boxstyle="round,pad=0.2", fc="#DCFCE7", ec="#16A34A"))
    # Angkur Uplift 40ft
    for ya in [0.0, 6.0, 12.0]:
        ax1.plot(9.35, ya, marker="s", markersize=7, color="#DC2626", zorder=6)
    ax1.annotate("REV.3: Angkur\nUplift 40ft", xy=(9.35, 6.0), xytext=(8.0, 3.0),
                 arrowprops=dict(arrowstyle="->", color="#DC2626", lw=1.4), ha="center", fontsize=7.2, fontweight="bold", color="#991B1B",
                 bbox=dict(boxstyle="round,pad=0.2", fc="#FEE2E2", ec="#DC2626"))

    # --- PANEL B: DETAIL KNEE BRACE & UMPAK REV.3 ---
    ax2.set_xlim(-0.5, 3.2)
    ax2.set_ylim(-0.6, 3.6)
    ax2.set_aspect("equal")
    ax2.axis("off")
    ax2.set_title("B. DETAIL PERBAIKAN REV. 3 (KNEE BRACE LT.1 & UMPAK 700)", fontsize=10, fontweight="bold", color="#0F2B5B")

    # Sasis 20ft + Outrigger UNP 80 + Knee Brace
    ax2.add_patch(patches.Rectangle((0.0, 1.5), 0.3, 1.6, fc="#DBEAFE", ec="#1E40AF", lw=1.2))
    ax2.text(0.15, 2.3, "Sasis\n20 ft", ha="center", va="center", fontsize=7.5, fontweight="bold", color="#1E3A8A")
    ax2.add_patch(patches.Rectangle((0.3, 2.85), 1.8, 0.12, fc="#94A3B8", ec="#334155", lw=1.2))
    ax2.text(1.2, 3.10, "Outrigger UNP 80x45x6 (L = 1,80 m)", ha="center", fontsize=8, fontweight="bold")
    # Knee brace
    ax2.plot([0.3, 1.35], [2.10, 2.85], color="#16A34A", lw=4.5)
    ax2.annotate("REV.3: Knee Brace L50x50x5\n(DCR turun 2,15 -> 0,80)", xy=(0.82, 2.48), xytext=(1.55, 2.25),
                 arrowprops=dict(arrowstyle="->", color="#16A34A", lw=1.5), fontsize=8, fontweight="bold", color="#166534",
                 bbox=dict(boxstyle="round,pad=0.25", fc="#DCFCE7", ec="#16A34A"))

    # Umpak 700x700 detail
    ax2.add_patch(patches.Rectangle((0.2, 0.0), 1.1, 0.85, fc="#A5F3FC", ec="#0E7490", lw=1.5))
    ax2.add_patch(patches.Rectangle((0.68, 0.85), 0.14, 0.60, fc="#E879F9", ec="#86198F", lw=1.2))
    ax2.text(0.75, 0.42, "UMPAK K-225\n700 x 700 x 800 mm\n(REV.3: 89 kPa <= 100)", ha="center", va="center", fontsize=7.5, fontweight="bold", color="#0E7490")
    ax2.text(0.75, -0.20, "Tanah Dasar (q_all = 100 kPa)", ha="center", fontsize=8, fontweight="bold", color="#334155")

    plt.tight_layout()
    plt.savefig(OUT_2D, dpi=220)
    plt.close(fig)

if __name__ == "__main__":
    render_3d()
    render_2d()
    print("Rendered:", OUT_3D, OUT_2D)
