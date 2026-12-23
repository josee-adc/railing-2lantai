;; ============================================================================
;; MODEL 3D LENGKAP AUTOCAD — ATAP BENTUK L MIRING KE DALAM + SNI OVERLAPPING
;; KEDUA SAYAP MIRING 10.0° (slope = 0.1763) KE ARAH DALAM (TERAS/COURTYARD)!
;;   - Sayap A (40 ft + KM + Seg 4): miring 10° ke KIRI (-X)
;;   - Sayap B (20 ft + Seg 1/2/3 + Tangga Back 20 ft): miring 10° ke DEPAN (-Y)
;;   - Karena kemiringan SAMA (10.0°) & elevasi tepi bawah SAMA (Z = 7950 mm),
;;     kedua sayap bertemu SEMPURNA di garis diagonal 45° (Talang Jurai Dalam /
;;     Valley Gutter SNI lebar 400 mm + overlapping atap >=150 mm tiap sisi!)
;;   - Standar Overlapping SNI pada model:
;;       * Kemiringan       : 10.0° (standar tropis min. 5-10°, ideal >=10°)
;;       * End-lap (panjang): 250 mm (min. SNI 200 mm utk 10-14° + sealant)
;;       * Side-lap (lebar) : 1 gelombang (~85-100 mm)
;;       * Valley overlap   : 150 mm masuk ke sayap talang jurai 400 mm
;;       * Downspout PVC    : Ø4" di sudut dalam K4 (X=ox+5500, Y=oy+11550)
;;   - TANPA kolom atap C1-C8! Parkir & teras 100% terbuka!
;;   - 6 kolom kritis balkon K1-K6 (Merah) & Railing R3 (NO baseplate/anchor)
;;   - Tangga 2 lantai sisi back 20 ft terlindungi penuh!
;; File: build_3d_atap_L_sni.lsp | Satuan: mm
;; ============================================================================

(vl-load-com)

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

(defun set-lay (name)
  (setvar "CLAYER" name)
)

(defun box3d (lay x1 y1 z1 x2 y2 z2 / xa xb ya yb za zb)
  (setq xa (float (min x1 x2)) xb (float (max x1 x2)))
  (setq ya (float (min y1 y2)) yb (float (max y1 y2)))
  (setq za (float (min z1 z2)) zb (float (max z1 z2)))
  (if (and (> (- xb xa) 1.0) (> (- yb ya) 1.0) (> (- zb za) 1.0))
    (progn
      (set-lay lay)
      (command-s "_.BOX"
        (list xa ya za)
        (list xb yb zb)
      )
    )
  )
)

(defun sloped-bar-xz (lay x1 z1 x2 z2 y1 y2 h_v / depth)
  (setq depth (float (abs (- y2 y1))))
  (set-lay lay)
  (command-s "_.UCS" "_X" "90")
  (command-s "_.PLINE"
    (list (float x1) (float z1) (float (- y1)))
    (list (float x2) (float z2) (float (- y1)))
    (list (float x2) (float (+ z2 h_v)) (float (- y1)))
    (list (float x1) (float (+ z1 h_v)) (float (- y1)))
    "_C"
  )
  (command-s "_.EXTRUDE" (entlast) "" (float (- depth)))
  (command-s "_.UCS" "_W")
  (entlast)
)

(defun sloped-bar-yz (lay y1 z1 y2 z2 x1 x2 h_v / depth)
  (setq depth (float (abs (- x2 x1))))
  (set-lay lay)
  (command-s "_.UCS" "_Y" "-90")
  (command-s "_.PLINE"
    (list (float z1) (float y1) (float (- x1)))
    (list (float z2) (float y2) (float (- x1)))
    (list (float (+ z2 h_v)) (float y2) (float (- x1)))
    (list (float (+ z1 h_v)) (float y1) (float (- x1)))
    "_C"
  )
  (command-s "_.EXTRUDE" (entlast) "" (float (- depth)))
  (command-s "_.UCS" "_W")
  (entlast)
)

;; Slice solid ent sepanjang bidang vertikal diagonal 45°: (x - x0) = (y - y0)
;; keep_pt = titik di sisi yang ingin DIPERTAHANKAN!
(defun slice-45 (ent x0 y0 keep_pt / p1 p2 p3)
  (setq p1 (list (float x0) (float y0) 0.0))
  (setq p2 (list (+ (float x0) 1000.0) (+ (float y0) 1000.0) 0.0))
  (setq p3 (list (float x0) (float y0) 1000.0))
  (command-s "_.SLICE" ent "" "_3" p1 p2 p3 keep_pt)
)

