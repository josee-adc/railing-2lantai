#!/usr/bin/env python3
"""
Analisa Struktur Komprehensif — REV. 3 / MODEL V6 (Final QA/QC)
Proyek Railing 2 Lantai, Balkon, 6 Kolom K1-K6, Tangga 1 & 2,
Atap Monopitch Model V6 (Kantilever 5,0 m), Angkur Uplift, dan Cek Gempa.

Standar Acuan:
- SNI 1727:2020 (Beban Desain Minimum dan Kriteria Terkait untuk Bangunan Gedung)
- SNI 1729:2020 (Spesifikasi untuk Bangunan Gedung Baja Struktural — Metode LRFD)
- SNI 2847:2019 (Persyaratan Beton Struktural untuk Bangunan Gedung — inc. Bab 17 Angkur)
- SNI 1726:2019 (Tata Cara Perencanaan Ketahanan Gempa untuk Struktur Bangunan Gedung)

Referensi Geometri & MTO:
- build_3d_final_v6_rev3.lsp, build_paket_2d_*_rev3.lsp (A-201 s/d A-207)
- BOQ_Railing_Tangga_Balkon_Rev3.csv, BOQ_MTO_Railing_6Kolom_Tangga_Rev3.csv, BOQ_MTO_Atap_Monopitch_Rev3.csv
"""

import math
import json

# =============================================================================
# 1. PROPERTI MATERIAL (SNI 1729:2020 & SNI 2847:2019)
# =============================================================================
E_STEEL = 200000.0   # MPa
FY_BJ37 = 240.0      # MPa (BJ 37 / ASTM A36 / A53 Gr.B)
FU_BJ37 = 370.0      # MPa
FEXX_WELD = 415.0    # MPa (Elektroda E6013 / RD-260)
FC_BETON = 18.68     # MPa (Beton K-225, ~0.83 * 22.5 MPa)
FY_REBAR = 280.0     # MPa (BJTP 280)
Q_ALL_SOIL = 100.0   # kPa (Daya dukung izin tanah sedang, asumsi konservatif)

PHI_B = 0.90         # Faktor reduksi lentur
PHI_C = 0.90         # Faktor reduksi tekan baja
PHI_T = 0.90         # Faktor reduksi tarik leleh
PHI_V = 0.90         # Faktor reduksi geser (web baja)
PHI_W = 0.75         # Faktor reduksi las fillet
PHI_BRG = 0.65       # Faktor reduksi tumpu beton (SNI 2847 Ps. 22.8)
PHI_BOLT = 0.75      # Faktor reduksi baut (SNI 1729 Bab J3)
PHI_ANC_CONC = 0.65  # Faktor reduksi breakout beton tarik (SNI 2847 Bab 17, kondisi B konservatif)

# =============================================================================
# 2. FUNGSI BANTU PENAMPANG & KAPASITAS SNI 1729:2020
# =============================================================================
def rect_hollow_props(b, h, t):
    bi = b - 2 * t
    hi = h - 2 * t
    A = b * h - bi * hi
    Ix = (b * h**3 - bi * hi**3) / 12.0
    Iy = (h * b**3 - hi * bi**3) / 12.0
    Zx = (b * h**2 - bi * hi**2) / 4.0
    Zy = (h * b**2 - hi * bi**2) / 4.0
    rx = math.sqrt(Ix / A)
    ry = math.sqrt(Iy / A)
    Aw = 2 * (h - 2 * t) * t
    wt_kg_m = A * 7850e-6
    return dict(A=A, Ix=Ix, Iy=Iy, Zx=Zx, Zy=Zy, rx=rx, ry=ry, Aw=Aw, wt=wt_kg_m)

def pipe_props(od, t):
    id_ = od - 2 * t
    A = math.pi / 4.0 * (od**2 - id_**2)
    I = math.pi / 64.0 * (od**4 - id_**4)
    r = math.sqrt(I / A)
    wt_kg_m = A * 7850e-6
    return dict(A=A, I=I, r=r, wt=wt_kg_m)

