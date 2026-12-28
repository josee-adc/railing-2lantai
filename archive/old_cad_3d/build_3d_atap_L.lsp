;; ============================================================================
;; MODEL 3D LENGKAP AUTOCAD — ATAP BENTUK L RENDAH / ANTI-TAMPIAS (TANPA KOLOM!)
;; Mengikuti bentuk kontainer 20 ft + KM + 40 ft (Opsi 2 S-03, bebas kolom C1-C8)
;; Atap DIPERPENDEK & DITURUNKAN rapat di atas WF 150x75 spreader beam +
;;   lisplang/fascia 220 mm keliling agar air hujan tidak tampias ke selasar!
;;   - Sayap A (40 ft + KM + Seg 4 + overhang 500 mm):
;;       X = ox+5500 .. ox+9750 (4.25 m), Y = oy-300 .. oy+15650 (15.95 m)
;;       Tinggi puncak kanan = Z 8650 (+650 mm dr kontainer), ujung kiri Z 7950
;;       + fascia 220 mm -> bibir bawah Z 7730 (headroom Lt.2 = 2330 mm!)
;;   - Sayap B (20 ft + Seg 1/2/3 + Tangga Back 20 ft):
;;       X = ox-400 .. ox+7150 (7.55 m), Y = oy+11550 .. oy+17450 (5.90 m)
;;       Tinggi depan = Z 8780, ujung belakang (tangga) Z 7920
;;       + fascia 220 mm -> bibir bawah Z 7700 (headroom Lt.2 = 2300 mm!)
;;   - 6 Kolom kritis balkon K1-K6 (Merah) & Railing R3 (NO baseplate/anchor)
;;   - Tangga 2 lantai sisi back 20 ft terlindungi penuh dari hujan
;; File: build_3d_atap_L.lsp | Satuan: mm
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

;; ---- Rumus Elevasi Atap RENDAH / ANTI-TAMPIAS ----
;; Sayap A (40 ft + KM): X = ox+5500 .. ox+9750 (lebar 4250), turun ke kiri (-X)
;;   Di ox+5500 (overhang kiri): Z = 7950 | Di ox+7000 (40ft kiri): Z = 8197 | Di ox+9750 (kanan): Z = 8650
;;   Slope = 700 / 4250 = 0.1647 (9.35°) — rapat di atas kontainer!
(defun wingA-z-top (x ox / )
  (+ 7950.0 (* (- (float x) (+ ox 5500.0)) (/ 700.0 4250.0)))
)
;; Sayap B (20 ft + tangga back): Y = oy+11550 .. oy+17450 (panjang 5900), turun ke belakang (+Y)
;;   Di oy+17450 (tangga): Z = 7920 | Di oy+15600 (20ft blkg): Z = 8190 | Di oy+11550 (depan): Z = 8780
;;   Slope = 860 / 5900 = 0.1458 (8.3°) — rapat & lebih tinggi sedikit dr Sayap A di sudut KM!
(defun wingB-z-top (y oy / )
  (+ 7920.0 (* (- (+ oy 17450.0) (float y)) (/ 860.0 5900.0)))
)

;; ---- Helper: Kisi transparan Expanded Metal Railing ----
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

;; Kuda-kuda Rendah Sayap A (40 ft + KM) — X = ox+5500 .. ox+9750
;; Profil ramping menempel rapat di atas WF 150x75 (Z=8000..8150) & kantilever miring turun!
(defun draw-truss-wingA (yc ox / xL xR zL zR x1 x2 z2)
  (setq xL (+ ox 5500.0))
  (setq xR (+ ox 9750.0))
  (setq zL (wingA-z-top xL ox))
  (setq zR (wingA-z-top xR ox))

  ;; Rafter Utama Atas (SHS 75x75)
  (sloped-bar-xz "3D-ROOF-TRUSS" xL (- zL 75) xR (- zR 75) (- yc 37.5) (+ yc 37.5) 75)
  ;; Chord Bawah bagian dalam di atas kontainer (X = ox+7000 .. ox+9750, Z = 8150..8225)
  (box3d "3D-ROOF-TRUSS" (+ ox 7000) (- yc 37.5) 8150 xR (+ yc 37.5) 8225)
  ;; Pengaku Diagonal Kantilever kiri (X = ox+5500..7000) tarik turun ke sudut WF 150x75!
  (diag-web-xz "3D-ROOF-WEB" (+ ox 5600) (- (wingA-z-top (+ ox 5600) ox) 65)
                             (+ ox 7000) 8020 yc 50.0 50.0)
  ;; Web vertikal & diagonal di atas bentang kontainer (X=7000..9750)
  (foreach x_off '(7000 7800 8600 9400 9750)
    (setq x1 (+ ox x_off))
    (box3d "3D-ROOF-WEB" (- x1 25) (- yc 25) 8225 (+ x1 25) (+ yc 25) (- (wingA-z-top x1 ox) 75))
  )
  (foreach pair '((7800 8600) (8600 9400))
    (setq x1 (+ ox (car pair)))
    (setq x2 (+ ox (cadr pair)))
    (setq z2 (wingA-z-top x2 ox))
    (diag-web-xz "3D-ROOF-WEB" x1 8215 x2 (- z2 65) yc 50.0 50.0)
  )
)

