;; ============================================================================
;; PAKET GAMBAR KERJA 2D LENGKAP — SEMUA ITEM (FINAL V2)
;; Sheet A-201: Denah Lt.1, Denah Atap L V3 (45°) & Tampak Depan
;; Sheet A-202: Detail Railing R3 (Las Langsung), Kolom K1-K6, Kuda-kuda & Valley 45°
;; Sheet A-203: Detail Tangga 1 & 2, Pijakan 600x250, Tembok KM 4 Sisi & Rekap BOQ
;; Satuan: mm | Plot Referensi: ISO A3 @ 1:100 (Sheet 42000 x 29700)
;; File: build_paket_2d_lengkap.lsp
;; ============================================================================

(vl-load-com)

;; ---- Core entmake helpers (100% aman di accoreconsole & GUI) ----
(defun mk-layer (name color_int ltype lw_int / efflt)
  (setq efflt (if (tblsearch "LTYPE" ltype) ltype "Continuous"))
  (if (not (tblsearch "LAYER" name))
    (entmake (list
      '(0 . "LAYER") '(100 . "AcDbSymbolTableRecord") '(100 . "AcDbLayerTableRecord")
      (cons 2 name) '(70 . 0) (cons 62 color_int) (cons 6 efflt) (cons 370 lw_int)))
  )
)

(defun d-ln (lay x1 y1 x2 y2)
  (entmake (list '(0 . "LINE") (cons 8 lay)
    (cons 10 (list (float x1) (float y1) 0.0))
    (cons 11 (list (float x2) (float y2) 0.0))))
)

(defun d-rect (lay x1 y1 x2 y2)
  (entmake (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 lay)
    '(100 . "AcDbPolyline") '(90 . 4) '(70 . 1)
    (cons 10 (list (float x1) (float y1)))
    (cons 10 (list (float x2) (float y1)))
    (cons 10 (list (float x2) (float y2)))
    (cons 10 (list (float x1) (float y2)))))
)

(defun d-pl (lay pts closed / lst)
  (setq lst (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 lay)
    '(100 . "AcDbPolyline") (cons 90 (length pts)) (cons 70 (if closed 1 0))))
  (foreach p pts (setq lst (append lst (list (cons 10 (list (float (car p)) (float (cadr p))))))))
  (entmake lst)
)

(defun d-plw (lay pts w closed / lst)
  (setq lst (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 lay)
    '(100 . "AcDbPolyline") (cons 90 (length pts)) (cons 70 (if closed 1 0)) (cons 43 (float w))))
  (foreach p pts (setq lst (append lst (list (cons 10 (list (float (car p)) (float (cadr p))))))))
  (entmake lst)
)

(defun d-sol (lay x1 y1 x2 y2 / ym h)
  (setq ym (* 0.5 (+ y1 y2)) h (abs (- y2 y1)))
  (entmake (list '(0 . "LWPOLYLINE") '(100 . "AcDbEntity") (cons 8 lay)
    '(100 . "AcDbPolyline") '(90 . 2) '(70 . 0) (cons 43 (float h))
    (cons 10 (list (float x1) (float ym)))
    (cons 10 (list (float x2) (float ym)))))
)

(defun d-circ (lay cx cy r)
  (entmake (list '(0 . "CIRCLE") (cons 8 lay)
    (cons 10 (list (float cx) (float cy) 0.0)) (cons 40 (float r))))
)

(defun d-txt (lay txt x y h align / hj vj pt)
  (setq pt (list (float x) (float y) 0.0))
  (cond
    ((= align "C")  (setq hj 1 vj 0))
    ((= align "M")  (setq hj 1 vj 2))
    ((= align "R")  (setq hj 2 vj 0))
    ((= align "ML") (setq hj 0 vj 2))
    ((= align "MR") (setq hj 2 vj 2))
    (t              (setq hj 0 vj 0)))
  (if (and (= hj 0) (= vj 0))
    (entmake (list '(0 . "TEXT") (cons 8 lay) (cons 10 pt) (cons 40 (float h)) (cons 1 txt) '(7 . "STANDARD")))
    (entmake (list '(0 . "TEXT") (cons 8 lay) (cons 10 pt) (cons 11 pt) (cons 40 (float h))
                   (cons 1 txt) '(7 . "STANDARD") (cons 72 hj) (cons 73 vj))))
)

(defun d-dimh (x1 x2 yref ydim lbl th / tk xm)
  (setq tk (* th 0.48) xm (* 0.5 (+ x1 x2)))
  (d-ln "A-DIM" x1 yref x1 (if (> ydim yref) (+ ydim tk) (- ydim tk)))
  (d-ln "A-DIM" x2 yref x2 (if (> ydim yref) (+ ydim tk) (- ydim tk)))
  (d-ln "A-DIM" x1 ydim x2 ydim)
  (d-ln "A-DIM" (- x1 tk) (- ydim tk) (+ x1 tk) (+ ydim tk))
  (d-ln "A-DIM" (- x2 tk) (- ydim tk) (+ x2 tk) (+ ydim tk))
  (d-txt "A-TXT" lbl xm (+ ydim (* th 0.38)) th "C")
)

(defun d-dimv (y1 y2 xref xdim lbl th side / tk ym)
  (setq tk (* th 0.48) ym (* 0.5 (+ y1 y2)))
  (d-ln "A-DIM" xref y1 (if (> xdim xref) (+ xdim tk) (- xdim tk)) y1)
  (d-ln "A-DIM" xref y2 (if (> xdim xref) (+ xdim tk) (- xdim tk)) y2)
  (d-ln "A-DIM" xdim y1 xdim y2)
  (d-ln "A-DIM" (- xdim tk) (- y1 tk) (+ xdim tk) (+ y1 tk))
  (d-ln "A-DIM" (- xdim tk) (- y2 tk) (+ xdim tk) (+ y2 tk))
  (if (= side "L")
    (d-txt "A-TXT" lbl (- xdim (* th 0.46)) ym th "MR")
    (d-txt "A-TXT" lbl (+ xdim (* th 0.46)) ym th "ML"))
)

(defun d-ldr (x1 y1 x2 y2 x3 txt th align)
  (d-ln "A-DIM" x1 y1 x2 y2)
  (d-ln "A-DIM" x2 y2 x3 y2)
  (d-circ "A-DIM" x1 y1 (* th 0.16))
  (if (= align "L")
    (d-txt "A-TXT" txt (+ x3 (* th 0.25)) y2 th "ML")
    (d-txt "A-TXT" txt (- x3 (* th 0.25)) y2 th "MR"))
)

(defun setup-sheet (title subtitle sheet_no skala)
  (setvar "CMDECHO" 0) (setvar "OSMODE" 0) (setvar "FILEDIA" 0) (setvar "CMDDIA" 0)
  (setvar "INSUNITS" 4) (setvar "LTSCALE" 400.0)
  (if (not (tblsearch "LTYPE" "DASHED")) (command-s "-LINETYPE" "L" "DASHED" "acad.lin" ""))
  (if (not (tblsearch "LTYPE" "CENTER")) (command-s "-LINETYPE" "L" "CENTER" "acad.lin" ""))
  (mk-layer "0-BORDER"  7   "Continuous" 50)
  (mk-layer "A-WALL"    250 "Continuous" 35)
  (mk-layer "A-KM"      42  "Continuous" 40)
  (mk-layer "A-WALK"    96  "Continuous" 18)
  (mk-layer "A-UNP"     144 "Continuous" 25)
  (mk-layer "A-RAIL"    30  "Continuous" 45)
  (mk-layer "A-MESH"    251 "Continuous" 13)
  (mk-layer "A-COL"     1   "Continuous" 50)
  (mk-layer "A-STAIR"   5   "Continuous" 40)
  (mk-layer "A-TREAD"   4   "Continuous" 35)
  (mk-layer "A-ROOF"    162 "Continuous" 40)
  (mk-layer "A-PURLIN"  92  "Continuous" 22)
  (mk-layer "A-VALLEY"  1   "Continuous" 40)
  (mk-layer "A-CONC"    250 "Continuous" 25)
  (mk-layer "A-DIM"     144 "Continuous" 18)
  (mk-layer "A-TXT"     7   "Continuous" 25)
  (mk-layer "A-DASH"    252 "DASHED"     18)
  (mk-layer "A-TBL"     7   "Continuous" 25)
  ;; Clear previous entities when building fresh
  (d-rect "0-BORDER" 0 0 42000 29700)
  (d-rect "0-BORDER" 900 900 41100 28800)
  (d-rect "0-BORDER" 1100 1100 40900 28600)
  (d-txt "A-TXT" title 1500 27850 420 "L")
  (d-txt "A-DIM" subtitle 1500 27280 205 "L")
  (d-ln "0-BORDER" 1100 26950 40900 26950)
  ;; Standard Kop Gambar kanan-bawah
  (d-rect "0-BORDER" 28600 1100 40900 5200)
  (d-ln "0-BORDER" 28600 3900 40900 3900)
  (d-ln "0-BORDER" 28600 2500 40900 2500)
  (d-ln "0-BORDER" 34800 1100 34800 3900)
  (d-ln "0-BORDER" 38000 1100 38000 2500)
  (d-txt "A-DIM" "PROYEK: MESS KONTAINER 20ft + KM + 40ft (2 LT)" 28950 4600 155 "ML")
  (d-txt "A-TXT" title 28950 4200 145 "ML")
  (d-txt "A-DIM" "DIBUAT DENGAN" 28950 3550 120 "L")
  (d-txt "A-TXT" "AutoCAD (GemCAD)" 28950 3000 165 "L")
  (d-txt "A-DIM" "SKALA (PLOT A3)" 35100 3550 120 "L")
  (d-txt "A-TXT" skala 35100 3000 160 "L")
  (d-txt "A-DIM" "TANGGAL" 28950 2150 120 "L")
  (d-txt "A-TXT" "22 Des 2026" 28950 1550 160 "L")
  (d-txt "A-DIM" "SATUAN" 35100 2150 120 "L")
  (d-txt "A-TXT" "mm" 35100 1550 175 "L")
  (d-txt "A-DIM" "LEMBAR / REV" 38250 2150 115 "L")
  (d-txt "A-TXT" sheet_no 38250 1550 165 "L")
)

(defun clear-all ( / ss)
  (setq ss (ssget "X"))
  (if ss (command-s "_.ERASE" ss ""))
)

;; ============================================================================
;; SHEET A-201: DENAH LT.1, DENAH ATAP L V3 (45°) & TAMPAK DEPAN
;; ============================================================================
(defun c:SHEET_A201 ( / ox oy x y)
  (clear-all)
  (setup-sheet
    "DENAH LENGKAP LT.1, RENCANA ATAP L V3 & TAMPAK DEPAN"
    "SEMUA ITEM FINAL V2: 20ft + KM 4 SISI + 40ft + 6 KOLOM K1-K6 + TANGGA 1&2 + ATAP L 45%%d | mm"
    "A-201 / R0" "1:100 / 1:115")

  ;; Dividers
  (d-ln "0-BORDER" 14200 1100 14200 26950)
  (d-ln "0-BORDER" 27400 5200 27400 26950)
  (d-ln "0-BORDER" 14200 5200 40900 5200)

  ;; ---- 1. DENAH LT. 1 (EL +2.000) — SKALA 1:100 (ox=3100, oy=5200) ----
  (d-txt "A-TXT" "1. DENAH LT. 1 (+2.000) - RAILING, KOLOM & TANGGA" 1450 26300 205 "L")
  (d-txt "A-DIM" "SKALA 1:100 | UNP 100 @800 (L=1000) | 6 KOLOM K1-K6" 1450 25920 135 "L")
  (setq ox 3100.0 oy 5200.0)
  ;; Walkways
  (d-rect "A-WALK" ox (+ oy 15600) (+ ox 7100) (+ oy 16600))
  (d-rect "A-WALK" ox (+ oy 13000) (+ ox 1000) (+ oy 15600))
  (d-rect "A-WALK" ox (+ oy 12000) (+ ox 7000) (+ oy 13000))
  (d-rect "A-WALK" (+ ox 6000) oy (+ ox 7000) (+ oy 12000))
  ;; Kontainer & KM 4 sisi
  (d-rect "A-WALL" (+ ox 1000) (+ oy 13000) (+ ox 7000) (+ oy 15600))
  (d-txt "A-TXT" "20 ft" (+ ox 4000) (+ oy 14300) 290 "M")
  (d-rect "A-KM" (+ ox 7000) (+ oy 12000) (+ ox 9400) (+ oy 15600))
  (d-txt "A-KM" "KM" (+ ox 8200) (+ oy 13900) 310 "M")
  (d-txt "A-DIM" "4 sisi" (+ ox 8200) (+ oy 13350) 150 "M")
  (d-rect "A-WALL" (+ ox 7000) oy (+ ox 9400) (+ oy 12000))
  (d-txt "A-TXT" "40 ft" (+ ox 8200) (+ oy 6000) 270 "M")
  ;; Pintu KM Lt.1 menghadap pertemuan 20ft & 40ft
  (d-sol "A-COL" (+ ox 6940) (+ oy 12200) (+ ox 7060) (+ oy 12950))
  (d-txt "A-DIM" "P.KM" (+ ox 6600) (+ oy 12600) 125 "MR")

  ;; UNP 100 @800
  (foreach x '(0 800 1600 2400 3200 4000 4800 5600 6400 7100) (d-ln "A-UNP" (+ ox x) (+ oy 15600) (+ ox x) (+ oy 16600)))
  (foreach y '(15800 15000 14200 13400 12600 12000) (d-ln "A-UNP" ox (+ oy y) (+ ox 1000) (+ oy y)))
  (foreach x '(800 1600 2400 3200 4000 4800 5600 6000) (d-ln "A-UNP" (+ ox x) (+ oy 12000) (+ ox x) (+ oy 13000)))
  (foreach y '(11200 10400 9600 8800 8000 7200 6400 5600 4800 4000 3200 2400 1600 800 0) (d-ln "A-UNP" (+ ox 6000) (+ oy y) (+ ox 7000) (+ oy y)))

  ;; Railing R3 (bukaan Seg 1 X=3500..4500 utk T1, Seg 3 X=800..1750 utk T2)
  (d-plw "A-RAIL" (list (list ox (+ oy 16600)) (list (+ ox 3500) (+ oy 16600))) 90 nil)
  (d-plw "A-RAIL" (list (list (+ ox 4500) (+ oy 16600)) (list (+ ox 7100) (+ oy 16600))) 90 nil)
  (d-plw "A-RAIL" (list (list ox (+ oy 16600)) (list ox (+ oy 12000)) (list (+ ox 800) (+ oy 12000))) 90 nil)
  (d-plw "A-RAIL" (list (list (+ ox 1750) (+ oy 12000)) (list (+ ox 6000) (+ oy 12000)) (list (+ ox 6000) oy) (list (+ ox 7000) oy)) 90 nil)

  ;; Tangga 1 (belakang 20ft, dibalik mulai dari tembok KM X=7000 -> kiri X=4500 + Landing 3500..4500)
  (d-rect "A-STAIR" (+ ox 4500) (+ oy 16650) (+ ox 7000) (+ oy 17360))
  (d-rect "A-TREAD" (+ ox 3500) (+ oy 16650) (+ ox 4500) (+ oy 17360))
  (d-ln "A-STAIR" (+ ox 6700) (+ oy 17005) (+ ox 4800) (+ oy 17005))
  (d-txt "A-STAIR" "T1: <- NAIK DR KM" (+ ox 5750) (+ oy 17650) 135 "C")
  ;; Tangga 2 (depan 20ft, awal X=1750 -> kanan X=5000 + Landing Lt.2 X=5000..6000)
  (d-rect "A-TREAD" (+ ox 800)  (+ oy 11200) (+ ox 1750) (+ oy 12000))
  (d-rect "A-STAIR" (+ ox 1750) (+ oy 11200) (+ ox 5000) (+ oy 11910))
  (d-rect "A-TREAD" (+ ox 5000) (+ oy 11200) (+ ox 6000) (+ oy 12000))
  (d-ln "A-STAIR" (+ ox 2000) (+ oy 11555) (+ ox 4750) (+ oy 11555))
  (d-txt "A-STAIR" "T2: NAIK KE P.KM ->" (+ ox 3375) (+ oy 10900) 135 "C")

  ;; 6 Kolom Kritis K1-K6
  (foreach kp (list (list 0 16600 "K1" 260 16950) (list 7100 16600 "K2" 7520 16600)
                    (list 0 12000 "K3" 280 11650) (list 6000 12000 "K4" 6450 11680)
                    (list 6000 6400 "K5" 5480 6400) (list 6000 0 "K6" 5480 0))
    (d-sol "A-COL" (+ ox (car kp) -150) (+ oy (cadr kp) -150) (+ ox (car kp) 150) (+ oy (cadr kp) 150))
    (d-txt "A-COL" (caddr kp) (+ ox (nth 3 kp)) (+ oy (nth 4 kp)) 165 "M"))

  ;; Dimensi Denah Lt.1
  (d-dimh ox (+ ox 7100) (+ oy 17500) (+ oy 18500) "7100" 155)
  (d-dimv (+ oy 12000) (+ oy 16600) (- ox 400) (- ox 1050) "4600" 155 "L")
  (d-dimh ox (+ ox 6000) (+ oy 11100) (+ oy 9900) "6000" 155)
  (d-dimv (+ oy 6400) (+ oy 12000) (+ ox 5000) (+ ox 4300) "5600" 150 "L")
  (d-dimv oy (+ oy 6400) (+ ox 5000) (+ ox 4300) "6400" 150 "L")
  (d-dimh (+ ox 6000) (+ ox 7000) (- oy 100) (- oy 1050) "1000" 145)
  (d-dimh (+ ox 7000) (+ ox 9400) (- oy 100) (- oy 1050) "2400" 145)
  (d-dimv oy (+ oy 12000) (+ ox 9500) (+ ox 10000) "12000" 150 "R")
  (d-dimv (+ oy 12000) (+ oy 15600) (+ ox 9500) (+ ox 10000) "3600" 150 "R")
  (d-txt "A-DIM" "PARKIR MOBIL" (+ ox 2600) (+ oy 5200) 200 "M")
  (d-txt "A-DIM" "(BEBAS KOLOM)" (+ ox 2600) (+ oy 4700) 150 "M")

  ;; Legend Denah
  (d-rect "A-TBL" 1450 1550 13800 3250)
  (d-sol "A-COL" 1700 2650 1960 2910) (d-txt "A-COL" "6 Kolom Kritis K1-K6" 2120 2780 138 "ML")
  (d-ln "A-UNP" 1700 2180 2500 2180) (d-txt "A-TXT" "UNP 100 @800 (L=1000)" 2650 2180 135 "ML")
  (d-rect "A-KM" 7700 2650 8100 2900) (d-txt "A-TXT" "Tembok KM 4 sisi penuh" 8280 2780 135 "ML")
  (d-rect "A-STAIR" 7700 2060 8100 2300) (d-txt "A-TXT" "Tangga 1 (blkg) & 2 (dpn)" 8280 2180 135 "ML")

  ;; ---- 2. RENCANA ATAP L V3 (W=4400 SIMETRIS, 45° JURAI) ----
  (d-txt "A-TXT" "2. RENCANA ATAP L V3 (W=4400, 10%%d KE DALAM)" 14650 26300 195 "L")
  (d-txt "A-DIM" "7 vs 7 GORDING CNP 100 TEMU 1-KE-1 DI 45%%d" 14650 25920 135 "L")
  (setq ox 16150.0 oy 7600.0)
  ;; Footprint L-Roof W=4400 mm (Sayap A: X=5500..9900, Y=0..15900; Sayap B: X=0..9900, Y=11500..15900)
  (d-pl "A-ROOF" (list
    (list ox (+ oy 11500)) (list ox (+ oy 15900)) (list (+ ox 9900) (+ oy 15900))
    (list (+ ox 9900) oy) (list (+ ox 5500) oy) (list (+ ox 5500) (+ oy 11500))) t)
  ;; 7 Gording CNP 100 Sayap A & Sayap B (EXACT temu di diagonal 45°!)
  (foreach off '(0 733 1467 2200 2933 3667 4400)
    (d-ln "A-PURLIN" (+ ox 5500 off) oy (+ ox 5500 off) (+ oy 11500 off))
    (d-ln "A-PURLIN" ox (+ oy 11500 off) (+ ox 5500 off) (+ oy 11500 off)))
  ;; Balok Jurai Dalam 45° (Merah tebal) & Downspout Ø4"
  (d-plw "A-VALLEY" (list (list (+ ox 5500) (+ oy 11500)) (list (+ ox 9900) (+ oy 15900))) 140 nil)
  (d-circ "A-TREAD" (+ ox 5500) (+ oy 11500) 210)
  ;; Kontainer di bawah (dashed)
  (d-rect "A-DASH" (+ ox 1000) (+ oy 13000) (+ ox 7000) (+ oy 15600))
  (d-rect "A-DASH" (+ ox 7000) oy (+ ox 9400) (+ oy 15600))
  ;; Pita End-Lap SNI 250 mm (orange)
  (d-ln "A-RAIL" (+ ox 7700) oy (+ ox 7700) (+ oy 13700))
  (d-ln "A-RAIL" (+ ox 2200) (+ oy 13700) (+ ox 7700) (+ oy 13700))
  ;; Panah aliran air
  (d-txt "A-DIM" "<- 10%%d" (+ ox 7700) (+ oy 5200) 170 "M")
  (d-txt "A-DIM" "v 10%%d"  (+ ox 3000) (+ oy 13000) 170 "M")
  (d-txt "A-VALLEY" "JURAI 45%%d (400)" (+ ox 8100) (+ oy 12600) 138 "M")
  ;; Dimensi Atap L
  (d-dimh (+ ox 5500) (+ ox 9900) (- oy 100) (- oy 850) "W = 4400" 155)
  (d-dimv (+ oy 11500) (+ oy 15900) (- ox 120) (- ox 650) "W=4400" 140 "L")
  (d-dimh ox (+ ox 9900) (+ oy 16000) (+ oy 16850) "9900 (OVERHANG KIRI 1000)" 140)
  (d-dimv oy (+ oy 15900) (+ ox 10000) (+ ox 10450) "15900" 140 "R")
  (d-txt "A-DIM" "END-LAP SNI 250 mm + SEALANT" (+ ox 4950) (+ oy 10300) 130 "C")
  (d-txt "A-DIM" "DOWNSPOUT PVC %%c4\" DI K4" (+ ox 4950) (+ oy 9900) 130 "C")

  ;; ---- 3. TAMPAK DEPAN 20ft + KM + 40ft (Skala ~1:100) ----
  (d-txt "A-TXT" "3. TAMPAK DEPAN (ARAH 20 ft -> KM -> 40 ft)" 27850 26300 195 "L")
  (d-txt "A-DIM" "EL. %%p0.000 s/d +7.926 m (PUNCAK ATAP 10%%d)" 27850 25920 135 "L")
  (setq ox 29300.0 oy 11200.0) ;; 10000 mm wide -> 29300..39300; H=8726 -> 11200..19926!
  ;; Tanah
  (d-ln "A-CONC" (- ox 500) oy (+ ox 10500) oy)
  ;; Kontainer 20 ft (X=1000..7000) + KM (7000..9400)
  (d-rect "A-WALL" (+ ox 1000) (+ oy 2000) (+ ox 7000) (+ oy 4600))
  (d-rect "A-WALL" (+ ox 1000) (+ oy 4600) (+ ox 7000) (+ oy 7200))
  (d-rect "A-KM"   (+ ox 7000) oy           (+ ox 9400) (+ oy 7200))
  ;; Kolom bawah 20 ft + 6 kolom K
  (d-sol "A-WALL" (+ ox 1000) oy (+ ox 1200) (+ oy 2000))
  (d-sol "A-WALL" (+ ox 6850) oy (+ ox 7000) (+ oy 2000))
  (d-sol "A-COL"  (+ ox 0)    oy (+ ox 120)  (+ oy 4600))
  (d-sol "A-COL"  (+ ox 5940) oy (+ ox 6060) (+ oy 4600))
  ;; Balkon & Railing R3 Lt.1 & Lt.2
  (d-rect "A-RAIL" ox (+ oy 2000) (+ ox 6000) (+ oy 3000))
  (d-rect "A-RAIL" ox (+ oy 4600) (+ ox 6000) (+ oy 5600))
  ;; Tangga 2 depan 20 ft (X=1750..5000, EL 2000->4600)
  (d-pl "A-STAIR" (list (list (+ ox 1750) (+ oy 2000)) (list (+ ox 5000) (+ oy 4600))
                        (list (+ ox 5000) (+ oy 4400)) (list (+ ox 1750) (+ oy 1800))) t)
  ;; Atap L profil depan (bibir 7150 + fascia 220)
  (d-rect "A-ROOF" ox (+ oy 7030) (+ ox 9900) (+ oy 7350))
  (d-rect "A-ROOF" (+ ox 5500) (+ oy 7350) (+ ox 9900) (+ oy 7926))
  ;; Elevasi kiri
  (d-txt "A-DIM" "%%p0.000" (- ox 600) oy 135 "MR")
  (d-txt "A-DIM" "+2.000"   (- ox 600) (+ oy 2000) 135 "MR")
  (d-txt "A-DIM" "+4.600"   (- ox 600) (+ oy 4600) 135 "MR")
  (d-txt "A-DIM" "+7.150"   (- ox 600) (+ oy 7150) 135 "MR")
  (d-dimh (+ ox 1000) (+ ox 7000) oy (- oy 850) "20 ft (6000)" 145)
  (d-dimh (+ ox 7000) (+ ox 9400) oy (- oy 850) "KM 2400" 145)
  (d-txt "A-TXT" "T2 (DPN 20ft -> P.KM)" (+ ox 2650) (+ oy 4080) 135 "M")
  (d-txt "A-KM" "KM 4 SISI" (+ ox 8200) (+ oy 3500) 150 "M")

  ;; Ringkasan catatan singkat
  (d-txt "A-TXT" "RINGKASAN KOORDINASI:" 14650 4500 185 "L")
  (d-txt "A-TXT" "- 6 Kolom kritis K1-K6 menopang UNP 100 eksisting + Railing R3 (0 baseplate/anchor railing)." 14650 3800 140 "L")
  (d-txt "A-TXT" "- Tangga 1 (belakang 20 ft): awal dari tembok KM ke kiri. Tangga 2 (depan 20 ft): ke pintu KM." 14650 3250 140 "L")
  (d-txt "A-TXT" "- Atap L simetris V3 (W=4400 mm, 10%%d ke dalam, 7 vs 7 gording CNP 100 bertemu pas di jurai 45%%d)." 14650 2700 140 "L")
  (d-txt "A-DIM" "- Detail tiap item ada di Lembar A-202 (Railing, Kolom, Atap) & A-203 (Tangga, Pijakan, KM, BOQ)." 14650 2100 135 "L")
  (command-s "_.ZOOM" "_E")
)

;; ============================================================================
;; SHEET A-202: DETAIL RAILING R3, KOLOM K1-K6, KUDA-KUDA & VALLEY GUTTER 45°
;; ============================================================================
(defun c:SHEET_A202 ( / ox oy s mx my mw mh ix iy cx cy)
  (clear-all)
  (setup-sheet
    "DETAIL RAILING R3, KOLOM K1-K6, KUDA-KUDA & JURAI 45%%d"
    "PENAMPANG LAS LANGSUNG (NO BASEPLATE/ANCHOR), SAMBUNGAN CORNER CASTING & VALLEY SNI | mm"
    "A-202 / R0" "1:15 / 1:25 / 1:10")

  (d-ln "0-BORDER" 21000 5200 21000 26950)
  (d-ln "0-BORDER" 1100 15600 40900 15600)
  (d-ln "0-BORDER" 1100 5200 40900 5200)

  ;; ---- DETAIL 1: RAILING R3 LAS LANGSUNG KE RIM BEAM UNP 150 (SKALA 1:15 -> s=6.0) ----
  (d-txt "A-TXT" "1. DETAIL RAILING R3 (TANPA BASEPLATE / ANCHOR)" 1500 26300 210 "L")
  (d-txt "A-DIM" "SKALA 1:15 | LAS KELILING PENUH a=4mm KE RIM BEAM UNP 150" 1500 25880 140 "L")
  (setq ox 5200.0 oy 18100.0 s 6.0)
  ;; UNP 100 eksisting (masuk dari kiri) + Rim beam UNP 150
  (d-rect "A-UNP" (- ox 1500) (- oy (* 100 s)) (+ ox (* 60 s)) oy)
  (d-rect "A-ROOF" (+ ox (* 60 s)) (- oy (* 150 s)) (+ ox (* 135 s)) oy)
  (d-txt "A-UNP" "UNP 100 EKS." (- ox 1400) (- oy (* 155 s)) 140 "L")
  (d-txt "A-ROOF" "RIM UNP 150" (+ ox (* 155 s)) (- oy (* 100 s)) 140 "ML")
  ;; Tiang 60x40 LAS LANGSUNG (no baseplate!)
  (d-rect "A-RAIL" ox oy (+ ox (* 60 s)) (+ oy (* 960 s)))
  (d-rect "A-RAIL" ox (+ oy (* 960 s)) (+ ox (* 60 s)) (+ oy (* 1000 s)))
  (d-rect "A-RAIL" (+ ox (* 10 s)) (+ oy (* 840 s)) (+ ox (* 50 s)) (+ oy (* 860 s)))
  (d-sol "A-MESH" (+ ox (* 26 s)) (+ oy (* 140 s)) (+ ox (* 34 s)) (+ oy (* 840 s)))
  (d-rect "A-RAIL" ox (+ oy (* 100 s)) (+ ox (* 60 s)) (+ oy (* 140 s)))
  ;; Simbol las fillet merah kiri-kanan kaki tiang
  (d-sol "A-COL" (- ox 45) oy ox (+ oy 55))
  (d-sol "A-COL" (+ ox (* 60 s)) oy (+ ox (* 60 s) 45) (+ oy 55))
  ;; Dim stack kiri
  (d-dimv oy (+ oy (* 100 s)) (- ox 100) (- ox 750) "100" 118 "L")
  (d-dimv (+ oy (* 100 s)) (+ oy (* 140 s)) (- ox 100) (- ox 750) "40" 105 "L")
  (d-dimv (+ oy (* 140 s)) (+ oy (* 840 s)) (- ox 100) (- ox 750) "700" 125 "L")
  (d-dimv (+ oy (* 840 s)) (+ oy (* 860 s)) (- ox 100) (- ox 750) "20" 105 "L")
  (d-dimv (+ oy (* 860 s)) (+ oy (* 960 s)) (- ox 100) (- ox 750) "100" 115 "L")
  (d-dimv (+ oy (* 960 s)) (+ oy (* 1000 s)) (- ox 100) (- ox 750) "40" 105 "L")
  (d-dimv oy (+ oy (* 1000 s)) (- ox 850) (- ox 1550) "1000" 155 "L")
  ;; Leaders kanan
  (d-ldr (+ ox (* 60 s)) (+ oy (* 980 s)) (+ ox 950) (+ oy (* 980 s)) (+ ox 1450) "HANDRAIL HOLLOW 60x40 (6m)" 145 "L")
  (d-ldr (+ ox (* 50 s)) (+ oy (* 850 s)) (+ ox 950) (+ oy (* 850 s)) (+ ox 1450) "PALANG ATAS HOLLOW 40x20" 145 "L")
  (d-ldr (+ ox (* 34 s)) (+ oy (* 500 s)) (+ ox 950) (+ oy (* 500 s)) (+ ox 1450) "EXPANDED METAL 2028 (1,2x2,4m)" 145 "L")
  (d-ldr (+ ox (* 60 s)) (+ oy (* 120 s)) (+ ox 950) (+ oy (* 120 s)) (+ ox 1450) "PALANG BAWAH HOLLOW 60x40" 145 "L")
  (d-ldr (+ ox (* 60 s) 40) (+ oy 30) (+ ox 950) (+ oy 400) (+ ox 1450) "LAS KELILING a=4mm (NO ANCHOR!)" 145 "L")

  ;; Tambahan Tampak Depan 1 Modul Railing R3 (Expanded Metal 2028) di kanan Zona 1
  (setq mx 13200.0 my 18100.0 mw 5200.0 mh 6000.0)
  (d-txt "A-TXT" "TAMPAK DEPAN 1 BAY (EX. 1200 mm)" (+ mx (* 0.5 mw)) (+ my mh 550) 145 "C")
  ;; Rim beam UNP 150 di bawah
  (d-rect "A-ROOF" (- mx 250) (- my 750) (+ mx mw 250) my)
  ;; Tiang kiri & kanan Hollow 60x40 (las langsung)
  (d-rect "A-RAIL" mx my (+ mx 240) (+ my 5760))
  (d-rect "A-RAIL" (+ mx mw -240) my (+ mx mw) (+ my 5760))
  ;; Las fillet kaki tiang
  (d-sol "A-COL" (- mx 60) my (+ mx 300) (+ my 80))
  (d-sol "A-COL" (+ mx mw -300) my (+ mx mw 60) (+ my 80))
  ;; Handrail 60x40, palang atas 40x20, palang bawah 60x40
  (d-rect "A-RAIL" (- mx 120) (+ my 5760) (+ mx mw 120) (+ my 6000))
  (d-rect "A-RAIL" (+ mx 240) (+ my 5040) (+ mx mw -240) (+ my 5160))
  (d-rect "A-RAIL" (+ mx 240) (+ my 600) (+ mx mw -240) (+ my 840))
  ;; Pola wajik Expanded Metal 2028 (area 840..5040 -> 4720 x 4200, grid 10x6 wajik presisi)
  (setq ix 0)
  (while (< ix 10)
    (setq iy 0)
    (while (< iy 6)
      (setq cx (+ mx 240 (* ix 472.0)) cy (+ my 840 (* iy 700.0)))
      (d-pl "A-MESH" (list
        (list (+ cx 236.0) cy)
        (list (+ cx 472.0) (+ cy 350.0))
        (list (+ cx 236.0) (+ cy 700.0))
        (list cx (+ cy 350.0))) t)
      (setq iy (1+ iy)))
    (setq ix (1+ ix)))
  (d-dimh mx (+ mx mw) (- my 750) (- my 1300) "1200 mm (MODUL MESH)" 135)

  ;; ---- DETAIL 2: KOLOM KRITIS K1-K6 & UMPAK BETON (SKALA 1:25 -> s=4.0) ----
  (d-txt "A-TXT" "2. DETAIL KOLOM KRITIS K1-K6 & UMPAK BETON" 21450 26300 210 "L")
  (d-txt "A-DIM" "SKALA 1:25 | HOLLOW 100x100x4 (MIN 3,2-4 mm) / WF 100" 21450 25880 140 "L")
  (setq ox 26500.0 oy 19500.0 s 3.5)
  ;; Tanah + Umpak 600x600x800
  (d-ln "A-CONC" (- ox 2400) oy (+ ox 2400) oy)
  (d-rect "A-CONC" (- ox (* 300 s)) (- oy (* 800 s)) (+ ox (* 300 s)) oy)
  ;; Tulangan utama & sengkang umpak
  (d-ln "A-DASH" (- ox (* 240 s)) (- oy (* 740 s)) (- ox (* 240 s)) (- oy (* 50 s)))
  (d-ln "A-DASH" (+ ox (* 240 s)) (- oy (* 740 s)) (+ ox (* 240 s)) (- oy (* 50 s)))
  (d-ln "A-DASH" (- ox (* 240 s)) (- oy (* 740 s)) (+ ox (* 240 s)) (- oy (* 740 s)))
  (d-ln "A-DASH" (- ox (* 240 s)) (- oy (* 520 s)) (+ ox (* 240 s)) (- oy (* 520 s)))
  (d-ln "A-DASH" (- ox (* 240 s)) (- oy (* 300 s)) (+ ox (* 240 s)) (- oy (* 300 s)))
  ;; Base plate 220x220x12 + 4x M16x300
  (d-rect "A-RAIL" (- ox (* 110 s)) oy (+ ox (* 110 s)) (+ oy (* 18 s)))
  (d-rect "A-DIM" (- ox (* 85 s)) (- oy (* 240 s)) (- ox (* 65 s)) (+ oy (* 45 s)))
  (d-rect "A-DIM" (+ ox (* 65 s)) (- oy (* 240 s)) (+ ox (* 85 s)) (+ oy (* 45 s)))
  ;; Kolom 100x100x4 menerus
  (d-rect "A-COL" (- ox (* 50 s)) (+ oy (* 18 s)) (+ ox (* 50 s)) (+ oy (* 1500 s)))
  ;; Dimensi & Leaders
  (d-dimh (- ox (* 300 s)) (+ ox (* 300 s)) (- oy (* 800 s)) (- oy (* 980 s)) "600 mm" 145)
  (d-dimv (- oy (* 800 s)) oy (- ox (* 300 s)) (- ox (* 480 s)) "800" 140 "L")
  (d-ldr (+ ox (* 50 s)) (+ oy (* 900 s)) (+ ox 1300) (+ oy (* 900 s)) (+ ox 1850) "KOLOM K1-K6: HOL 100x100x4" 135 "L")
  (d-ldr (+ ox (* 110 s)) (+ oy 10) (+ ox 1300) (+ oy 400) (+ ox 1850) "BASE PLATE 220x220x12 + 4x M16" 135 "L")
  (d-ldr (+ ox (* 300 s)) (- oy (* 400 s)) (+ ox 1300) (- oy (* 400 s)) (+ ox 1850) "UMPAK BETON K-225 (600x600x800)" 135 "L")
  ;; Tampak atas base plate K1-K6 (kanan bawah zona 2)
  (d-txt "A-TXT" "TAMPAK ATAS BP (220x220)" 35800 19800 135 "C")
  (d-rect "A-RAIL" 34700 17200 36900 19400)
  (d-rect "A-COL"  35300 17800 36300 18800)
  (d-circ "A-DIM" 35000 17500 90) (d-circ "A-DIM" 36600 17500 90)
  (d-circ "A-DIM" 35000 19100 90) (d-circ "A-DIM" 36600 19100 90)
  (d-txt "A-DIM" "4x %%c18 (M16x300)" 35800 16600 125 "C")

  ;; ---- DETAIL 3: KUDA-KUDA ATAP L (W=4400, 10°) + CORNER CASTING ----
  (d-txt "A-TXT" "3. POTONGAN KUDA-KUDA ATAP L (W=4400, 10%%d)" 1500 14950 205 "L")
  (d-txt "A-DIM" "SKALA 1:25 | SAMA PERSIS SAYAP A (40ft) & SAYAP B (20ft)" 1500 14550 135 "L")
  (setq ox 4200.0 oy 8600.0 s 2.9) ;; 4400 * 2.9 = 12760 (4200..16960)
  ;; Kontainer Lt.2 & Spreader WF 150x75 + Tie-down M16
  (d-rect "A-WALL" (+ ox (* 1500 s)) (- oy (* 550 s)) (+ ox (* 3900 s)) oy)
  (d-rect "A-ROOF" (+ ox (* 1450 s)) oy (+ ox (* 1600 s)) (+ oy (* 150 s)))
  (d-rect "A-ROOF" (+ ox (* 3800 s)) oy (+ ox (* 3950 s)) (+ oy (* 150 s)))
  (d-sol "A-DIM" (+ ox (* 1400 s)) (- oy 30) (+ ox (* 1650 s)) (+ oy 30))
  (d-sol "A-DIM" (+ ox (* 3750 s)) (- oy 30) (+ ox (* 4000 s)) (+ oy 30))
  ;; Truss rafter miring 10° + bottom chord + webs + fascia 220 + gutter
  (d-pl "A-STAIR" (list (list ox (+ oy (* 100 s))) (list (+ ox (* 4400 s)) (+ oy (* 876 s)))
                        (list (+ ox (* 4400 s)) (+ oy (* 800 s))) (list ox (+ oy (* 24 s)))) t)
  (d-rect "A-STAIR" (+ ox (* 1500 s)) (+ oy (* 150 s)) (+ ox (* 4400 s)) (+ oy (* 225 s)))
  (d-ln "A-DIM" (+ ox (* 100 s)) (+ oy (* 40 s)) (+ ox (* 1500 s)) (+ oy (* 20 s)))
  (d-ln "A-STAIR" (+ ox (* 2300 s)) (+ oy (* 225 s)) (+ ox (* 2300 s)) (+ oy (* 500 s)))
  (d-ln "A-STAIR" (+ ox (* 3100 s)) (+ oy (* 225 s)) (+ ox (* 3100 s)) (+ oy (* 640 s)))
  (d-ln "A-STAIR" (+ ox (* 3900 s)) (+ oy (* 225 s)) (+ ox (* 3900 s)) (+ oy (* 780 s)))
  (d-ln "A-STAIR" (+ ox (* 2300 s)) (+ oy (* 225 s)) (+ ox (* 3100 s)) (+ oy (* 640 s)))
  (d-ln "A-STAIR" (+ ox (* 3100 s)) (+ oy (* 225 s)) (+ ox (* 3900 s)) (+ oy (* 780 s)))
  ;; Fascia 220 mm kiri & kanan
  (d-rect "A-WALL" (- ox 60) (- oy (* 120 s)) ox (+ oy (* 150 s)))
  (d-rect "A-WALL" (+ ox (* 4400 s)) (+ oy (* 650 s)) (+ ox (* 4400 s) 60) (+ oy (* 910 s)))
  ;; Dimensi
  (d-dimh ox (+ ox (* 1500 s)) (- oy 40) (- oy (* 720 s)) "1500 (OVERHANG)" 130)
  (d-dimh (+ ox (* 1500 s)) (+ ox (* 3900 s)) (- oy (* 550 s)) (- oy (* 720 s)) "2400 (KONT.)" 130)
  (d-dimh (+ ox (* 3900 s)) (+ ox (* 4400 s)) (- oy (* 550 s)) (- oy (* 720 s)) "500" 130)
  (d-dimh ox (+ ox (* 4400 s)) (- oy (* 720 s)) (- oy (* 940 s)) "W = 4400 mm (IDENTIK 20ft & 40ft)" 145)
  (d-txt "A-TXT" "SPREADER WF 150x75 + M16 TWIST-LOCK" (+ ox (* 2700 s)) (- oy (* 280 s)) 125 "M")
  (d-txt "A-DIM" "SHS 75x75 + WEB 50x50 | 10%%d | FASCIA 220" (+ ox (* 2200 s)) (+ oy (* 1080 s)) 140 "C")
  ;; Penanda End-Lap SNI 250 mm di tengah bentang (+2200)
  (d-sol "A-RAIL" (+ ox (* 2075 s)) (+ oy (* 445 s)) (+ ox (* 2325 s)) (+ oy (* 525 s)))
  (d-txt "A-RAIL" "END-LAP 250" (+ ox (* 2200 s)) (+ oy (* 730 s)) 125 "C")

  ;; ---- DETAIL 4: PENAMPANG TALANG JURAI DALAM 45° (SNI 400 mm) ----
  (d-txt "A-TXT" "4. DETAIL TALANG JURAI DALAM 45%%d (SNI)" 21450 14950 205 "L")
  (d-txt "A-DIM" "SKALA 1:10 | OVERLAP >=150 mm TIAP SISI | END-LAP 250 mm" 21450 14550 135 "L")
  (setq ox 30800.0 oy 9600.0 s 10.0) ;; 400 mm = 4000 units!
  ;; Balok Jurai WF 150x75 di bawah
  (d-rect "A-ROOF" (- ox 750) (- oy 1500) (+ ox 750) oy)
  (d-txt "A-ROOF" "BALOK JURAI WF 150x75" ox (- oy 1950) 135 "C")
  ;; Talang U BJLS 30 lebar 400 mm
  (d-plw "A-VALLEY" (list (list (- ox 2000) (+ oy 600)) (list (- ox 2000) oy)
                          (list (+ ox 2000) oy) (list (+ ox 2000) (+ oy 600))) 55 nil)
  ;; Atap Sayap B (kiri) & Sayap A (kanan) overlap >=150 mm masuk ke atas talang!
  (d-pl "A-RAIL" (list (list (- ox 4800) (+ oy 1350)) (list (- ox 750) (+ oy 640))
                       (list (- ox 750) (+ oy 800)) (list (- ox 4800) (+ oy 1510))) t)
  (d-pl "A-RAIL" (list (list (+ ox 4800) (+ oy 1350)) (list (+ ox 750) (+ oy 640))
                       (list (+ ox 750) (+ oy 800)) (list (+ ox 4800) (+ oy 1510))) t)
  ;; Flashing penutup atas 180 mm
  (d-plw "A-DIM" (list (list (- ox 950) (+ oy 980)) (list ox (+ oy 1120)) (list (+ ox 950) (+ oy 980))) 40 nil)
  ;; Dimensi Valley Gutter (di bawah WF 150x75 agar tidak tabrakan)
  (d-dimh (- ox 2000) (+ ox 2000) oy (- oy 2500) "400 mm (TALANG JURAI BJLS 30)" 145)
  (d-dimh (- ox 2000) (- ox 750) (+ oy 640) (+ oy 1850) ">=150" 135)
  (d-dimh (+ ox 750) (+ ox 2000) (+ oy 640) (+ oy 1850) ">=150" 135)
  (d-dimh (- ox 750) (+ ox 750) (+ oy 640) (+ oy 2300) "150 BERSIH" 130)
  (d-txt "A-TXT" "FLASHING 180 + BUTYL TAPE" ox (+ oy 3000) 140 "C")
  (d-txt "A-DIM" "SIDE-LAP: 1 GEL. (85-100) | END-LAP: 250 mm" ox (- oy 3200) 140 "C")

  ;; Catatan singkat sheet A-202
  (d-txt "A-TXT" "CATATAN FABRIKASI:" 1500 4450 185 "L")
  (d-txt "A-TXT" "1. Railing R3 dilas penuh keliling (a=4mm) langsung ke Rim Beam UNP 150 tanpa baseplate/anchor." 1500 3750 140 "L")
  (d-txt "A-TXT" "2. Kolom kritis K1-K6 wajib min. Hollow 100x100x4 mm (hindari 1,7 mm) + umpak beton K-225." 1500 3150 140 "L")
  (d-txt "A-TXT" "3. Spreader WF 150x75 wajib diikat baut M16 Gr.8.8 / twist-lock ke 9 titik ISO Corner Casting." 1500 2550 140 "L")
  (d-txt "A-DIM" "4. Cat: primer zinc chromate / epoxy 2 lapis + top coat Hitam Doff 2 lapis (ujung hollow ditutup)." 1500 1950 135 "L")
  (command-s "_.ZOOM" "_E")
)

;; ============================================================================
;; SHEET A-203: TANGGA 1 & 2, PIJAKAN 600x250, TEMBOK KM 4 SISI & REKAP BOQ
;; ============================================================================
(defun c:SHEET_A203 ( / ox oy s k)
  (clear-all)
  (setup-sheet
    "DETAIL TANGGA 1 & 2, PIJAKAN 600x250, KM 4 SISI & REKAP BOQ"
    "TANGGA 1 (BLKG 20ft DR KM), TANGGA 2 (DPN 20ft KE P.KM), PIJAKAN & BOQ SEMUA ITEM | mm"
    "A-203 / R0" "1:50 / 1:10")

  (d-ln "0-BORDER" 19000 15600 19000 26950)
  (d-ln "0-BORDER" 1100 15600 40900 15600)
  (d-ln "0-BORDER" 16200 5200 16200 15600)
  (d-ln "0-BORDER" 1100 5200 40900 5200)

  ;; ---- A. TANGGA 1 (BELAKANG 20ft, DIBALIK DR TEMBOK KM -> KIRI, SKALA 1:50 -> s=2.0) ----
  (d-txt "A-TXT" "1. TANGGA 1 (BLKG 20ft): KM -> LT.1 (+2.000)" 1500 26300 205 "L")
  (d-txt "A-DIM" "SKALA 1:50 | 11R @181,8 / 10T @250 | 36,0%%d | RUN 2500" 1500 25900 135 "L")
  (setq ox 5200.0 oy 18000.0 s 2.0)
  ;; Tembok KM di kanan (X=5000+2000 -> kanan!)
  (d-rect "A-KM" (+ ox (* 2500 s)) oy (+ ox (* 3200 s)) (+ oy (* 2400 s)))
  (d-txt "A-KM" "TEMBOK" (+ ox (* 2850 s)) (+ oy (* 1300 s)) 130 "M")
  (d-txt "A-KM" "KM"     (+ ox (* 2850 s)) (+ oy (* 980 s))  150 "M")
  ;; Landing Lt.1 di kiri (X=-1000..0) + 2 tiang bantu
  (d-rect "A-TREAD" (- ox (* 1000 s)) (+ oy (* 1900 s)) ox (+ oy (* 2000 s)))
  (d-sol "A-VALLEY" (- ox (* 980 s)) oy (- ox (* 900 s)) (+ oy (* 1900 s)))
  (d-sol "A-VALLEY" (- ox (* 80 s))  oy ox               (+ oy (* 1900 s)))
  ;; Stringer & 10 anak tangga naik dari KANAN (KM) ke KIRI (Landing Lt.1)
  (d-pl "A-STAIR" (list (list (+ ox (* 2500 s)) oy) (list ox (+ oy (* 2000 s)))
                        (list ox (+ oy (* 1800 s))) (list (+ ox (* 2500 s)) (- oy (* 160 s)))) t)
  (setq k 1)
  (while (<= k 10)
    (d-ln "A-TREAD" (+ ox (* (- 2500 (* k 250)) s)) (+ oy (* (* k 181.8) s))
                    (+ ox (* (- 2500 (* (1- k) 250)) s)) (+ oy (* (* k 181.8) s)))
    (d-ln "A-TREAD" (+ ox (* (- 2500 (* (1- k) 250)) s)) (+ oy (* (* (1- k) 181.8) s))
                    (+ ox (* (- 2500 (* (1- k) 250)) s)) (+ oy (* (* k 181.8) s)))
    (setq k (1+ k)))
  (d-ln "A-RAIL" (+ ox (* 2500 s)) (+ oy (* 900 s)) ox (+ oy (* 2900 s)))
  (d-ln "A-RAIL" (- ox (* 1000 s)) (+ oy (* 2900 s)) ox (+ oy (* 2900 s)))
  (d-ln "A-RAIL" (- ox (* 1000 s)) (+ oy (* 2000 s)) (- ox (* 1000 s)) (+ oy (* 2900 s)))
  (d-dimh ox (+ ox (* 2500 s)) (- oy 180) (- oy 900) "2500 (10 x 250)" 145)
  (d-dimh (- ox (* 1000 s)) ox (+ oy (* 1900 s)) (- oy 900) "1000" 140)
  (d-dimv oy (+ oy (* 2000 s)) (- ox (* 1000 s)) (- ox (* 1350 s)) "2000" 150 "L")
  (d-txt "A-TXT" "AWAL DR KM <-" (+ ox (* 1150 s)) (+ oy (* 180 s)) 140 "C")

  ;; ---- B. TANGGA 2 (DEPAN 20ft -> PERTEMUAN 40ft & PINTU KM, SKALA 1:50 -> s=2.0) ----
  (d-txt "A-TXT" "2. TANGGA 2 (DPN 20ft): LT.1 -> LT.2 (+4.600)" 19500 26300 205 "L")
  (d-txt "A-DIM" "SKALA 1:50 | 14R @185,7 / 13T @250 | 36,6%%d | RUN 3250" 19500 25900 135 "L")
  (setq ox 24600.0 oy 17200.0 s 1.7)
  ;; Landing awal Lt.1 kiri & Landing atas Lt.2 kanan (menuju ruang pintu KM!)
  (d-rect "A-TREAD" (- ox (* 950 s)) (+ oy (* 900 s)) ox (+ oy (* 1000 s)))
  (d-rect "A-TREAD" (+ ox (* 3250 s)) (+ oy (* 3500 s)) (+ ox (* 4250 s)) (+ oy (* 3600 s)))
  (d-rect "A-KM"    (+ ox (* 4500 s)) oy (+ ox (* 5400 s)) (+ oy (* 4000 s)))
  (d-txt "A-KM" "P.KM" (+ ox (* 4950 s)) (+ oy (* 2400 s)) 145 "M")
  ;; Tiang bantu
  (d-sol "A-VALLEY" (- ox (* 930 s)) oy (- ox (* 850 s)) (+ oy (* 900 s)))
  (d-sol "A-VALLEY" (+ ox (* 3270 s)) oy (+ ox (* 3350 s)) (+ oy (* 3500 s)))
  (d-sol "A-VALLEY" (+ ox (* 4170 s)) oy (+ ox (* 4250 s)) (+ oy (* 3500 s)))
  ;; Flight Tangga 2 + 13 anak tangga naik ke KANAN (+X)
  (d-pl "A-STAIR" (list (list ox (+ oy (* 1000 s))) (list (+ ox (* 3250 s)) (+ oy (* 3600 s)))
                        (list (+ ox (* 3250 s)) (+ oy (* 3400 s))) (list ox (+ oy (* 800 s)))) t)
  (setq k 1)
  (while (<= k 13)
    (d-ln "A-TREAD" (+ ox (* (* (1- k) 250) s)) (+ oy (* (+ 1000 (* k 185.7)) s))
                    (+ ox (* (* k 250) s)) (+ oy (* (+ 1000 (* k 185.7)) s)))
    (d-ln "A-TREAD" (+ ox (* (* (1- k) 250) s)) (+ oy (* (+ 1000 (* (1- k) 185.7)) s))
                    (+ ox (* (* (1- k) 250) s)) (+ oy (* (+ 1000 (* k 185.7)) s)))
    (setq k (1+ k)))
  (d-ln "A-RAIL" ox (+ oy (* 1900 s)) (+ ox (* 3250 s)) (+ oy (* 4500 s)))
  (d-ln "A-RAIL" (+ ox (* 3250 s)) (+ oy (* 4500 s)) (+ ox (* 4250 s)) (+ oy (* 4500 s)))
  (d-dimh ox (+ ox (* 3250 s)) oy (- oy 800) "3250 (13 x 250)" 145)
  (d-dimh (+ ox (* 3250 s)) (+ ox (* 4250 s)) oy (- oy 800) "1000" 140)
  (d-dimv (+ oy (* 1000 s)) (+ oy (* 3600 s)) (- ox (* 950 s)) (- ox (* 1350 s)) "2600" 150 "L")
  (d-txt "A-TXT" "NAIK KE RUANG P.KM ->" (+ ox (* 1950 s)) (+ oy (* 1250 s)) 140 "C")

  ;; ---- C. DETAIL PENAMPANG PIJAKAN 600x250 mm (ALL WELDED, F 2028 + HOLLOW 60x40, SKALA 1:10) ----
  (d-txt "A-TXT" "3. PENAMPANG PIJAKAN 600 x 250 mm (ALL WELDED)" 1500 14950 205 "L")
  (d-txt "A-DIM" "SKALA 1:10 | EXPANDED METAL F 2028 DI ATAS BINGKAI HOLLOW 60x40 (TANPA BAUT)" 1500 14550 130 "L")
  (setq ox 2200.0 oy 10700.0)
  ;; Tampak Atas 600x250 @10x (6000x2500) + Stringer UNP 100 (500mm) + Rangka Hollow 60x40
  (d-rect "A-STAIR" (- ox 500) (- oy 200) ox (+ oy 2700))
  (d-rect "A-STAIR" (+ ox 6000) (- oy 200) (+ ox 6500) (+ oy 2700))
  (d-rect "A-TREAD" ox oy (+ ox 6000) (+ oy 2500))
  (d-rect "A-DASH" (+ ox 400) (+ oy 400) (+ ox 5600) (+ oy 2100))
  (d-ln "A-DASH" (+ ox 2800) oy (+ ox 2800) (+ oy 2500))
  (d-ln "A-DASH" (+ ox 3200) oy (+ ox 3200) (+ oy 2500))
  ;; 4 Titik Las Penuh ke UNP 100 (Merah - tanpa baut!)
  (d-sol "A-COL" (- ox 50) (+ oy 100) (+ ox 50) (+ oy 500))
  (d-sol "A-COL" (- ox 50) (+ oy 2000) (+ ox 50) (+ oy 2400))
  (d-sol "A-COL" (+ ox 5950) (+ oy 100) (+ ox 6050) (+ oy 500))
  (d-sol "A-COL" (+ ox 5950) (+ oy 2000) (+ ox 6050) (+ oy 2400))
  (d-dimh ox (+ ox 6000) oy (- oy 650) "600 (LEBAR BINGKAI)" 135)
  (d-dimh (- ox 500) (+ ox 6500) (- oy 200) (- oy 1150) "700 (LUAR UNP 100)" 130)
  (d-dimv oy (+ oy 2500) (+ ox 6500) (+ ox 7050) "250" 135 "R")
  ;; Potongan melintang arah 250 (Expanded Metal F 2028 di atas Hollow 60x40 berdiri)
  (setq ox 11900.0 oy 11400.0)
  (d-sol "A-TREAD" ox (+ oy 50) (+ ox 2500) (+ oy 100))
  (d-rect "A-STAIR" ox (- oy 550) (+ ox 400) (+ oy 50))
  (d-rect "A-DASH"  (+ ox 1050) (- oy 550) (+ ox 1450) (+ oy 50))
  (d-rect "A-STAIR" (+ ox 2100) (- oy 550) (+ ox 2500) (+ oy 50))
  (d-dimh ox (+ ox 2500) (+ oy 100) (+ oy 550) "250 mm" 135)
  (d-dimv (- oy 550) (+ oy 100) (+ ox 2500) (+ ox 2880) "65" 120 "R")
  (d-txt "A-DIM" "F 2028 DI ATAS HOLLOW 60x40" (+ ox 1250) (- oy 950) 115 "C")
  (d-txt "A-COL" "ALL WELDED (LAS PENUH)" (+ ox 1250) (- oy 1300) 115 "C")
  ;; Detail Plat Header & Gusset Knee Brace t=8 mm (All Welded)
  (d-txt "A-TXT" "PLAT HEADER & GUSSET (t=8)" 11400 9250 130 "L")
  (d-rect "A-STAIR" 11500 7200 12700 8700)
  (d-txt "A-DIM" "120x150x8" 12100 6800 110 "C")
  (d-pl "A-COL" (list (list 13600 7200) (list 15200 7200) (list 13600 8800)) t)
  (d-txt "A-COL" "GUSSET 200x200x8" 14400 6800 110 "C")

  ;; ---- D. DENAH TEMBOK KM 4 SISI & TABEL REKAP BOQ SEMUA ITEM ----
  (d-txt "A-TXT" "4. DENAH TEMBOK KM 4 SISI (t=150)" 16650 14950 190 "L")
  (setq ox 17100.0 oy 9400.0)
  (d-rect "A-KM" ox oy (+ ox 2400) (+ oy 3600))
  (d-rect "A-KM" (+ ox 150) (+ oy 150) (+ ox 2250) (+ oy 3450))
  ;; Pintu KM di sisi Barat (menghadap pertemuan 20ft & 40ft)
  (d-sol "A-COL" ox (+ oy 200) (+ ox 150) (+ oy 1050))
  (d-dimh ox (+ ox 2400) oy (- oy 600) "2400" 140)
  (d-dimv oy (+ oy 3600) (+ ox 2400) (+ ox 2900) "3600" 140 "R")
  (d-txt "A-KM" "KM PENUH" (+ ox 1200) (+ oy 2080) 150 "M")
  (d-txt "A-DIM" "EL %%p0 -> +7.2m" (+ ox 1200) (+ oy 1500) 128 "M")
  (d-txt "A-COL" "PINTU 850" (+ ox 1200) (- oy 1250) 132 "C")

  ;; Tabel Rekap MTO / BOQ Semua Item
  (d-txt "A-TXT" "5. REKAP MTO / BOQ FINAL (SEMUA ITEM)" 21700 14950 195 "L")
  (setq ox 21700.0 oy 14500.0)
  (d-rect "A-TBL" ox (- oy 7400) (+ ox 18750) oy)
  (d-ln "A-TBL" ox (- oy 580) (+ ox 18750) (- oy 580))
  (d-ln "A-TBL" (+ ox 5400) oy (+ ox 5400) (- oy 7400))
  (d-ln "A-TBL" (+ ox 13200) oy (+ ox 13200) (- oy 7400))
  (foreach dy '(1260 1940 2620 3300 3980 4660 5340 6020 6700)
    (d-ln "A-TBL" ox (- oy dy) (+ ox 18750) (- oy dy)))
  (d-txt "A-DIM" "ITEM / KELOMPOK" (+ ox 2700) (- oy 290) 138 "M")
  (d-txt "A-DIM" "SPESIFIKASI UTAMA" (+ ox 9300) (- oy 290) 138 "M")
  (d-txt "A-DIM" "QTY ORDER" (+ ox 15975) (- oy 290) 138 "M")

  (d-txt "A-TXT" "Hollow 60x40 (Railing+Pjk)" (+ ox 140) (- oy 920) 120 "ML")
  (d-txt "A-TXT" "6m, all welded (49 rlg + 11 rangka pjk)" (+ ox 5540) (- oy 920) 118 "ML")
  (d-txt "A-TXT" "60 btg" (+ ox 15975) (- oy 920) 128 "M")

  (d-txt "A-TXT" "Hollow 40x20 (Palang)" (+ ox 140) (- oy 1600) 125 "ML")
  (d-txt "A-TXT" "6m, palang atas selasar + kiri-kanan tangga" (+ ox 5540) (- oy 1600) 116 "ML")
  (d-txt "A-TXT" "15 btg" (+ ox 15975) (- oy 1600) 128 "M")

  (d-txt "A-TXT" "Expanded Metal F 2028" (+ ox 140) (- oy 2280) 125 "ML")
  (d-txt "A-TXT" "1,2x2,4 m wajik tegak (34 rlg + 3 tgg)" (+ ox 5540) (- oy 2280) 118 "ML")
  (d-txt "A-TXT" "37 lbr" (+ ox 15975) (- oy 2280) 125 "M")

  (d-txt "A-COL" "6 Kolom Kritis K1-K6" (+ ox 140) (- oy 2960) 125 "ML")
  (d-txt "A-TXT" "K1&K3 Pipa 3\" SCH40 + K2/4/5/6 Hol 5x10" (+ ox 5540) (- oy 2960) 116 "ML")
  (d-txt "A-COL" "3 + 2 btg" (+ ox 15975) (- oy 2960) 125 "M")

  (d-txt "A-TXT" "Rim Beam Hol 50x100" (+ ox 140) (- oy 3640) 125 "ML")
  (d-txt "A-TXT" "Balok tepi 2 lt (t=3,0 mm SNI)" (+ ox 5540) (- oy 3640) 118 "ML")
  (d-txt "A-TXT" "12 btg @6m" (+ ox 15975) (- oy 3640) 125 "M")

  (d-txt "A-TXT" "Tangga 1 & 2 (80 cm)" (+ ox 140) (- oy 4320) 125 "ML")
  (d-txt "A-TXT" "UNP 100 + F 2028 + Hol 60x40 (ALL WELDED)" (+ ox 5540) (- oy 4320) 114 "ML")
  (d-txt "A-TXT" "6 btg UNP100" (+ ox 15975) (- oy 4320) 125 "M")

  (d-txt "A-TXT" "Atap L V3 (Rangka)" (+ ox 140) (- oy 5000) 125 "ML")
  (d-txt "A-TXT" "SHS75+50, CNP100 (7+7), WF150 jurai" (+ ox 5540) (- oy 5000) 116 "ML")
  (d-txt "A-TXT" "1 lot (±80 m2)" (+ ox 15975) (- oy 5000) 125 "M")

  (d-txt "A-TXT" "Atap L V3 (Penutup)" (+ ox 140) (- oy 5680) 125 "ML")
  (d-txt "A-TXT" "UPVC/Spandek + Talang 400 + PVC %%c4\"" (+ ox 5540) (- oy 5680) 116 "ML")
  (d-txt "A-TXT" "±85 m2 + 1 set" (+ ox 15975) (- oy 5680) 122 "M")

  (d-txt "A-KM"  "Tembok KM 4 Sisi" (+ ox 140) (- oy 6360) 125 "ML")
  (d-txt "A-TXT" "Hebel/bata t=150, 2,4x3,6x7,2m + 3 pnt" (+ ox 5540) (- oy 6360) 114 "ML")
  (d-txt "A-KM"  "±80 m2 + 3 pnt" (+ ox 15975) (- oy 6360) 122 "M")

  (d-txt "A-TXT" "Deck Kalsifloor 20mm" (+ ox 140) (- oy 7050) 125 "ML")
  (d-txt "A-TXT" "1,2x2,4 m + Lisplang 30x4m (2 lt)" (+ ox 5540) (- oy 7050) 118 "ML")
  (d-txt "A-TXT" "22 lbr + 16 btg" (+ ox 15975) (- oy 7050) 122 "M")

  ;; Catatan akhir sheet A-203
  (d-txt "A-TXT" "CATATAN VERIFIKASI LAPANGAN:" 1500 4450 185 "L")
  (d-txt "A-TXT" "1. Cek ulang tinggi floor-to-floor (EL %%p0 -> +2.0 -> +4.6), jarak as UNP 100 eksisting & pintu KM." 1500 3750 138 "L")
  (d-txt "A-TXT" "2. Pastikan baut M16 Gr.8.8 / twist-lock pada seluruh ISO corner casting untuk beban angkat angin." 1500 3150 138 "L")
  (d-txt "A-TXT" "3. Cetak semua lembar A-201, A-202, A-203 di kertas A3 skala plot 1:100 (Fit = OFF)." 1500 2550 138 "L")
  (command-s "_.ZOOM" "_E")
)