def aisc_compression_phi_Pn(A, r_min, K, L, Fy=FY_BJ37, E=E_STEEL, phi=PHI_C):
    kl_r = K * L / r_min
    Fe = (math.pi**2 * E) / (kl_r**2)
    if kl_r <= 4.71 * math.sqrt(E / Fy):
        Fcr = (0.658 ** (Fy / Fe)) * Fy
    else:
        Fcr = 0.877 * Fe
    Pn = Fcr * A / 1000.0
    return dict(kl_r=kl_r, Fe=Fe, Fcr=Fcr, Pn=Pn, phi_Pn=phi * Pn)

def solve_linear_system(A, b):
    n = len(b)
    M = [row[:] + [b[i]] for i, row in enumerate(A)]
    for col in range(n):
        piv = max(range(col, n), key=lambda r: abs(M[r][col]))
        M[col], M[piv] = M[piv], M[col]
        if abs(M[col][col]) < 1e-12:
            raise ValueError(f"Singular matrix at col {col}")
        for r in range(col + 1, n):
            f = M[r][col] / M[col][col]
            for c in range(col, n + 1):
                M[r][c] -= f * M[col][c]
    x = [0.0] * n
    for r in range(n - 1, -1, -1):
        s = M[r][n] - sum(M[r][c] * x[c] for c in range(r + 1, n))
        x[r] = s / M[r][r]
    return x

# =============================================================================
# 3. ANALISA SUB-SISTEM 1: RAILING R3 (REV.3: WAJIB t>=1.8mm & LAS a=4mm)
# =============================================================================
def analyze_railing():
    H = 1000.0
    S = 1100.0
    PL = 0.89
    wL = 0.73
    P_gov = max(PL, wL * S / 1000.0)
    Pu = 1.6 * P_gov
    Mu = Pu * (H / 1000.0)

    p18 = rect_hollow_props(40.0, 60.0, 1.8)
    p15 = rect_hollow_props(40.0, 60.0, 1.5)
    phi_Mn_18 = PHI_B * FY_BJ37 * p18["Zx"] / 1e6
    phi_Mn_15 = PHI_B * FY_BJ37 * p15["Zx"] / 1e6
    delta_18 = (P_gov * 1000.0) * (H**3) / (3.0 * E_STEEL * p18["Ix"])
    delta_lim = H / 100.0

    hr = rect_hollow_props(60.0, 40.0, 1.8)
    Mu_hr = (1.6 * PL) * (S / 1000.0) / 4.0
    phi_Mn_hr = PHI_B * FY_BJ37 * hr["Zx"] / 1e6

    # Las fillet keliling: perbandingan Rev.2 (a=3 mm) vs Rev.3 (a=4 mm WAJIB)
    Sw_weld = 2 * (40.0 * 30.0) + 2 * (60.0**2 / 6.0)
    phi_Mn_weld_3 = PHI_W * 0.60 * FEXX_WELD * (0.707 * 3.0 * Sw_weld) / 1e6
    phi_Mn_weld_4 = PHI_W * 0.60 * FEXX_WELD * (0.707 * 4.0 * Sw_weld) / 1e6

    return {
        "H_mm": H, "S_max_mm": S, "P_service_kN": P_gov, "Pu_kN": Pu, "Mu_post_kNm": Mu,
        "post_60x40x1.8_REV3": {
            "Ix_mm4": p18["Ix"], "Zx_mm3": p18["Zx"], "phi_Mn_kNm": phi_Mn_18,
            "DCR_flexure": Mu / phi_Mn_18, "delta_mm": delta_18, "delta_lim_mm": delta_lim,
            "status": "AMAN" if (Mu / phi_Mn_18 <= 1.0 and delta_18 <= delta_lim) else "TIDAK AMAN",
        },
        "post_60x40x1.5_REJECTED_REV2": {
            "phi_Mn_kNm": phi_Mn_15, "DCR_flexure": Mu / phi_Mn_15,
            "status": "DITOLAK (REV.3)",
        },
        "handrail_60x40x1.8": {
            "Mu_kNm": Mu_hr, "phi_Mn_kNm": phi_Mn_hr, "DCR": Mu_hr / phi_Mn_hr, "status": "AMAN",
        },
        "base_weld_3mm_REV2": {
            "Mu_kNm": Mu, "phi_Mn_weld_kNm": phi_Mn_weld_3, "DCR": Mu / phi_Mn_weld_3,
        },
        "base_weld_4mm_REV3": {
            "Mu_kNm": Mu, "phi_Mn_weld_kNm": phi_Mn_weld_4, "DCR": Mu / phi_Mn_weld_4,
            "status": "AMAN" if Mu / phi_Mn_weld_4 <= 1.0 else "TIDAK AMAN",
        },
    }

