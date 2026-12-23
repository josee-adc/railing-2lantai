;; ============================================================================
;; GAMBAR KERJA RAILING EXPANDED METAL — 2 LANTAI (REV R1 - AUTO-GENERATED)
;; Profil: Handrail/Tiang/Bawah Hollow 60x40, Palang Atas 40x20, Mesh 2028
;; File: build_railing.lsp
;; Satuan: Millimeter (mm) | Plot Referensi: A3 @ 1:100 (Sheet 42000 x 29700)
;; Dibuat dengan: Autodesk AutoCAD 2021 (accoreconsole.exe) via GemCAD MCP
;; ============================================================================

(vl-load-com)

;; ---- Helper: Buat Layer via entmake (100% aman di accoreconsole & AutoCAD GUI) ----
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

;; ---- Helper: Set layer aktif ----
(defun set-lay (name)
  (setvar "CLAYER" name)
)

;; ---- Helper: Gambar garis via entmake (cepat & presisi) ----
(defun draw-line (lay x1 y1 x2 y2 / )
  (entmake (list
    '(0 . "LINE")
    (cons 8 lay)
    (cons 10 (list (float x1) (float y1) 0.0))
    (cons 11 (list (float x2) (float y2) 0.0))
  ))
)

;; ---- Helper: Gambar rectangle via LWPOLYLINE tertutup ----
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

;; ---- Helper: Gambar LWPOLYLINE dengan lebar konstan ----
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

;; ---- Helper: Gambar solid rect (via polyline tebal horizontal / hatch) ----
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

;; ---- Helper: Gambar lingkaran ----
(defun draw-circle (lay cx cy r / )
  (entmake (list
    '(0 . "CIRCLE")
    (cons 8 lay)
    (cons 10 (list (float cx) (float cy) 0.0))
    (cons 40 (float r))
  ))
)

;; ---- Helper: Gambar teks (align: "L"=kiri, "C"=tengah, "R"=kanan, "M"=tengah-tengah) ----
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

;; ---- Helper: Bubble nomor segmen ----
(defun draw-bubble (num cx cy r / )
  (draw-circle "A-RAIL-MAIN" cx cy r)
  (draw-circle "A-RAIL-MAIN" cx cy (* r 0.90))
  (draw-text "A-TEXT" num cx cy (* r 0.95) "M")
)

;; ---- Helper: Dimension horizontal manual (anti-gagal di accoreconsole) ----
(defun draw-dim-h (lay x1 x2 yref ydim label txth / tick xm yt)
  (setq tick (* txth 0.55))
  (setq xm (* 0.5 (+ x1 x2)))
  (setq yt (+ ydim (* txth 0.45)))
  ;; Extension lines
  (draw-line lay x1 yref x1 (if (> ydim yref) (+ ydim tick) (- ydim tick)))
  (draw-line lay x2 yref x2 (if (> ydim yref) (+ ydim tick) (- ydim tick)))
  ;; Dimension line
  (draw-line lay x1 ydim x2 ydim)
  ;; Architectural diagonal ticks
  (draw-line lay (- x1 tick) (- ydim tick) (+ x1 tick) (+ ydim tick))
  (draw-line lay (- x2 tick) (- ydim tick) (+ x2 tick) (+ ydim tick))
  ;; Text
  (draw-text "A-TEXT" label xm yt txth "C")
)

;; ---- Helper: Dimension vertical manual ----
(defun draw-dim-v (lay y1 y2 xref xdim label txth side / tick ym xt)
  (setq tick (* txth 0.55))
  (setq ym (* 0.5 (+ y1 y2)))
  ;; Extension lines
  (draw-line lay xref y1 (if (> xdim xref) (+ xdim tick) (- xdim tick)) y1)
  (draw-line lay xref y2 (if (> xdim xref) (+ xdim tick) (- xdim tick)) y2)
  ;; Dimension line
  (draw-line lay xdim y1 xdim y2)
  ;; Ticks
  (draw-line lay (- xdim tick) (- y1 tick) (+ xdim tick) (+ y1 tick))
  (draw-line lay (- xdim tick) (- y2 tick) (+ xdim tick) (+ y2 tick))
  ;; Text
  (if (= side "L")
    (draw-text "A-TEXT" label (- xdim (* txth 0.55)) ym txth "MR")
    (draw-text "A-TEXT" label (+ xdim (* txth 0.55)) ym txth "ML")
  )
)

;; ---- Helper: Diamond Expanded Metal Pattern (garis diagonal presisi -> tampil di SEMUA viewer!) ----
(defun draw-diamond-mesh (lay x1 y1 x2 y2 pitch_x pitch_y / w h dx dy xa xb tval p1x p1y p2x p2y)
  ;; Garis miring / dan \ dalam bounding box [x1..x2] x [y1..y2]
  ;; Menggunakan clipping sederhana param s
  (setq w (- x2 x1))
  (setq h (- y2 y1))
  ;; Slope = pitch_y / pitch_x
  (setq dx (float pitch_x))
  (setq dy (float pitch_y))
  ;; Family 1: y - y1 = (dy/dx)*(x - x0)  =>  x0 mulai dari x1 - h*(dx/dy) s/d x2
  (setq xa (- x1 (* h (/ dx dy))))
  (while (< xa x2)
    (setq tval xa)
    ;; Clip bottom y=y1 and top y=y2
    (setq p1x tval p1y y1)
    (setq p2x (+ tval (* h (/ dx dy))) p2y y2)
    ;; Clip left x=x1
    (if (< p1x x1)
      (progn
        (setq p1y (+ y1 (* (- x1 p1x) (/ dy dx))))
        (setq p1x x1)
      )
    )
    ;; Clip right x=x2
    (if (> p2x x2)
      (progn
        (setq p2y (+ y1 (* (- x2 tval) (/ dy dx))))
        (setq p2x x2)
      )
    )
    (if (and (>= p1x (- x1 0.1)) (<= p2x (+ x2 0.1)) (< p1y p2y))
      (draw-line lay p1x p1y p2x p2y)
    )
    (setq xa (+ xa dx))
  )
  ;; Family 2: y - y1 = -(dy/dx)*(x - x0) => x0 mulai dari x1 s/d x2 + h*(dx/dy)
  (setq xa x1)
  (setq xb (+ x2 (* h (/ dx dy))))
  (while (< xa xb)
    (setq tval xa)
    (setq p1x tval p1y y1)
    (setq p2x (- tval (* h (/ dx dy))) p2y y2)
    ;; Clip right x=x2
    (if (> p1x x2)
      (progn
        (setq p1y (+ y1 (* (- p1x x2) (/ dy dx))))
        (setq p1x x2)
      )
    )
    ;; Clip left x=x1
    (if (< p2x x1)
      (progn
        (setq p2y (+ y1 (* (- tval x1) (/ dy dx))))
        (setq p2x x1)
      )
    )
    (if (and (<= p1x (+ x2 0.1)) (>= p2x (- x1 0.1)) (< p1y p2y))
      (draw-line lay p1x p1y p2x p2y)
    )
    (setq xa (+ xa dx))
  )
)