(defun diag-web-xz (lay x1 z1 x2 z2 y_c w_y t_p / dx dz L nx nz y0)
  (setq dx (- (float x2) (float x1)))
  (setq dz (- (float z2) (float z1)))
  (setq L (sqrt (+ (* dx dx) (* dz dz))))
  (if (> L 5.0)
    (progn
      (setq nx (* -0.5 t_p (/ dz L)))
      (setq nz (*  0.5 t_p (/ dx L)))
      (setq y0 (- (float y_c) (* 0.5 w_y)))
      (set-lay lay)
      (command-s "_.UCS" "_X" "90")
      (command-s "_.PLINE"
        (list (+ x1 nx) (+ z1 nz) (- y0))
        (list (+ x2 nx) (+ z2 nz) (- y0))
        (list (- x2 nx) (- z2 nz) (- y0))
        (list (- x1 nx) (- z1 nz) (- y0))
        "_C"
      )
      (command-s "_.EXTRUDE" (entlast) "" (float (- w_y)))
      (command-s "_.UCS" "_W")
    )
  )
)

(defun diag-web-yz (lay y1 z1 y2 z2 x_c w_x t_p / dy dz L ny nz x0)
  (setq dy (- (float y2) (float y1)))
  (setq dz (- (float z2) (float z1)))
  (setq L (sqrt (+ (* dy dy) (* dz dz))))
  (if (> L 5.0)
    (progn
      (setq ny (*  0.5 t_p (/ dz L)))
      (setq nz (* -0.5 t_p (/ dy L)))
      (setq x0 (- (float x_c) (* 0.5 w_x)))
      (set-lay lay)
      (command-s "_.UCS" "_Y" "-90")
      (command-s "_.PLINE"
        (list (+ z1 nz) (+ y1 ny) (- x0))
        (list (+ z2 nz) (+ y2 ny) (- x0))
        (list (- z2 nz) (- y2 ny) (- x0))
        (list (- z1 nz) (- y1 ny) (- x0))
        "_C"
      )
      (command-s "_.EXTRUDE" (entlast) "" (float (- w_x)))
      (command-s "_.UCS" "_W")
    )
  )
)

;; ---- Rumus Elevasi SAMA PERSIS (Slope = 10.0° = tan 10° = 0.176327) ----
;; Sudut dalam L: (x0, y0) = (ox + 5500, oy + 11550) => Z_low = 7950 mm
(defun roof-z-A (x ox / )
  (+ 7950.0 (* (- (float x) (+ ox 5500.0)) 0.176327))
)
(defun roof-z-B (y oy / )
  (+ 7950.0 (* (- (float y) (+ oy 11550.0)) 0.176327))
)

;; ---- Kisi Railing R3 ----
(defun draw-mesh-bars-x (pos xL xR zB zT / w sx n i)
  (setq w (- xR xL))
  (setq n (max 2 (fix (/ w 180.0))))
  (setq i 1)
  (while (< i n)
    (setq sx (+ xL (* i (/ w (float n)))))
    (box3d "3D-RAIL-MESH" (- sx 4) (- pos 4) zB (+ sx 4) (+ pos 4) zT)
    (setq i (1+ i))
  )
  (foreach frac '(0.33 0.67)
    (box3d "3D-RAIL-MESH" xL (- pos 4) (+ zB (* frac (- zT zB)) -4)
                          xR (+ pos 4) (+ zB (* frac (- zT zB)) 4))
  )
)

(defun draw-mesh-bars-y (pos yL yR zB zT / w sy n i)
  (setq w (- yR yL))
  (setq n (max 2 (fix (/ w 180.0))))
  (setq i 1)
  (while (< i n)
    (setq sy (+ yL (* i (/ w (float n)))))
    (box3d "3D-RAIL-MESH" (- pos 4) (- sy 4) zB (+ pos 4) (+ sy 4) zT)
    (setq i (1+ i))
  )
  (foreach frac '(0.33 0.67)
    (box3d "3D-RAIL-MESH" (- pos 4) yL (+ zB (* frac (- zT zB)) -4)
                          (+ pos 4) yR (+ zB (* frac (- zT zB)) 4))
  )
)