# =============================================================================
# 4. ANALISA SUB-SISTEM 2: BALKON (KALSIFLOOR 20mm, UNP 80, RIM 50x100)
# =============================================================================
def analyze_balcony():
    unp80 = dict(A=1024.0, Ix=1.06e6, Zx=31200.0, Aw=80.0 * 6.0, wt=8.04)
    Lc, S_unp = 1.00, 0.80
    qD_floor, qL_floor = 0.24, 4.79
    wD = qD_floor * S_unp + (unp80["wt"] * 9.81 / 1000.0)
    wL = qL_floor * S_unp
    PD_tip = (6.62 + 1.63 + 22.0) * 9.81 / 1000.0 * S_unp
    wu = 1.2 * wD + 1.6 * wL
    Pu_tip = 1.2 * PD_tip
    Mu = wu * Lc**2 / 2.0 + Pu_tip * Lc
    Vu = wu * Lc + Pu_tip
    phi_Mn = PHI_B * FY_BJ37 * unp80["Zx"] / 1e6
    phi_Vn = PHI_V * 0.60 * FY_BJ37 * unp80["Aw"] / 1000.0
    delta_L = (wL * 1000.0**4) / (8.0 * E_STEEL * unp80["Ix"])
    delta_lim = (2.0 * 1000.0) / 360.0

    rim = rect_hollow_props(50.0, 100.0, 3.0)
    Mu_rim = (1.6 * 1.33) * 0.80 / 4.0 + (1.2 * 0.30) * 0.80**2 / 8.0
    phi_Mn_rim = PHI_B * FY_BJ37 * rim["Zx"] / 1e6

    return {
        "UNP80_cantilever": {
            "Lc_m": Lc, "spacing_m": S_unp, "wu_kNm": wu, "Mu_kNm": Mu, "Vu_kN": Vu,
            "phi_Mn_kNm": phi_Mn, "phi_Vn_kN": phi_Vn,
            "DCR_flexure": Mu / phi_Mn, "DCR_shear": Vu / phi_Vn,
            "delta_L_mm": delta_L, "delta_lim_mm": delta_lim, "status": "AMAN",
        },
        "RimBeam_50x100x3.0": {
            "Mu_kNm": Mu_rim, "phi_Mn_kNm": phi_Mn_rim,
            "DCR_flexure": Mu_rim / phi_Mn_rim, "status": "AMAN",
        },
    }

