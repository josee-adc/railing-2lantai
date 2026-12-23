;; ============================================================================
;; GAMBAR KERJA TANGGA BESI 2 LANTAI (DASAR -> LT.1 = 2m, LT.1 -> LT.2 = 2,6m)
;; Standar Indonesia (Blondel 2O+A) | Penampang Pijakan: 600 x 250 mm
;; Railing selaras Rev R1: Hollow 60x40 / 40x20 + Expanded Metal 2028
;; File: build_tangga.lsp | Sheet: A-102 / R0 | Satuan: mm (Plot A3 @ 1:100)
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

(defun draw-pline (lay pts closed / lst)
  (setq lst (list
    '(0 . "LWPOLYLINE")
    '(100 . "AcDbEntity")
    (cons 8 lay)
    '(100 . "AcDbPolyline")
    (cons 90 (length pts))
    (cons 70 (if closed 1 0))
  ))
  (foreach p pts
    (setq lst (append lst (list (cons 10 (list (float (car p)) (float (cadr p)))))))
  )
  (entmake lst)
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
  (setq tick (* txth 0.52))
  (setq xm (* 0.5 (+ x1 x2)))
  (setq yt (+ ydim (* txth 0.42)))
  (draw-line lay x1 yref x1 (if (> ydim yref) (+ ydim tick) (- ydim tick)))
  (draw-line lay x2 yref x2 (if (> ydim yref) (+ ydim tick) (- ydim tick)))
  (draw-line lay x1 ydim x2 ydim)
  (draw-line lay (- x1 tick) (- ydim tick) (+ x1 tick) (+ ydim tick))
  (draw-line lay (- x2 tick) (- ydim tick) (+ x2 tick) (+ ydim tick))
  (draw-text "A-TEXT" label xm yt txth "C")
)