(defun rail-seg-3d (axis pos a1 a2 z0 bay_pts / p_prev p_cur xL xR yL yR)
  (if (= axis "X")
    (progn
      (box3d "3D-RAIL-MAIN" a1 (- pos 30) (+ z0 960) a2 (+ pos 30) (+ z0 1000))
      (box3d "3D-RAIL-MAIN" a1 (- pos 30) (+ z0 100) a2 (+ pos 30) (+ z0 140))
      (box3d "3D-RAIL-MAIN" a1 (- pos 20) (+ z0 840) a2 (+ pos 20) (+ z0 860))
      (foreach p bay_pts
        (box3d "3D-RAIL-POST" (- p 20) (- pos 30) z0 (+ p 20) (+ pos 30) (+ z0 960))
      )
      (setq p_prev (car bay_pts))
      (foreach p_cur (cdr bay_pts)
        (setq xL (+ p_prev 20) xR (- p_cur 20))
        (draw-mesh-bars-x pos xL xR (+ z0 140) (+ z0 840))
        (setq p_prev p_cur)
      )
    )
    (progn
      (box3d "3D-RAIL-MAIN" (- pos 30) a1 (+ z0 960) (+ pos 30) a2 (+ z0 1000))
      (box3d "3D-RAIL-MAIN" (- pos 30) a1 (+ z0 100) (+ pos 30) a2 (+ z0 140))
      (box3d "3D-RAIL-MAIN" (- pos 20) a1 (+ z0 840) (+ pos 20) a2 (+ z0 860))
      (foreach p bay_pts
        (box3d "3D-RAIL-POST" (- pos 30) (- p 20) z0 (+ pos 30) (+ p 20) (+ z0 960))
      )
      (setq p_prev (car bay_pts))
      (foreach p_cur (cdr bay_pts)
        (setq yL (+ p_prev 20) yR (- p_cur 20))
        (draw-mesh-bars-y pos yL yR (+ z0 140) (+ z0 840))
        (setq p_prev p_cur)
      )
    )
  )
)

;; Kolom Kritis Balkon K1-K6 (Merah)
(defun draw-crit-col (cx cy z_g z_f1 z_f2 / )
  (box3d "3D-CONC" (- cx 300) (- cy 300) 0 (+ cx 300) (+ cy 300) z_g)
  (box3d "3D-RIM-BEAM" (- cx 110) (- cy 110) z_g (+ cx 110) (+ cy 110) (+ z_g 14))
  (box3d "3D-COL-NEW" (- cx 50) (- cy 50) (+ z_g 14) (+ cx 50) (+ cy 50) z_f2)
  (box3d "3D-COL-NEW" (- cx 85) (- cy 85) (- z_f1 160) (+ cx 85) (+ cy 85) (- z_f1 100))
  (box3d "3D-COL-NEW" (- cx 85) (- cy 85) (- z_f2 160) (+ cx 85) (+ cy 85) (- z_f2 100))
)

;; Kuda-kuda Rendah Sayap A (40 ft + KM) — miring 10° ke KIRI (-X)
;; Dipotong rapi sampai garis diagonal valley 45° bila di zona KM!
(defun draw-truss-wingA (yc ox oy / xL xR zL zR x1 x2 z2)
  (setq xL (+ ox 5500.0))
  ;; Jangan melewati garis 45° di sudut KM: x_min = x0 + (yc - y0)
  (if (> yc (+ oy 11550.0))
    (setq xL (max xL (+ ox 5500.0 (- yc (+ oy 11550.0)))))
  )
  (setq xR (+ ox 9750.0))
  (if (> (- xR xL) 300.0)
    (progn
      (setq zL (roof-z-A xL ox))
      (setq zR (roof-z-A xR ox))
      (sloped-bar-xz "3D-ROOF-TRUSS" xL (- zL 75) xR (- zR 75) (- yc 37.5) (+ yc 37.5) 75)
      (box3d "3D-ROOF-TRUSS" (max xL (+ ox 7000)) (- yc 37.5) 8150 xR (+ yc 37.5) 8225)
      (if (< xL (+ ox 6800))
        (diag-web-xz "3D-ROOF-WEB" (+ xL 100) (- (roof-z-A (+ xL 100) ox) 65)
                                   (+ ox 7000) 8020 yc 50.0 50.0)
      )
      (foreach x_off '(7000 7800 8600 9400 9750)
        (setq x1 (+ ox x_off))
        (if (>= x1 xL)
          (box3d "3D-ROOF-WEB" (- x1 25) (- yc 25) 8225 (+ x1 25) (+ yc 25) (- (roof-z-A x1 ox) 75))
        )
      )
    )
  )
)