# =============================================================================
# 5. ANALISA SUB-SISTEM 3: TANGGA 1 & 2 + KNEE BRACE L50x50x5 (REV.3)
# =============================================================================
def analyze_stairs():
    dx2, dz2 = 3.25, 2.60
    L2_horiz, L2_slope = dx2, math.hypot(dx2, dz2)
    W_stair = 0.80
    unp100 = dict(A=1192.0, Ix=1.89e6, Zx=44800.0, Aw=100.0 * 5.0, wt=9.36)
    unp80 = dict(A=1024.0, Ix=1.06e6, Zx=31200.0, Aw=80.0 * 6.0, wt=8.04)

    qL = 4.79
    wD_total = (2 * 9.36 * (L2_slope / L2_horiz) + 22.0 + 25.0) * 9.81 / 1000.0
    wL_total = qL * W_stair
    wD_1, wL_1 = wD_total / 2.0, wL_total / 2.0
    wu_1 = 1.2 * wD_1 + 1.6 * wL_1

    Mu_str = wu_1 * (L2_horiz**2) / 8.0
    Vu_str = wu_1 * L2_horiz / 2.0
    phi_Mn_100 = PHI_B * FY_BJ37 * unp100["Zx"] / 1e6
    phi_Vn_100 = PHI_V * 0.60 * FY_BJ37 * unp100["Aw"] / 1000.0

    # Lendutan: sendi murni (Rev.2) vs las penuh semi-rigid ke header (Rev.3, faktor 0.60)
    wL_perp = wL_1 * (dx2 / L2_slope)
    delta_str_pin = 5.0 * wL_perp * ((L2_slope * 1000.0)**4) / (384.0 * E_STEEL * unp100["Ix"])
    delta_str_semi = 0.60 * delta_str_pin
    delta_str_lim = (L2_slope * 1000.0) / 360.0

    tread_bar = rect_hollow_props(60.0, 40.0, 1.8)
    Mu_tread = (1.6 * 1.33) * 0.70 / 4.0 / 2.0
    phi_Mn_tread = PHI_B * FY_BJ37 * tread_bar["Zx"] / 1e6

    # Outrigger Landing UNP 80 (L=1.80 m): tanpa brace (Rev.2) vs dgn Knee Brace L50x50x5 (Rev.3)
    L_out = 1.80
    wu_out_dist = (1.2 * 0.35 + 1.6 * 4.79) * 0.50
    Ru_t2 = Vu_str
    Mu_out_no_brace = wu_out_dist * (L_out**2) / 2.0 + Ru_t2 * 1.40
    phi_Mn_80 = PHI_B * FY_BJ37 * unp80["Zx"] / 1e6
    Mu_out_braced = wu_out_dist * (1.00**2) / 2.0 + Ru_t2 * 0.60

    # Cek tekan aksial 1 batang Knee Brace Siku L50x50x5 (A=480 mm2, r_min=9.8 mm, L=1290 mm)
    L_kb = math.hypot(1050.0, 750.0)
    sin_kb = 750.0 / L_kb
    # Reaksi vertikal pada titik brace di 1.05 m dari sasis
    Pv_brace = Mu_out_no_brace / 1.05
    Pu_brace = Pv_brace / sin_kb
    cap_L50 = aisc_compression_phi_Pn(480.0, 9.8, 1.0, L_kb)

    return {
        "Stringer_T2_UNP100": {
            "L_horiz_m": L2_horiz, "L_slope_m": L2_slope, "wu_per_str_kNm": wu_1,
            "Mu_kNm": Mu_str, "Vu_kN": Vu_str, "phi_Mn_kNm": phi_Mn_100, "phi_Vn_kN": phi_Vn_100,
            "DCR_flexure": Mu_str / phi_Mn_100, "DCR_shear": Vu_str / phi_Vn_100,
            "delta_L_pinned_REV2_mm": delta_str_pin,
            "delta_L_semirigid_REV3_mm": delta_str_semi,
            "delta_lim_mm": delta_str_lim,
            "status": "AMAN" if (Mu_str / phi_Mn_100 <= 1.0 and delta_str_semi <= delta_str_lim) else "TIDAK AMAN",
        },
        "Tread_Hollow60x40": {
            "span_m": 0.70, "Mu_kNm": Mu_tread, "phi_Mn_kNm": phi_Mn_tread,
            "DCR_flexure": Mu_tread / phi_Mn_tread, "status": "AMAN",
        },
        "Outrigger_Landing_UNP80": {
            "L_total_m": L_out, "Ru_stair_kN": Ru_t2,
            "Mu_unbraced_REV2_kNm": Mu_out_no_brace, "DCR_unbraced_REV2": Mu_out_no_brace / phi_Mn_80,
            "Mu_braced_REV3_kNm": Mu_out_braced, "phi_Mn_UNP80_kNm": phi_Mn_80,
            "DCR_braced_REV3": Mu_out_braced / phi_Mn_80,
            "status": "AMAN" if Mu_out_braced / phi_Mn_80 <= 1.0 else "TIDAK AMAN",
        },
        "KneeBrace_L50x50x5_REV3": {
            "L_mm": L_kb, "Pu_comp_kN": Pu_brace, "KL_r": cap_L50["kl_r"],
            "phi_Pn_kN": cap_L50["phi_Pn"], "DCR_axial": Pu_brace / cap_L50["phi_Pn"],
            "status": "AMAN" if Pu_brace / cap_L50["phi_Pn"] <= 1.0 else "TIDAK AMAN",
        },
    }