;; ---- Helper: Gambar 1 lantai railing pada Elevasi ----
(defun draw-railing-elev (ox oy nbays bay_w sc / tot_w post_w h_tot h_toe h_bot h_mesh_bot h_mesh_top h_sub h_gap_top h_hand i px xL xR)
  ;; Semua dimensi riil dalam mm dikali faktor skala visual sc
  ;; REV R1: Tiang/Handrail/Palang Bawah Hollow 60x40 (muka 40, dalam 60), Palang Atas 40x20 (tinggi 20)
  (setq post_w (* 40.0 sc))
  (setq h_tot  (* 1000.0 sc))
  (setq h_toe  (* 100.0 sc))
  (setq h_bot  (* 40.0 sc))
  (setq h_mesh_bot (+ h_toe h_bot))   ;; 140 mm
  (setq h_mesh_top (* 840.0 sc))      ;; 840 mm (mesh 2028 tinggi bersih = 700 mm)
  (setq h_sub  (* 20.0 sc))           ;; 840..860 mm (Hollow 40x20 datar)
  (setq h_gap_top (* 960.0 sc))       ;; celah atas bersih = 100 mm
  (setq h_hand (* 40.0 sc))           ;; 960..1000 mm (Hollow 60x40 datar)
  (setq tot_w (* nbays bay_w sc))

  ;; Top Handrail kontinu (Hollow 60x40 datar, t=40 mm)
  (draw-rect "A-RAIL-MAIN" ox (+ oy h_gap_top) (+ ox tot_w post_w) (+ oy h_tot))

  ;; Tiang vertikal + bay panel (Hollow 60x40, muka depan 40 mm)
  (setq i 0)
  (while (<= i nbays)
    (setq px (+ ox (* i bay_w sc)))
    (draw-rect "A-RAIL-MAIN" px oy (+ px post_w) (+ oy h_gap_top))
    ;; Base plate tampak depan (120x6 mm)
    (draw-rect "A-RAIL-POST" (- px (* 40.0 sc)) oy (+ px post_w (* 40.0 sc)) (+ oy (* 6.0 sc)))
    (setq i (1+ i))
  )

  ;; Panel infill tiap bay
  (setq i 0)
  (while (< i nbays)
    (setq xL (+ ox (* i bay_w sc) post_w))
    (setq xR (+ ox (* (1+ i) bay_w sc)))
    ;; Bottom Rail Hollow 60x40 (tinggi 40 mm)
    (draw-rect "A-RAIL-MAIN" xL (+ oy h_toe) xR (+ oy h_mesh_bot))
    ;; Upper Sub-Rail Hollow 40x20 (tinggi 20 mm)
    (draw-rect "A-RAIL-MAIN" xL (+ oy h_mesh_top) xR (+ oy h_mesh_top h_sub))
    ;; Expanded Metal 2028 Diamond Mesh (tinggi bersih 700 mm)
    (draw-rect "A-RAIL-MESH" xL (+ oy h_mesh_bot) xR (+ oy h_mesh_top))
    (draw-diamond-mesh "A-RAIL-MESH" xL (+ oy h_mesh_bot) xR (+ oy h_mesh_top) (* 55.0 sc) (* 110.0 sc))
    (setq i (1+ i))
  )
)

;; ---- Helper: Gambar panah leader sederhana ----
(defun draw-leader (lay x1 y1 x2 y2 x3 txt txth align / )
  (draw-line lay x1 y1 x2 y2)
  (draw-line lay x2 y2 x3 y2)
  (draw-circle lay x1 y1 (* txth 0.16))
  (if (= align "L")
    (draw-text "A-TEXT" txt (+ x3 (* txth 0.25)) y2 txth "ML")
    (draw-text "A-TEXT" txt (- x3 (* txth 0.25)) y2 txth "MR")
  )
)

