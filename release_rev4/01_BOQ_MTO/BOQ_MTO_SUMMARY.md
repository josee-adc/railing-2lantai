# Ringkasan BOQ & MTO Proyek Railing 2 Lantai + Balkon + Tangga + Atap Monopitch V6-Light (`REV. 4`)

Dokumen ini merupakan indeks utama dan rekonsiliasi final **Rev. 4 / V6-Light** (26 Desember 2026) yang telah disinkronkan 100% dengan:
- **Gambar Kerja 2D ISO A3 + Etiket Gambar (`A-201` s/d `A-207`, `Rev. 4 / R4`)**
- **Model 3D Final `V6-Light / Rev. 4`** ([build_3d_final_v6_rev4.lsp](file:///home/antigravity/josee-adc/railing-2lantai/build_3d_final_v6_rev4.lsp), [railing_3d_final_v6_rev4.dxf](file:///home/antigravity/josee-adc/railing-2lantai/railing_3d_final_v6_rev4.dxf), [railing_3d_final_v6_rev4.stl](file:///home/antigravity/josee-adc/railing-2lantai/railing_3d_final_v6_rev4.stl))
- **Laporan Analisa Struktur Final `V6-Light / Rev. 4`** ([Laporan_Analisa_Struktur_Railing_2Lantai_V6_Rev4.docx](file:///home/antigravity/josee-adc/railing-2lantai/Laporan_Analisa_Struktur_Railing_2Lantai_V6_Rev4.docx))
- **Dokumen Lengkap Proyek `V6-Light / Rev. 4`** ([Dokumen_Lengkap_Proyek_Railing_2Lantai_V6_Rev4.docx](file:///home/antigravity/josee-adc/railing-2lantai/Dokumen_Lengkap_Proyek_Railing_2Lantai_V6_Rev4.docx))

---

## 1. Daftar File BOQ & MTO Aktif (`REV. 4` — Tahap 1 tetap `Rev. 3`)

| File | Cakupan | Format & Validasi |
|---|---|---|
| [BOQ_Railing_Tangga_Balkon_Rev3.csv](file:///home/antigravity/josee-adc/railing-2lantai/BOQ_Railing_Tangga_Balkon_Rev3.csv) | **Tahap 1 — BOQ & Harga Acuan List Pengguna** (20 item: Railing R3, Balkon & Kolom K1–K6, Tangga 1 & 2, Consumables & Finishing) — *tidak berubah dari Rev. 3* | 13 kolom valid, berat **7.122,7 kg**, acuan list **Rp 47.852.000** *(aktif tanpa beton HOLD: **Rp 46.588.000**)* |
| [BOQ_MTO_Railing_6Kolom_Tangga_Rev3.csv](file:///home/antigravity/josee-adc/railing-2lantai/BOQ_MTO_Railing_6Kolom_Tangga_Rev3.csv) | **Tahap 1 — MTO & Cut List Detail** (24 sub-item identik dengan BOQ Rev. 3) | 15 kolom valid, berat **7.122,7 kg** *(selisih 0,0 kg)* |
| [BOQ_MTO_Atap_Monopitch_Rev4.csv](file:///home/antigravity/josee-adc/railing-2lantai/BOQ_MTO_Atap_Monopitch_Rev4.csv) | **Tahap 2 — MTO Rangka Atap Ringan `V6-Light SNI` + Full Bracing `Ø12`** (9 item `F1–F7`, `G1–G2`: 8 KK `8,0°`, 9 CNP 100, WF 150 Saddle/KM+Haunch D3, X-Brace & Sagrod `Ø12 Full`, Koppel SHS 40 + 12× V Fly-Brace L40, `144` baut M12 cleat + `126` mur M12 sagrod, Spandek 2 ukuran + `6 roll` Foil & talang) | 13 kolom valid, berat **3.332,0 kg** *(baja **2.677,0 kg** + penutup/talang **655,0 kg**)* |

> **Catatan Arsip & Jadwal:** Seluruh file versi lama (`Rev. 3` untuk atap/CAD/dokumen, `Rev. 2`, `V5`, `.bak`) disimpan di `archive/` (termasuk `archive/rev3/`). Jadwal **2 Minggu (12 Hari Kerja)** tetap **KHUSUS Tahap 1** (Railing, Balkon, K2/K4/K5/K6 & Tangga 1–2); **Atap `V6-Light` = Tahap 2 (di luar 2 minggu)** dan **Beton Umpak + 3 Blok Angkur `600³` (~0,65 m³) = HOLD (menunggu klien)**. Paket final rilis berada di folder `release_rev4/`.

---

## 2. Rekapitulasi Tahap 1: Railing, Balkon, Kolom & Tangga (`Rev. 3` — Tidak Berubah)

| Kelompok | Item Utama | Qty Order Utama | Est. Berat (kg) | Subtotal Acuan List (Rp) |
|---|---|---|---:|---:|
| **A. Railing Selasar & Tangga** | Hollow 60×40 **t≥1,8 mm** (49 btg), Hollow 40×20 (15 btg), Expanded Metal F 2028 (34 lbr), End Cap (14 pcs) | 98 btg/lbr + 14 pcs | 1.334,0 | 20.965.000 |
| **B. Balkon & Kolom K1–K6** | Hollow 50×100×3,0 (14 btg), **UNP 80 (12 btg, +2 Box Lt.1)**, Kalsifloor 20 mm (25 lbr), Sekrup (2 box), Lisplang (16 btg), Pipa 3" SCH40 (3 btg), Base Plate+Angkur (1 lot), **Umpak 700×700×800 — HOLD** (1 lot) | — | 5.221,8 | 17.894.000 |
| **C. Tangga 1 & 2 (Luar 80 cm)** | **UNP 100 Stringer (4 btg)**, **Siku L50×50×5 Knee Brace K4 (1 btg)**, F 2028 (3 lbr), Hollow 60×40 Rangka Pijakan (11 btg), **Plat Gusset & Header t=8 mm (1 lot)** — ALL WELDED | 19 btg/lbr + 1 lot | 487,9 | 5.297.000 |
| **D. Consumables & Finishing** | **Kawat Las E6013 (8 kotak)**, Mata Gerinda (4 box + 18 flap disc), Cat Epoxy + Hitam Doff 20L + Thinner (1 paket) | — | 79,0 | 3.696.000 |
| **TOTAL ACUAN LIST TAHAP 1** | *Termasuk Beton HOLD (Rp 1.264.000 / 2.364,0 kg)* | — | **7.122,7** | **47.852.000** |
| **SUBTOTAL AKTIF TAHAP 1** | *Tanpa Beton HOLD (`-Rp 1.264.000`)* | — | **4.758,7** | **46.588.000** |

- **Opsi Hemat Kalsifloor (18 lbr sambung 40+40 cm + sub-joist):** Rp 10.980.000 → Total List **Rp 43.582.000** *(Aktif Tanpa Beton HOLD: **Rp 42.318.000**)*.

---

## 3. Rekapitulasi Perubahan `Rev. 3` → `Rev. 4` (Atap Ringan `V6-Light SNI` + Full Bracing `Ø12`)

| No | Komponen Atap | `V6 Lama (Rev. 3)` | **`V6-Light SNI (Rev. 4)`** | Perubahan Berat |
|---|---|---|---|---:|
| 1 | Kemiringan & Pola Truss | `10,1°`, diagonal tekan `/` | **`8,0°`, pola diagonal `\`** *(DCR kantilever 0,48 / backspan 0,47 — AMAN)* | 0 tiang parkiran |
| 2 | Chord & Tiang Tumpuan (`F1`) | SHS `75×75×3,2` (`25 btg`, `1.076,0 kg`) | **SHS `60×60×2,3` (`30 btg @6 m`, 0 buffer)** | **-325,9 kg** (`750,1 kg`) |
| 3 | Web Kuda-kuda (`F2`) | SHS `50×50×3,0` (`28 btg`, `727,0 kg`) | **SHS `40×40×2,3` (`29 btg @6 m`)** | **-253,3 kg** (`473,7 kg`) |
| 4 | Gording Atap (`F3`) | CNP `125×3,2` (`11 jalur`, `30 btg`, `1.103,0 kg`) | **CNP `100×50×20×2,3` (`9 jalur @1,25 m`, `27 btg`)** | **-427,9 kg** (`675,1 kg`) |
| 5 | Tumpuan / Spreader (`F4`) | WF `200×100` menerus `51 m` (`1.120,0 kg`) | **WF `150×75×5×7` (`2 btg @12 m`: 11 Saddle + 2 Balok KM + 2 Bracket+Haunch K1/K3)** | **-756,0 kg** (`364,0 kg`) |
| 6 | Ikatan Angin & Sagrod (`F5`) | Rod `Ø16` + `4 TB` + `Ø12` (`92,0 kg`) | **Besi Polos `Ø12 Full` (`10 btg @12 m`) + `12 TB M12`** *(Sagrod potong per bay)* | **+22,1 kg** (`114,1 kg`) |
| 7 | Bracing Kaku Bawah (`F6`) | `12×` Fly-Brace `L40` (di item F6 lama) | **`3 btg Koppel SHS 40×2,3` + `3 btg 12× V Fly-Brace L40×4`** (`X=4,50 m`) | *(+92,6 kg terpisah)* |
| 8 | Cleat, Buhul, Baut & Uplift (`F7`) | `L65` + `L40` + Plat + `8×` Twist-Lock (`410,0 kg`) | **Cleat `L50`, Buhul/Haunch `6–8 mm`, `36 M16` + `144 M12` + `126 Mur M12`, `8×` Twist-Lock** | **-202,6 kg** (`207,4 kg`) |
| | **Subtotal Rangka Baja Atap** | **4.528,0 kg** | **2.677,0 kg** | **-1.851,0 kg (`-40,9%`)** |
| 9 | Penutup + Foil + SDS (`G1`) | UPVC/Spandek `0,45` (`810,0 kg`) | **Spandek `0,40 BMT` (16×8,4 m + 8×9,9 m) + `6 roll` Foil + 900 SDS** | **-220,0 kg** (`590,0 kg`) |
| 10 | Talang & Downspout (`G2`) | Talang `18 m` + PVC `Ø4"` (`65,0 kg`) | **Talang `18 m` + PVC `Ø4"` (2 jalur)** | **0,0 kg** (`65,0 kg`) |
| | **TOTAL BERAT ATAP** | **5.403,0 kg** | **3.332,0 kg** | **-2.071,0 kg (`-38,3%`)** |

*(Consumables las Tahap 2 disarankan **`4 dus / 20 kg` kawat las `Ø2,6 mm` E6013** — bukan `5 kg`.)*

---

## 4. Panduan Survey Harga Lokal & Jasa Pabrikasi (Di Luar Rp 47.852.000)

| No | Item / Kelompok Belum Berharga (`Rp 0`) | Qty Kebutuhan | Satuan | Harga Satuan Lokal | Total Lokal |
|---|---|---:|---|---:|---:|
| 1 | End Cap / Plat Tutup 60×40 (`t=2 mm`) | 14 | pcs | *(Isi survey)* | — |
| 2 | Hollow `50×100×3,0 mm` (BJ 37 SNI) | 14 | btg 6 m | *(Isi survey)* | — |
| 3 | **UNP `80×45×6 mm` (Balkon + 4× Double Box Lt.1)** | **12** | btg 6 m | *(Isi survey)* | — |
| 4 | Pipa Carbon Steel `3" SCH 40` (K1 & K3) | 3 | btg 6 m | *(Isi survey)* | — |
| 5 | Base Plate `220×220×12` + Angkur `M16×300` | 1 | lot (2 titik) | *(Isi survey)* | — |
| 6 | **Besi Siku `L50×50×5 mm` (Knee Brace K4 Lt.2 saja)** | **1** | btg 6 m | *(Isi survey)* | — |
| 7 | Plat Gusset & Header Tangga `t=8 mm` | 1 | lot (12 pcs) | *(Isi survey / sisa UNP100)* | — |
| 8 | Pasir Beton (`0,5 m³`) + Split (`0,8 m³`) *(HOLD klien)* | 1 | lot | *(Isi survey)* | — |
| 9 | Flap Disc `4"` (`18 pcs`) + Thinner A Special (`4 klg`) | 1 | lot | *(Isi survey)* | — |
| 10 | **Seluruh Paket Atap `V6-Light SNI` + Bracing `Ø12`** (`F1–F7`, `G1–G2`, **3.306 kg**) | 1 | paket | *(Isi survey)* | — |
| 11 | **Jasa Pabrikasi, Las, Erection, Pengecatan & K3** *(Tahap 1 & Tahap 2)* | 1 | lot | *(Isi penawaran)* | — |
| 12 | **Uji Tanah Lapangan & Sign-Off Ahli Struktur SKA/STRA** | 1 | lot | *(Isi penawaran)* | — |