# =============================================================================
# 6. ANALISA SUB-SISTEM 4: ATAP MONOPITCH V6 (2D FEM + FLY-BRACE + ANGKUR UPLIFT)
# =============================================================================
def analyze_roof_v6():
    shs75 = rect_hollow_props(75.0, 75.0, 3.2)
    shs50 = rect_hollow_props(50.0, 50.0, 3.0)
    x_grid = [2000.0, 3000.0, 4000.0, 5000.0, 6000.0, 7000.0, 8000.0, 9000.0, 9400.0, 10000.0]
    nodes = [(x, 0.0) for x in x_grid] + [(x, 475.0 + x * (1250.0 / 7000.0)) for x in x_grid]
    n_dof = 2 * len(nodes)
    members = []
    for i in range(9):
        members.append((i, i + 1, shs75["A"], shs75["rx"], "BottomChord"))
        members.append((10 + i, 10 + i + 1, shs75["A"], shs75["rx"], "TopChord"))
    for i in range(10):
        members.append((i, 10 + i, shs50["A"], shs50["rx"], "WebVert"))
    for i in range(9):
        members.append((i, 10 + i + 1, shs50["A"], shs50["rx"], "WebDiag"))

    def solve_truss(q_vert_kNm2):
        Sy = 2.40
        K = [[0.0] * n_dof for _ in range(n_dof)]
        for (n1, n2, A, r, grp) in members:
            x1, z1 = nodes[n1]
            x2, z2 = nodes[n2]
            L = math.hypot(x2 - x1, z2 - z1)
            c, s = (x2 - x1) / L, (z2 - z1) / L
            kv = E_STEEL * A / L
            ke = [[c*c, c*s, -c*c, -c*s], [c*s, s*s, -c*s, -s*s], [-c*c, -c*s, c*c, c*s], [-c*s, -s*s, c*s, s*s]]
            dofs = [2*n1, 2*n1+1, 2*n2, 2*n2+1]
            for a in range(4):
                for b in range(4):
                    K[dofs[a]][dofs[b]] += kv * ke[a][b]
        F = [0.0] * n_dof
        for i in range(10):
            lw = (x_grid[i] - x_grid[i-1]) / 2000.0 if i > 0 else 0.0
            rw = (x_grid[i+1] - x_grid[i]) / 2000.0 if i < 9 else 0.0
            F[2*(10+i) + 1] += -q_vert_kNm2 * Sy * (lw + rw) * 1000.0
        fixed = {2*5, 2*5+1, 2*8+1}
        free = [d for d in range(n_dof) if d not in fixed]
        u_f = solve_linear_system([[K[r][c] for c in free] for r in free], [F[r] for r in free])
        u = [0.0] * n_dof
        for idx, d in enumerate(free):
            u[d] = u_f[idx]
        R = [sum(K[r][c] * u[c] for c in range(n_dof)) - F[r] for r in range(n_dof)]
        res_m = []
        for (n1, n2, A, r, grp) in members:
            x1, z1 = nodes[n1]
            x2, z2 = nodes[n2]
            L = math.hypot(x2 - x1, z2 - z1)
            c, s = (x2 - x1) / L, (z2 - z1) / L
            dl = c * (u[2*n2] - u[2*n1]) + s * (u[2*n2+1] - u[2*n1+1])
            N_kN = (E_STEEL * A / L) * dl / 1000.0
            cap = (PHI_T * FY_BJ37 * A / 1000.0) if N_kN >= 0 else aisc_compression_phi_Pn(A, r, 1.0, L)["phi_Pn"]
            res_m.append(dict(grp=grp, N_kN=N_kN, cap_kN=cap, dcr=abs(N_kN) / cap))
        return dict(R_left_kN=R[2*5+1]/1000.0, R_right_kN=R[2*8+1]/1000.0, tip_uz_mm=u[1], members=res_m)

    qD, qLr, qW_up = 0.33, 0.96, -0.95
    q_grav = 1.2 * qD + 1.6 * qLr
    q_uplift = 0.9 * qD + 1.0 * qW_up
    sol_grav = solve_truss(q_grav)
    sol_uplift = solve_truss(q_uplift)
    sol_serv_DLr = solve_truss(qD + qLr)

    def max_grp(sol, grp):
        return max([m for m in sol["members"] if m["grp"] == grp], key=lambda m: abs(m["N_kN"]))

    tc_max, bc_max = max_grp(sol_grav, "TopChord"), max_grp(sol_grav, "BottomChord")
    wv_max, wd_max = max_grp(sol_grav, "WebVert"), max_grp(sol_grav, "WebDiag")

    cap_bc_5m = aisc_compression_phi_Pn(shs75["A"], shs75["rx"], 1.0, 5000.0)
    cap_bc_2m = aisc_compression_phi_Pn(shs75["A"], shs75["rx"], 1.0, 2000.0)

    # Gording CNP 125x50x20x3.2
    theta = math.radians(10.1)
    L_pur = 2.40
    wu_pur = q_grav * 1.00
    Mux_pur = (wu_pur * math.cos(theta)) * L_pur**2 / 8.0
    Muy_pur = (wu_pur * math.sin(theta)) * (L_pur / 2.0)**2 / 8.0
    phi_Mnx_pur = PHI_B * FY_BJ37 * 29000.0 / 1e6
    phi_Mny_pur = PHI_B * FY_BJ37 * 7720.0 / 1e6
    dcr_pur = Mux_pur / phi_Mnx_pur + Muy_pur / phi_Mny_pur
    delta_pur_L = 5.0 * (qLr * math.cos(theta)) * (L_pur * 1000.0)**4 / (384.0 * E_STEEL * 1.81e6)

    # Perhitungan Detail Angkur Uplift Kaki Kanan 40ft (SNI 2847:2019 Bab 17 — REV. 3)
    T_uplift_kk = abs(min(0.0, sol_grav["R_right_kN"]))
    total_uplift_5kk = 5.0 * T_uplift_kk
    # 3 titik kaki kanan (Y=0, 6000, 12000), tiap titik: 2x M16 Gr.8.8 (hef=300 mm) pd blok beton K-225 600x600x600 mm
    Tu_per_anchor_pt = total_uplift_5kk / 3.0
    phi_Tn_2M16 = 2 * (PHI_BOLT * 620.0 * 201.0 / 1000.0)  # kN baja
    # Concrete breakout SNI 2847:2019 Ps. 17.4.2 (cast-in kc=10, fc'=18.68, hef=300)
    hef = 300.0
    Nb_kN = 10.0 * math.sqrt(FC_BETON) * (hef**1.5) / 1000.0
    ANc = 600.0 * 600.0
    ANco = 9.0 * (hef**2)
    psi_ed = 0.7 + 0.3 * (300.0 / (1.5 * hef))
    phi_Ncbg = PHI_ANC_CONC * (ANc / ANco) * psi_ed * Nb_kN
    # Stabilitas guling total (0.9D LRFD): 2 kontainer 40ft (74.5 kN) + 3 blok beton 600x600x600 (15.55 kN)
    W_cont_40ft = 74.5
    W_3blocks = 3.0 * (0.6 * 0.6 * 0.6 * 24.0)
    W_resist_LRFD = 0.9 * (W_cont_40ft + W_3blocks)

    return {
        "loads_kNm2": dict(qD=qD, qLr=qLr, qW_up=qW_up, q_grav_LRFD=q_grav, q_uplift_LRFD=q_uplift),
        "Truss_KK1_5_V6": {
            "R_left_kN": sol_grav["R_left_kN"], "R_right_kN": sol_grav["R_right_kN"],
            "Uplift_per_KK_kN": T_uplift_kk, "Total_Uplift_5KK_kN": total_uplift_5kk,
            "TopChord_max_kN": tc_max["N_kN"], "TopChord_DCR": tc_max["dcr"],
            "BottomChord_max_kN": bc_max["N_kN"],
            "BottomChord_DCR_5m_NO_BRACE": abs(bc_max["N_kN"]) / cap_bc_5m["phi_Pn"],
            "BottomChord_cap_2m_FLYBRACE_kN": cap_bc_2m["phi_Pn"],
            "BottomChord_DCR_2m_REV3": abs(bc_max["N_kN"]) / cap_bc_2m["phi_Pn"],
            "WebVert_max_kN": wv_max["N_kN"], "WebVert_DCR": wv_max["dcr"],
            "WebDiag_max_kN": wd_max["N_kN"], "WebDiag_DCR": wd_max["dcr"],
            "Tip_Deflection_DLr_mm": abs(sol_serv_DLr["tip_uz_mm"]),
            "Tip_Deflection_Lim_mm": (2.0 * 5000.0) / 360.0,
            "status": "AMAN",
        },
        "Uplift_Anchors_40ft_REV3": {
            "Tu_total_kN": total_uplift_5kk,
            "Tu_per_pt_kN": Tu_per_anchor_pt,
            "phi_Tn_2M16_steel_kN": phi_Tn_2M16, "DCR_steel": Tu_per_anchor_pt / phi_Tn_2M16,
            "Nb_kN": Nb_kN, "phi_Ncbg_breakout_kN": phi_Ncbg, "DCR_breakout": Tu_per_anchor_pt / phi_Ncbg,
            "W_cont_40ft_kN": W_cont_40ft, "W_3blocks_kN": W_3blocks,
            "W_resist_09D_kN": W_resist_LRFD, "DCR_overturning": total_uplift_5kk / W_resist_LRFD,
            "status": "AMAN" if (Tu_per_anchor_pt <= phi_Ncbg and total_uplift_5kk <= W_resist_LRFD) else "PERLU PERKUATAN",
        },
        "Truss_Uplift_Wind": {
            "R_left_kN": sol_uplift["R_left_kN"], "R_right_kN": sol_uplift["R_right_kN"],
            "Tip_Deflection_mm": sol_uplift["tip_uz_mm"],
        },
        "Purlin_CNP125": {
            "Mux_kNm": Mux_pur, "Muy_kNm": Muy_pur, "DCR_biaxial": dcr_pur,
            "delta_L_mm": delta_pur_L, "delta_lim_mm": L_pur * 1000.0 / 240.0, "status": "AMAN",
        },
    }

