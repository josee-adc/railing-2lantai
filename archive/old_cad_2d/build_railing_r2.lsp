;; ============================================================================
;; GAMBAR KERJA RAILING EXPANDED METAL 2028 — REV R2 (EXSISTING UNP 100 + KOLOM)
;; UNP 100 eksisting: jarak @ 800 mm (80 cm), panjang kantilever 1000 mm (1 m)
;; Tambahan Struktur: 12 Kolom Penyangga K1-K12 (Dasar -> Lt.1 -> Lt.2) + Rim Beam
;; Railing R2: Handrail/Tiang/Bawah Hollow 60x40, Palang Atas 40x20, Mesh 2028
;; File: build_railing_r2.lsp | Sheet: A-101 / R2 | Satuan: mm (Plot A3 @ 1:100)
;; Dibuat dengan: Autodesk AutoCAD 2021 (accoreconsole.exe) via GemCAD MCP
;; ============================================================================

(vl-load-com)

;; ---- Helpers (pure entmake - 100% aman di accoreconsole & GUI) ----
(defun mk-layer (name color_int ltype lw_int / efflt)
  (setq efflt (if (tblsearch "LTYPE" ltype) ltype "Continuous"))
  (if (not (tblsearch "LAYER" name))
    (entmake (list
      '(0 . "LAYER")
      '(100 . "AcDbSymbolTableRecord")
      '(100 . "AcDbLayerTableRecord")
      (cons 2 name)
      '(70 . 0)
      (cons 62 color_int)
      (cons 6 efflt)
      (cons 370 lw_int)
    ))
  )
)

(defun draw-line (lay x1 y1 x2 y2 / )
  (entmake (list
    '(0 . "LINE")
    (cons 8 lay)
    (cons 10 (list (float x1) (float y1) 0.0))
    (cons 11 (list (float x2) (float y2) 0.0))
  ))
)

(defun draw-rect (lay x1 y1 x2 y2 / )
  (entmake (list
    '(0 . "LWPOLYLINE")
    '(100 . "AcDbEntity")
    (cons 8 lay)
    '(100 . "AcDbPolyline")
    '(90 . 4)
    '(70 . 1)
    (cons 10 (list (float x1) (float y1)))
    (cons 10 (list (float x2) (float y1)))
    (cons 10 (list (float x2) (float y2)))
    (cons 10 (list (float x1) (float y2)))
  ))
)

(defun draw-pline-w (lay pts w closed / lst)
  (setq lst (list
    '(0 . "LWPOLYLINE")
    '(100 . "AcDbEntity")
    (cons 8 lay)
    '(100 . "AcDbPolyline")
    (cons 90 (length pts))
    (cons 70 (if closed 1 0))
    (cons 43 (float w))
  ))
  (foreach p pts
    (setq lst (append lst (list (cons 10 (list (float (car p)) (float (cadr p)))))))
  )
  (entmake lst)
)

(defun draw-solid-box (lay x1 y1 x2 y2 / ym h)
  (setq ym (* 0.5 (+ y1 y2)))
  (setq h (abs (- y2 y1)))
  (entmake (list
    '(0 . "LWPOLYLINE")
    '(100 . "AcDbEntity")
    (cons 8 lay)
    '(100 . "AcDbPolyline")
    '(90 . 2)
    '(70 . 0)
    (cons 43 (float h))
    (cons 10 (list (float x1) (float ym)))
    (cons 10 (list (float x2) (float ym)))
  ))
)

(defun draw-circle (lay cx cy r / )
  (entmake (list
    '(0 . "CIRCLE")
    (cons 8 lay)
    (cons 10 (list (float cx) (float cy) 0.0))
    (cons 40 (float r))
  ))
)

(defun draw-text (lay txt x y h align / hj vj pt)
  (setq pt (list (float x) (float y) 0.0))
  (cond
    ((= align "C") (setq hj 1 vj 0))
    ((= align "M") (setq hj 1 vj 2))
    ((= align "R") (setq hj 2 vj 0))
    ((= align "ML") (setq hj 0 vj 2))
    ((= align "MR") (setq hj 2 vj 2))
    (t (setq hj 0 vj 0))
  )
  (if (and (= hj 0) (= vj 0))
    (entmake (list
      '(0 . "TEXT")
      (cons 8 lay)
      (cons 10 pt)
      (cons 40 (float h))
      (cons 1 txt)
      '(7 . "STANDARD")
    ))
    (entmake (list
      '(0 . "TEXT")
      (cons 8 lay)
      (cons 10 pt)
      (cons 11 pt)
      (cons 40 (float h))
      (cons 1 txt)
      '(7 . "STANDARD")
      (cons 72 hj)
      (cons 73 vj)
    ))
  )
)

(defun draw-dim-h (lay x1 x2 yref ydim label txth / tick xm yt)
  (setq tick (* txth 0.50))
  (setq xm (* 0.5 (+ x1 x2)))
  (setq yt (+ ydim (* txth 0.40)))
  (draw-line lay x1 yref x1 (if (> ydim yref) (+ ydim tick) (- ydim tick)))
  (draw-line lay x2 yref x2 (if (> ydim yref) (+ ydim tick) (- ydim tick)))
  (draw-line lay x1 ydim x2 ydim)
  (draw-line lay (- x1 tick) (- ydim tick) (+ x1 tick) (+ ydim tick))
  (draw-line lay (- x2 tick) (- ydim tick) (+ x2 tick) (+ ydim tick))
  (draw-text "A-TEXT" label xm yt txth "C")
)

(defun draw-dim-v (lay y1 y2 xref xdim label txth side / tick ym)
  (setq tick (* txth 0.50))
  (setq ym (* 0.5 (+ y1 y2)))
  (draw-line lay xref y1 (if (> xdim xref) (+ xdim tick) (- xdim tick)) y1)
  (draw-line lay xref y2 (if (> xdim xref) (+ xdim tick) (- xdim tick)) y2)
  (draw-line lay xdim y1 xdim y2)
  (draw-line lay (- xdim tick) (- y1 tick) (+ xdim tick) (+ y1 tick))
  (draw-line lay (- xdim tick) (- y2 tick) (+ xdim tick) (+ y2 tick))
  (if (= side "L")
    (draw-text "A-TEXT" label (- xdim (* txth 0.48)) ym txth "MR")
    (draw-text "A-TEXT" label (+ xdim (* txth 0.48)) ym txth "ML")
  )
)

(defun draw-leader (lay x1 y1 x2 y2 x3 txt txth align / )
  (draw-line lay x1 y1 x2 y2)
  (draw-line lay x2 y2 x3 y2)
  (draw-circle lay x1 y1 (* txth 0.16))
  (if (= align "L")
    (draw-text "A-TEXT" txt (+ x3 (* txth 0.25)) y2 txth "ML")
    (draw-text "A-TEXT" txt (- x3 (* txth 0.25)) y2 txth "MR")
  )
)