;; Kuda-kuda Rendah Sayap B (20 ft + tangga back) — miring 10° ke DEPAN (-Y)
(defun draw-truss-wingB (xc ox oy / yF yB zF zB y1)
  (setq yF (+ oy 11550.0))
  ;; Bila di zona kanan KM (xc > ox+5500), mulai tepat di garis valley 45°!
  (if (> xc (+ ox 5500.0))
    (setq yF (+ oy 11550.0 (- xc (+ ox 5500.0))))
  )
  (setq yB (+ oy 17450.0))
  (if (> (- yB yF) 300.0)
    (progn
      (setq zF (roof-z-B yF oy))
      (setq zB (roof-z-B yB oy))
      (sloped-bar-yz "3D-ROOF-TRUSS" yF (- zF 75) yB (- zB 75) (- xc 37.5) (+ xc 37.5) 75)
      (box3d "3D-ROOF-TRUSS" (- xc 37.5) (max yF (+ oy 13000)) 8150 (+ xc 37.5) (+ oy 15600) 8225)
      ;; Diagonal kantilever depan (Seg 3)
      (if (< yF (+ oy 12800))
        (diag-web-yz "3D-ROOF-WEB" (+ yF 100) (- (roof-z-B (+ yF 100) oy) 65)
                                   (+ oy 13000) 8020 xc 50.0 50.0)
      )
      ;; Diagonal kantilever belakang (menopang atap di atas tangga back 20 ft!)
      (diag-web-yz "3D-ROOF-WEB" (+ oy 17300) (- (roof-z-B (+ oy 17300) oy) 65)
                                 (+ oy 15600) 8020 xc 50.0 50.0)
      (foreach y_off '(13000 13850 14750 15600 16500 17450)
        (setq y1 (+ oy y_off))
        (if (>= y1 yF)
          (box3d "3D-ROOF-WEB" (- xc 25) (- y1 25) 8225 (+ xc 25) (+ y1 25) (- (roof-z-B y1 oy) 75))
        )
      )
    )
  )
)

;; Tangga 2 Lantai Sisi Back 20 ft
(defun build-stair-flight-3d (x0 z0 y_in n_risers rise_tot tread_a n_posts /
                              r_h tot_run x1 z1 y_out i px0 pz0 frac post_x post_z)
  (setq r_h (/ (float rise_tot) (float n_risers)))
  (setq tot_run (* (1- n_risers) (float tread_a)))
  (setq x1 (+ x0 tot_run))
  (setq z1 (+ z0 (float rise_tot)))
  (setq y_out (+ y_in 710.0))

  (sloped-bar-xz "3D-STAIR-STR" x0 (- z0 155) x1 (- z1 155) y_in (+ y_in 55) 145)
  (sloped-bar-xz "3D-STAIR-STR" x0 (- z0 155) x1 (- z1 155) (- y_out 55) y_out 145)
  (setq i 1)
  (while (< i n_risers)
    (setq px0 (+ x0 (* (1- i) tread_a)))
    (setq pz0 (+ z0 (* i r_h)))
    (box3d "3D-STAIR-TREAD" (- px0 15) (+ y_in 55) (- pz0 44) (+ px0 tread_a) (- y_out 55) pz0)
    (setq i (1+ i))
  )
  (sloped-bar-xz "3D-RAIL-MAIN" x0 (+ z0 860) x1 (+ z1 860) (- y_out 57) (+ y_out 3) 40)
  (sloped-bar-xz "3D-RAIL-MAIN" x0 (+ z0 740) x1 (+ z1 740) (- y_out 47) (- y_out 7) 20)
  (sloped-bar-xz "3D-RAIL-MAIN" x0 (+ z0 100) x1 (+ z1 100) (- y_out 47) (- y_out 7) 20)
  (setq i 0)
  (while (<= i n_posts)
    (setq frac (/ (float i) (float n_posts)))
    (setq post_x (+ x0 (* frac tot_run)))
    (setq post_z (+ z0 (* frac (float rise_tot))))
    (box3d "3D-RAIL-POST" (- post_x 20) (- y_out 57) (- post_z 40) (+ post_x 20) (+ y_out 3) (+ post_z 860))
    (setq i (1+ i))
  )
)