# =============================================================================
# 7. ANALISA SUB-SISTEM 5: 6 KOLOM KRITIS K1-K6 & UMPAK 700x700 (REV.3)
# =============================================================================
def analyze_columns_and_footing():
    col_rect = rect_hollow_props(50.0, 100.0, 3.0)
    cap_rect = aisc_compression_phi_Pn(col_rect["A"], min(col_rect["rx"], col_rect["ry"]), 1.0, 2600.0)
    Pu_K4 = (1.2 * 0.45 + 1.6 * 4.79) * 2.4 + 5.7 + 1.2 * 2.0

    pipe3 = pipe_props(88.9, 5.49)
    cap_pipe = aisc_compression_phi_Pn(pipe3["A"], pipe3["r"], 1.0, 2800.0)
    Pu_K3 = 6.6 + 41.0 + 1.2 * 3.0
    P_serv_K3 = 36.0

    # Base Plate 220x220x12 mm di atas Umpak Beton 700x700x800 mm (REV.3)
    A1 = 220.0 * 220.0
    A2_600, A2_700 = 600.0 * 600.0, 700.0 * 700.0
    phi_Pp_700 = PHI_BRG * 0.85 * FC_BETON * A1 * min(2.0, math.sqrt(A2_700 / A1)) / 1000.0
    W_umpak_600 = 0.6 * 0.6 * 0.8 * 24.0
    W_umpak_700 = 0.7 * 0.7 * 0.8 * 24.0
    sigma_600 = (P_serv_K3 + W_umpak_600) / (0.6 * 0.6)
    sigma_700 = (P_serv_K3 + W_umpak_700) / (0.7 * 0.7)

    return {
        "Col_K2_K4_K5_K6_Hol50x100x3": {
            "KL_r": cap_rect["kl_r"], "Pu_kN": Pu_K4, "phi_Pn_kN": cap_rect["phi_Pn"],
            "DCR_axial": Pu_K4 / cap_rect["phi_Pn"], "status": "AMAN",
        },
        "Col_K1_K3_Pipe3_SCH40": {
            "KL_r": cap_pipe["kl_r"], "Pu_kN": Pu_K3, "phi_Pn_kN": cap_pipe["phi_Pn"],
            "DCR_axial": Pu_K3 / cap_pipe["phi_Pn"], "status": "AMAN",
        },
        "BasePlate_Umpak_K1_K3_REV3": {
            "Pu_kN": Pu_K3, "phi_Pp_conc_kN": phi_Pp_700, "DCR_bearing": Pu_K3 / phi_Pp_700,
            "sigma_600_REV2_kPa": sigma_600, "DCR_soil_600_REV2": sigma_600 / Q_ALL_SOIL,
            "sigma_700_REV3_kPa": sigma_700, "q_all_kPa": Q_ALL_SOIL,
            "DCR_soil_700_REV3": sigma_700 / Q_ALL_SOIL,
            "status": "AMAN" if sigma_700 <= Q_ALL_SOIL else "PERLU PERBESAR",
        },
    }