;; Kuda-kuda Rendah Sayap B (20 ft + tangga back) — Y = oy+11550 .. oy+17450
(defun draw-truss-wingB (xc oy / yF yB zF zB y1 y2 z1)
  (setq yF (+ oy 11550.0))
  (setq yB (+ oy 17450.0))
  (setq zF (wingB-z-top yF oy))
  (setq zB (wingB-z-top yB oy))

  ;; Rafter Utama Atas (SHS 75x75)
  (sloped-bar-yz "3D-ROOF-TRUSS" yF (- zF 75) yB (- zB 75) (- xc 37.5) (+ xc 37.5) 75)
  ;; Chord Bawah di atas kontainer 20 ft (Y = oy+13000 .. oy+15600, Z = 8150..8225)
  (box3d "3D-ROOF-TRUSS" (- xc 37.5) (+ oy 13000) 8150 (+ xc 37.5) (+ oy 15600) 8225)
  ;; Pengaku Diagonal Kantilever depan (Seg 3) & belakang (tangga back 20 ft)!
  (diag-web-yz "3D-ROOF-WEB" (+ oy 11650) (- (wingB-z-top (+ oy 11650) oy) 65)
                             (+ oy 13000) 8020 xc 50.0 50.0)
  (diag-web-yz "3D-ROOF-WEB" (+ oy 17300) (- (wingB-z-top (+ oy 17300) oy) 65)
                             (+ oy 15600) 8020 xc 50.0 50.0)
  ;; Web vertikal di atas 20 ft
  (foreach y_off '(13000 13850 14750 15600)
    (setq y1 (+ oy y_off))
    (box3d "3D-ROOF-WEB" (- xc 25) (- y1 25) 8225 (+ xc 25) (+ y1 25) (- (wingB-z-top y1 oy) 75))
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
;; MAIN ROUTINE: c:BUILD_3D_ATAP_L
;; ============================================================================
(defun c:BUILD_3D_ATAP_L ( / old_os old_cmd ox oy z_g z_f1 z_f2 z_ctop z_sp y_st xp yp zp zL zR zF zB)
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
  ;; Atap L Rendah / Anti-Tampias (TANPA KOLOM C1-C8!)
  (mk-layer "3D-ROOF-BEAM"   162 "Continuous" 45)
  (mk-layer "3D-ROOF-TRUSS"  5   "Continuous" 45)
  (mk-layer "3D-ROOF-WEB"    140 "Continuous" 25)
  (mk-layer "3D-ROOF-PURLIN" 92  "Continuous" 25)
  (mk-layer "3D-ROOF-GUTTER" 4   "Continuous" 30)
  (mk-layer "3D-ROOF-FASCIA" 250 "Continuous" 40)
  (mk-layer "3D-ROOF-SHEET"  8   "Continuous" 13)

  (setq ox 1000.0 oy 1000.0)
  (setq z_g    800.0)
  (setq z_f1  2800.0)
  (setq z_f2  5400.0)
  (setq z_ctop 8000.0)
  (setq z_sp  8150.0)  ;; WF 150x75 compact spreader beam (hanya 150 mm di atas kontainer!)
  (setq y_st (+ oy 16650.0))

  ;; 1. Pelat Lantai Tanah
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
  ;; 7. **ATAP BENTUK L RENDAH / ANTI-TAMPIAS (BEBAS KOLOM C1-C8!)**
  ;; ==========================================================================

  ;; 7A. Balok Spreader WF 150x75 langsung di atas ISO Corner Casting Lt. 2
  (box3d "3D-ROOF-BEAM" (+ ox 6960) (- oy 200) z_ctop (+ ox 7040) (+ oy 15650) z_sp)
  (box3d "3D-ROOF-BEAM" (+ ox 9360) (- oy 200) z_ctop (+ ox 9440) (+ oy 15650) z_sp)
  (box3d "3D-ROOF-BEAM" ox (+ oy 12960) z_ctop (+ ox 7040) (+ oy 13040) z_sp)
  (box3d "3D-ROOF-BEAM" ox (+ oy 15560) z_ctop (+ ox 7040) (+ oy 15640) z_sp)

  ;; 7B. SAYAP A (40 ft + KM + Selasar Seg 4) — 7 Rafter/Truss Kantilever Rendah
  (foreach y '(0 2400 4800 7200 9600 12000 14400)
    (draw-truss-wingA (+ oy y) ox)
  )
  ;; Gording CNP 100 Sayap A
  (foreach x_off '(5500 6250 7000 7850 8650 9400 9750)
    (setq xp (+ ox x_off))
    (setq zp (wingA-z-top xp ox))
    (box3d "3D-ROOF-PURLIN" (- xp 22) (- oy 300) zp (+ xp 22) (+ oy 15650) (+ zp 100))
  )
  ;; Penutup Atap Sayap A (UPVC / Spandek)
  (setq zL (+ (wingA-z-top (+ ox 5500) ox) 100))
  (setq zR (+ (wingA-z-top (+ ox 9750) ox) 100))
  (sloped-bar-xz "3D-ROOF-SHEET" (+ ox 5450) zL (+ ox 9820) zR (- oy 350) (+ oy 15700) 35)
  ;; Lisplang / Fascia Anti-Tampias (220 mm ke bawah di ujung kiri + depan Sayap A!)
  (box3d "3D-ROOF-FASCIA" (+ ox 5420) (- oy 350) (- zL 220) (+ ox 5460) (+ oy 15700) (+ zL 45))
  (sloped-bar-xz "3D-ROOF-FASCIA" (+ ox 5420) (- zL 220) (+ ox 9820) (- zR 220) (- oy 385) (- oy 345) 265)
  ;; Talang Air Sayap A (tersembunyi rapi di belakang fascia kiri!)
  (box3d "3D-ROOF-GUTTER" (+ ox 5460) (- oy 320) (- zL 110) (+ ox 5580) (+ oy 15650) (- zL 10))

  ;; 7C. SAYAP B (20 ft + Seg 1/2/3 + Tangga Back 20 ft + Landing Lt.2!) — 6 Rafter/Truss
  (foreach x '(0 1000 3000 5000 7000 8100)
    (draw-truss-wingB (+ ox x) oy)
  )
  ;; Gording CNP 100 Sayap B (diperpanjang ke ox+8200 agar Landing Lt.2 terlindungi penuh!)
  (foreach y_off '(11550 12300 13000 13850 14750 15600 16500 17450)
    (setq yp (+ oy y_off))
    (setq zp (wingB-z-top yp oy))
    (box3d "3D-ROOF-PURLIN" (- ox 400) (- yp 22) zp (+ ox 8200) (+ yp 22) (+ zp 100))
  )
  ;; Penutup Atap Sayap B (UPVC / Spandek)
  (setq zF (+ (wingB-z-top (+ oy 11550) oy) 100))
  (setq zB (+ (wingB-z-top (+ oy 17450) oy) 100))
  (sloped-bar-yz "3D-ROOF-SHEET" (+ oy 11500) zF (+ oy 17500) zB (- ox 450) (+ ox 8250) 35)
  ;; Lisplang / Fascia Anti-Tampias (220 mm ke bawah di depan, belakang & samping kiri Sayap B!)
  (box3d "3D-ROOF-FASCIA" (- ox 450) (+ oy 17490) (- zB 220) (+ ox 8250) (+ oy 17530) (+ zB 45))
  (box3d "3D-ROOF-FASCIA" (- ox 450) (+ oy 11470) (- zF 220) (+ ox 8250) (+ oy 11510) (+ zF 45))
  (sloped-bar-yz "3D-ROOF-FASCIA" (+ oy 11470) (- zF 220) (+ oy 17530) (- zB 220) (- ox 485) (- ox 445) 265)
  ;; Talang Air Sayap B (belakang, rapi di belakang fascia!)
  (box3d "3D-ROOF-GUTTER" (- ox 420) (+ oy 17370) (- zB 110) (+ ox 8220) (+ oy 17490) (- zB 10))

  ;; Default view: Isometric depan-kiri (area parkir 100% BEBAS KOLOM!)
  (command-s "_.VPOINT" "_non" "-1.15,-1.40,0.68")
  (command-s "_.ZOOM" "_E")

  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_3D_ATAP_L selesai: Atap Bentuk L RENDAH / ANTI-TAMPIAS, BEBAS KOLOM!\n")
)