;; ============================================================================
;; MAIN ROUTINE: c:BUILD_RAILING
;; ============================================================================
(defun c:BUILD_RAILING ( / old_os old_cmd ox oy sc s_det i px py dx dy n tot_l)
  (setq old_os (getvar "OSMODE"))
  (setq old_cmd (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (setvar "OSMODE" 0)
  (setvar "FILEDIA" 0)
  (setvar "CMDDIA" 0)
  (setvar "INSUNITS" 4) ;; millimeters
  (setvar "LTSCALE" 400.0)

  ;; Pastikan linetype DASHED & CENTER dimuat via command-s bila tersedia
  (if (not (tblsearch "LTYPE" "DASHED"))
    (command-s "-LINETYPE" "L" "DASHED" "acad.lin" "")
  )
  (if (not (tblsearch "LTYPE" "CENTER"))
    (command-s "-LINETYPE" "L" "CENTER" "acad.lin" "")
  )

  ;; Setup Layer Engineering AutoCAD (ACI Colors optimal untuk layar & cetak PDF acad.ctb)
  (mk-layer "0-BORDER"    7   "Continuous" 50)
  (mk-layer "A-WALL-CONT" 250 "Continuous" 35)
  (mk-layer "A-WALKWAY"   96  "Continuous" 20)
  (mk-layer "A-RAIL-MAIN" 30  "Continuous" 50)
  (mk-layer "A-RAIL-OPT"  30  "DASHED"     35)
  (mk-layer "A-RAIL-POST" 1   "Continuous" 35)
  (mk-layer "A-RAIL-MESH" 251 "Continuous" 13)
  (mk-layer "A-CONC"      250 "Continuous" 25)
  (mk-layer "A-DIM"       144 "Continuous" 18)
  (mk-layer "A-TEXT"      7   "Continuous" 25)
  (mk-layer "A-GRID-SEC"  94  "DASHED"     25)
  (mk-layer "A-TABLE"     7   "Continuous" 25)

  ;; ==========================================================================
  ;; 0. BORDER LEMBAR A3 @ 1:100 (42000 x 29700 mm)
  ;; ==========================================================================
  (draw-rect "0-BORDER" 0 0 42000 29700)
  (draw-rect "0-BORDER" 900 900 41100 28800)
  (draw-rect "0-BORDER" 1100 1100 40900 28600)

  ;; Garis pemisah header judul atas lembar
  (draw-text "A-TEXT" "GAMBAR KERJA (SHOP DRAWING) - RAILING EXPANDED METAL 2028 (2 LANTAI)" 1500 27850 450 "L")
  (draw-text "A-DIM"  "REV R1: HOLLOW 60x40 / 40x20 + EXPANDED METAL 2028 | TOTAL 30,80 m/LT (61,60 m / 2 LT) | mm" 1500 27280 220 "L")
  (draw-line "0-BORDER" 1100 26950 40900 26950)

  ;; Garis pembagi kolom utama kiri (Denah) vs kanan (Elevasi/Detail/Tabel)
  (draw-line "0-BORDER" 14700 1100 14700 26950)

  ;; ==========================================================================
  ;; 1. DENAH RAILING LANTAI 1 & LANTAI 2 (TIPICAL) — SKALA 1:100 (1:1 REAL mm)
  ;; Origin denah (0,0) = sudut bawah-kiri bounding box pada (ox=3100, oy=5200)
  ;; ==========================================================================
  (setq ox 3500.0)
  (setq oy 5200.0)

  ;; Area selasar hijau (A-WALKWAY)
  ;; Jalur atas 20 ft: (0,15500)-(7100,16600)
  (draw-rect "A-WALKWAY" ox (+ oy 15500) (+ ox 7100) (+ oy 16600))
  ;; Jalur kiri 20 ft: (0,13100)-(1100,15500)
  (draw-rect "A-WALKWAY" ox (+ oy 13100) (+ ox 1100) (+ oy 15500))
  ;; Jalur bawah 20 ft + sudut: (0,12000)-(7100,13100)
  (draw-rect "A-WALKWAY" ox (+ oy 12000) (+ ox 7100) (+ oy 13100))
  ;; Jalur kiri 40 ft (S4): (6000,0)-(7100,12000)
  (draw-rect "A-WALKWAY" (+ ox 6000) oy (+ ox 7100) (+ oy 12000))

  ;; Garis sambungan pelat selasar (referensi visual)
  (draw-line "A-WALKWAY" (+ ox 1100) (+ oy 15500) (+ ox 1100) (+ oy 16600))
  (draw-line "A-WALKWAY" (+ ox 1100) (+ oy 12000) (+ ox 1100) (+ oy 13100))

  ;; Bangunan Eksisting: Kontainer 20 ft (1100..7100, 13100..15500)
  (draw-rect "A-WALL-CONT" (+ ox 1100) (+ oy 13100) (+ ox 7100) (+ oy 15500))
  (draw-line "A-WALL-CONT" (+ ox 1100) (+ oy 13100) (+ ox 7100) (+ oy 15500))
  (draw-line "A-WALL-CONT" (+ ox 1100) (+ oy 15500) (+ ox 7100) (+ oy 13100))
  (draw-text "A-TEXT" "KONTAINER 20 ft" (+ ox 4100) (+ oy 14450) 340 "M")
  (draw-text "A-DIM"  "(6000 x 2400 nom.)" (+ ox 4100) (+ oy 13950) 210 "M")

  ;; Bangunan Eksisting: KM (7100..9500, 12000..15500)
  (draw-rect "A-WALL-CONT" (+ ox 7100) (+ oy 12000) (+ ox 9500) (+ oy 15500))
  (draw-line "A-WALL-CONT" (+ ox 7100) (+ oy 12000) (+ ox 9500) (+ oy 15500))
  (draw-line "A-WALL-CONT" (+ ox 7100) (+ oy 15500) (+ ox 9500) (+ oy 12000))
  (draw-text "A-TEXT" "KM" (+ ox 8300) (+ oy 13900) 420 "M")
  (draw-text "A-DIM"  "2400 x 3500" (+ ox 8300) (+ oy 13350) 190 "M")

  ;; Bangunan Eksisting: Kontainer 40 ft (7100..9500, 0..12000)
  (draw-rect "A-WALL-CONT" (+ ox 7100) oy (+ ox 9500) (+ oy 12000))
  (draw-line "A-WALL-CONT" (+ ox 7100) oy (+ ox 9500) (+ oy 12000))
  (draw-line "A-WALL-CONT" (+ ox 7100) (+ oy 12000) (+ ox 9500) oy)
  (draw-text "A-TEXT" "KONTAINER 40 ft" (+ ox 8300) (+ oy 6300) 245 "M")
  (draw-text "A-DIM"  "(12000 x 2400 nom.)" (+ ox 8300) (+ oy 5750) 165 "M")

  ;; Jalur Railing Utama (Orange Tebal, sesuai gambar referensi)
  (draw-pline-w "A-RAIL-MAIN"
    (list
      (list (+ ox 7100) (+ oy 16600))
      (list ox (+ oy 16600))
      (list ox (+ oy 12000))
      (list (+ ox 6000) (+ oy 12000))
      (list (+ ox 6000) oy)
      (list (+ ox 7100) oy)
    )
    110.0 nil
  )

  ;; Segmen 1-Opt Opsional (+1.10 m, Dashed)
  (draw-line "A-RAIL-OPT" (+ ox 7100) (+ oy 16600) (+ ox 7100) (+ oy 15500))
  (draw-line "A-RAIL-OPT" (+ ox 7050) (+ oy 16600) (+ ox 7050) (+ oy 15500))

  ;; Plot 27 Titik Tiang Hollow 40x40 (marker 180x180 visual agar terbaca di 1:100)
  ;; Segmen 1: 7100 / 6 bay (7 titik)
  (setq i 0)
  (while (<= i 6)
    (setq px (+ ox (* i (/ 7100.0 6.0))))
    (setq py (+ oy 16600.0))
    (draw-rect "A-RAIL-POST" (- px 90) (- py 90) (+ px 90) (+ py 90))
    (setq i (1+ i))
  )
  ;; Segmen 2: 4600 / 4 bay (titik 1..4)
  (setq i 1)
  (while (<= i 4)
    (setq px ox)
    (setq py (- (+ oy 16600.0) (* i (/ 4600.0 4.0))))
    (draw-rect "A-RAIL-POST" (- px 90) (- py 90) (+ px 90) (+ py 90))
    (setq i (1+ i))
  )
  ;; Segmen 3: 6000 / 5 bay (titik 1..5)
  (setq i 1)
  (while (<= i 5)
    (setq px (+ ox (* i (/ 6000.0 5.0))))
    (setq py (+ oy 12000.0))
    (draw-rect "A-RAIL-POST" (- px 90) (- py 90) (+ px 90) (+ py 90))
    (setq i (1+ i))
  )
  ;; Segmen 4: 12000 / 10 bay (titik 1..10)
  (setq i 1)
  (while (<= i 10)
    (setq px (+ ox 6000.0))
    (setq py (- (+ oy 12000.0) (* i (/ 12000.0 10.0))))
    (draw-rect "A-RAIL-POST" (- px 90) (- py 90) (+ px 90) (+ py 90))
    (setq i (1+ i))
  )
  ;; Ujung Segmen 5: (7100, 0)
  (draw-rect "A-RAIL-POST" (+ ox 7010) (- oy 90) (+ ox 7190) (+ oy 90))
  ;; Titik opsional (7100, 15500)
  (draw-circle "A-RAIL-OPT" (+ ox 7100) (+ oy 15500) 95)

  ;; Bubble Nomor Segmen 1 s/d 5 + Opsional
  (draw-bubble "1" (+ ox 3550) (+ oy 17200) 420)
  (draw-bubble "2" (+ ox -650) (+ oy 14300) 420)
  (draw-bubble "3" (+ ox 3000) (+ oy 11350) 420)
  (draw-bubble "4" (+ ox 5350) (+ oy 6000)  420)
  (draw-bubble "5" (+ ox 6550) (+ oy -700)  420)
  (draw-text "A-RAIL-OPT" "OPT +1100" (+ ox 7600) (+ oy 16050) 200 "ML")

  ;; Dimensi Luar Denah (mm)
  (draw-dim-h "A-DIM" ox (+ ox 7100) (+ oy 16700) (+ oy 18150) "7100  (6 BAY @ 1183)" 210)
  (draw-dim-h "A-DIM" ox (+ ox 6000) (+ oy 11900) (+ oy 10350) "6000  (5 BAY @ 1200)" 200)
  (draw-dim-h "A-DIM" (+ ox 6000) (+ ox 7100) (- oy 100) (- oy 1450) "1100" 200)
  (draw-dim-v "A-DIM" (+ oy 12000) (+ oy 16600) (- ox 100) (- ox 1250) "4600" 200 "L")
  (draw-dim-v "A-DIM" oy (+ oy 12000) (+ ox 5900) (+ ox 4450) "12000" 200 "L")
  (draw-dim-v "A-DIM" (+ oy 15500) (+ oy 16600) (+ ox 7200) (+ ox 10050) "1100" 185 "R")
  (draw-dim-v "A-DIM" (+ oy 12000) (+ oy 15500) (+ ox 9600) (+ ox 10050) "3500" 185 "R")
  (draw-dim-v "A-DIM" oy (+ oy 12000) (+ ox 9600) (+ ox 10050) "12000" 185 "R")
  (draw-dim-h "A-DIM" (+ ox 7100) (+ ox 9500) (- oy 100) (- oy 1450) "2400" 190)

  ;; Label Lebar Selasar
  (draw-text "A-WALKWAY" "L=1100" (+ ox 6550) (+ oy 15950) 150 "M")
  (draw-text "A-WALKWAY" "L=1100" (+ ox 550)  (+ oy 14300) 150 "M")
  (draw-text "A-WALKWAY" "L=1100" (+ ox 3550) (+ oy 12550) 150 "M")
  (draw-text "A-WALKWAY" "L=1100" (+ ox 6550) (+ oy 2400)  150 "M")

  ;; Penanda Potongan A-A pada Segmen 4
  (draw-line "A-GRID-SEC" (+ ox 5200) (+ oy 8800) (+ ox 7000) (+ oy 8800))
  (draw-circle "A-GRID-SEC" (+ ox 5000) (+ oy 8800) 200)
  (draw-text "A-TEXT" "A" (+ ox 5000) (+ oy 8800) 210 "M")
  (draw-circle "A-GRID-SEC" (+ ox 7200) (+ oy 8800) 200)
  (draw-text "A-TEXT" "A" (+ ox 7200) (+ oy 8800) 210 "M")

  ;; Legend Denah
  (draw-rect "A-TABLE" 1550 1550 14000 3250)
  (draw-text "A-TEXT" "KETERANGAN DENAH:" 1800 2900 185 "L")
  (draw-pline-w "A-RAIL-MAIN" (list (list 1800 2450) (list 2850 2450)) 90.0 nil)
  (draw-text "A-TEXT" "Railing Utama (Total 30,80 m/lt)" 3050 2450 165 "ML")
  (draw-line "A-RAIL-OPT" 1800 2050 2850 2050)
  (draw-text "A-TEXT" "Segmen Opsional (+1,10 m/lt)" 3050 2050 165 "ML")
  (draw-rect "A-RAIL-POST" 8000 2360 8180 2540)
  (draw-text "A-TEXT" "Tiang Hollow 60x40 (27 bh/lt)" 8380 2450 165 "ML")
  (draw-rect "A-WALKWAY" 7950 1970 8230 2130)
  (draw-text "A-TEXT" "Selasar / Balkon (L = 1100 mm)" 8380 2050 165 "ML")

  ;; Judul View 1
  (draw-text "A-TEXT" "1. DENAH RAILING LT. 1 & LT. 2 (TIPICAL)" 1550 26250 290 "L")
  (draw-text "A-DIM"  "SKALA 1:100  |  27 TIANG, 26 PANEL/LANTAI  |  ASUMSI TIPICAL" 1550 25820 180 "L")

  ;; ==========================================================================
  ;; 2A. ELEVASI TIPICAL 2 LANTAI — 3 BAY @ 1200 mm (SKALA 1:50 -> 2x REAL mm)
  ;; ==========================================================================
  (draw-text "A-TEXT" "2. ELEVASI TIPICAL 2 LANTAI (CONTOH SEGMEN 3 / 4)" 15300 26250 280 "L")
  (draw-text "A-DIM"  "SKALA 1:50  |  MODUL 3 BAY @ 1200 mm  |  TINGGI RAILING 1000 mm" 15300 25820 165 "L")

  ;; Skala 1:50 exact on A3 @ 1:100 plot (sc = 2.0)
  (setq ox 17600.0)
  (setq oy 18250.0)
  (setq sc 2.0) ;; 1000 mm = 2000 units, 3600 mm = 7200 units -> EXACT 1:50!
  ;; Slab Lantai 1 (tebal visual 150 mm -> 262)
  (draw-rect "A-CONC" (- ox 500) (- oy 270) (+ ox (* 3640 sc) 500) oy)
  ;; Railing Lantai 1
  (draw-railing-elev ox oy 3 1200.0 sc)

  ;; Break symbol antar lantai (mengindikasikan tinggi Floor-to-Floor 3000 mm sesuai lapangan)
  (draw-text "A-DIM" "// TINGGI FLOOR-TO-FLOOR (VERIFIKASI, ASUMSI %%p3000 mm) //" (+ ox (* 1820 sc)) (+ oy (* 1240 sc)) 135 "M")
  (draw-line "A-GRID-SEC" (- ox 500) (+ oy (* 1450 sc)) (+ ox (* 3640 sc) 500) (+ oy (* 1450 sc)))

  ;; Slab Lantai 2
  (setq py (+ oy (* 1650 sc))) ;; FFL Lantai 2
  (draw-rect "A-CONC" (- ox 500) (- py 270) (+ ox (* 3640 sc) 500) py)
  ;; Railing Lantai 2
  (draw-railing-elev ox py 3 1200.0 sc)

  ;; Level Datum Labels (kiri)
  (draw-text "A-DIM" "EL. %%p0.000 (LT.1)" (- ox 650) oy 140 "MR")
  (draw-text "A-DIM" "EL. +1.000" (- ox 650) (+ oy (* 1000 sc)) 135 "MR")
  (draw-text "A-DIM" "FFL LT.2 (%%p3.000)" (- ox 650) py 140 "MR")
  (draw-text "A-DIM" "TOP RAILING LT.2" (- ox 650) (+ py (* 1000 sc)) 135 "MR")

  ;; Dimensi Modul Bay pada Elevasi Lantai 1 (bawah)
  (draw-dim-h "A-DIM" ox (+ ox (* 1200 sc)) (- oy 270) (- oy 700) "1200" 155)
  (draw-dim-h "A-DIM" (+ ox (* 1200 sc)) (+ ox (* 2400 sc)) (- oy 270) (- oy 700) "1200" 155)
  (draw-dim-h "A-DIM" (+ ox (* 2400 sc)) (+ ox (* 3600 sc)) (- oy 270) (- oy 700) "1200" 155)
  (draw-dim-h "A-DIM" ox (+ ox (* 3600 sc)) (- oy 270) (- oy 1150) "TOTAL 3 BAY = 3600 mm (MODUL SEGMEN 3 / 4)" 155)

  ;; Dimensi Tinggi Railing pada Elevasi Lantai 2 (kanan - terpisah rapi tanpa overlap)
  (draw-dim-v "A-DIM" py (+ py (* 1000 sc)) (+ ox (* 3640 sc) 100) (+ ox (* 3640 sc) 430) "1000" 145 "R")
  ;; Note gap atas & bawah di kolom kanan setelah dimensi 1000
  (draw-text "A-TEXT" "CELAH 100" (+ ox (* 3640 sc) 1180) (+ py (* 910 sc)) 125 "ML")
  (draw-text "A-TEXT" "MESH 700"  (+ ox (* 3640 sc) 1180) (+ py (* 490 sc)) 125 "ML")
  (draw-text "A-TEXT" "CELAH 100" (+ ox (* 3640 sc) 1180) (+ py (* 50 sc))  125 "ML")

  ;; Garis pemisah Elevasi vs Potongan A-A
  (draw-line "0-BORDER" 27400 16300 27400 26950)

  ;; ==========================================================================
  ;; 2B. POTONGAN A-A & DETAIL PENAMPANG PROFIL (SKALA 1:20 -> 5x REAL mm)
  ;; REV R1: Handrail/Tiang/Bawah = Hollow 60x40 (60 dalam x 40 tinggi/muka)
  ;;         Palang Atas          = Hollow 40x20 (40 dalam x 20 tinggi, sentris)
  ;;         Expanded Metal 2028  = 700 mm tinggi bersih (140..840 mm)
  ;; ==========================================================================
  (draw-text "A-TEXT" "3. POTONGAN A-A (DETAIL PENAMPANG)" 27900 26250 280 "L")
  (draw-text "A-DIM"  "SKALA 1:20  |  HOLLOW 60x40 & 40x20 + MESH 2028" 27900 25820 165 "L")

  (setq ox 30750.0)
  (setq oy 19500.0)
  (setq s_det 5.0) ;; 1000 mm = 5000 units -> EXACT 1:20 on A3 @ 1:100 plot!

  ;; Pelat Beton Lantai (slab)
  (draw-rect "A-CONC" (- ox 900) (- oy 700) (+ ox 1200) oy)
  ;; Hatch garis miring beton sederhana
  (draw-line "A-CONC" (- ox 750) (- oy 700) (- ox 200) oy)
  (draw-line "A-CONC" (- ox 350) (- oy 700) (+ ox 200) oy)
  (draw-line "A-CONC" (+ ox 50)  (- oy 700) (+ ox 600) oy)
  (draw-line "A-CONC" (+ ox 450) (- oy 700) (+ ox 1000) oy)
  (draw-text "A-DIM" "PELAT BETON / FFL" (- ox 800) (- oy 950) 140 "L")

  ;; Base Plate 120x120x6 mm (x=-30..90 -> lebar 120 mm) + 2 Dynabolt M10x80 mm
  (draw-rect "A-RAIL-POST" (- ox (* 30 s_det)) oy (+ ox (* 90 s_det)) (+ oy (* 12 s_det)))
  ;; Left & right anchor bolts (inset 15 mm dari tepi plate)
  (draw-rect "A-DIM" (- ox (* 18 s_det)) (- oy (* 75 s_det)) (- ox (* 8 s_det)) (+ oy (* 24 s_det)))
  (draw-rect "A-DIM" (+ ox (* 68 s_det)) (- oy (* 75 s_det)) (+ ox (* 78 s_det)) (+ oy (* 24 s_det)))

  ;; Tiang Hollow 60x40 mm (dalam 60 mm arah X: 0..60, tinggi 0..960 mm)
  (draw-rect "A-RAIL-MAIN" ox oy (+ ox (* 60 s_det)) (+ oy (* 960 s_det)))
  ;; Tebal dinding dalam (visual)
  (draw-rect "A-RAIL-MESH" (+ ox 12) oy (+ ox (* 60 s_det) -12) (+ oy (* 960 s_det)))

  ;; Top Handrail Hollow 60x40 mm datar (flush 60 mm X: 0..60, Z: 960..1000 mm)
  (draw-rect "A-RAIL-MAIN" ox (+ oy (* 960 s_det)) (+ ox (* 60 s_det)) (+ oy (* 1000 s_det)))
  (draw-rect "A-RAIL-MESH" (+ ox 12) (+ oy (* 960 s_det) 12) (+ ox (* 60 s_det) -12) (+ oy (* 1000 s_det) -12))

  ;; Upper Sub-Rail Hollow 40x20 mm datar, sentris (X: 10..50, Z: 840..860 mm)
  (draw-rect "A-RAIL-MAIN" (+ ox (* 10 s_det)) (+ oy (* 840 s_det)) (+ ox (* 50 s_det)) (+ oy (* 860 s_det)))
  (draw-rect "A-RAIL-MESH" (+ ox (* 10 s_det) 10) (+ oy (* 840 s_det) 10) (+ ox (* 50 s_det) -10) (+ oy (* 860 s_det) -10))

  ;; Expanded Metal 2028 line (sentris X=30 mm, Z: 140..840 mm = 700 mm tinggi bersih)
  (draw-solid-box "A-RAIL-MESH" (+ ox (* 27 s_det)) (+ oy (* 140 s_det)) (+ ox (* 33 s_det)) (+ oy (* 840 s_det)))

  ;; Bottom Rail Hollow 60x40 mm datar, flush (X: 0..60, Z: 100..140 mm)
  (draw-rect "A-RAIL-MAIN" ox (+ oy (* 100 s_det)) (+ ox (* 60 s_det)) (+ oy (* 140 s_det)))
  (draw-rect "A-RAIL-MESH" (+ ox 12) (+ oy (* 100 s_det) 12) (+ ox (* 60 s_det) -12) (+ oy (* 140 s_det) -12))

  ;; Stack Dimensi Kiri Potongan A-A (REAL mm!)
  (draw-dim-v "A-DIM" oy (+ oy (* 100 s_det)) (- ox 150) (- ox 950) "100" 145 "L")
  (draw-dim-v "A-DIM" (+ oy (* 100 s_det)) (+ oy (* 140 s_det)) (- ox 150) (- ox 950) "40" 135 "L")
  (draw-dim-v "A-DIM" (+ oy (* 140 s_det)) (+ oy (* 840 s_det)) (- ox 150) (- ox 950) "700" 145 "L")
  (draw-dim-v "A-DIM" (+ oy (* 840 s_det)) (+ oy (* 860 s_det)) (- ox 150) (- ox 950) "20" 130 "L")
  (draw-dim-v "A-DIM" (+ oy (* 860 s_det)) (+ oy (* 960 s_det)) (- ox 150) (- ox 950) "100" 145 "L")
  (draw-dim-v "A-DIM" (+ oy (* 960 s_det)) (+ oy (* 1000 s_det)) (- ox 150) (- ox 950) "40" 135 "L")
  ;; Total Height Dim
  (draw-dim-v "A-DIM" oy (+ oy (* 1000 s_det)) (- ox 1050) (- ox 1700) "1000" 165 "L")
  ;; Lebar Handrail 60 mm di atas
  (draw-dim-h "A-DIM" ox (+ ox (* 60 s_det)) (+ oy (* 1000 s_det) 60) (+ oy (* 1000 s_det) 340) "60" 135)

  ;; Leader Callouts Kanan Potongan A-A
  (draw-leader "A-DIM" (+ ox (* 60 s_det)) (+ oy (* 980 s_det)) (+ ox 760) (+ oy (* 980 s_det)) (+ ox 1200) "HANDRAIL HOLLOW 60x40 (btg 6m)" 142 "L")
  (draw-leader "A-DIM" (+ ox (* 60 s_det)) (+ oy (* 910 s_det)) (+ ox 760) (+ oy (* 910 s_det)) (+ ox 1200) "CELAH BERSIH 100 mm" 142 "L")
  (draw-leader "A-DIM" (+ ox (* 50 s_det)) (+ oy (* 850 s_det)) (+ ox 760) (+ oy (* 850 s_det)) (+ ox 1200) "PALANG ATAS HOLLOW 40x20 (btg 6m)" 142 "L")
  (draw-leader "A-DIM" (+ ox (* 33 s_det)) (+ oy (* 520 s_det)) (+ ox 760) (+ oy (* 520 s_det)) (+ ox 1200) "EXPANDED METAL UK. 2028" 142 "L")
  (draw-text   "A-DIM" "Lembaran pabrikan 1200 x 2400 mm" (+ ox 1250) (+ oy (* 475 s_det)) 125 "L")
  (draw-leader "A-DIM" (+ ox (* 60 s_det)) (+ oy (* 300 s_det)) (+ ox 760) (+ oy (* 300 s_det)) (+ ox 1200) "TIANG HOLLOW 60x40 (btg 6m)" 142 "L")
  (draw-leader "A-DIM" (+ ox (* 60 s_det)) (+ oy (* 120 s_det)) (+ ox 760) (+ oy (* 120 s_det)) (+ ox 1200) "PALANG BAWAH HOLLOW 60x40 (6m)" 142 "L")
  (draw-leader "A-DIM" (+ ox (* 90 s_det)) (+ oy (* 6 s_det))   (+ ox 760) (+ oy (* 6 s_det))   (+ ox 1200) "BASE PLATE 120x120x6 + 4x M10" 142 "L")

  ;; Mini Detail B: Tampak Atas Base Plate 120x120 mm (area kanan bawah zona Potongan A-A)
  (draw-text "A-TEXT" "DETAIL B - BASE PLATE" 38000 18500 145 "C")
  (draw-rect "A-RAIL-POST" 37340 16800 38660 18120) ;; 120x120 @ 11x = 1320
  (draw-rect "A-RAIL-MAIN" 37780 17130 38220 17790) ;; Hollow 40x60 @ 11x = 440 x 660
  ;; 4 lubang Dynabolt M10 (inset 18 mm -> ~198)
  (draw-circle "A-DIM" 37538 16998 72)
  (draw-circle "A-DIM" 38462 16998 72)
  (draw-circle "A-DIM" 37538 17922 72)
  (draw-circle "A-DIM" 38462 17922 72)
  (draw-dim-h "A-DIM" 37340 38660 16750 16450 "120 mm" 135)
  (draw-text "A-DIM" "4x %%c12 (DYNABOLT M10x80)" 38000 16050 120 "C")
  ;; Wait: jangan sampai overlap dengan border tabel di Y=16300! Geser garis batas atas tabel ke Y=15300!

  ;; Garis horizontal pembagi zona atas (Elevasi & Potongan) vs bawah (Tabel & Kop)
  (draw-line "0-BORDER" 14700 15650 40900 15650)

  ;; ==========================================================================
  ;; 4. TABEL JADWAL SEGMEN & TIANG (X = 15200..27400, Y = 8700..15200)
  ;; ==========================================================================
  (draw-text "A-TEXT" "4. JADWAL SEGMEN & MODUL TIANG" 15300 15100 230 "L")
  ;; Header tabel
  (setq ox 15300.0 oy 14650.0)
  ;; Columns: Segmen(1300) | Lokasi(2300) | Pjg/Lt(1400) | Bay(950) | Modul(1600) | Tiang*(1300) | 2 Lt(1500) = 10350 -> scale ke 11800
  (draw-rect "A-TABLE" ox (- oy 4200) (+ ox 11800) oy)
  (draw-line "A-TABLE" ox (- oy 600) (+ ox 11800) (- oy 600))
  ;; Vertical gridlines
  (draw-line "A-TABLE" (+ ox 950)   oy (+ ox 950)   (- oy 4200))
  (draw-line "A-TABLE" (+ ox 3400)  oy (+ ox 3400)  (- oy 4200))
  (draw-line "A-TABLE" (+ ox 4850)  oy (+ ox 4850)  (- oy 4200))
  (draw-line "A-TABLE" (+ ox 5850)  oy (+ ox 5850)  (- oy 4200))
  (draw-line "A-TABLE" (+ ox 7650)  oy (+ ox 7650)  (- oy 4200))
  (draw-line "A-TABLE" (+ ox 9850)  oy (+ ox 9850)  (- oy 4200))
  ;; Row lines
  (draw-line "A-TABLE" ox (- oy 1100) (+ ox 11800) (- oy 1100))
  (draw-line "A-TABLE" ox (- oy 1600) (+ ox 11800) (- oy 1600))
  (draw-line "A-TABLE" ox (- oy 2100) (+ ox 11800) (- oy 2100))
  (draw-line "A-TABLE" ox (- oy 2600) (+ ox 11800) (- oy 2600))
  (draw-line "A-TABLE" ox (- oy 3100) (+ ox 11800) (- oy 3100))
  (draw-line "A-TABLE" ox (- oy 3650) (+ ox 11800) (- oy 3650))

  ;; Header Text
  (draw-text "A-DIM" "SEG"         (+ ox 475)   (- oy 300) 150 "M")
  (draw-text "A-DIM" "LOKASI"      (+ ox 2175)  (- oy 300) 150 "M")
  (draw-text "A-DIM" "PJG / LT"    (+ ox 4125)  (- oy 300) 150 "M")
  (draw-text "A-DIM" "BAY"         (+ ox 5350)  (- oy 300) 150 "M")
  (draw-text "A-DIM" "MODUL (mm)"  (+ ox 6750)  (- oy 300) 150 "M")
  (draw-text "A-DIM" "TIANG INT.*" (+ ox 8750)  (- oy 300) 145 "M")
  (draw-text "A-DIM" "TOT 2 LT"    (+ ox 10825) (- oy 300) 150 "M")

  ;; Row 1
  (draw-text "A-TEXT" "1"         (+ ox 475)   (- oy 850) 150 "M")
  (draw-text "A-TEXT" "Atas (20 ft)" (+ ox 1100) (- oy 850) 145 "ML")
  (draw-text "A-TEXT" "7,10 m"    (+ ox 4125)  (- oy 850) 145 "M")
  (draw-text "A-TEXT" "6"         (+ ox 5350)  (- oy 850) 145 "M")
  (draw-text "A-TEXT" "1183"      (+ ox 6750)  (- oy 850) 145 "M")
  (draw-text "A-TEXT" "5 + 1 ujg" (+ ox 8750)  (- oy 850) 140 "M")
  (draw-text "A-TEXT" "14,20 m"   (+ ox 10825) (- oy 850) 145 "M")
  ;; Row 2
  (draw-text "A-TEXT" "2"         (+ ox 475)   (- oy 1350) 150 "M")
  (draw-text "A-TEXT" "Kiri (20 ft)" (+ ox 1100) (- oy 1350) 145 "ML")
  (draw-text "A-TEXT" "4,60 m"    (+ ox 4125)  (- oy 1350) 145 "M")
  (draw-text "A-TEXT" "4"         (+ ox 5350)  (- oy 1350) 145 "M")
  (draw-text "A-TEXT" "1150"      (+ ox 6750)  (- oy 1350) 145 "M")
  (draw-text "A-TEXT" "3 + 1 sdt" (+ ox 8750)  (- oy 1350) 140 "M")
  (draw-text "A-TEXT" "9,20 m"    (+ ox 10825) (- oy 1350) 145 "M")
  ;; Row 3
  (draw-text "A-TEXT" "3"         (+ ox 475)   (- oy 1850) 150 "M")
  (draw-text "A-TEXT" "Bawah (20 ft)" (+ ox 1100) (- oy 1850) 145 "ML")
  (draw-text "A-TEXT" "6,00 m"    (+ ox 4125)  (- oy 1850) 145 "M")
  (draw-text "A-TEXT" "5"         (+ ox 5350)  (- oy 1850) 145 "M")
  (draw-text "A-TEXT" "1200"      (+ ox 6750)  (- oy 1850) 145 "M")
  (draw-text "A-TEXT" "4 + 1 sdt" (+ ox 8750)  (- oy 1850) 140 "M")
  (draw-text "A-TEXT" "12,00 m"   (+ ox 10825) (- oy 1850) 145 "M")
  ;; Row 4
  (draw-text "A-TEXT" "4"         (+ ox 475)   (- oy 2350) 150 "M")
  (draw-text "A-TEXT" "Sisi luar S4" (+ ox 1100) (- oy 2350) 145 "ML")
  (draw-text "A-TEXT" "12,00 m"   (+ ox 4125)  (- oy 2350) 145 "M")
  (draw-text "A-TEXT" "10"        (+ ox 5350)  (- oy 2350) 145 "M")
  (draw-text "A-TEXT" "1200"      (+ ox 6750)  (- oy 2350) 145 "M")
  (draw-text "A-TEXT" "9 + 1 sdt" (+ ox 8750)  (- oy 2350) 140 "M")
  (draw-text "A-TEXT" "24,00 m"   (+ ox 10825) (- oy 2350) 145 "M")
  ;; Row 5
  (draw-text "A-TEXT" "5"         (+ ox 475)   (- oy 2850) 150 "M")
  (draw-text "A-TEXT" "Ujung S4"  (+ ox 1100)  (- oy 2850) 145 "ML")
  (draw-text "A-TEXT" "1,10 m"    (+ ox 4125)  (- oy 2850) 145 "M")
  (draw-text "A-TEXT" "1"         (+ ox 5350)  (- oy 2850) 145 "M")
  (draw-text "A-TEXT" "1100"      (+ ox 6750)  (- oy 2850) 145 "M")
  (draw-text "A-TEXT" "1 sdt+1ujg" (+ ox 8750) (- oy 2850) 135 "M")
  (draw-text "A-TEXT" "2,20 m"    (+ ox 10825) (- oy 2850) 145 "M")
  ;; Subtotal Base
  (draw-text "A-DIM" "TOT"        (+ ox 475)   (- oy 3375) 145 "M")
  (draw-text "A-DIM" "BASE (TANPA OPT)" (+ ox 1100) (- oy 3375) 140 "ML")
  (draw-text "A-DIM" "30,80 m"    (+ ox 4125)  (- oy 3375) 145 "M")
  (draw-text "A-DIM" "26"         (+ ox 5350)  (- oy 3375) 145 "M")
  (draw-text "A-DIM" "MAX 1200"   (+ ox 6750)  (- oy 3375) 135 "M")
  (draw-text "A-DIM" "27 tiang"   (+ ox 8750)  (- oy 3375) 145 "M")
  (draw-text "A-DIM" "61,60 m"    (+ ox 10825) (- oy 3375) 150 "M")
  ;; Row Opsional
  (draw-text "A-RAIL-OPT" "OPT"   (+ ox 475)   (- oy 3925) 140 "M")
  (draw-text "A-RAIL-OPT" "Tutup kanan KM" (+ ox 1100) (- oy 3925) 135 "ML")
  (draw-text "A-RAIL-OPT" "+1,10 m" (+ ox 4125) (- oy 3925) 140 "M")
  (draw-text "A-RAIL-OPT" "+1"    (+ ox 5350)  (- oy 3925) 140 "M")
  (draw-text "A-RAIL-OPT" "1100"  (+ ox 6750)  (- oy 3925) 140 "M")
  (draw-text "A-RAIL-OPT" "+1 ujg" (+ ox 8750) (- oy 3925) 140 "M")
  (draw-text "A-RAIL-OPT" "+2,20 m" (+ ox 10825) (- oy 3925) 140 "M")

  (draw-text "A-DIM" "*Sudut bersama dihitung 1x: 26 bay + 1 = 27 tiang/lt (54 tiang / 2 lt base)." ox (- oy 4550) 135 "L")

  ;; ==========================================================================
  ;; 5. TABEL KEBUTUHAN MATERIAL / BOQ 2 LANTAI (X = 27900..40400, Y = 8700..15200)
  ;; ==========================================================================
  (draw-text "A-TEXT" "5. ESTIMASI MATERIAL / BOQ (2 LANTAI - 61,60 m)" 27900 15100 230 "L")
  (setq ox 27900.0 oy 14650.0)
  (draw-rect "A-TABLE" ox (- oy 4200) (+ ox 12500) oy)
  (draw-line "A-TABLE" ox (- oy 600) (+ ox 12500) (- oy 600))
  ;; Cols: Item(3900) | Spesifikasi(3300) | Qty Base(2600) | +Opt(2700)
  (draw-line "A-TABLE" (+ ox 3900) oy (+ ox 3900) (- oy 4200))
  (draw-line "A-TABLE" (+ ox 7200) oy (+ ox 7200) (- oy 4200))
  (draw-line "A-TABLE" (+ ox 9800) oy (+ ox 9800) (- oy 4200))
  ;; Rows
  (draw-line "A-TABLE" ox (- oy 1200) (+ ox 12500) (- oy 1200))
  (draw-line "A-TABLE" ox (- oy 1800) (+ ox 12500) (- oy 1800))
  (draw-line "A-TABLE" ox (- oy 2400) (+ ox 12500) (- oy 2400))
  (draw-line "A-TABLE" ox (- oy 3000) (+ ox 12500) (- oy 3000))
  (draw-line "A-TABLE" ox (- oy 3600) (+ ox 12500) (- oy 3600))

  (draw-text "A-DIM" "ITEM MATERIAL"   (+ ox 1950) (- oy 300) 145 "M")
  (draw-text "A-DIM" "SPESIFIKASI"     (+ ox 5550) (- oy 300) 145 "M")
  (draw-text "A-DIM" "BASE (61,6 m)"   (+ ox 8500) (- oy 300) 145 "M")
  (draw-text "A-DIM" "+OPT (63,8 m)"   (+ ox 11150) (- oy 300) 145 "M")

  (draw-text "A-TEXT" "Hollow 60x40 mm" (+ ox 150) (- oy 900) 140 "ML")
  (draw-text "A-TEXT" "Pabrikan @6m (hand/tiang/bwh)" (+ ox 4050) (- oy 900) 122 "ML")
  (draw-text "A-TEXT" "173 m (32 btg*)" (+ ox 8500) (- oy 900) 135 "M")
  (draw-text "A-TEXT" "179 m (33 btg*)" (+ ox 11150) (- oy 900) 135 "M")

  (draw-text "A-TEXT" "Hollow 40x20 mm" (+ ox 150) (- oy 1500) 140 "ML")
  (draw-text "A-TEXT" "Pabrikan @6m (palang atas)" (+ ox 4050) (- oy 1500) 122 "ML")
  (draw-text "A-TEXT" "59,4 m (11 btg)" (+ ox 8500) (- oy 1500) 135 "M")
  (draw-text "A-TEXT" "61,6 m (12 btg)" (+ ox 11150) (- oy 1500) 135 "M")

  (draw-text "A-TEXT" "Expanded Metal 2028" (+ ox 150) (- oy 2100) 135 "ML")
  (draw-text "A-TEXT" "Pabrikan 1,2 x 2,4 m (h=700)" (+ ox 4050) (- oy 2100) 122 "ML")
  (draw-text "A-TEXT" "41,6 m2 (26 lbr**)" (+ ox 8500) (- oy 2100) 132 "M")
  (draw-text "A-TEXT" "43,1 m2 (27 lbr**)" (+ ox 11150) (- oy 2100) 132 "M")

  (draw-text "A-TEXT" "Base Plate Baja" (+ ox 150) (- oy 2700) 140 "ML")
  (draw-text "A-TEXT" "120x120x6 mm, 4x lub. %%c12" (+ ox 4050) (- oy 2700) 122 "ML")
  (draw-text "A-TEXT" "54 pcs" (+ ox 8500) (- oy 2700) 140 "M")
  (draw-text "A-TEXT" "56 pcs" (+ ox 11150) (- oy 2700) 140 "M")

  (draw-text "A-TEXT" "Dynabolt Angkur" (+ ox 150) (- oy 3300) 140 "ML")
  (draw-text "A-TEXT" "M10 x 80 mm (4/base plate)" (+ ox 4050) (- oy 3300) 122 "ML")
  (draw-text "A-TEXT" "216 pcs" (+ ox 8500) (- oy 3300) 140 "M")
  (draw-text "A-TEXT" "224 pcs" (+ ox 11150) (- oy 3300) 140 "M")

  (draw-text "A-TEXT" "Cat & End Cap 60x40" (+ ox 150) (- oy 3900) 135 "ML")
  (draw-text "A-TEXT" "Zinc chromate + hitam doff" (+ ox 4050) (- oy 3900) 122 "ML")
  (draw-text "A-TEXT" "1 lot / 4 cap" (+ ox 8500) (- oy 3900) 135 "M")
  (draw-text "A-TEXT" "1 lot / 6 cap" (+ ox 11150) (- oy 3900) 135 "M")

  (draw-text "A-DIM" "*Cek potong 6m: 9 btg tiang + 11 palang bwh + 11 handrail (+1 cad.)." ox (- oy 4530) 122 "L")
  (draw-text "A-DIM" "**Wajik tegak = 2 panel/lbr (26 lbr); putar 90%%d = 3/lbr (18 lbr)." ox (- oy 4800) 122 "L")

  ;; ==========================================================================
  ;; 6. CATATAN TEKNIS & KOP GAMBAR (X = 14700..40900, Y = 1100..8100)
  ;; ==========================================================================
  (draw-line "0-BORDER" 14700 8100 40900 8100)
  (draw-line "0-BORDER" 28600 1100 28600 8100)

  ;; Catatan Teknis
  (draw-text "A-TEXT" "6. CATATAN TEKNIS & STANDAR FABRIKASI" 15300 7400 215 "L")
  (draw-text "A-TEXT" "1. Semua dimensi dalam milimeter (mm). Verifikasi ukuran aktual di lapangan sebelum potong." 15300 6750 155 "L")
  (draw-text "A-TEXT" "2. Profil R1: Hollow 60x40 (handrail/tiang/bawah), 40x20 (palang atas) + mesh 2028." 15300 6250 150 "L")
  (draw-text "A-TEXT" "3. Sambungan las penuh / tack weld rapat pada mesh, gerinda halus sebelum pengecatan." 15300 5750 155 "L")
  (draw-text "A-TEXT" "4. Finishing: primer zinc chromate / epoxy + cat top coat Hitam Doff (matte black)." 15300 5250 155 "L")
  (draw-text "A-TEXT" "5. Area kolom struktur / stop kontak outdoor (sesuai foto): beri jarak bersih %%p50-80 mm." 15300 4750 155 "L")
  (draw-text "A-TEXT" "6. Opsi segmen 1-OPT (+1,10 m/lt) bersifat opsional untuk menutup sisi kanan dekat KM." 15300 4250 155 "L")
  (draw-text "A-TEXT" "7. Tinggi railing H = 1000 mm. Untuk lantai baja/deck, base plate dilas ke balok tepi." 15300 3750 155 "L")
  (draw-text "A-TEXT" "8. Cetak kertas A3: gunakan skala plot 1:100 (Fit = OFF, Model Space 1 mm = 1 unit)." 15300 3250 155 "L")
  (draw-text "A-DIM"  "   Cek ulang panjang aktual 20 ft (6058 mm) & 40 ft (12192 mm) ISO sebelum fabrikasi." 15300 2700 145 "L")
  (draw-text "A-DIM"  "   Tangga akses naik ke Lt. 2 tidak termasuk pada gambar referensi ini." 15300 2200 145 "L")

  ;; Kop Gambar / Title Block
  (draw-rect "0-BORDER" 28600 1100 40900 8100)
  (draw-line "0-BORDER" 28600 6600 40900 6600)
  (draw-line "0-BORDER" 28600 4600 40900 4600)
  (draw-line "0-BORDER" 28600 2950 40900 2950)
  (draw-line "0-BORDER" 35200 1100 35200 4600)
  (draw-line "0-BORDER" 38200 1100 38200 2950)

  (draw-text "A-DIM"  "PROYEK" 29000 7600 145 "L")
  (draw-text "A-TEXT" "MODIFIKASI KONTAINER 20 ft + KM + 40 ft (2 LANTAI)" 29000 7000 205 "L")
  (draw-text "A-DIM"  "JUDUL GAMBAR" 29000 6150 145 "L")
  (draw-text "A-TEXT" "DENAH, ELEVASI 2 LANTAI, DETAIL & BOQ" 29000 5550 235 "L")
  (draw-text "A-TEXT" "RAILING EXPANDED METAL 2028 (61,60 m)" 29000 5000 205 "L")

  (draw-text "A-DIM"  "DIBUAT DENGAN" 29000 4150 135 "L")
  (draw-text "A-TEXT" "AutoCAD 2021 (GemCAD)" 29000 3550 185 "L")
  (draw-text "A-DIM"  "SKALA (PLOT A3)" 35500 4150 135 "L")
  (draw-text "A-TEXT" "1:100 / 1:50 / 1:20" 35500 3550 160 "L")

  (draw-text "A-DIM"  "TANGGAL" 29000 2500 135 "L")
  (draw-text "A-TEXT" "22 Des 2026" 29000 1800 185 "L")
  (draw-text "A-DIM"  "SATUAN" 35500 2500 135 "L")
  (draw-text "A-TEXT" "mm" 35500 1800 210 "L")
  (draw-text "A-DIM"  "NO. / REV" 38450 2500 135 "L")
  (draw-text "A-TEXT" "A-101 / R1" 38450 1800 185 "L")

  ;; Zoom Extents
  (command-s "_.ZOOM" "_E")
  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_RAILING selesai: 2 lantai (61.60 m base + 2.20 m opsional).\n")
)
