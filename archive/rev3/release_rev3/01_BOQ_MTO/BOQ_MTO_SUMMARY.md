# Ringkasan BOQ & MTO Proyek Railing 2 Lantai + Balkon + Tangga + Atap Monopitch V6 (REV. 3)

Dokumen ini merupakan indeks utama dan rekonsiliasi final **Rev. 3 / V6** (24 Desember 2026) yang telah disinkronkan 100% dengan:
- **Gambar Kerja 2D ISO A3 + Etiket Gambar (`A-201` s/d `A-207`, `Rev. 3`)**
- **Model 3D Final `V6 / Rev. 3`** ([build_3d_final_v6_rev3.lsp](file:///home/antigravity/josee-adc/railing-2lantai/build_3d_final_v6_rev3.lsp), [railing_3d_final_v6_rev3.dxf](file:///home/antigravity/josee-adc/railing-2lantai/railing_3d_final_v6_rev3.dxf), [railing_3d_final_v6_rev3.stl](file:///home/antigravity/josee-adc/railing-2lantai/railing_3d_final_v6_rev3.stl))
- **Laporan Analisa Struktur Final `V6 / Rev. 3`** ([Laporan_Analisa_Struktur_Railing_2Lantai_V6_Rev3.docx](file:///home/antigravity/josee-adc/railing-2lantai/Laporan_Analisa_Struktur_Railing_2Lantai_V6_Rev3.docx))

---

## 1. Daftar File BOQ & MTO Aktif (`REV. 3`)

| File | Cakupan | Format & Validasi |
|---|---|---|
| [BOQ_Railing_Tangga_Balkon_Rev3.csv](file:///home/antigravity/josee-adc/railing-2lantai/BOQ_Railing_Tangga_Balkon_Rev3.csv) | **BOQ & Harga Acuan List Pengguna** (20 item: Railing R3, Balkon & Kolom K1–K6, Tangga 1 & 2 termasuk Plat Gusset/Header, Consumables & Finishing) | 13 kolom valid di semua baris, berat **7.122,7 kg**, acuan list **Rp 47.852.000** |
| [BOQ_MTO_Railing_6Kolom_Tangga_Rev3.csv](file:///home/antigravity/josee-adc/railing-2lantai/BOQ_MTO_Railing_6Kolom_Tangga_Rev3.csv) | **MTO & Cut List Detail** (24 sub-item untuk lingkup yang identik dengan BOQ Rev. 3) | 15 kolom valid di semua baris, berat **7.122,7 kg** *(selisih 0,0 kg)* |
| [BOQ_MTO_Atap_Monopitch_Rev3.csv](file:///home/antigravity/josee-adc/railing-2lantai/BOQ_MTO_Atap_Monopitch_Rev3.csv) | **MTO Rangka Atap Monopitch V6 & Penutup** (8 item: 8 kuda-kuda Pratt, gording CNP 125, spreader WF 200, Fly-Brace @2m, Angkur/Twist-Lock 40ft, penutup & talang) | 13 kolom valid di semua baris, berat **5.403,0 kg** |

> **Catatan Arsip:** File versi lama (`Rev. 2`, `V5`, `.bak`, `R1`/`R2`, `atap_L`, dan `A-201..A-207` tanpa `_rev3`) dipindahkan ke folder `archive/` agar tidak tertukar saat tender maupun pabrikasi. Paket siap rilis dikumpulkan di folder `release_rev3/`.

---

## 2. Rekapitulasi Lingkup Railing, Balkon, Kolom & Tangga (`REV. 3`)

| Kelompok | Item Utama | Qty Order Utama | Est. Berat (kg) | Subtotal Acuan List (Rp) |
|---|---|---|---:|---:|
| **A. Railing Selasar & Tangga** | Hollow 60x40 **t≥1,8 mm** (49 btg), Hollow 40x20 (15 btg), Expanded Metal F 2028 (34 lbr), End Cap (14 pcs) | 98 btg/lbr + 14 pcs | 1.334,0 | 20.965.000 |
| **B. Balkon & Kolom K1–K6** | Hollow 50x100x3,0 (14 btg), UNP 80 (12 btg, +2 Box Lt.1), Kalsifloor 20 mm (25 lbr), Sekrup (2 box), Lisplang (16 btg), Pipa 3" SCH40 (3 btg), Base Plate+Angkur (1 lot), **Umpak 700×700×800** (1 lot) | — | 5.221,8 | 17.894.000 |
| **C. Tangga 1 & 2 (Luar 80 cm)** | **UNP 100 Stringer (4 btg)**, **Siku L50×50×5 Knee Brace K4 (1 btg)**, F 2028 (3 lbr), Hollow 60x40 Rangka Pijakan (11 btg), **Plat Gusset & Header t=8 mm (1 lot)** — ALL WELDED | 20 btg/lbr + 1 lot | 487,9 | 5.297.000 |
| **D. Consumables & Finishing** | **Kawat Las E6013 (8 kotak)**, Mata Gerinda (4 box + 18 flap disc), Cat Epoxy + Hitam Doff 20L + Thinner (1 paket) | — | 79,0 | 3.696.000 |
| **TOTAL ACUAN LIST (REV. 3)** | *Hanya item dengan harga list pengguna* | — | **7.122,7** | **47.852.000** |

- **Opsi Hemat Kalsifloor (18 lbr sambung 40+40 cm + sub-joist):** Rp 10.980.000 → Total Acuan List menjadi **Rp 43.582.000** *(hemat Rp 4.270.000 sebelum tambahan sub-joist)*.

---

## 3. Rekapitulasi Perubahan `Rev. 2` → `Rev. 3 / V6`

| No | Perubahan Teknis | Nilai Rev. 2 | Nilai Rev. 3 / V6 | Dampak Biaya List |
|---|---|---|---|---:|
| 1 | Hollow 60×40 (104 Tiang Railing R3) | Alt `1,5 mm` diizinkan | **WAJIB `t = 1,8–2,0 mm` SNI** + las keliling **`a = 4 mm`** | Rp 0 *(pastikan spek di toko)* |
| 2 | Besi Siku `L50×50×5` (Knee Brace) | `1 btg` (hanya K4 Lt.2) | **`2 btg`** (+4 pcs Knee Brace Outrigger T1 & Awal T2 Lt.1) | Isi harga lokal (+1 btg) |
| 3 | Umpak Beton K-225 (`K1 & K3`) | `600×600×800 mm` (5 zak, 5 btg D12, 2.280 kg) | **`700×700×800 mm`** (7 zak, 6 btg D12, 2.364 kg) | **+Rp 269.000** |
| 4 | Plat Gusset & Header Tangga `t=8 mm` | Ada di MTO, hilang di BOQ | **Masuk resmi Item 17 BOQ** (`16,0 kg`, 1 lot) | Rp 0 *(pakai sisa UNP 100)* |
| 5 | Kawat Las E6013 / RD-260 | `7 kotak` | **`8 kotak`** (untuk las `a=4 mm` & knee brace baru) | **+Rp 165.000** |
| 6 | Atap Monopitch V6 (Fly-Brace & Uplift) | Lot umum F6 (`365 kg`) | **Rinci F6 (`410 kg`):** 12× Fly-Brace `L40×40×4` @2m + 8× Twist-Lock & Angkur Kaki 40ft | Isi harga lokal |
| | **Total Selisih List Pengguna** | **Rp 47.418.000** | **Rp 47.852.000** | **+Rp 434.000** |

---

## 4. Panduan Survey Harga Lokal & Jasa Pabrikasi (Di Luar Rp 47.852.000)

Angka **Rp 47.852.000** hanya mencakup material yang sudah memiliki harga list pengguna. Lengkapi penawaran kontraktor/toko lokal untuk item-item berikut sebelum penetapan RAB Tender final:

| No | Item / Kelompok Belum Berharga (`Rp 0`) | Qty Kebutuhan | Satuan | Harga Satuan Lokal | Total Lokal |
|---|---|---:|---|---:|---:|
| 1 | End Cap / Plat Tutup 60×40 (`t=2 mm`) | 14 | pcs | *(Isi survey)* | — |
| 2 | Hollow `50×100×3,0 mm` (BJ 37 SNI) | 14 | btg 6 m | *(Isi survey)* | — |
| 3 | UNP `80×45×6 mm` (Balkon + Outrigger) | 10 | btg 6 m | *(Isi survey)* | — |
| 4 | Pipa Carbon Steel `3" SCH 40` (K1 & K3) | 3 | btg 6 m | *(Isi survey)* | — |
| 5 | Base Plate `220×220×12` + Angkur `M16×300` | 1 | lot (2 titik) | *(Isi survey)* | — |
| 6 | Besi Siku `L50×50×5 mm` (Knee Brace) | 2 | btg 6 m | *(Isi survey)* | — |
| 7 | Plat Gusset & Header Tangga `t=8 mm` | 1 | lot (12 pcs) | *(Isi survey / sisa UNP100)* | — |
| 8 | Pasir Beton (`0,5 m³`) + Split (`0,8 m³`) | 1 | lot | *(Isi survey)* | — |
| 9 | Flap Disc `4"` (`18 pcs`) + Thinner A Special (`4 klg`) | 1 | lot | *(Isi survey)* | — |
| 10 | **Seluruh Paket Atap Monopitch V6** (`F1–F6`, `G1–G2`, ±5.403 kg) | 1 | paket | *(Isi survey)* | — |
| 11 | **Jasa Pabrikasi, Las, Erection, Pengecatan & K3** *(+ sewa crane/scaffolding)* | 1 | lot | *(Isi penawaran)* | — |
| 12 | **Uji Tanah Lapangan & Sign-Off Ahli Struktur SKA/STRA** | 1 | lot | *(Isi penawaran)* | — |