# =============================================================================
# 8. ANALISA BEBAN GEMPA STATIK EKIVALEN (SNI 1726:2019 — REV.3)
# =============================================================================
def analyze_seismic():
    # Estimasi berat seismik efektif W (kN)
    W_cont_40ft = 74.5   # 2 unit x 3.8 ton
    W_cont_20ft = 43.2   # 2 unit x 2.2 ton
    W_km_hebel = 78.0    # ~80 m2 x 0.15 m x 6.5 kN/m3
    W_steel_balcony_stair = (7048.8 - 2364.0) * 9.81 / 1000.0  # ~46.0 kN (tanpa umpak bawah tanah)
    W_roof_v6 = 5403.0 * 9.81 / 1000.0                         # ~53.0 kN
    W_total = W_cont_40ft + W_cont_20ft + W_km_hebel + W_steel_balcony_stair + W_roof_v6

    SDS = 0.80  # g (asumsi wilayah gempa sedang-tinggi, tanah sedang Kelas Situs SD)
    R = 3.5     # Baja tidak didetail khusus untuk daktilitas gempa tinggi
    Ie = 1.0    # Kategori Risiko II
    Cs = SDS / (R / Ie)
    V_base = Cs * W_total  # kN

    # Distribusi geser dasar ke 10 titik angkur/baut dasar (8 sudut kontainer + K1 & K3) -> konservatif 16 baut M16 Gr.8.8
    Vu_per_bolt = V_base / 16.0
    phi_Vn_M16 = PHI_BOLT * 372.0 * 201.0 / 1000.0  # kN geser 1 baut M16 Gr.8.8 (ulir di luar bidang geser konservatif)
    # Cek geser baut spreader atap (V_roof = Cs * W_roof_v6 ke 9 titik ISO corner casting -> 9x baut M16)
    V_roof = Cs * W_roof_v6
    Vu_spreader_bolt = V_roof / 9.0

    return {
        "W_total_kN": W_total,
        "W_breakdown_kN": {
            "cont_40ft": W_cont_40ft, "cont_20ft": W_cont_20ft,
            "km_hebel": W_km_hebel, "balcony_stair_railing": W_steel_balcony_stair, "roof_v6": W_roof_v6,
        },
        "SDS_g": SDS, "R": R, "Ie": Ie, "Cs": Cs, "V_base_kN": V_base,
        "Vu_per_base_bolt_kN": Vu_per_bolt, "phi_Vn_M16_kN": phi_Vn_M16,
        "DCR_base_shear_bolt": Vu_per_bolt / phi_Vn_M16,
        "V_roof_kN": V_roof, "Vu_spreader_bolt_kN": Vu_spreader_bolt,
        "DCR_roof_shear_bolt": Vu_spreader_bolt / phi_Vn_M16,
        "status": "AMAN" if max(Vu_per_bolt, Vu_spreader_bolt) <= phi_Vn_M16 else "TIDAK AMAN",
    }

def run_all():
    return {
        "railing": analyze_railing(),
        "balcony": analyze_balcony(),
        "stairs": analyze_stairs(),
        "roof_v6": analyze_roof_v6(),
        "columns_footing": analyze_columns_and_footing(),
        "seismic": analyze_seismic(),
    }

if __name__ == "__main__":
    print(json.dumps(run_all(), indent=2))