;; Balkon Lt.1 / Lt.2 + UNP 100 @800 + Railing R3 (NO baseplate/anchor)
(defun build-floor-3d (z0 seg1_mode / ox oy x y)
  (setq ox 1000.0 oy 1000.0)
  (foreach x '(0 800 1600 2400 3200 4000 4800 5600 6400 7100)
    (box3d "3D-UNP-EXST" (+ ox x -25) (+ oy 15600) (- z0 100) (+ ox x 25) (+ oy 16600) z0)
  )
  (foreach y '(15800 15000 14200 13400 12600 12000)
    (box3d "3D-UNP-EXST" ox (+ oy y -25) (- z0 100) (+ ox 1000) (+ oy y 25) z0)
  )
  (foreach x '(800 1600 2400 3200 4000 4800 5600 6000)
    (box3d "3D-UNP-EXST" (+ ox x -25) (+ oy 12000) (- z0 100) (+ ox x 25) (+ oy 13000) z0)
  )
  (foreach y '(11200 10400 9600 8800 8000 7200 6400 5600 4800 4000 3200 2400 1600 800 0)
    (box3d "3D-UNP-EXST" (+ ox 6000) (+ oy y -25) (- z0 100) (+ ox 7000) (+ oy y 25) z0)
  )
  (box3d "3D-DECK" ox (+ oy 15600) (- z0 20) (+ ox 7100) (+ oy 16600) z0)
  (box3d "3D-DECK" ox (+ oy 13000) (- z0 20) (+ ox 1000) (+ oy 15600) z0)
  (box3d "3D-DECK" ox (+ oy 12000) (- z0 20) (+ ox 7000) (+ oy 13000) z0)
  (box3d "3D-DECK" (+ ox 6000) oy (- z0 20) (+ ox 7000) (+ oy 12000) z0)
  (box3d "3D-RIM-BEAM" ox (+ oy 16525) (- z0 150) (+ ox 7100) (+ oy 16625) z0)
  (box3d "3D-RIM-BEAM" (- ox 25) (+ oy 12000) (- z0 150) (+ ox 75) (+ oy 16625) z0)
  (box3d "3D-RIM-BEAM" ox (+ oy 11975) (- z0 150) (+ ox 6075) (+ oy 12075) z0)
  (box3d "3D-RIM-BEAM" (+ ox 5975) (- oy 25) (- z0 150) (+ ox 6075) (+ oy 12075) z0)
  (box3d "3D-RIM-BEAM" (+ ox 5975) (- oy 25) (- z0 150) (+ ox 7000) (+ oy 75) z0)

  (if (= seg1_mode "LT1")
    (progn
      (rail-seg-3d "X" (+ oy 16600) ox (+ ox 2850) z0
        (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 2850)))
      (rail-seg-3d "X" (+ oy 16600) (+ ox 3850) (+ ox 7100) z0
        (mapcar '(lambda (v) (+ ox v)) '(3850 4800 5600 6400 7100)))
    )
    (rail-seg-3d "X" (+ oy 16600) ox (+ ox 7100) z0
      (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3200 4000 4800 5600 6400 7100)))
  )
  (rail-seg-3d "Y" ox (+ oy 12000) (+ oy 16600) z0
    (mapcar '(lambda (v) (+ oy v)) '(12000 12600 13400 14200 15000 15800 16600)))
  (rail-seg-3d "X" (+ oy 12000) ox (+ ox 6000) z0
    (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3200 4000 4800 5600 6000)))
  (rail-seg-3d "Y" (+ ox 6000) oy (+ oy 12000) z0
    (mapcar '(lambda (v) (+ oy v)) '(0 800 1600 2400 3200 4000 4800 5600 6400 7200 8000 8800 9600 10400 11200 12000)))
  (rail-seg-3d "X" oy (+ ox 6000) (+ ox 7000) z0
    (list (+ ox 6000) (+ ox 7000)))
)