;; ---- Helper: Simbol Kolom Penyangga Baru (Merah Solid + Label K1..K12) ----
(defun draw-col-mark (cx cy lbl lx ly / )
  (draw-solid-box "A-COL-NEW" (- cx 160) (- cy 160) (+ cx 160) (+ cy 160))
  (draw-rect "A-TEXT" (- cx 180) (- cy 180) (+ cx 180) (+ cy 180))
  (draw-text "A-COL-NEW" lbl lx ly 170 "M")
)

;; ============================================================================
;; MAIN ROUTINE: c:BUILD_RAILING_R2
;; ============================================================================
(defun c:BUILD_RAILING_R2 ( / old_os old_cmd ox oy x y sc sd)
  (setq old_os (getvar "OSMODE"))
  (setq old_cmd (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (setvar "OSMODE" 0)
  (setvar "FILEDIA" 0)
  (setvar "CMDDIA" 0)
  (setvar "INSUNITS" 4)
  (setvar "LTSCALE" 400.0)

  (if (not (tblsearch "LTYPE" "DASHED"))
    (command-s "-LINETYPE" "L" "DASHED" "acad.lin" "")
  )
  (if (not (tblsearch "LTYPE" "CENTER"))
    (command-s "-LINETYPE" "L" "CENTER" "acad.lin" "")
  )

  ;; Layers (ACI colors kontras di layar & cetak PDF acad.ctb)
  (mk-layer "0-BORDER"    7   "Continuous" 50)
  (mk-layer "A-WALL-CONT" 250 "Continuous" 35)
  (mk-layer "A-WALKWAY"   96  "Continuous" 18)
  (mk-layer "A-UNP-EXST"  144 "Continuous" 25)
  (mk-layer "A-RAIL-MAIN" 30  "Continuous" 50)
  (mk-layer "A-RAIL-OPT"  30  "DASHED"     35)
  (mk-layer "A-RAIL-POST" 30  "Continuous" 25)
  (mk-layer "A-RAIL-MESH" 251 "Continuous" 13)
  (mk-layer "A-COL-NEW"   1   "Continuous" 50)
  (mk-layer "A-CONC"      250 "Continuous" 25)
  (mk-layer "A-DIM"       144 "Continuous" 18)
  (mk-layer "A-TEXT"      7   "Continuous" 25)
  (mk-layer "A-GRID-SEC"  252 "DASHED"     18)
  (mk-layer "A-TABLE"     7   "Continuous" 25)

  ;; ==========================================================================
  ;; 0. BORDER LEMBAR A3 @ 1:100 (42000 x 29700 mm)
  ;; ==========================================================================
  (draw-rect "0-BORDER" 0 0 42000 29700)
  (draw-rect "0-BORDER" 900 900 41100 28800)
  (draw-rect "0-BORDER" 1100 1100 40900 28600)

  (draw-text "A-TEXT" "GAMBAR KERJA - RAILING EXPANDED METAL 2028 + KOLOM PENYANGGA UNP 100" 1500 27850 420 "L")
  (draw-text "A-DIM"  "REV R2: IKUT UNP 100 EKSISTING (@800 mm, L=1000 mm) + 12 KOLOM PENYANGGA K1-K12 | 2 LANTAI | mm" 1500 27280 205 "L")
  (draw-line "0-BORDER" 1100 26950 40900 26950)

  ;; Pembagi utama kiri (Denah) vs kanan (Potongan/Detail/Tabel/Kop)
  (draw-line "0-BORDER" 14900 1100 14900 26950)
  ;; Pembagi horizontal kanan atas (Potongan B-B & Detail C) vs tengah (Tabel)
  (draw-line "0-BORDER" 14900 15600 40900 15600)
  ;; Pembagi Potongan B-B vs Detail C
  (draw-line "0-BORDER" 29000 15600 29000 26950)
  ;; Pembagi kanan tengah (Tabel) vs bawah (Catatan & Kop)
  (draw-line "0-BORDER" 14900 8100 40900 8100)
  ;; Pembagi Catatan vs Kop Gambar
  (draw-line "0-BORDER" 28600 1100 28600 8100)

  ;; ==========================================================================
  ;; 1. DENAH UNP 100 @ 800, RAILING R2 & POSISI KOLOM K1-K12 (SKALA 1:100)
  ;;    Lebar selasar = 1000 mm (sesuai panjang UNP 100 eksisting!)
  ;; ==========================================================================
  (draw-text "A-TEXT" "1. DENAH UNP 100, RAILING & KOLOM K1-K12" 1500 26250 260 "L")
  (draw-text "A-DIM"  "SKALA 1:100  |  UNP 100 @800 (L=1000)  |  12 KOLOM BARU" 1500 25820 160 "L")

  (setq ox 3550.0 oy 5200.0)

  ;; Area selasar L = 1000 mm mengikuti panjang UNP 100 eksisting
  ;; Atas 20 ft: (0,15600)-(7100,16600)
  (draw-rect "A-WALKWAY" ox (+ oy 15600) (+ ox 7100) (+ oy 16600))
  ;; Kiri 20 ft: (0,13000)-(1000,15600)
  (draw-rect "A-WALKWAY" ox (+ oy 13000) (+ ox 1000) (+ oy 15600))
  ;; Bawah 20 ft: (0,12000)-(7000,13000)
  (draw-rect "A-WALKWAY" ox (+ oy 12000) (+ ox 7000) (+ oy 13000))
  ;; Kiri 40 ft (S4): (6000,0)-(7000,12000)
  (draw-rect "A-WALKWAY" (+ ox 6000) oy (+ ox 7000) (+ oy 12000))

  ;; Bangunan Kontainer Eksisting (20 ft, KM, 40 ft)
  ;; Kontainer 20 ft: X=1000..7100, Y=13000..15600 (6100x2600 nominal)
  (draw-rect "A-WALL-CONT" (+ ox 1000) (+ oy 13000) (+ ox 7100) (+ oy 15600))
  (draw-line "A-WALL-CONT" (+ ox 1000) (+ oy 13000) (+ ox 7100) (+ oy 15600))
  (draw-line "A-WALL-CONT" (+ ox 1000) (+ oy 15600) (+ ox 7100) (+ oy 13000))
  (draw-text "A-TEXT" "KONTAINER 20 ft" (+ ox 4050) (+ oy 14450) 310 "M")
  (draw-text "A-DIM"  "(Lt.1 & Lt.2)" (+ ox 4050) (+ oy 13900) 190 "M")

  ;; KM: X=7000..9400, Y=12000..15600
  (draw-rect "A-WALL-CONT" (+ ox 7000) (+ oy 12000) (+ ox 9400) (+ oy 15600))
  (draw-line "A-WALL-CONT" (+ ox 7000) (+ oy 12000) (+ ox 9400) (+ oy 15600))
  (draw-line "A-WALL-CONT" (+ ox 7000) (+ oy 15600) (+ ox 9400) (+ oy 12000))
  (draw-text "A-TEXT" "KM" (+ ox 8200) (+ oy 13900) 400 "M")

  ;; Kontainer 40 ft: X=7000..9400, Y=0..12000
  (draw-rect "A-WALL-CONT" (+ ox 7000) oy (+ ox 9400) (+ oy 12000))
  (draw-line "A-WALL-CONT" (+ ox 7000) oy (+ ox 9400) (+ oy 12000))
  (draw-line "A-WALL-CONT" (+ ox 7000) (+ oy 12000) (+ ox 9400) oy)
  (draw-text "A-TEXT" "KONTAINER 40 ft" (+ ox 8200) (+ oy 6300) 245 "M")
  (draw-text "A-DIM"  "(Lt.1 & Lt.2)" (+ ox 8200) (+ oy 5750) 165 "M")

  ;; ---- PLOT UNP 100 EKSISTING (@ 800 mm c/c, panjang L = 1000 mm!) ----
  ;; Seg 1 (Atas): X = 0, 800, 1600, 2400, 3200, 4000, 4800, 5600, 6400, 7100
  (foreach x '(0 800 1600 2400 3200 4000 4800 5600 6400 7100)
    (draw-line "A-UNP-EXST" (+ ox x) (+ oy 15600) (+ ox x) (+ oy 16600))
    (draw-rect "A-RAIL-POST" (+ ox x -45) (+ oy 16555) (+ ox x 45) (+ oy 16645))
  )
  ;; Seg 2 (Kiri): Y = 16600, 15800, 15000, 14200, 13400, 12600, 12000
  (foreach y '(15800 15000 14200 13400 12600 12000)
    (draw-line "A-UNP-EXST" ox (+ oy y) (+ ox 1000) (+ oy y))
    (draw-rect "A-RAIL-POST" (+ ox -45) (+ oy y -45) (+ ox 45) (+ oy y 45))
  )
  ;; Seg 3 (Bawah): X = 800, 1600, 2400, 3200, 4000, 4800, 5600, 6000
  (foreach x '(800 1600 2400 3200 4000 4800 5600 6000)
    (draw-line "A-UNP-EXST" (+ ox x) (+ oy 12000) (+ ox x) (+ oy 13000))
    (draw-rect "A-RAIL-POST" (+ ox x -45) (+ oy 11955) (+ ox x 45) (+ oy 12045))
  )
  ;; Seg 4 (Sisi luar S4 - EXACT 15 x 800 = 12000 mm!): Y = 11200 .. 0
  (foreach y '(11200 10400 9600 8800 8000 7200 6400 5600 4800 4000 3200 2400 1600 800 0)
    (draw-line "A-UNP-EXST" (+ ox 6000) (+ oy y) (+ ox 7000) (+ oy y))
    (draw-rect "A-RAIL-POST" (+ ox 5955) (+ oy y -45) (+ ox 6045) (+ oy y 45))
  )
  ;; Seg 5 (Ujung S4, L = 1000 mm ikut UNP 100)
  (draw-rect "A-RAIL-POST" (+ ox 6955) (- oy 45) (+ ox 7045) (+ oy 45))

  ;; Jalur Railing R2 + Balok Tepi UNP 100 (Orange tebal di ujung kantilever)
  (draw-pline-w "A-RAIL-MAIN"
    (list
      (list (+ ox 7100) (+ oy 16600))
      (list ox (+ oy 16600))
      (list ox (+ oy 12000))
      (list (+ ox 6000) (+ oy 12000))
      (list (+ ox 6000) oy)
      (list (+ ox 7000) oy)
    )
    95.0 nil
  )
  ;; Opsional tutup kanan KM (dashed, 1000 mm)
  (draw-line "A-RAIL-OPT" (+ ox 7100) (+ oy 16600) (+ ox 7100) (+ oy 15600))
  (draw-text "A-RAIL-OPT" "OPT +1000" (+ ox 7350) (+ oy 16100) 155 "ML")

  ;; ---- PLOT 12 KOLOM PENYANGGA BARU (K1 - K12) ----
  ;; Seg 1 (Atas): K1(0), K2(2400), K3(4800), K4(7100)
  (draw-col-mark ox           (+ oy 16600) "K1" (- ox 430)    (+ oy 17150))
  (draw-col-mark (+ ox 2400)  (+ oy 16600) "K2" (+ ox 2400)   (+ oy 17150))
  (draw-col-mark (+ ox 4800)  (+ oy 16600) "K3" (+ ox 4800)   (+ oy 17150))
  (draw-col-mark (+ ox 7100)  (+ oy 16600) "K4" (+ ox 7350)   (+ oy 17150))
  ;; Seg 2 (Kiri): K5(0,14200), K6(0,12000)
  (draw-col-mark ox           (+ oy 14200) "K5" (- ox 500)    (+ oy 14200))
  (draw-col-mark ox           (+ oy 12000) "K6" (- ox 480)    (+ oy 11520))
  ;; Seg 3 (Bawah): K7(3200,12000), K8(6000,12000)
  (draw-col-mark (+ ox 3200)  (+ oy 12000) "K7" (+ ox 3200)   (+ oy 11420))
  (draw-col-mark (+ ox 6000)  (+ oy 12000) "K8" (+ ox 5450)   (+ oy 11520))
  ;; Seg 4 (Sisi luar S4): K9(8800), K10(5600), K11(2400), K12(0)
  (draw-col-mark (+ ox 6000)  (+ oy 8800)  "K9"  (+ ox 5450)  (+ oy 8800))
  (draw-col-mark (+ ox 6000)  (+ oy 5600)  "K10" (+ ox 5350)  (+ oy 5600))
  (draw-col-mark (+ ox 6000)  (+ oy 2400)  "K11" (+ ox 5350)  (+ oy 2400))
  (draw-col-mark (+ ox 6000)  oy           "K12" (+ ox 5400)  (- oy 500))

  ;; Dimensi Bentang Kolom Luar (mm)
  ;; Atas (Seg 1)
  (draw-dim-h "A-DIM" ox          (+ ox 2400) (+ oy 17400) (+ oy 17900) "2400" 165)
  (draw-dim-h "A-DIM" (+ ox 2400) (+ ox 4800) (+ oy 17400) (+ oy 17900) "2400" 165)
  (draw-dim-h "A-DIM" (+ ox 4800) (+ ox 7100) (+ oy 17400) (+ oy 17900) "2300" 165)
  (draw-dim-h "A-DIM" ox          (+ ox 7100) (+ oy 18050) (+ oy 18600) "7100 (9 BAY @800*)" 170)
  ;; Kiri (Seg 2)
  (draw-dim-v "A-DIM" (+ oy 14200) (+ oy 16600) (- ox 650) (- ox 1200) "2400" 165 "L")
  (draw-dim-v "A-DIM" (+ oy 12000) (+ oy 14200) (- ox 650) (- ox 1200) "2200" 165 "L")
  ;; Bawah (Seg 3)
  (draw-dim-h "A-DIM" ox          (+ ox 3200) (+ oy 11100) (+ oy 10550) "3200" 165)
  (draw-dim-h "A-DIM" (+ ox 3200) (+ ox 6000) (+ oy 11100) (+ oy 10550) "2800" 165)
  ;; Sisi Luar S4 (Seg 4)
  (draw-dim-v "A-DIM" (+ oy 8800) (+ oy 12000) (+ ox 5000) (+ ox 4450) "3200" 165 "L")
  (draw-dim-v "A-DIM" (+ oy 5600) (+ oy 8800)  (+ ox 5000) (+ ox 4450) "3200" 165 "L")
  (draw-dim-v "A-DIM" (+ oy 2400) (+ oy 5600)  (+ ox 5000) (+ ox 4450) "3200" 165 "L")
  (draw-dim-v "A-DIM" oy          (+ oy 2400)  (+ ox 5000) (+ ox 4450) "2400" 165 "L")
  ;; Ujung S4 & Lebar Kontainer
  (draw-dim-h "A-DIM" (+ ox 6000) (+ ox 7000) (- oy 250) (- oy 1100) "1000" 160)
  (draw-dim-h "A-DIM" (+ ox 7000) (+ ox 9400) (- oy 250) (- oy 1100) "2400" 160)
  ;; Kanan Total 40 ft
  (draw-dim-v "A-DIM" oy          (+ oy 12000) (+ ox 9500) (+ ox 10100) "12000" 165 "R")
  (draw-dim-v "A-DIM" (+ oy 12000) (+ oy 15600) (+ ox 9500) (+ ox 10100) "3600" 165 "R")
  (draw-dim-v "A-DIM" (+ oy 15600) (+ oy 16600) (+ ox 7250) (+ ox 10100) "1000" 165 "R")

  ;; Penanda label UNP 100 @800 di sisi 40 ft (bebas dari angka dimensi 3200)
  (draw-text "A-UNP-EXST" "UNP 100 @800" (+ ox 4000) (+ oy 4800) 140 "MR")
  (draw-line "A-UNP-EXST" (+ ox 4100) (+ oy 4800) (+ ox 6450) (+ oy 4800))

  ;; Legend Denah
  (draw-rect "A-TABLE" 1450 1500 14450 3650)
  (draw-text "A-TEXT" "KETERANGAN DENAH (PER LANTAI):" 1700 3280 175 "L")
  (draw-line "A-UNP-EXST" 1700 2800 2750 2800)
  (draw-text "A-TEXT" "UNP 100 eksisting @800 (L=1000 mm)" 2950 2800 148 "ML")
  (draw-pline-w "A-RAIL-MAIN" (list (list 1700 2320) (list 2750 2320)) 80.0 nil)
  (draw-text "A-TEXT" "Balok tepi + Railing R2 (40 tiang/lt)" 2950 2320 148 "ML")
  (draw-solid-box "A-COL-NEW" 1700 1720 1980 2000)
  (draw-text "A-COL-NEW" "Kolom Penyangga BARU K1-K12 (12 ttk)" 2150 1860 150 "ML")
  (draw-rect "A-RAIL-POST" 9300 2710 9440 2850)
  (draw-text "A-TEXT" "Tiang Hollow 60x40 (atas UNP)" 9620 2800 142 "ML")
  (draw-line "A-RAIL-OPT" 9200 2320 9600 2320)
  (draw-text "A-TEXT" "Opsi tutup kanan KM (+1000)" 9720 2320 142 "ML")

  ;; ==========================================================================
  ;; 2. POTONGAN STRUKTUR B-B: KANTILEVER UNP 100 + KOLOM PENYANGGA 2 LANTAI
  ;;    SKALA 1:50 (sc = 1.5 visual? Let's check: H total = 5600 mm * 1.45 = 8120! Fits 16800..24920!)
  ;; ==========================================================================
  (draw-text "A-TEXT" "2. POTONGAN B-B: KOLOM PENYANGGA & UNP 100" 15300 26250 250 "L")
  (draw-text "A-DIM"  "SKALA VISUAL 1:70 (NOTED)  |  BEBAN UNP + RAILING DISALURKAN KE PONDASI" 15300 25820 150 "L")

  (setq ox 20600.0 oy 17500.0 sc 1.40) ;; 1000 mm = 1400 units! Total 5600 = 7840 (17500..25340)

  ;; Garis tanah EL. ±0.000
  (draw-line "A-CONC" (- ox 3600) oy (+ ox 2600) oy)
  (draw-text "A-DIM" "EL. %%p0.000 (TANAH)" (- ox 3500) (+ oy 180) 135 "L")

  ;; Kolom Baja Eksisting di bawah Kontainer (sisi kiri X = -2400..0)
  (draw-rect "A-WALL-CONT" (- ox (* 2400 sc)) oy (- ox (* 2250 sc)) (+ oy (* 2000 sc)))
  (draw-rect "A-WALL-CONT" (- ox (* 150 sc))  oy ox (+ oy (* 2000 sc)))
  ;; Balok lantai Lt.1 eksisting (di bawah kontainer)
  (draw-rect "A-WALL-CONT" (- ox (* 2400 sc)) (+ oy (* 1850 sc)) ox (+ oy (* 2000 sc)))

  ;; Kontainer Lt. 1 (Y = 2000..4600, X = -2400..0)
  (draw-rect "A-WALL-CONT" (- ox (* 2400 sc)) (+ oy (* 2000 sc)) ox (+ oy (* 4600 sc)))
  (draw-text "A-WALL-CONT" "KONTAINER LT.1" (- ox (* 1200 sc)) (+ oy (* 3300 sc)) 170 "M")
  ;; Kontainer Lt. 2 (Y = 4600..7200? Keep clean top stub Y=4600..5700)
  (draw-line "A-WALL-CONT" (- ox (* 2400 sc)) (+ oy (* 4600 sc)) (- ox (* 2400 sc)) (+ oy (* 5600 sc)))
  (draw-line "A-WALL-CONT" ox (+ oy (* 4600 sc)) ox (+ oy (* 5600 sc)))
  (draw-line "A-GRID-SEC" (- ox (* 2500 sc)) (+ oy (* 5600 sc)) (+ ox 150) (+ oy (* 5600 sc)))
  (draw-text "A-WALL-CONT" "KONTAINER LT.2" (- ox (* 1200 sc)) (+ oy (* 5150 sc)) 170 "M")

  ;; Kantilever UNP 100 Eksisting (X = 0 .. +1000 mm) di Lt.1 (+2000) & Lt.2 (+4600)
  (draw-rect "A-UNP-EXST" ox (+ oy (* 1900 sc)) (+ ox (* 1000 sc)) (+ oy (* 2000 sc)))
  (draw-rect "A-UNP-EXST" ox (+ oy (* 4500 sc)) (+ ox (* 1000 sc)) (+ oy (* 4600 sc)))
  ;; Balok Tepi / Rim Beam UNP 100 di ujung X = 1000 (simbol potongan U/kotak)
  (draw-rect "A-RAIL-MAIN" (+ ox (* 930 sc)) (+ oy (* 1900 sc)) (+ ox (* 1030 sc)) (+ oy (* 2000 sc)))
  (draw-rect "A-RAIL-MAIN" (+ ox (* 930 sc)) (+ oy (* 4500 sc)) (+ ox (* 1030 sc)) (+ oy (* 4600 sc)))

  ;; ---- KOLOM PENYANGGA BARU (Hollow 100x100x4 / WF 100x100) di X = 1000 ----
  (draw-rect "A-COL-NEW" (+ ox (* 950 sc)) (- oy (* 50 sc)) (+ ox (* 1050 sc)) (+ oy (* 4600 sc)))
  (draw-solid-box "A-COL-NEW" (+ ox (* 975 sc)) oy (+ ox (* 1025 sc)) (+ oy (* 4500 sc)))
  ;; Knee Brace / Pengaku Diagonal ke arah kontainer (Lt.1 & Lt.2)
  (draw-line "A-COL-NEW" (+ ox (* 950 sc)) (+ oy (* 1450 sc)) (+ ox (* 550 sc)) (+ oy (* 1900 sc)))
  (draw-line "A-COL-NEW" (+ ox (* 950 sc)) (+ oy (* 4050 sc)) (+ ox (* 550 sc)) (+ oy (* 4500 sc)))

  ;; Umpak / Pedestal Beton 600x600x800 mm + Base Plate 200x200x10
  (draw-rect "A-CONC" (+ ox (* 700 sc)) (- oy (* 800 sc)) (+ ox (* 1300 sc)) oy)
  (draw-line "A-CONC" (+ ox (* 760 sc)) (- oy (* 800 sc)) (+ ox (* 1240 sc)) oy)
  (draw-rect "A-RAIL-MAIN" (+ ox (* 880 sc)) oy (+ ox (* 1120 sc)) (+ oy (* 20 sc)))

  ;; Railing R2 (H = 1000 mm) di atas ujung kantilever X = 1000 pada Lt.1 & Lt.2
  (draw-rect "A-RAIL-MAIN" (+ ox (* 970 sc)) (+ oy (* 2000 sc)) (+ ox (* 1030 sc)) (+ oy (* 3000 sc)))
  (draw-rect "A-RAIL-MAIN" (+ ox (* 970 sc)) (+ oy (* 4600 sc)) (+ ox (* 1030 sc)) (+ oy (* 5600 sc)))

  ;; Dimensi Elevasi & Kantilever
  (draw-dim-h "A-DIM" ox (+ ox (* 1000 sc)) (+ oy (* 1880 sc)) (+ oy (* 1200 sc)) "L = 1000" 140)
  (draw-dim-v "A-DIM" oy (+ oy (* 2000 sc)) (+ ox (* 1150 sc)) (+ ox (* 1650 sc)) "2000" 135 "R")
  (draw-dim-v "A-DIM" (+ oy (* 2000 sc)) (+ oy (* 4600 sc)) (+ ox (* 1150 sc)) (+ ox (* 1650 sc)) "2600" 135 "R")
  (draw-dim-v "A-DIM" (+ oy (* 4600 sc)) (+ oy (* 5600 sc)) (+ ox (* 1150 sc)) (+ ox (* 1650 sc)) "1000" 130 "R")

  ;; Leader callouts Potongan B-B (jauh dari teks dimensi vertikal!)
  (draw-leader "A-DIM" (+ ox (* 1030 sc)) (+ oy (* 5100 sc)) (+ ox 3200) (+ oy (* 5100 sc)) (+ ox 3750) "RAILING R2 (H=1000)" 122 "L")
  (draw-leader "A-DIM" (+ ox (* 500 sc))  (+ oy (* 4500 sc)) (+ ox 3200) (+ oy (* 4200 sc)) (+ ox 3750) "UNP 100 EKSISTING" 122 "L")
  (draw-leader "A-DIM" (+ ox (* 1050 sc)) (+ oy (* 3300 sc)) (+ ox 3200) (+ oy (* 3300 sc)) (+ ox 3750) "KOLOM PENYANGGA BARU" 122 "L")
  (draw-text   "A-COL-NEW" "Hollow 100x100x4 / WF 100" (+ ox 3800) (+ oy (* 3050 sc)) 115 "L")
  (draw-leader "A-DIM" (+ ox (* 750 sc))  (+ oy (* 1675 sc)) (+ ox 3200) (+ oy (* 1675 sc)) (+ ox 3750) "KNEE BRACE L50x50" 122 "L")
  (draw-leader "A-DIM" (+ ox (* 1300 sc)) (- oy (* 400 sc))  (+ ox 3200) (- oy (* 400 sc))  (+ ox 3750) "UMPAK 600x600x800" 122 "L")

  ;; Label Elevation
  (draw-text "A-DIM" "LT.1 +2.000" (- ox 3500) (+ oy (* 2060 sc)) 125 "L")
  (draw-text "A-DIM" "LT.2 +4.600" (- ox 3500) (+ oy (* 4660 sc)) 125 "L")

  ;; ==========================================================================
  ;; 3. DETAIL C: SAMBUNGAN RAILING R2 + BALOK TEPI + UNP 100 + KOLOM (1:20 -> sd=5.0)
  ;; ==========================================================================
  (draw-text "A-TEXT" "3. DETAIL C: SAMBUNGAN KE UNP 100" 29450 26250 245 "L")
  (draw-text "A-DIM"  "SKALA 1:20  |  HOLLOW 60x40 / 40x20 + MESH 2028" 29450 25820 150 "L")

  (setq ox 32000.0 oy 19350.0 sd 4.5) ;; 1000 mm = 4500 units

  ;; Ujung UNP 100 Eksisting (horizontal masuk dari kiri)
  (draw-rect "A-UNP-EXST" (- ox 1200) (- oy (* 100 sd)) (+ ox (* 60 sd)) oy)
  (draw-line "A-UNP-EXST" (- ox 1200) (- oy (* 15 sd)) (+ ox (* 60 sd)) (- oy (* 15 sd)))
  (draw-line "A-UNP-EXST" (- ox 1200) (- oy (* 85 sd)) (+ ox (* 60 sd)) (- oy (* 85 sd)))
  ;; Balok Tepi UNP 100 (potongan U)
  (draw-rect "A-RAIL-MAIN" (+ ox (* 60 sd)) (- oy (* 100 sd)) (+ ox (* 115 sd)) oy)
  ;; Kepala Kolom Penyangga Baru di bawah (Hollow 100x100x4 / WF 100)
  (draw-rect "A-COL-NEW" (+ ox (* 20 sd)) (- oy (* 420 sd)) (+ ox (* 120 sd)) (- oy (* 100 sd)))
  (draw-line "A-COL-NEW" (+ ox (* 20 sd)) (- oy (* 240 sd)) (- ox (* 100 sd)) (- oy (* 100 sd))) ;; gusset
  (draw-text "A-COL-NEW" "KOLOM BARU" (+ ox (* 145 sd)) (- oy (* 290 sd)) 125 "ML")
  (draw-text "A-UNP-EXST" "UNP 100" (- ox 1100) (- oy (* 145 sd)) 125 "L")

  ;; Plat dudukan tiang 100x100x6 mm di atas UNP 100
  (draw-rect "A-COL-NEW" (- ox (* 15 sd)) oy (+ ox (* 85 sd)) (+ oy (* 12 sd)))
  ;; Tiang Hollow 60x40 (dalam 60 mm)
  (draw-rect "A-RAIL-MAIN" ox oy (+ ox (* 60 sd)) (+ oy (* 960 sd)))
  ;; Handrail Hollow 60x40 datar
  (draw-rect "A-RAIL-MAIN" ox (+ oy (* 960 sd)) (+ ox (* 60 sd)) (+ oy (* 1000 sd)))
  ;; Palang atas Hollow 40x20 sentris
  (draw-rect "A-RAIL-MAIN" (+ ox (* 10 sd)) (+ oy (* 840 sd)) (+ ox (* 50 sd)) (+ oy (* 860 sd)))
  ;; Mesh 2028
  (draw-solid-box "A-RAIL-MESH" (+ ox (* 27 sd)) (+ oy (* 140 sd)) (+ ox (* 33 sd)) (+ oy (* 840 sd)))
  ;; Palang bawah Hollow 60x40
  (draw-rect "A-RAIL-MAIN" ox (+ oy (* 100 sd)) (+ ox (* 60 sd)) (+ oy (* 140 sd)))

  ;; Dim stack kiri Detail C
  (draw-dim-v "A-DIM" oy (+ oy (* 100 sd)) (- ox 150) (- ox 800) "100" 135 "L")
  (draw-dim-v "A-DIM" (+ oy (* 100 sd)) (+ oy (* 140 sd)) (- ox 150) (- ox 800) "40" 125 "L")
  (draw-dim-v "A-DIM" (+ oy (* 140 sd)) (+ oy (* 840 sd)) (- ox 150) (- ox 800) "700" 135 "L")
  (draw-dim-v "A-DIM" (+ oy (* 840 sd)) (+ oy (* 860 sd)) (- ox 150) (- ox 800) "20" 120 "L")
  (draw-dim-v "A-DIM" (+ oy (* 860 sd)) (+ oy (* 960 sd)) (- ox 150) (- ox 800) "100" 135 "L")
  (draw-dim-v "A-DIM" (+ oy (* 960 sd)) (+ oy (* 1000 sd)) (- ox 150) (- ox 800) "40" 125 "L")
  (draw-dim-v "A-DIM" oy (+ oy (* 1000 sd)) (- ox 900) (- ox 1500) "1000" 155 "L")

  ;; Leader callouts kanan Detail C
  (draw-leader "A-DIM" (+ ox (* 60 sd)) (+ oy (* 980 sd)) (+ ox 760) (+ oy (* 980 sd)) (+ ox 1150) "HANDRAIL HOLLOW 60x40" 130 "L")
  (draw-leader "A-DIM" (+ ox (* 60 sd)) (+ oy (* 910 sd)) (+ ox 760) (+ oy (* 910 sd)) (+ ox 1150) "CELAH BERSIH 100 mm" 130 "L")
  (draw-leader "A-DIM" (+ ox (* 50 sd)) (+ oy (* 850 sd)) (+ ox 760) (+ oy (* 850 sd)) (+ ox 1150) "PALANG ATAS 40x20" 130 "L")
  (draw-leader "A-DIM" (+ ox (* 33 sd)) (+ oy (* 500 sd)) (+ ox 760) (+ oy (* 500 sd)) (+ ox 1150) "EXPANDED METAL 2028" 130 "L")
  (draw-leader "A-DIM" (+ ox (* 60 sd)) (+ oy (* 300 sd)) (+ ox 760) (+ oy (* 300 sd)) (+ ox 1150) "TIANG 60x40 @800 mm" 130 "L")
  (draw-leader "A-DIM" (+ ox (* 60 sd)) (+ oy (* 120 sd)) (+ ox 760) (+ oy (* 120 sd)) (+ ox 1150) "PALANG BAWAH 60x40" 130 "L")
  (draw-leader "A-DIM" (+ ox (* 115 sd)) (- oy (* 50 sd)) (+ ox 760) (- oy (* 50 sd)) (+ ox 1150) "BALOK TEPI UNP 100" 130 "L")

  ;; ==========================================================================
  ;; 4. TABEL JADWAL SEGMEN, UNP 100 & KOLOM K1-K12 (X=15350..27400)
  ;; ==========================================================================
  (draw-text "A-TEXT" "4. JADWAL UNP 100 & KOLOM PENYANGGA" 15350 15000 220 "L")
  (setq ox 15350.0 oy 14550.0)
  (draw-rect "A-TABLE" ox (- oy 4500) (+ ox 12000) oy)
  (draw-line "A-TABLE" ox (- oy 580) (+ ox 12000) (- oy 580))
  ;; Cols: Seg(1100) | Pjg(1350) | UNP/Bay(1700) | Kolom(2550) | Bentang Kolom(3300) | Tot 2Lt(2000)
  (draw-line "A-TABLE" (+ ox 1100) oy (+ ox 1100) (- oy 4500))
  (draw-line "A-TABLE" (+ ox 2450) oy (+ ox 2450) (- oy 4500))
  (draw-line "A-TABLE" (+ ox 4150) oy (+ ox 4150) (- oy 4500))
  (draw-line "A-TABLE" (+ ox 6700) oy (+ ox 6700) (- oy 4500))
  (draw-line "A-TABLE" (+ ox 10000) oy (+ ox 10000) (- oy 4500))
  ;; Rows
  (draw-line "A-TABLE" ox (- oy 1230) (+ ox 12000) (- oy 1230))
  (draw-line "A-TABLE" ox (- oy 1880) (+ ox 12000) (- oy 1880))
  (draw-line "A-TABLE" ox (- oy 2530) (+ ox 12000) (- oy 2530))
  (draw-line "A-TABLE" ox (- oy 3180) (+ ox 12000) (- oy 3180))
  (draw-line "A-TABLE" ox (- oy 3830) (+ ox 12000) (- oy 3830))

  (draw-text "A-DIM" "SEG"         (+ ox 550)   (- oy 290) 138 "M")
  (draw-text "A-DIM" "PJG/LT"      (+ ox 1775)  (- oy 290) 138 "M")
  (draw-text "A-DIM" "BAY @800"    (+ ox 3300)  (- oy 290) 132 "M")
  (draw-text "A-DIM" "KOLOM BARU"  (+ ox 5425)  (- oy 290) 132 "M")
  (draw-text "A-DIM" "BENTANG (mm)" (+ ox 8350) (- oy 290) 132 "M")
  (draw-text "A-DIM" "TOT 2 LT"    (+ ox 11000) (- oy 290) 138 "M")

  (draw-text "A-TEXT" "1 (Atas)"  (+ ox 550) (- oy 905)  130 "M")
  (draw-text "A-TEXT" "7,10 m"    (+ ox 1775) (- oy 905) 130 "M")
  (draw-text "A-TEXT" "9 bay*"    (+ ox 3300) (- oy 905) 130 "M")
  (draw-text "A-COL-NEW" "K1,K2,K3,K4" (+ ox 5425) (- oy 905) 128 "M")
  (draw-text "A-TEXT" "2400 / 2400 / 2300" (+ ox 8350) (- oy 905) 122 "M")
  (draw-text "A-TEXT" "14,20 m"   (+ ox 11000) (- oy 905) 130 "M")

  (draw-text "A-TEXT" "2 (Kiri)"  (+ ox 550) (- oy 1555)  130 "M")
  (draw-text "A-TEXT" "4,60 m"    (+ ox 1775) (- oy 1555) 130 "M")
  (draw-text "A-TEXT" "6 bay*"    (+ ox 3300) (- oy 1555) 130 "M")
  (draw-text "A-COL-NEW" "K5, K6 (+K1)" (+ ox 5425) (- oy 1555) 125 "M")
  (draw-text "A-TEXT" "2400 / 2200" (+ ox 8350) (- oy 1555) 125 "M")
  (draw-text "A-TEXT" "9,20 m"    (+ ox 11000) (- oy 1555) 130 "M")

  (draw-text "A-TEXT" "3 (Bawah)" (+ ox 550) (- oy 2205)  130 "M")
  (draw-text "A-TEXT" "6,00 m"    (+ ox 1775) (- oy 2205) 130 "M")
  (draw-text "A-TEXT" "8 bay*"    (+ ox 3300) (- oy 2205) 130 "M")
  (draw-text "A-COL-NEW" "K7, K8 (+K6)" (+ ox 5425) (- oy 2205) 125 "M")
  (draw-text "A-TEXT" "3200 / 2800" (+ ox 8350) (- oy 2205) 125 "M")
  (draw-text "A-TEXT" "12,00 m"   (+ ox 11000) (- oy 2205) 130 "M")

  (draw-text "A-TEXT" "4 (S4)"    (+ ox 550) (- oy 2855)  130 "M")
  (draw-text "A-TEXT" "12,00 m"   (+ ox 1775) (- oy 2855) 130 "M")
  (draw-text "A-TEXT" "15 @800"   (+ ox 3300) (- oy 2855) 130 "M")
  (draw-text "A-COL-NEW" "K9,K10,K11,K12" (+ ox 5425) (- oy 2855) 120 "M")
  (draw-text "A-TEXT" "3200/3200/3200/2400" (+ ox 8350) (- oy 2855) 115 "M")
  (draw-text "A-TEXT" "24,00 m"   (+ ox 11000) (- oy 2855) 130 "M")

  (draw-text "A-TEXT" "5 (Ujung)" (+ ox 550) (- oy 3505)  130 "M")
  (draw-text "A-TEXT" "1,00 m"    (+ ox 1775) (- oy 3505) 130 "M")
  (draw-text "A-TEXT" "1 @1000"   (+ ox 3300) (- oy 3505) 130 "M")
  (draw-text "A-TEXT" "(Ikut K12)" (+ ox 5425) (- oy 3505) 125 "M")
  (draw-text "A-TEXT" "Kantilever 1000" (+ ox 8350) (- oy 3505) 122 "M")
  (draw-text "A-TEXT" "2,00 m"    (+ ox 11000) (- oy 3505) 130 "M")

  (draw-text "A-DIM" "TOTAL"      (+ ox 550) (- oy 4165)  135 "M")
  (draw-text "A-DIM" "30,70 m"    (+ ox 1775) (- oy 4165) 132 "M")
  (draw-text "A-DIM" "39 bay/lt"  (+ ox 3300) (- oy 4165) 128 "M")
  (draw-text "A-COL-NEW" "12 KOLOM" (+ ox 5425) (- oy 4165) 132 "M")
  (draw-text "A-DIM" "40 tiang/lt (80/2lt)" (+ ox 8350) (- oy 4165) 118 "M")
  (draw-text "A-DIM" "61,40 m"    (+ ox 11000) (- oy 4165) 138 "M")

  (draw-text "A-DIM" "*Seg 1-3 ujung bay penyesuaian (<800); Seg 4 pas 15x800=12000 mm." ox (- oy 4900) 118 "L")
  (draw-text "A-DIM" " Parkir mobil di bawah Seg 4 lega (bentang bersih 3200 mm!)." ox (- oy 5200) 118 "L")

  ;; ==========================================================================
  ;; 5. TABEL ESTIMASI MATERIAL / BOQ TOTAL R2 (RAILING + KOLOM BARU)
  ;; ==========================================================================
  (draw-text "A-TEXT" "5. ESTIMASI MATERIAL / BOQ (R2 + KOLOM)" 27950 15000 220 "L")
  (setq ox 27950.0 oy 14550.0)
  (draw-rect "A-TABLE" ox (- oy 4500) (+ ox 12550) oy)
  (draw-line "A-TABLE" ox (- oy 580) (+ ox 12550) (- oy 580))
  ;; Cols: Item(4200) | Spesifikasi(4750) | Qty(3600)
  (draw-line "A-TABLE" (+ ox 4200) oy (+ ox 4200) (- oy 4500))
  (draw-line "A-TABLE" (+ ox 8950) oy (+ ox 8950) (- oy 4500))
  (draw-line "A-TABLE" ox (- oy 1135) (+ ox 12550) (- oy 1135))
  (draw-line "A-TABLE" ox (- oy 1690) (+ ox 12550) (- oy 1690))
  (draw-line "A-TABLE" ox (- oy 2245) (+ ox 12550) (- oy 2245))
  (draw-line "A-TABLE" ox (- oy 2800) (+ ox 12550) (- oy 2800))
  (draw-line "A-TABLE" ox (- oy 3355) (+ ox 12550) (- oy 3355))
  (draw-line "A-TABLE" ox (- oy 3910) (+ ox 12550) (- oy 3910))

  (draw-text "A-DIM" "ITEM MATERIAL" (+ ox 2100) (- oy 290) 138 "M")
  (draw-text "A-DIM" "SPESIFIKASI"   (+ ox 6575) (- oy 290) 138 "M")
  (draw-text "A-DIM" "QTY TOTAL"     (+ ox 10750) (- oy 290) 138 "M")

  (draw-text "A-TEXT" "Hollow 60x40 (Railing)" (+ ox 120) (- oy 858) 126 "ML")
  (draw-text "A-TEXT" "6m (handrail+80 tiang+bwh)" (+ ox 4320) (- oy 858) 118 "ML")
  (draw-text "A-TEXT" "198 m (37 btg)" (+ ox 10750) (- oy 858) 128 "M")

  (draw-text "A-TEXT" "Hollow 40x20 (Palang)" (+ ox 120) (- oy 1412) 126 "ML")
  (draw-text "A-TEXT" "6m (palang atas, 2 lt)" (+ ox 4320) (- oy 1412) 118 "ML")
  (draw-text "A-TEXT" "59,3 m (11 btg)" (+ ox 10750) (- oy 1412) 128 "M")

  (draw-text "A-TEXT" "Expanded Metal 2028" (+ ox 120) (- oy 1968) 126 "ML")
  (draw-text "A-TEXT" "1,2x2,4 m (78 pnl ~760x700)" (+ ox 4320) (- oy 1968) 115 "ML")
  (draw-text "A-TEXT" "26-28 lbr (3/lbr)" (+ ox 10750) (- oy 1968) 125 "M")

  (draw-text "A-COL-NEW" "Kolom K1-K12 (BARU)" (+ ox 120) (- oy 2522) 126 "ML")
  (draw-text "A-TEXT" "Hollow 100x100x4 / WF100 (4,6m)" (+ ox 4320) (- oy 2522) 112 "ML")
  (draw-text "A-COL-NEW" "12 btg @6m" (+ ox 10750) (- oy 2522) 128 "M")

  (draw-text "A-TEXT" "Balok Tepi / Rim Beam" (+ ox 120) (- oy 3078) 126 "ML")
  (draw-text "A-TEXT" "UNP 100 / Hol 100x50 (2 lt)" (+ ox 4320) (- oy 3078) 116 "ML")
  (draw-text "A-TEXT" "61,4 m (11-12 btg)" (+ ox 10750) (- oy 3078) 125 "M")

  (draw-text "A-TEXT" "Base Plate & Angkur" (+ ox 120) (- oy 3632) 126 "ML")
  (draw-text "A-TEXT" "200x200x10 + 4x M16 / kolom" (+ ox 4320) (- oy 3632) 116 "ML")
  (draw-text "A-TEXT" "12 set (48 M16)" (+ ox 10750) (- oy 3632) 125 "M")

  (draw-text "A-TEXT" "Umpak Beton + Brace" (+ ox 120) (- oy 4205) 126 "ML")
  (draw-text "A-TEXT" "600x600x800 + L50x50 brace" (+ ox 4320) (- oy 4205) 116 "ML")
  (draw-text "A-TEXT" "12 ttk + 24 set" (+ ox 10750) (- oy 4205) 125 "M")

  (draw-text "A-DIM" "Plat dudukan tiang 100x100x6 (80 pcs) las/baut ke rim beam UNP 100." ox (- oy 4900) 115 "L")
  (draw-text "A-DIM" "Sisa 1,4 m dari 12 btg kolom dipakai untuk knee brace / pengaku." ox (- oy 5200) 115 "L")

  ;; ==========================================================================
  ;; 6. CATATAN TEKNIS & KOP GAMBAR (X=14900..40900, Y=1100..8100)
  ;; ==========================================================================
  (draw-text "A-TEXT" "6. CATATAN TEKNIS & KESELAMATAN STRUKTUR" 15350 7400 210 "L")
  (draw-text "A-TEXT" "1. Sesuai foto lokasi: selasar berdiri di atas kantilever UNP 100 eksisting @800 mm (L=1000)." 15350 6750 142 "L")
  (draw-text "A-TEXT" "2. Tambahan 12 Kolom Penyangga K1-K12 menerus EL. %%p0.000 -> +2.000 -> +4.600 menahan beban." 15350 6250 142 "L")
  (draw-text "A-TEXT" "3. Balok tepi UNP 100 (rim beam) dipasang penuh di ujung kantilever agar beban rata ke kolom." 15350 5750 142 "L")
  (draw-text "A-TEXT" "4. Pasang knee brace diagonal (L50x50) di tiap kolom agar struktur kaku menahan goyangan." 15350 5250 142 "L")
  (draw-text "A-TEXT" "5. Tiang railing Hollow 60x40 dilas langsung di atas as UNP 100 @800 mm (39 bay / 40 tiang/lt)." 15350 4750 142 "L")
  (draw-text "A-TEXT" "6. Ukuran panel mesh 2028 (~760x700 mm) muat 3 panel/lbr 1,2x2,4 m (hemat: 26 lbr / 2 lt!)." 15350 4250 142 "L")
  (draw-text "A-TEXT" "7. Finishing: primer zinc chromate / epoxy + top coat Hitam Doff (selaras gedung Amaly)." 15350 3750 142 "L")
  (draw-text "A-DIM"  "8. Verifikasi titik pondasi K1-K12 terhadap saluran drainase, tanah & rangka baja bawah." 15350 3150 138 "L")
  (draw-text "A-DIM"  "   Cek ulang panjang aktual kontainer & jarak as UNP 100 eksisting sebelum potong pabrik." 15350 2650 138 "L")
  (draw-text "A-DIM"  "   Rekomendasi: verifikasi struktur kolom/pondasi akhir bersama insinyur sipil setempat." 15350 2150 138 "L")

  ;; Kop Gambar / Title Block
  (draw-rect "0-BORDER" 28600 1100 40900 8100)
  (draw-line "0-BORDER" 28600 6600 40900 6600)
  (draw-line "0-BORDER" 28600 4600 40900 4600)
  (draw-line "0-BORDER" 28600 2950 40900 2950)
  (draw-line "0-BORDER" 35200 1100 35200 4600)
  (draw-line "0-BORDER" 38200 1100 38200 2950)

  (draw-text "A-DIM"  "PROYEK" 29000 7600 145 "L")
  (draw-text "A-TEXT" "MODIFIKASI KONTAINER 20 ft + KM + 40 ft (2 LANTAI)" 29000 7000 200 "L")
  (draw-text "A-DIM"  "JUDUL GAMBAR" 29000 6150 145 "L")
  (draw-text "A-TEXT" "RAILING R2 + UNP 100 @800 + KOLOM K1-K12" 29000 5550 205 "L")
  (draw-text "A-TEXT" "POTONGAN B-B, DETAIL C & BOQ STRUKTUR" 29000 5000 195 "L")

  (draw-text "A-DIM"  "DIBUAT DENGAN" 29000 4150 135 "L")
  (draw-text "A-TEXT" "AutoCAD 2021 (GemCAD)" 29000 3550 180 "L")
  (draw-text "A-DIM"  "SKALA (PLOT A3)" 35500 4150 135 "L")
  (draw-text "A-TEXT" "1:100 / 1:20" 35500 3550 170 "L")

  (draw-text "A-DIM"  "TANGGAL" 29000 2500 135 "L")
  (draw-text "A-TEXT" "22 Des 2026" 29000 1800 185 "L")
  (draw-text "A-DIM"  "SATUAN" 35500 2500 135 "L")
  (draw-text "A-TEXT" "mm" 35500 1800 210 "L")
  (draw-text "A-DIM"  "NO. / REV" 38450 2500 135 "L")
  (draw-text "A-TEXT" "A-101 / R2" 38450 1800 185 "L")

  (command-s "_.ZOOM" "_E")
  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_RAILING_R2 selesai: UNP 100 @800 + 12 Kolom K1-K12 + Railing R2.\n")
)