(defun draw-dim-v (lay y1 y2 xref xdim label txth side / tick ym)
  (setq tick (* txth 0.52))
  (setq ym (* 0.5 (+ y1 y2)))
  (draw-line lay xref y1 (if (> xdim xref) (+ xdim tick) (- xdim tick)) y1)
  (draw-line lay xref y2 (if (> xdim xref) (+ xdim tick) (- xdim tick)) y2)
  (draw-line lay xdim y1 xdim y2)
  (draw-line lay (- xdim tick) (- y1 tick) (+ xdim tick) (+ y1 tick))
  (draw-line lay (- xdim tick) (- y2 tick) (+ xdim tick) (+ y2 tick))
  (if (= side "L")
    (draw-text "A-TEXT" label (- xdim (* txth 0.5)) ym txth "MR")
    (draw-text "A-TEXT" label (+ xdim (* txth 0.5)) ym txth "ML")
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

;; ---- Helper: Gambar Tampak Samping 1 Flight Tangga + Railing R1 ----
;; ox, oy = titik dasar depan anak tangga ke-1 (EL lantai bawah)
;; n_risers = jumlah tanjakan (mis. 11 atau 14)
;; rise_tot = tinggi total mm (mis. 2000 atau 2600)
;; tread_a = lebar pijakan mm (250)
;; sc = faktor skala visual (2.0 = EXACT 1:50 pada A3 @ 1:100)
;; n_posts = jumlah segmen railing (posts = n_posts+1)
(defun draw-stair-flight (ox oy n_risers rise_tot tread_a sc lbl_bot lbl_top lbl_ang n_posts /
                          r_h a_w tot_run tot_h i x1 y1 x2 y2 dx dy ang_len ux uy nx ny
                          str_d p_dx p_dy rx0 ry0 rx1 ry1 rail_h post_x post_y
                          h_hand h_gap h_sub h_bot t_idx px0 py0 px1 py1
                          q0x q0y q1x q1y k frac m0x m0y m1x m1y)
  (setq r_h (/ (float rise_tot) (float n_risers)))
  (setq a_w (float tread_a))
  (setq tot_run (* (1- n_risers) a_w)) ;; jumlah pijakan = n_risers - 1
  (setq tot_h (float rise_tot))

  ;; Vektor arah miring sepanjang garis nosing (n_risers * tread_a, rise_tot)
  (setq dx (* n_risers a_w sc))
  (setq dy (* tot_h sc))
  (setq ang_len (sqrt (+ (* dx dx) (* dy dy))))
  (setq ux (/ dx ang_len))
  (setq uy (/ dy ang_len))
  ;; Normal mengarah ke bawah-kanan (untuk tebal stringer UNP 120)
  (setq nx uy)
  (setq ny (- ux))
  (setq str_d (* 120.0 sc)) ;; UNP 120

  ;; Slab lantai bawah & lantai atas
  (draw-rect "A-CONC" (- ox 900) (- oy (* 150 sc)) (+ ox (* 500 sc)) oy)
  (draw-line "A-CONC" (- ox 750) (- oy (* 150 sc)) (- ox 350) oy)
  (draw-line "A-CONC" (- ox 250) (- oy (* 150 sc)) (+ ox 150) oy)
  (draw-rect "A-CONC" (+ ox (* tot_run sc)) (+ oy (* tot_h sc) (* -150 sc))
                      (+ ox (* tot_run sc) 1100) (+ oy (* tot_h sc)))
  (draw-line "A-CONC" (+ ox (* tot_run sc) 150) (+ oy (* tot_h sc) (* -150 sc))
                      (+ ox (* tot_run sc) 550) (+ oy (* tot_h sc)))

  ;; Stringer / Ibu Tangga UNP 120 (di bawah garis nosing)
  (setq x1 ox)
  (setq y1 oy)
  (setq x2 (+ ox (* tot_run sc)))
  (setq y2 (+ oy (* tot_h sc)))
  ;; Offset bawah 20 mm di bawah nosing & ketebalan 120 mm
  (draw-pline "A-STEEL"
    (list
      (list (+ x1 (* nx (* 15 sc))) (+ y1 (* ny (* 15 sc))))
      (list (+ x2 (* nx (* 15 sc))) (+ y2 (* ny (* 15 sc))))
      (list (+ x2 (* nx (+ str_d (* 15 sc)))) (+ y2 (* ny (+ str_d (* 15 sc)))))
      (list (+ x1 (* nx (+ str_d (* 15 sc)))) (+ y1 (* ny (+ str_d (* 15 sc)))))
    )
    t
  )
  ;; Garis flange dalam UNP 120 (visual flange 10 mm)
  (draw-line "A-STEEL-THIN"
    (+ x1 (* nx (* 25 sc))) (+ y1 (* ny (* 25 sc)))
    (+ x2 (* nx (* 25 sc))) (+ y2 (* ny (* 25 sc))))
  (draw-line "A-STEEL-THIN"
    (+ x1 (* nx (+ str_d (* 5 sc)))) (+ y1 (* ny (+ str_d (* 5 sc))))
    (+ x2 (* nx (+ str_d (* 5 sc)))) (+ y2 (* ny (+ str_d (* 5 sc)))))

  ;; Base plate bawah (150x8) & header plate atas (150x8)
  (draw-rect "A-POST" (- ox (* 40 sc)) oy (+ ox (* 140 sc)) (+ oy (* 10 sc)))
  (draw-rect "A-POST" (+ x2 (* -10 sc)) (- y2 (* 150 sc)) (+ x2 (* 10 sc)) y2)

  ;; Anak Tangga (Pijakan 600x250 mm, plat bordes + rangka siku L40x40x4)
  (setq i 1)
  (while (< i n_risers)
    (setq px0 (+ ox (* (1- i) a_w sc)))
    (setq py0 (+ oy (* i r_h sc)))
    (setq px1 (+ ox (* i a_w sc)))
    ;; Pijakan tebal 44 mm (siku 40 + bordes 4) + nosing depan menjorok 20 mm
    (draw-rect "A-TREAD" (- px0 (* 15 sc)) (- py0 (* 44 sc)) px1 py0)
    ;; Garis plat atas bordes t=4 mm
    (draw-line "A-TREAD" (- px0 (* 15 sc)) (- py0 (* 5 sc)) px1 (- py0 (* 5 sc)))
    ;; Garis riset virtual (optrede) putus-putus tipis
    (draw-line "A-GRID-SEC" px0 (- py0 (* r_h sc)) px0 py0)
    (setq i (1+ i))
  )
  ;; Riser terakhir menuju lantai atas
  (setq px0 (+ ox (* (1- n_risers) a_w sc)))
  (draw-line "A-GRID-SEC" px0 (+ oy (* (1- n_risers) r_h sc)) px0 (+ oy (* tot_h sc)))

  ;; Railing Tangga Miring (Selaras Rev R1: H=900 vertikal dari nosing!)
  (setq h_hand (* 900.0 sc)) ;; puncak handrail
  (setq h_gap  (* 860.0 sc)) ;; bawah handrail 60x40
  (setq h_sub  (* 760.0 sc)) ;; palang atas 40x20 (celah 100 mm!)
  (setq h_bot  (* 100.0 sc)) ;; palang bawah 40x20 (celah 100 mm dari nosing!)

  (setq rx0 ox)
  (setq ry0 (+ oy (* 0.5 r_h sc)))
  (setq rx1 (+ ox (* tot_run sc)))
  (setq ry1 (+ oy (* tot_h sc)))

  ;; Handrail miring Hollow 60x40 (40 mm tebal vertikal)
  (draw-pline "A-RAIL-MAIN"
    (list
      (list rx0 (+ oy h_gap))
      (list rx1 (+ y2 h_gap))
      (list rx1 (+ y2 h_hand))
      (list rx0 (+ oy h_hand))
    )
    t
  )
  ;; Palang atas miring Hollow 40x20 (20 mm tebal)
  (draw-pline "A-RAIL-MAIN"
    (list
      (list rx0 (+ oy (- h_sub (* 20 sc))))
      (list rx1 (+ y2 (- h_sub (* 20 sc))))
      (list rx1 (+ y2 h_sub))
      (list rx0 (+ oy h_sub))
    )
    t
  )
  ;; Palang bawah miring Hollow 40x20 (20 mm tebal)
  (draw-pline "A-RAIL-MAIN"
    (list
      (list rx0 (+ oy h_bot))
      (list rx1 (+ y2 h_bot))
      (list rx1 (+ y2 (+ h_bot (* 20 sc))))
      (list rx0 (+ oy (+ h_bot (* 20 sc))))
    )
    t
  )

  ;; Tiang vertikal Hollow 60x40 (muka 40 mm) + Expanded Metal 2028 diagonal
  (setq i 0)
  (while (<= i n_posts)
    (setq frac (/ (float i) (float n_posts)))
    (setq post_x (+ rx0 (* frac (- rx1 rx0))))
    (setq post_y (+ oy (* frac (- y2 oy))))
    (draw-rect "A-RAIL-MAIN" (- post_x (* 20 sc)) post_y (+ post_x (* 20 sc)) (+ post_y h_gap))
    (setq i (1+ i))
  )

  ;; Pattern Expanded Metal 2028 diagonal presisi mengikuti kemiringan frame
  (setq k 1)
  (setq t_idx (fix (/ tot_run 120.0)))
  (while (< k t_idx)
    (setq frac (/ (float k) (float t_idx)))
    (setq m0x (+ rx0 (* frac (- rx1 rx0))))
    (setq m0y (+ oy (* frac (- y2 oy)) h_bot (* 20 sc)))
    ;; Garis miring / ke kanan atas (berhenti tepat di palang atas)
    (setq q0x (+ rx0 (* (min 1.0 (+ frac (/ 1.0 t_idx))) (- rx1 rx0))))
    (setq q0y (+ oy (* (min 1.0 (+ frac (/ 1.0 t_idx))) (- y2 oy)) (- h_sub (* 20 sc))))
    (draw-line "A-RAIL-MESH" m0x m0y q0x q0y)
    ;; Garis miring \ ke kiri atas (berhenti tepat di palang atas)
    (setq q1x (+ rx0 (* (max 0.0 (- frac (/ 1.0 t_idx))) (- rx1 rx0))))
    (setq q1y (+ oy (* (max 0.0 (- frac (/ 1.0 t_idx))) (- y2 oy)) (- h_sub (* 20 sc))))
    (draw-line "A-RAIL-MESH" m0x m0y q1x q1y)
    (setq k (1+ k))
  )

  ;; Datum Elevasi
  (draw-text "A-DIM" lbl_bot (- ox 150) (+ oy 100) 140 "MR")
  (draw-text "A-DIM" lbl_top (+ x2 180) (+ y2 120) 140 "ML")
  ;; Sudut kemiringan
  (draw-text "A-POST" lbl_ang (+ ox (* 0.35 tot_run sc)) (+ oy (* 0.14 tot_h sc)) 145 "C")
  ;; Label tinggi handrail vertikal di ujung atas
  (draw-dim-v "A-DIM" y2 (+ y2 h_hand) (+ x2 120) (+ x2 560) "900" 135 "R")

  ;; Dimensi Total Rise (kiri) & Total Run (bawah)
  (draw-dim-v "A-DIM" oy y2 (- ox 100) (- ox 1200) (itoa rise_tot) 155 "L")
  (draw-dim-h "A-DIM" ox x2 (- oy (* 150 sc)) (- oy 850)
    (strcat (itoa (1- n_risers)) " x 250 = " (itoa (fix tot_run))) 145)
  ;; Note 1 anak tangga
  (draw-text "A-TEXT"
    (strcat (itoa n_risers) " tanjakan @ " (rtos r_h 2 1) " mm  |  " (itoa (1- n_risers)) " pijakan @ 250 mm")
    (+ ox (* 0.5 tot_run sc)) (- oy 1350) 135 "C")
)

;; ============================================================================
;; MAIN ROUTINE: c:BUILD_TANGGA
;; ============================================================================
(defun c:BUILD_TANGGA ( / old_os old_cmd ox oy sd)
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

  ;; Setup Layer Engineering AutoCAD (ACI Colors optimal untuk PDF & layar)
  (mk-layer "0-BORDER"     7   "Continuous" 50)
  (mk-layer "A-STEEL"      30  "Continuous" 50)
  (mk-layer "A-STEEL-THIN" 30  "Continuous" 20)
  (mk-layer "A-TREAD"      144 "Continuous" 40)
  (mk-layer "A-RAIL-MAIN"  96  "Continuous" 35)
  (mk-layer "A-RAIL-MESH"  251 "Continuous" 13)
  (mk-layer "A-POST"       1   "Continuous" 35)
  (mk-layer "A-CONC"       250 "Continuous" 25)
  (mk-layer "A-DIM"        144 "Continuous" 18)
  (mk-layer "A-TEXT"       7   "Continuous" 25)
  (mk-layer "A-GRID-SEC"   252 "DASHED"     18)
  (mk-layer "A-HIDDEN"     251 "DASHED"     20)
  (mk-layer "A-TABLE"      7   "Continuous" 25)

  ;; ==========================================================================
  ;; 0. BORDER LEMBAR A3 @ 1:100 (42000 x 29700 mm)
  ;; ==========================================================================
  (draw-rect "0-BORDER" 0 0 42000 29700)
  (draw-rect "0-BORDER" 900 900 41100 28800)
  (draw-rect "0-BORDER" 1100 1100 40900 28600)

  (draw-text "A-TEXT" "GAMBAR KERJA (SHOP DRAWING) - TANGGA BESI 2 LANTAI & DETAIL PIJAKAN" 1500 27850 440 "L")
  (draw-text "A-DIM"  "DASAR->LT.1 (H=2000 mm) & LT.1->LT.2 (H=2600 mm) | STANDAR INDONESIA (BLONDEL) | PIJAKAN 600 x 250 mm" 1500 27280 210 "L")
  (draw-line "0-BORDER" 1100 26950 40900 26950)

  ;; Pembagi zona atas (Elevasi Tangga 1 vs Tangga 2)
  (draw-line "0-BORDER" 18500 15600 18500 26950)
  ;; Pembagi horizontal atas vs tengah
  (draw-line "0-BORDER" 1100 15600 40900 15600)
  ;; Pembagi zona tengah (Detail Pijakan vs Tabel SNI & BOQ)
  (draw-line "0-BORDER" 16300 8100 16300 15600)
  ;; Pembagi horizontal tengah vs bawah
  (draw-line "0-BORDER" 1100 8100 40900 8100)
  ;; Pembagi zona bawah (Catatan vs Kop Gambar)
  (draw-line "0-BORDER" 28200 1100 28200 8100)

  ;; ==========================================================================
  ;; 1. TAMPAK SAMPING TANGGA 1: DASAR -> LT. 1 (H = 2000 mm, SKALA 1:50 -> sc=2.0)
  ;; ==========================================================================
  (draw-text "A-TEXT" "1. TANGGA 1: DASAR -> LT. 1 (H = 2000 mm)" 1550 26250 265 "L")
  (draw-text "A-DIM"  "SKALA 1:50  |  11 TANJAKAN @ 181,8 mm  |  10 PIJAKAN @ 250 mm  |  RUN 2500 mm" 1550 25820 155 "L")

  (draw-stair-flight 5200.0 17750.0 11 2000 250 2.0 "EL. %%p0.000" "EL. +2.000" "36,0%%d" 3)

  ;; ==========================================================================
  ;; 2. TAMPAK SAMPING TANGGA 2: LT. 1 -> LT. 2 (H = 2600 mm, SKALA 1:50 -> sc=2.0)
  ;; ==========================================================================
  (draw-text "A-TEXT" "2. TANGGA 2: LT. 1 -> LT. 2 (H = 2600 mm)" 19100 26250 265 "L")
  (draw-text "A-DIM"  "SKALA 1:50  |  14 TANJAKAN @ 185,7 mm  |  13 PIJAKAN @ 250 mm  |  RUN 3250 mm" 19100 25820 155 "L")

  (draw-stair-flight 23400.0 17550.0 14 2600 250 2.0 "EL. +2.000" "EL. +4.600" "36,6%%d" 4)

  ;; ==========================================================================
  ;; 3. DETAIL PENAMPANG PIJAKAN 600 x 250 mm (SKALA 1:10 -> sd = 10.0!)
  ;; ==========================================================================
  (draw-text "A-TEXT" "3. DETAIL PENAMPANG PIJAKAN 600 x 250 mm" 1550 15000 250 "L")
  (draw-text "A-DIM"  "SKALA 1:10  |  PLAT BORDES t=3-4 mm + RANGKA SIKU L 40x40x4 mm" 1550 14580 150 "L")

  ;; --- 3A. Tampak Atas Pijakan (600 x 250 mm @ sc=10 -> 6000 x 2500!) ---
  (setq ox 2150.0 oy 11350.0 sd 10.0)
  (draw-text "A-TEXT" "A. TAMPAK ATAS PIJAKAN (600 x 250)" (+ ox 3000) (+ oy 2800) 150 "C")

  ;; Stringer UNP 120 kiri & kanan (flange 55 mm -> 550 units)
  (draw-rect "A-STEEL" (- ox 550) (- oy 250) ox (+ oy 2750))
  (draw-rect "A-STEEL" (+ ox 6000) (- oy 250) (+ ox 6550) (+ oy 2750))
  ;; Garis badan web UNP
  (draw-line "A-STEEL-THIN" (- ox 70) (- oy 250) (- ox 70) (+ oy 2750))
  (draw-line "A-STEEL-THIN" (+ ox 6070) (- oy 250) (+ ox 6070) (+ oy 2750))

  ;; Pijakan Plat Bordes 600 x 250 mm
  (draw-rect "A-TREAD" ox oy (+ ox 6000) (+ oy 2500))
  ;; Garis tersembunyi rangka siku L40x40 keliling & 1 rusuk pengaku tengah
  (draw-rect "A-HIDDEN" (+ ox 40) (+ oy 40) (+ ox 5960) (+ oy 2460))
  (draw-line "A-HIDDEN" (+ ox 2800) oy (+ ox 2800) (+ oy 2500))
  (draw-line "A-HIDDEN" (+ ox 3200) oy (+ ox 3200) (+ oy 2500))
  ;; Garis anti-slip bordes sederhana (pattern strip)
  (draw-line "A-RAIL-MESH" (+ ox 450) (+ oy 450) (+ ox 800) (+ oy 800))
  (draw-line "A-RAIL-MESH" (+ ox 1350) (+ oy 450) (+ ox 1700) (+ oy 800))
  (draw-line "A-RAIL-MESH" (+ ox 2150) (+ oy 1650) (+ ox 2500) (+ oy 2000))
  (draw-line "A-RAIL-MESH" (+ ox 3650) (+ oy 1650) (+ ox 4000) (+ oy 2000))
  (draw-line "A-RAIL-MESH" (+ ox 4550) (+ oy 450) (+ ox 4900) (+ oy 800))
  (draw-line "A-RAIL-MESH" (+ ox 5150) (+ oy 1650) (+ ox 5500) (+ oy 2000))
  ;; 4 baut pengikat M12 ke cleat stringer
  (draw-circle "A-POST" (+ ox 180) (+ oy 550) 80)
  (draw-circle "A-POST" (+ ox 180) (+ oy 1950) 80)
  (draw-circle "A-POST" (+ ox 5820) (+ oy 550) 80)
  (draw-circle "A-POST" (+ ox 5820) (+ oy 1950) 80)

  ;; Dimensi Tampak Atas
  (draw-dim-h "A-DIM" ox (+ ox 6000) oy (- oy 650) "600 mm (LEBAR PIJAKAN)" 145)
  (draw-dim-h "A-DIM" (- ox 550) (+ ox 6550) (- oy 250) (- oy 1150) "710 mm (LEBAR LUAR UNP 120)" 135)
  (draw-dim-v "A-DIM" oy (+ oy 2500) (+ ox 6550) (+ ox 7100) "250" 145 "R")

  ;; --- 3B. Potongan Melintang A-A Pijakan (250 mm x tinggi 44 mm, sc=10!) ---
  (setq ox 12150.0 oy 11650.0 sd 10.0)
  (draw-text "A-TEXT" "B. POTONGAN MELINTANG (ARAH 250)" (+ ox 1250) (+ oy 1600) 145 "C")
  ;; Plat Bordes atas t=4 mm (40 units) + tekuk nosing depan turun 30 mm (300 units)
  (draw-pline "A-TREAD"
    (list
      (list (- ox 300) (- oy 300))
      (list (- ox 300) 11690)
      (list (+ ox 2500) 11690)
      (list (+ ox 2500) 11650)
      (list (- ox 260) 11650)
      (list (- ox 260) (- oy 300))
    )
    t
  )
  ;; Rangka Siku L 40x40x4 depan & belakang (di bawah plat)
  (draw-pline "A-STEEL"
    (list (list ox oy) (list (+ ox 400) oy) (list (+ ox 400) (- oy 40)) (list (+ ox 40) (- oy 40))
          (list (+ ox 40) (- oy 400)) (list ox (- oy 400))) t)
  (draw-pline "A-STEEL"
    (list (list (+ ox 2500) oy) (list (+ ox 2100) oy) (list (+ ox 2100) (- oy 40)) (list (+ ox 2460) (- oy 40))
          (list (+ ox 2460) (- oy 400)) (list (+ ox 2500) (- oy 400))) t)
  ;; Rusuk tengah siku L40x40x4
  (draw-rect "A-HIDDEN" (+ ox 1050) (- oy 400) (+ ox 1450) oy)
  ;; Dimensi Potongan Melintang
  (draw-dim-h "A-DIM" ox (+ ox 2500) (+ oy 40) (+ oy 560) "250 mm" 140)
  (draw-dim-v "A-DIM" (- oy 300) (+ oy 40) (- ox 300) (- ox 650) "34" 125 "L")
  (draw-dim-v "A-DIM" (- oy 400) (+ oy 40) (+ ox 2500) (+ ox 2900) "44" 125 "R")
  (draw-text "A-DIM" "NOSING TEKUK" (+ ox 1250) (- oy 950) 120 "C")
  (draw-text "A-DIM" "PLAT BORDES t=3-4 mm" (+ ox 1250) (- oy 1250) 120 "C")
  (draw-text "A-DIM" "SIKU L 40x40x4 + 1 RUSUK" (+ ox 1250) (- oy 1550) 120 "C")
  (draw-text "A-DIM" "4x BAUT M12 KE UNP 120" (+ ox 1250) (- oy 1850) 120 "C")

  ;; ==========================================================================
  ;; 4. TABEL CEK STANDAR INDONESIA (SNI / BLONDEL) (X=16750..27900, Y=8600..15100)
  ;; ==========================================================================
  (draw-text "A-TEXT" "4. PERHITUNGAN & CEK STANDAR INDONESIA" 16750 15000 220 "L")
  (setq ox 16750.0 oy 14550.0)
  (draw-rect "A-TABLE" ox (- oy 5000) (+ ox 11200) oy)
  (draw-line "A-TABLE" ox (- oy 580) (+ ox 11200) (- oy 580))
  ;; Cols: Parameter(3600) | Tangga 1(2100) | Tangga 2(2100) | Standar ID(3400)
  (draw-line "A-TABLE" (+ ox 3600) oy (+ ox 3600) (- oy 5000))
  (draw-line "A-TABLE" (+ ox 5700) oy (+ ox 5700) (- oy 5000))
  (draw-line "A-TABLE" (+ ox 7800) oy (+ ox 7800) (- oy 5000))
  ;; 7 Rows
  (draw-line "A-TABLE" ox (- oy 1130) (+ ox 11200) (- oy 1130))
  (draw-line "A-TABLE" ox (- oy 1680) (+ ox 11200) (- oy 1680))
  (draw-line "A-TABLE" ox (- oy 2230) (+ ox 11200) (- oy 2230))
  (draw-line "A-TABLE" ox (- oy 2780) (+ ox 11200) (- oy 2780))
  (draw-line "A-TABLE" ox (- oy 3330) (+ ox 11200) (- oy 3330))
  (draw-line "A-TABLE" ox (- oy 3880) (+ ox 11200) (- oy 3880))
  (draw-line "A-TABLE" ox (- oy 4430) (+ ox 11200) (- oy 4430))

  (draw-text "A-DIM" "PARAMETER"       (+ ox 1800) (- oy 290) 138 "M")
  (draw-text "A-DIM" "T1 (2,0 m)"      (+ ox 4650) (- oy 290) 138 "M")
  (draw-text "A-DIM" "T2 (2,6 m)"      (+ ox 6750) (- oy 290) 138 "M")
  (draw-text "A-DIM" "STANDAR / CEK"   (+ ox 9500) (- oy 290) 138 "M")

  (draw-text "A-TEXT" "Tinggi total (H)"      (+ ox 120) (- oy 855)  132 "ML")
  (draw-text "A-TEXT" "2000 mm"               (+ ox 4650) (- oy 855) 132 "M")
  (draw-text "A-TEXT" "2600 mm"               (+ ox 6750) (- oy 855) 132 "M")
  (draw-text "A-TEXT" "Sesuai req."           (+ ox 9500) (- oy 855) 128 "M")

  (draw-text "A-TEXT" "Jml tanjakan / pijakan" (+ ox 120) (- oy 1405) 128 "ML")
  (draw-text "A-TEXT" "11 / 10 bh"            (+ ox 4650) (- oy 1405) 132 "M")
  (draw-text "A-TEXT" "14 / 13 bh"            (+ ox 6750) (- oy 1405) 132 "M")
  (draw-text "A-TEXT" "Total 23 pijakan"      (+ ox 9500) (- oy 1405) 125 "M")

  (draw-text "A-TEXT" "Optrede (O) tinggi"    (+ ox 120) (- oy 1955) 132 "ML")
  (draw-text "A-TEXT" "181,8 mm"              (+ ox 4650) (- oy 1955) 132 "M")
  (draw-text "A-TEXT" "185,7 mm"              (+ ox 6750) (- oy 1955) 132 "M")
  (draw-text "A-RAIL-MAIN" "150-200 mm (OK)"  (+ ox 9500) (- oy 1955) 125 "M")

  (draw-text "A-TEXT" "Aantrede (A) injakan"  (+ ox 120) (- oy 2505) 132 "ML")
  (draw-text "A-TEXT" "250 mm"                (+ ox 4650) (- oy 2505) 132 "M")
  (draw-text "A-TEXT" "250 mm"                (+ ox 6750) (- oy 2505) 132 "M")
  (draw-text "A-RAIL-MAIN" "Min 240-250 (OK)" (+ ox 9500) (- oy 2505) 125 "M")

  (draw-text "A-TEXT" "Blondel (2O + A)"      (+ ox 120) (- oy 3055) 132 "ML")
  (draw-text "A-TEXT" "613,6 mm"              (+ ox 4650) (- oy 3055) 132 "M")
  (draw-text "A-TEXT" "621,4 mm"              (+ ox 6750) (- oy 3055) 132 "M")
  (draw-text "A-RAIL-MAIN" "590-650 mm (OK)"  (+ ox 9500) (- oy 3055) 125 "M")

  (draw-text "A-TEXT" "Sudut kemiringan"      (+ ox 120) (- oy 3605) 132 "ML")
  (draw-text "A-TEXT" "36,0%%d"               (+ ox 4650) (- oy 3605) 132 "M")
  (draw-text "A-TEXT" "36,6%%d"               (+ ox 6750) (- oy 3605) 132 "M")
  (draw-text "A-RAIL-MAIN" "30-38%%d (OK)"    (+ ox 9500) (- oy 3605) 125 "M")

  (draw-text "A-TEXT" "Panjang datar (Run)"   (+ ox 120) (- oy 4155) 132 "ML")
  (draw-text "A-TEXT" "2500 mm"               (+ ox 4650) (- oy 4155) 132 "M")
  (draw-text "A-TEXT" "3250 mm"               (+ ox 6750) (- oy 4155) 132 "M")
  (draw-text "A-TEXT" "Tng handrail 900"      (+ ox 9500) (- oy 4155) 122 "M")

  (draw-text "A-TEXT" "Lebar pijakan bersih"  (+ ox 120) (- oy 4715) 132 "ML")
  (draw-text "A-TEXT" "600 mm"                (+ ox 4650) (- oy 4715) 132 "M")
  (draw-text "A-TEXT" "600 mm"                (+ ox 6750) (- oy 4715) 132 "M")
  (draw-text "A-POST" "Servis/kompak*"        (+ ox 9500) (- oy 4715) 125 "M")

  ;; ==========================================================================
  ;; 5. TABEL ESTIMASI MATERIAL / BOQ 2 TANGGA (X=28450..40550, Y=8600..15100)
  ;; ==========================================================================
  (draw-text "A-TEXT" "5. ESTIMASI MATERIAL / BOQ (T1 + T2)" 28450 15000 220 "L")
  (setq ox 28450.0 oy 14550.0)
  (draw-rect "A-TABLE" ox (- oy 5000) (+ ox 12100) oy)
  (draw-line "A-TABLE" ox (- oy 580) (+ ox 12100) (- oy 580))
  ;; Cols: Item(4200) | Spesifikasi(4500) | Qty(3400)
  (draw-line "A-TABLE" (+ ox 4200) oy (+ ox 4200) (- oy 5000))
  (draw-line "A-TABLE" (+ ox 8700) oy (+ ox 8700) (- oy 5000))
  (draw-line "A-TABLE" ox (- oy 1130) (+ ox 12100) (- oy 1130))
  (draw-line "A-TABLE" ox (- oy 1680) (+ ox 12100) (- oy 1680))
  (draw-line "A-TABLE" ox (- oy 2230) (+ ox 12100) (- oy 2230))
  (draw-line "A-TABLE" ox (- oy 2780) (+ ox 12100) (- oy 2780))
  (draw-line "A-TABLE" ox (- oy 3330) (+ ox 12100) (- oy 3330))
  (draw-line "A-TABLE" ox (- oy 3880) (+ ox 12100) (- oy 3880))
  (draw-line "A-TABLE" ox (- oy 4430) (+ ox 12100) (- oy 4430))

  (draw-text "A-DIM" "ITEM MATERIAL"   (+ ox 2100) (- oy 290) 138 "M")
  (draw-text "A-DIM" "SPESIFIKASI"     (+ ox 6450) (- oy 290) 138 "M")
  (draw-text "A-DIM" "QTY (T1 + T2)"   (+ ox 10400) (- oy 290) 138 "M")

  (draw-text "A-TEXT" "UNP 120 (Ibu Tangga)" (+ ox 120) (- oy 855)  128 "ML")
  (draw-text "A-TEXT" "6m (2x3,45m + 2x4,45m)" (+ ox 4320) (- oy 855) 122 "ML")
  (draw-text "A-TEXT" "15,8 m (4 btg*)"       (+ ox 10400) (- oy 855) 128 "M")

  (draw-text "A-TEXT" "Plat Bordes t=3-4 mm" (+ ox 120) (- oy 1405) 128 "ML")
  (draw-text "A-TEXT" "1,2 x 2,4 m (23 pjk 600x280)" (+ ox 4320) (- oy 1405) 118 "ML")
  (draw-text "A-TEXT" "2 lembar"              (+ ox 10400) (- oy 1405) 130 "M")

  (draw-text "A-TEXT" "Besi Siku L 40x40x4"  (+ ox 120) (- oy 1955) 128 "ML")
  (draw-text "A-TEXT" "6m (rangka 23 pijakan)" (+ ox 4320) (- oy 1955) 122 "ML")
  (draw-text "A-TEXT" "50 m (9 btg)"          (+ ox 10400) (- oy 1955) 130 "M")

  (draw-text "A-TEXT" "Hollow 60x40 mm"      (+ ox 120) (- oy 2505) 128 "ML")
  (draw-text "A-TEXT" "6m (handrail+18 tiang, 2 sisi)" (+ ox 4320) (- oy 2505) 116 "ML")
  (draw-text "A-TEXT" "32,6 m (7 btg)"        (+ ox 10400) (- oy 2505) 130 "M")

  (draw-text "A-TEXT" "Hollow 40x20 mm"      (+ ox 120) (- oy 3055) 128 "ML")
  (draw-text "A-TEXT" "6m (palang atas/bwh, 2 sisi)" (+ ox 4320) (- oy 3055) 116 "ML")
  (draw-text "A-TEXT" "31,0 m (7 btg)"        (+ ox 10400) (- oy 3055) 130 "M")

  (draw-text "A-TEXT" "Expanded Metal 2028"  (+ ox 120) (- oy 3605) 128 "ML")
  (draw-text "A-TEXT" "1,2 x 2,4 m (2 sisi miring)" (+ ox 4320) (- oy 3605) 118 "ML")
  (draw-text "A-TEXT" "9,3 m2 (5-6 lbr)"      (+ ox 10400) (- oy 3605) 128 "M")

  (draw-text "A-TEXT" "Base Plate & Header"  (+ ox 120) (- oy 4155) 128 "ML")
  (draw-text "A-TEXT" "150x150x8 & 150x120x8 mm" (+ ox 4320) (- oy 4155) 118 "ML")
  (draw-text "A-TEXT" "4 + 4 pcs"             (+ ox 10400) (- oy 4155) 130 "M")

  (draw-text "A-TEXT" "Baut & Dynabolt M12"  (+ ox 120) (- oy 4715) 128 "ML")
  (draw-text "A-TEXT" "M12 pijakan + angkur dasar" (+ ox 4320) (- oy 4715) 118 "ML")
  (draw-text "A-TEXT" "92 + 32 pcs"           (+ ox 10400) (- oy 4715) 128 "M")

  (draw-text "A-DIM" "*Tanpa sambung las di tengah stringer (1 btg 6m per bentang). Bila 1 sisi dinding, railing -50%." 16750 8950 120 "L")

  ;; ==========================================================================
  ;; 6. CATATAN TEKNIS & KOP GAMBAR (X = 1100..40900, Y = 1100..8100)
  ;; ==========================================================================
  (draw-text "A-TEXT" "6. CATATAN TEKNIS & STANDAR INDONESIA (SNI)" 1550 7400 215 "L")
  (draw-text "A-TEXT" "1. Semua dimensi dalam milimeter (mm). Verifikasi elevasi aktual Dasar, Lt.1 & Lt.2 di lapangan." 1550 6750 150 "L")
  (draw-text "A-TEXT" "2. Tangga 1 (2,0 m): 11 tanjakan @ 181,8 mm / 10 pijakan @ 250 mm (2O+A = 613,6 mm, 36,0%%d)." 1550 6250 150 "L")
  (draw-text "A-TEXT" "3. Tangga 2 (2,6 m): 14 tanjakan @ 185,7 mm / 13 pijakan @ 250 mm (2O+A = 621,4 mm, 36,6%%d)." 1550 5750 150 "L")
  (draw-text "A-TEXT" "4. Selisih optrede T1 vs T2 hanya 3,9 mm (nyaman & aman, memenuhi batas toleransi < 5 mm)." 1550 5250 150 "L")
  (draw-text "A-TEXT" "5. *Catatan lebar 600 mm: sesuai permintaan (tangga kompak/servis). Standar SNI/PUPR hunian/" 1550 4750 150 "L")
  (draw-text "A-TEXT" "   evakuasi umum min. 800-900 mm. Pertimbangkan lebar 800-1000 mm bila ruang memungkinkan." 1550 4250 150 "L")
  (draw-text "A-TEXT" "6. Railing tangga selaras Sheet A-101 Rev R1 (Hollow 60x40 + 40x20 + Expanded Metal 2028)." 1550 3750 150 "L")
  (draw-text "A-TEXT" "7. Finishing: zinc chromate / epoxy primer + cat top coat Hitam Doff (matte black)." 1550 3250 150 "L")
  (draw-text "A-DIM"  "8. Cetak kertas A3 skala plot 1:100 (Fit = OFF): Tampak 1:50 | Detail Pijakan 1:10." 1550 2650 145 "L")
  (draw-text "A-DIM"  "   Opsional ibu tangga: Hollow 100x50x3 mm dapat menggantikan UNP 120 untuk beban ringan." 1550 2150 140 "L")

  ;; Kop Gambar / Title Block
  (draw-rect "0-BORDER" 28200 1100 40900 8100)
  (draw-line "0-BORDER" 28200 6600 40900 6600)
  (draw-line "0-BORDER" 28200 4600 40900 4600)
  (draw-line "0-BORDER" 28200 2950 40900 2950)
  (draw-line "0-BORDER" 35000 1100 35000 4600)
  (draw-line "0-BORDER" 38100 1100 38100 2950)

  (draw-text "A-DIM"  "PROYEK" 28600 7600 145 "L")
  (draw-text "A-TEXT" "MODIFIKASI KONTAINER 20 ft + KM + 40 ft (2 LANTAI)" 28600 7000 200 "L")
  (draw-text "A-DIM"  "JUDUL GAMBAR" 28600 6150 145 "L")
  (draw-text "A-TEXT" "TANGGA BESI 2 LANTAI (2,0 m & 2,6 m)" 28600 5550 225 "L")
  (draw-text "A-TEXT" "DETAIL PENAMPANG PIJAKAN 600 x 250 mm" 28600 5000 198 "L")

  (draw-text "A-DIM"  "DIBUAT DENGAN" 28600 4150 135 "L")
  (draw-text "A-TEXT" "AutoCAD 2021 (GemCAD)" 28600 3550 180 "L")
  (draw-text "A-DIM"  "SKALA (PLOT A3)" 35300 4150 135 "L")
  (draw-text "A-TEXT" "1:50 / 1:10" 35300 3550 175 "L")

  (draw-text "A-DIM"  "TANGGAL" 28600 2500 135 "L")
  (draw-text "A-TEXT" "22 Des 2026" 28600 1800 185 "L")
  (draw-text "A-DIM"  "SATUAN" 35300 2500 135 "L")
  (draw-text "A-TEXT" "mm" 35300 1800 210 "L")
  (draw-text "A-DIM"  "NO. / REV" 38350 2500 135 "L")
  (draw-text "A-TEXT" "A-102 / R0" 38350 1800 185 "L")

  (command-s "_.ZOOM" "_E")
  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_TANGGA selesai: T1(2.0m, 11R/10T) + T2(2.6m, 14R/13T) + Pijakan 600x250.\n")
)