;; ============================================================================
;; MAIN ROUTINE: c:BUILD_3D_ATAP_L_SNI
;; ============================================================================
(defun c:BUILD_3D_ATAP_L_SNI ( / old_os old_cmd ox oy x0 y0 z_g z_f1 z_f2 z_ctop z_sp y_st
                                 xp yp zp zL zR zF zB entA entB entV)
  (setq old_os (getvar "OSMODE"))
  (setq old_cmd (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (setvar "OSMODE" 0)
  (setvar "FILEDIA" 0)
  (setvar "CMDDIA" 0)
  (setvar "INSUNITS" 4)
  (setvar "FACETRES" 2.0)

  (mk-layer "3D-CONTAINER"   253 "Continuous" 25)
  (mk-layer "3D-EXST-COL"    250 "Continuous" 35)
  (mk-layer "3D-UNP-EXST"    144 "Continuous" 25)
  (mk-layer "3D-DECK"        94  "Continuous" 18)
  (mk-layer "3D-RIM-BEAM"    40  "Continuous" 35)
  (mk-layer "3D-COL-NEW"     1   "Continuous" 50)
  (mk-layer "3D-CONC"        252 "Continuous" 25)
  (mk-layer "3D-RAIL-MAIN"   250 "Continuous" 35)
  (mk-layer "3D-RAIL-POST"   30  "Continuous" 35)
  (mk-layer "3D-RAIL-MESH"   254 "Continuous" 13)
  (mk-layer "3D-STAIR-STR"   5   "Continuous" 40)
  (mk-layer "3D-STAIR-TREAD" 4   "Continuous" 35)
  (mk-layer "3D-STAIR-SUP"   6   "Continuous" 40)
  (mk-layer "3D-GROUND"      96  "Continuous" 18)
  ;; Atap L 45° Mitered SNI
  (mk-layer "3D-ROOF-BEAM"   162 "Continuous" 45)
  (mk-layer "3D-ROOF-TRUSS"  5   "Continuous" 45)
  (mk-layer "3D-ROOF-WEB"    140 "Continuous" 25)
  (mk-layer "3D-ROOF-PURLIN" 92  "Continuous" 25)
  (mk-layer "3D-ROOF-VALLEY" 1   "Continuous" 40) ;; Talang Jurai Dalam 400 mm (MERAH-TEGAS)
  (mk-layer "3D-ROOF-GUTTER" 4   "Continuous" 30) ;; Talang & Pipa Buang Ø4" (CYAN)
  (mk-layer "3D-ROOF-FASCIA" 250 "Continuous" 40) ;; Lisplang/Fascia Anti-Tampias
  (mk-layer "3D-ROOF-SHEET"  8   "Continuous" 13) ;; Penutup Atap UPVC/Spandek
  (mk-layer "3D-ROOF-LAP"    40  "Continuous" 25) ;; Garis Penanda End-Lap SNI 250 mm

  (setq ox 1000.0 oy 1000.0)
  (setq x0 (+ ox 5500.0))  ;; Titik sudut dalam L (Valley start)
  (setq y0 (+ oy 11550.0))
  (setq z_g    800.0)
  (setq z_f1  2800.0)
  (setq z_f2  5400.0)
  (setq z_ctop 8000.0)
  (setq z_sp  8150.0)
  (setq y_st (+ oy 16650.0))

  ;; 1. Pelat Tanah
  (box3d "3D-GROUND" 0 0 (- z_g 40) 11800 19800 z_g)

  ;; 2. Kolom Eksisting Bawah Kontainer
  (box3d "3D-EXST-COL" (+ ox 1000) (+ oy 13000) z_g (+ ox 1200) (+ oy 13200) z_f1)
  (box3d "3D-EXST-COL" (+ ox 6900) (+ oy 13000) z_g (+ ox 7100) (+ oy 13200) z_f1)
  (box3d "3D-EXST-COL" (+ ox 1000) (+ oy 15400) z_g (+ ox 1200) (+ oy 15600) z_f1)
  (box3d "3D-EXST-COL" (+ ox 6900) (+ oy 15400) z_g (+ ox 7100) (+ oy 15600) z_f1)
  (box3d "3D-EXST-COL" (+ ox 7000) (+ oy 0)     z_g (+ ox 7200) (+ oy 200)   z_f1)
  (box3d "3D-EXST-COL" (+ ox 9200) (+ oy 0)     z_g (+ ox 9400) (+ oy 200)   z_f1)
  (box3d "3D-EXST-COL" (+ ox 7000) (+ oy 6000)  z_g (+ ox 7200) (+ oy 6200)  z_f1)
  (box3d "3D-EXST-COL" (+ ox 9200) (+ oy 6000)  z_g (+ ox 9400) (+ oy 6200)  z_f1)
  (box3d "3D-EXST-COL" (+ ox 7000) (+ oy 11800) z_g (+ ox 7200) (+ oy 12000) z_f1)
  (box3d "3D-EXST-COL" (+ ox 9200) (+ oy 11800) z_g (+ ox 9400) (+ oy 12000) z_f1)

  ;; 3. Kontainer Eksisting 20 ft + KM + 40 ft
  (box3d "3D-CONTAINER" (+ ox 1000) (+ oy 13000) z_f1 (+ ox 7100) (+ oy 15600) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 1000) (+ oy 13000) z_f2 (+ ox 7100) (+ oy 15600) z_ctop)
  (box3d "3D-CONTAINER" (+ ox 7000) (+ oy 12000) z_f1 (+ ox 9400) (+ oy 15600) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) (+ oy 12000) z_f2 (+ ox 9400) (+ oy 15600) z_ctop)
  (box3d "3D-CONTAINER" (+ ox 7000) oy z_f1 (+ ox 9400) (+ oy 12000) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) oy z_f2 (+ ox 9400) (+ oy 12000) z_ctop)

  ;; 4. Balkon Lt.1 & Lt.2 + Railing R3 (Las Langsung, Tanpa Baseplate/Anchor)
  (build-floor-3d z_f1 "LT1")
  (build-floor-3d z_f2 "LT2")

  ;; 5. 6 Kolom Kritis Balkon K1-K6 (Merah)
  (draw-crit-col ox           (+ oy 16600) z_g z_f1 z_f2)
  (draw-crit-col (+ ox 7100)  (+ oy 16600) z_g z_f1 z_f2)
  (draw-crit-col ox           (+ oy 12000) z_g z_f1 z_f2)
  (draw-crit-col (+ ox 6000)  (+ oy 12000) z_g z_f1 z_f2)
  (draw-crit-col (+ ox 6000)  (+ oy 6400)  z_g z_f1 z_f2)
  (draw-crit-col (+ ox 6000)  oy           z_g z_f1 z_f2)

  ;; 6. Tangga 2 Lantai Sisi Belakang (Back) 20 ft
  (build-stair-flight-3d (+ ox 350) z_g y_st 11 2000 250 3)
  (box3d "3D-STAIR-TREAD" (+ ox 2850) y_st (- z_f1 100) (+ ox 3850) (+ y_st 710) z_f1)
  (rail-seg-3d "X" (+ y_st 680) (+ ox 2850) (+ ox 3850) z_f1 (list (+ ox 2850) (+ ox 3850)))
  (box3d "3D-STAIR-SUP" (+ ox 2850) (+ y_st 630) z_g (+ ox 2930) (+ y_st 710) (- z_f1 100))
  (box3d "3D-STAIR-SUP" (+ ox 3770) (+ y_st 630) z_g (+ ox 3850) (+ y_st 710) (- z_f1 100))
  (build-stair-flight-3d (+ ox 3850) z_f1 y_st 14 2600 250 4)
  (box3d "3D-STAIR-TREAD" (+ ox 7100) y_st (- z_f2 100) (+ ox 8100) (+ y_st 710) z_f2)
  (box3d "3D-STAIR-TREAD" (+ ox 7100) (+ oy 15600) (- z_f2 100) (+ ox 8100) y_st z_f2)
  (rail-seg-3d "X" (+ y_st 680) (+ ox 7100) (+ ox 8100) z_f2 (list (+ ox 7100) (+ ox 8100)))
  (rail-seg-3d "Y" (+ ox 8070) (+ oy 15600) (+ y_st 680) z_f2 (list (+ oy 15600) (+ oy 16500) (+ y_st 680)))
  (box3d "3D-STAIR-SUP" (+ ox 8020) (+ y_st 630) z_g (+ ox 8100) (+ y_st 710) (- z_f2 100))

  ;; ==========================================================================
  ;; 7. **ATAP BENTUK L MIRING KE DALAM (10.0° SAMA) + 45° VALLEY GUTTER SNI**
  ;; ==========================================================================

  ;; 7A. Balok Spreader WF 150x75 di atas ISO Corner Casting Kontainer Lt. 2
  (box3d "3D-ROOF-BEAM" (+ ox 6960) (- oy 200) z_ctop (+ ox 7040) (+ oy 15650) z_sp)
  (box3d "3D-ROOF-BEAM" (+ ox 9360) (- oy 200) z_ctop (+ ox 9440) (+ oy 15650) z_sp)
  (box3d "3D-ROOF-BEAM" ox (+ oy 12960) z_ctop (+ ox 9440) (+ oy 13040) z_sp)
  (box3d "3D-ROOF-BEAM" ox (+ oy 15560) z_ctop (+ ox 9440) (+ oy 15640) z_sp)

  ;; 7B. Rafter/Truss Sayap A (40 ft + KM) — dipotong otomatis di garis 45°
  (foreach y '(0 2400 4800 7200 9600 12000 14400)
    (draw-truss-wingA (+ oy y) ox oy)
  )
  ;; Gording CNP 100 Sayap A (stop tepat di garis 45° valley)
  (foreach x_off '(5500 6250 7000 7850 8650 9400 9750)
    (setq xp (+ ox x_off))
    (setq zp (roof-z-A xp ox))
    (box3d "3D-ROOF-PURLIN" (- xp 22) (- oy 300) zp (+ xp 22) (+ y0 (- xp x0)) (+ zp 100))
  )

  ;; 7C. Rafter/Truss Sayap B (20 ft + tangga back + Landing Lt.2) — miring 10° ke DEPAN (-Y)
  (foreach x '(0 1000 3000 5000 7000 8400 9750)
    (draw-truss-wingB (+ ox x) ox oy)
  )
  ;; Gording CNP 100 Sayap B (stop tepat di garis 45° valley bila di zona kanan)
  (foreach y_off '(11550 12300 13000 13850 14750 15600 16500 17450)
    (setq yp (+ oy y_off))
    (setq zp (roof-z-B yp oy))
    (box3d "3D-ROOF-PURLIN" (- ox 400) (- yp 22) zp (min (+ ox 9750) (+ x0 (- yp y0))) (+ yp 22) (+ zp 100))
  )

  ;; 7D. Penutup Atap Sayap A & Sayap B — **TRUE 45° MITERED SLICE**!
  ;;     Sayap A sheet (keep sisi kanan-bawah: x - x0 > y - y0)
  (setq zL (+ (roof-z-A (+ ox 5500) ox) 100))
  (setq zR (+ (roof-z-A (+ ox 9750) ox) 100))
  (setq entA (sloped-bar-xz "3D-ROOF-SHEET" (+ ox 5460) zL (+ ox 9820) zR (- oy 350) (+ oy 16000) 35))
  (slice-45 entA x0 y0 (list (+ ox 9000) (+ oy 4000) 8500.0))

  ;;     Sayap B sheet (keep sisi kiri-atas: y - y0 > x - x0)
  (setq zF (+ (roof-z-B (+ oy 11550) oy) 100))
  (setq zB (+ (roof-z-B (+ oy 17450) oy) 100))
  (setq entB (sloped-bar-yz "3D-ROOF-SHEET" (+ oy 11510) zF (+ oy 17500) zB (- ox 450) (+ ox 9820) 35))
  (slice-45 entB x0 y0 (list (+ ox 3000) (+ oy 15000) 8500.0))

  ;; 7E. **Strip Penanda End-Lap SNI 250 mm** (pada tengah panjang kedua sayap sebagai referensi tukang!)
  ;;     Sayap A (lembar 2 overlap di X = ox+7750..8000 = 250 mm!)
  (sloped-bar-xz "3D-ROOF-LAP" (+ ox 7750) (+ (roof-z-A (+ ox 7750) ox) 136)
                               (+ ox 8000) (+ (roof-z-A (+ ox 8000) ox) 136)
                               (- oy 320) (+ y0 2250) 8)
  ;;     Sayap B (lembar 2 overlap di Y = oy+14500..14750 = 250 mm!)
  (sloped-bar-yz "3D-ROOF-LAP" (+ oy 14500) (+ (roof-z-B (+ oy 14500) oy) 136)
                               (+ oy 14750) (+ (roof-z-B (+ oy 14750) oy) 136)
                               (- ox 420) (+ x0 2950) 8)

  ;; 7F. **Talang Jurai Dalam (Valley Gutter SNI lebar 400 mm!)** di sepanjang diagonal 45°!
  (set-lay "3D-ROOF-VALLEY")
  ;; Batang talang 400 mm dari (x0, y0, Z=8000) ke (x0+4250, y0+4250, Z=8749)
  (command-s "_.LINE" (list x0 y0 8010.0) (list (+ x0 4250) (+ y0 4250) 8760.0) "")
  ;; Visual 3D solid pita talang jurai (di bawah overlap 150 mm atap kiri-kanan)
  (foreach s '(0 400 800 1200 1600 2000 2400 2800 3200 3600 4000)
    (box3d "3D-ROOF-VALLEY"
      (+ x0 s -140) (+ y0 s -140) (+ 7940.0 (* s 0.176327))
      (+ x0 s 140)  (+ y0 s 140)  (+ 8050.0 (* s 0.176327)))
  )

  ;; 7G. Lisplang / Fascia Anti-Tampias (220 mm keliling) & Talang Dalam + Pipa Buang Ø4" di K4!
  ;;     Sayap A fascia kiri & depan
  (box3d "3D-ROOF-FASCIA" (+ ox 5420) (- oy 350) (- zL 220) (+ ox 5460) (+ oy 11520) (+ zL 45))
  (sloped-bar-xz "3D-ROOF-FASCIA" (+ ox 5420) (- zL 220) (+ ox 9820) (- zR 220) (- oy 385) (- oy 345) 265)
  ;;     Sayap B fascia depan, belakang & samping kiri
  (box3d "3D-ROOF-FASCIA" (- ox 450) (+ oy 11470) (- zF 220) (+ ox 5460) (+ oy 11510) (+ zF 45))
  (box3d "3D-ROOF-FASCIA" (- ox 450) (+ oy 17490) (- zB 320) (+ ox 9820) (+ oy 17530) (+ zB 45))
  (sloped-bar-yz "3D-ROOF-FASCIA" (+ oy 11470) (- zF 220) (+ oy 17530) (- zB 320) (- ox 485) (- ox 445) 265)
  ;;     Talang dalam menghadap teras (Sayap A & Sayap B)
  (box3d "3D-ROOF-GUTTER" (+ ox 5460) (- oy 320) (- zL 110) (+ ox 5580) (+ oy 11550) (- zL 10))
  (box3d "3D-ROOF-GUTTER" (- ox 420) (+ oy 11510) (- zF 110) (+ ox 5580) (+ oy 11630) (- zF 10))
  ;;     Pipa Buang Air Hujan (Downspout Ø4" = 110 mm) turun vertikal tepat di sudut K4!
  (box3d "3D-ROOF-GUTTER" (+ ox 5480) (+ oy 11520) z_g (+ ox 5590) (+ oy 11630) (- zL 10))

  ;; Default view: Isometric depan-kiri (terlihat jelas 2 sayap miring ke DALAM + valley 45° + downspout!)
  (command-s "_.VPOINT" "_non" "-1.15,-1.40,0.75")
  (command-s "_.ZOOM" "_E")

  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_3D_ATAP_L_SNI selesai: 2 sayap miring 10° ke DALAM + valley 45° SNI!\n")
)
