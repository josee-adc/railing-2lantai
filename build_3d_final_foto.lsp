;; ============================================================================
;; MODEL 3D FINAL — SESUAI FOTO LOKASI (KONTAINER 20ft + KM + 40ft)
;; Fitur lengkap:
;;   1. Tembok KM 4 sisi PENUH sampai tanah (EL ±0.000 -> +7.200) + pintu tiap lt
;;   2. Tangga 1 (Dasar -> Lt.1, 11R/10T): TETAP DI POSISI AWAL (sisi belakang 20 ft),
;;      ORIENTASI DIBALIK: awal tangga mulai dari tembok KM (X=ox+7000) naik ke KIRI (-X)
;;      -> Landing Lt.1 (X=ox+3500..4500, bukaan railing Seg 1 Lt.1!)
;;   3. Tangga 2 (Lt.1 -> Lt.2, 14R/13T): mulai dari sisi depan 20 ft (X=ox+1750)
;;      naik ke kanan (+X) menuju pertemuan 20 ft & 40 ft -> ruang pintu KM terbuka!
;;   4. Bukaan pintu & jendela pada 20 ft & 40 ft menyerupai foto lokasi
;;   5. Railing R3 (Hollow 60x40 / 40x20 + Mesh 2028, las langsung NO baseplate/anchor)
;;   6. 6 kolom kritis balkon K1-K6 (Merah) + UNP 100 @800
;;   7. Atap L Simetris V3 (W=4400 mm kedua sayap, miring 10° ke dalam, jurai 45°,
;;      7 vs 7 gording CNP 100 temu 1-ke-1, balok jurai WF 150x75, tanpa kolom C1-C8!)
;; File: build_3d_final_foto.lsp | Satuan: mm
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

(defun set-lay (name) (setvar "CLAYER" name))

(defun box3d (lay x1 y1 z1 x2 y2 z2 / xa xb ya yb za zb)
  (setq xa (float (min x1 x2)) xb (float (max x1 x2)))
  (setq ya (float (min y1 y2)) yb (float (max y1 y2)))
  (setq za (float (min z1 z2)) zb (float (max z1 z2)))
  (if (and (> (- xb xa) 1.0) (> (- yb ya) 1.0) (> (- zb za) 1.0))
    (progn
      (set-lay lay)
      (command-s "_.BOX" (list xa ya za) (list xb yb zb))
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

(defun valley-beam-45 (lay x0 y0 z0 len_xy rise_z width_perp h_v / L_diag)
  (setq L_diag (* (float len_xy) (sqrt 2.0)))
  (set-lay lay)
  (command-s "_.UCS" "_Origin" (list (float x0) (float y0) (float z0)))
  (command-s "_.UCS" "_Z" "45")
  (command-s "_.UCS" "_X" "90")
  (command-s "_.PLINE"
    (list 0.0 0.0 (* 0.5 width_perp))
    (list L_diag (float rise_z) (* 0.5 width_perp))
    (list L_diag (+ (float rise_z) (float h_v)) (* 0.5 width_perp))
    (list 0.0 (float h_v) (* 0.5 width_perp))
    "_C"
  )
  (command-s "_.EXTRUDE" (entlast) "" (float (- width_perp)))
  (command-s "_.UCS" "_W")
)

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

(defun roof-z-A (x ox / ) (+ 7950.0 (* (- (float x) (+ ox 5500.0)) 0.176327)))
(defun roof-z-B (y oy / ) (+ 7950.0 (* (- (float y) (+ oy 11500.0)) 0.176327)))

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

;; Kuda-kuda Atap L Sayap A (40 ft, W=4400)
(defun draw-truss-wingA (yc ox oy / xL xR zL zR x1 x2)
  (setq xL (+ ox 5500.0))
  (if (> yc (+ oy 11500.0)) (setq xL (max xL (+ ox 5500.0 (- yc (+ oy 11500.0))))))
  (setq xR (+ ox 9900.0))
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
      (foreach x_off '(7000 7800 8600 9400 9900)
        (setq x1 (+ ox x_off))
        (if (>= x1 xL) (box3d "3D-ROOF-WEB" (- x1 25) (- yc 25) 8225 (+ x1 25) (+ yc 25) (- (roof-z-A x1 ox) 75)))
      )
      (foreach pair '((7800 8600) (8600 9400))
        (setq x1 (+ ox (car pair)) x2 (+ ox (cadr pair)))
        (if (>= x1 xL) (diag-web-xz "3D-ROOF-WEB" x1 8215 x2 (- (roof-z-A x2 ox) 65) yc 50.0 50.0))
      )
    )
  )
)

;; Kuda-kuda Atap L Sayap B (20 ft, W=4400 IDENTIK dgn Sayap A!)
(defun draw-truss-wingB (xc ox oy / yF yB zF zB y1 y2)
  (setq yF (+ oy 11500.0))
  (if (> xc (+ ox 5500.0)) (setq yF (+ oy 11500.0 (- xc (+ ox 5500.0)))))
  (setq yB (+ oy 15900.0))
  (if (> (- yB yF) 300.0)
    (progn
      (setq zF (roof-z-B yF oy))
      (setq zB (roof-z-B yB oy))
      (sloped-bar-yz "3D-ROOF-TRUSS" yF (- zF 75) yB (- zB 75) (- xc 37.5) (+ xc 37.5) 75)
      (box3d "3D-ROOF-TRUSS" (- xc 37.5) (max yF (+ oy 13000)) 8150 (+ xc 37.5) yB 8225)
      (if (< yF (+ oy 12800))
        (diag-web-yz "3D-ROOF-WEB" (+ yF 100) (- (roof-z-B (+ yF 100) oy) 65)
                                   (+ oy 13000) 8020 xc 50.0 50.0)
      )
      (foreach y_off '(13000 13800 14600 15400 15900)
        (setq y1 (+ oy y_off))
        (if (>= y1 yF) (box3d "3D-ROOF-WEB" (- xc 25) (- y1 25) 8225 (+ xc 25) (+ y1 25) (- (roof-z-B y1 oy) 75)))
      )
      (foreach pair '((13800 14600) (14600 15400))
        (setq y1 (+ oy (car pair)) y2 (+ oy (cadr pair)))
        (if (>= y1 yF) (diag-web-yz "3D-ROOF-WEB" y1 8215 y2 (- (roof-z-B y2 oy) 65) xc 50.0 50.0))
      )
    )
  )
)

;; ---- TANGGA 1 (ARAH Y): dari y_start (rendah) menuju y_end (tinggi) ----
(defun build-stair-y (x_in y_start z_start y_end z_end n_risers tread_a n_posts /
                      r_h dy dir i py0 pz0 x_out frac post_y post_z)
  (setq r_h (/ (float (- z_end z_start)) (float n_risers)))
  (setq dy (- (float y_end) (float y_start)))
  (setq dir (if (> dy 0.0) 1.0 -1.0))
  (setq x_out (+ x_in 710.0)) ;; lebar luar stringer UNP 120 = 710 mm

  ;; 2x Stringer UNP 120 arah YZ (sisi luar x_in & sisi dalam x_out-55)
  (sloped-bar-yz "3D-STAIR-STR" y_start (- z_start 155) y_end (- z_end 155) x_in (+ x_in 55) 145)
  (sloped-bar-yz "3D-STAIR-STR" y_start (- z_start 155) y_end (- z_end 155) (- x_out 55) x_out 145)

  ;; Pijakan 600x250 mm
  (setq i 1)
  (while (< i n_risers)
    (setq py0 (+ y_start (* dir (1- i) tread_a)))
    (setq pz0 (+ z_start (* i r_h)))
    (box3d "3D-STAIR-TREAD" (+ x_in 55) py0 (- pz0 44) (- x_out 55) (+ py0 (* dir tread_a)) pz0)
    (setq i (1+ i))
  )

  ;; Railing Tangga Sisi Luar (x_in = sisi menghadap halaman!)
  (sloped-bar-yz "3D-RAIL-MAIN" y_start (+ z_start 860) y_end (+ z_end 860) (- x_in 3) (+ x_in 57) 40)
  (sloped-bar-yz "3D-RAIL-MAIN" y_start (+ z_start 740) y_end (+ z_end 740) (+ x_in 7) (+ x_in 47) 20)
  (sloped-bar-yz "3D-RAIL-MAIN" y_start (+ z_start 100) y_end (+ z_end 100) (+ x_in 7) (+ x_in 47) 20)
  (setq i 0)
  (while (<= i n_posts)
    (setq frac (/ (float i) (float n_posts)))
    (setq post_y (+ y_start (* frac dy)))
    (setq post_z (+ z_start (* frac (- z_end z_start))))
    (box3d "3D-RAIL-POST" (- x_in 3) (- post_y 20) (- post_z 40) (+ x_in 57) (+ post_y 20) (+ post_z 860))
    (setq i (1+ i))
  )
)

;; ---- TANGGA 2 / 1 (ARAH X): dari x_start (rendah) menuju x_end (tinggi, mendukung +X maupun -X!) ----
;; side_flag = "FRONT" (y_out di sisi -Y menghadap depan) atau "BACK" (y_out di sisi +Y menghadap belakang)
(defun build-stair-x (y_ref x_start z_start x_end z_end n_risers tread_a n_posts side_flag /
                      r_h dx dir i px0 pz0 y1 y2 y_rail frac post_x post_z)
  (setq r_h (/ (float (- z_end z_start)) (float n_risers)))
  (setq dx (- (float x_end) (float x_start)))
  (setq dir (if (> dx 0.0) 1.0 -1.0))
  (if (= side_flag "BACK")
    (progn
      (setq y1 (float y_ref))          ;; sisi dalam dekat Seg 1
      (setq y2 (+ y1 710.0))           ;; sisi luar menghadap belakang
      (setq y_rail (- y2 57.0))        ;; posisi railing di sisi luar belakang
    )
    (progn
      (setq y1 (float y_ref))          ;; sisi luar menghadap depan
      (setq y2 (+ y1 710.0))           ;; sisi dalam dekat Seg 3
      (setq y_rail (- y1 3.0))         ;; posisi railing di sisi luar depan
    )
  )

  ;; 2x Stringer UNP 120 arah XZ
  (sloped-bar-xz "3D-STAIR-STR" x_start (- z_start 155) x_end (- z_end 155) y1 (+ y1 55) 145)
  (sloped-bar-xz "3D-STAIR-STR" x_start (- z_start 155) x_end (- z_end 155) (- y2 55) y2 145)

  ;; Pijakan 600x250 mm
  (setq i 1)
  (while (< i n_risers)
    (setq px0 (+ x_start (* dir (1- i) tread_a)))
    (setq pz0 (+ z_start (* i r_h)))
    (box3d "3D-STAIR-TREAD" px0 (+ y1 55) (- pz0 44) (+ px0 (* dir tread_a)) (- y2 55) pz0)
    (setq i (1+ i))
  )

  ;; Railing Tangga Sisi Luar
  (sloped-bar-xz "3D-RAIL-MAIN" x_start (+ z_start 860) x_end (+ z_end 860) y_rail (+ y_rail 60) 40)
  (sloped-bar-xz "3D-RAIL-MAIN" x_start (+ z_start 740) x_end (+ z_end 740) (+ y_rail 10) (+ y_rail 50) 20)
  (sloped-bar-xz "3D-RAIL-MAIN" x_start (+ z_start 100) x_end (+ z_end 100) (+ y_rail 10) (+ y_rail 50) 20)
  (setq i 0)
  (while (<= i n_posts)
    (setq frac (/ (float i) (float n_posts)))
    (setq post_x (+ x_start (* frac dx)))
    (setq post_z (+ z_start (* frac (- z_end z_start))))
    (box3d "3D-RAIL-POST" (- post_x 20) y_rail (- post_z 40) (+ post_x 20) (+ y_rail 60) (+ post_z 860))
    (setq i (1+ i))
  )
)

;; ---- Balkon Lt.1 / Lt.2 + UNP 100 @800 + Railing R3 (BUKAAN sesuai orientasi tangga BARU!) ----
(defun build-floor-3d (z0 mode / ox oy x y)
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

  ;; Seg 1 (Belakang 20 ft): Bukaan Landing Lt.1 di X=3500..4500 utk Tangga 1 (dibalik dari KM!)
  (if (= mode "LT1")
    (progn
      (rail-seg-3d "X" (+ oy 16600) ox (+ ox 3500) z0
        (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3500)))
      (rail-seg-3d "X" (+ oy 16600) (+ ox 4500) (+ ox 7100) z0
        (mapcar '(lambda (v) (+ ox v)) '(4500 5600 6400 7100)))
    )
    ;; LT2: Seg 1 utuh penuh
    (rail-seg-3d "X" (+ oy 16600) ox (+ ox 7100) z0
      (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3200 4000 4800 5600 6400 7100)))
  )
  ;; Seg 2 (Kiri 20 ft): UTUH
  (rail-seg-3d "Y" ox (+ oy 12000) (+ oy 16600) z0
    (mapcar '(lambda (v) (+ oy v)) '(12000 12600 13400 14200 15000 15800 16600)))

  ;; Seg 3 (Depan 20 ft) — Bukaan masuk T2 di Lt.1 (X=800..1750) & bukaan keluar T2 di Lt.2 (X=5000..6000)!
  (if (= mode "LT1")
    (progn
      (rail-seg-3d "X" (+ oy 12000) ox (+ ox 800) z0 (list ox (+ ox 800)))
      (rail-seg-3d "X" (+ oy 12000) (+ ox 1750) (+ ox 6000) z0
        (mapcar '(lambda (v) (+ ox v)) '(1750 2400 3200 4000 4800 5600 6000)))
    )
    ;; LT2: bukaan keluar Landing Lt.2 di X=5000..6000 (akses langsung ke ruang pintu KM!)
    (rail-seg-3d "X" (+ oy 12000) ox (+ ox 5000) z0
      (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3200 4000 5000)))
  )

  ;; Seg 4 (Depan 40 ft) — UTUH PENUH (area parkir bebas tangga!)
  (rail-seg-3d "Y" (+ ox 6000) oy (+ oy 12000) z0
    (mapcar '(lambda (v) (+ oy v)) '(0 800 1600 2400 3200 4000 4800 5600 6400 7200 8000 8800 9600 10400 11200 12000)))

  ;; Seg 5 (Ujung 40 ft)
  (rail-seg-3d "X" oy (+ ox 6000) (+ ox 7000) z0 (list (+ ox 6000) (+ ox 7000)))
)

;; ============================================================================
;; MAIN ROUTINE: c:BUILD_3D_FINAL_FOTO
;; ============================================================================
(defun c:BUILD_3D_FINAL_FOTO ( / old_os old_cmd ox oy x0 y0 z_g z_f1 z_f2 z_ctop z_sp
                                 xp yp zp zL zR zF zB entA entB)
  (setq old_os (getvar "OSMODE"))
  (setq old_cmd (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (setvar "OSMODE" 0)
  (setvar "FILEDIA" 0)
  (setvar "CMDDIA" 0)
  (setvar "INSUNITS" 4)
  (setvar "FACETRES" 2.0)

  (mk-layer "3D-CONTAINER"   253 "Continuous" 25)
  (mk-layer "3D-CONT-DARK"   250 "Continuous" 25) ;; Cat bawah hitam Lt.1 40ft (sesuai foto!)
  (mk-layer "3D-KM-WALL"     42  "Continuous" 35) ;; Tembok KM 4 sisi penuh sampai bawah!
  (mk-layer "3D-DOOR"        250 "Continuous" 25) ;; Pintu & jendela (sesuai foto!)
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
  (mk-layer "3D-ROOF-BEAM"   162 "Continuous" 45)
  (mk-layer "3D-ROOF-VBEAM"  6   "Continuous" 50)
  (mk-layer "3D-ROOF-CONN"   2   "Continuous" 40)
  (mk-layer "3D-ROOF-TRUSS"  5   "Continuous" 45)
  (mk-layer "3D-ROOF-WEB"    140 "Continuous" 25)
  (mk-layer "3D-ROOF-PURLIN" 92  "Continuous" 25)
  (mk-layer "3D-ROOF-VALLEY" 1   "Continuous" 40)
  (mk-layer "3D-ROOF-GUTTER" 4   "Continuous" 30)
  (mk-layer "3D-ROOF-FASCIA" 250 "Continuous" 40)
  (mk-layer "3D-ROOF-SHEET"  8   "Continuous" 13)
  (mk-layer "3D-ROOF-LAP"    40  "Continuous" 25)

  (setq ox 1000.0 oy 1000.0)
  (setq x0 (+ ox 5500.0))
  (setq y0 (+ oy 11500.0))
  (setq z_g    800.0)
  (setq z_f1  2800.0)
  (setq z_f2  5400.0)
  (setq z_ctop 8000.0)
  (setq z_sp  8150.0)

  ;; 1. Pelat Tanah
  (box3d "3D-GROUND" 0 0 (- z_g 40) 11800 19000 z_g)

  ;; 2. Kolom Eksisting Bawah Kontainer (kecuali area KM yang sekarang bertembok penuh!)
  (box3d "3D-EXST-COL" (+ ox 1000) (+ oy 13000) z_g (+ ox 1200) (+ oy 13200) z_f1)
  (box3d "3D-EXST-COL" (+ ox 6900) (+ oy 13000) z_g (+ ox 7100) (+ oy 13200) z_f1)
  (box3d "3D-EXST-COL" (+ ox 1000) (+ oy 15400) z_g (+ ox 1200) (+ oy 15600) z_f1)
  (box3d "3D-EXST-COL" (+ ox 6900) (+ oy 15400) z_g (+ ox 7100) (+ oy 15600) z_f1)
  (box3d "3D-EXST-COL" (+ ox 7000) (+ oy 0)     z_g (+ ox 7200) (+ oy 200)   z_f1)
  (box3d "3D-EXST-COL" (+ ox 9200) (+ oy 0)     z_g (+ ox 9400) (+ oy 200)   z_f1)
  (box3d "3D-EXST-COL" (+ ox 7000) (+ oy 6000)  z_g (+ ox 7200) (+ oy 6200)  z_f1)
  (box3d "3D-EXST-COL" (+ ox 9200) (+ oy 6000)  z_g (+ ox 9400) (+ oy 6200)  z_f1)

  ;; 3. **TEMBOK KAMAR MANDI (KM) 4 SISI PENUH SAMPAI BAWAH (Z = z_g .. z_ctop!)**
  ;;    X = ox+7000..9400 (2400 mm), Y = oy+12000..15600 (3600 mm), tebal tembok 150 mm
  ;;    Dinding Timur (belakang KM, utuh)
  (box3d "3D-KM-WALL" (+ ox 9250) (+ oy 12000) z_g (+ ox 9400) (+ oy 15600) z_ctop)
  ;;    Dinding Utara (samping belakang KM, utuh)
  (box3d "3D-KM-WALL" (+ ox 7000) (+ oy 15450) z_g (+ ox 9400) (+ oy 15600) z_ctop)
  ;;    Dinding Selatan (menempel 40 ft, utuh)
  (box3d "3D-KM-WALL" (+ ox 7000) (+ oy 12000) z_g (+ ox 9400) (+ oy 12150) z_ctop)
  ;;    Dinding Barat (menghadap pertemuan ujung 40 ft & 20 ft — DENGAN PINTU KM tiap lantai!)
  (box3d "3D-KM-WALL" (+ ox 7000) (+ oy 13000) z_g (+ ox 7150) (+ oy 15450) z_ctop)
  ;;    Lintel atas pintu KM (Dasar, Lt.1, Lt.2) -> bukaan pintu Y = oy+12150..13000 (lebar 850 mm!)
  (box3d "3D-KM-WALL" (+ ox 7000) (+ oy 12150) (+ z_g 2000)  (+ ox 7150) (+ oy 13000) z_f1)
  (box3d "3D-KM-WALL" (+ ox 7000) (+ oy 12150) (+ z_f1 2000) (+ ox 7150) (+ oy 13000) z_f2)
  (box3d "3D-KM-WALL" (+ ox 7000) (+ oy 12150) (+ z_f2 2000) (+ ox 7150) (+ oy 13000) z_ctop)
  ;;    Daun Pintu KM Gelap (Dasar, Lt.1, Lt.2) — terlihat tegas di sudut L!
  (box3d "3D-DOOR" (+ ox 7020) (+ oy 12200) z_g  (+ ox 7080) (+ oy 12950) (+ z_g 1980))
  (box3d "3D-DOOR" (+ ox 7020) (+ oy 12200) z_f1 (+ ox 7080) (+ oy 12950) (+ z_f1 1980))
  (box3d "3D-DOOR" (+ ox 7020) (+ oy 12200) z_f2 (+ ox 7080) (+ oy 12950) (+ z_f2 1980))

  ;; 4. Kontainer Eksisting 20 ft & 40 ft (dengan detail pintu/jendela & lis hitam seperti foto!)
  ;;    20 ft Lt.1 & Lt.2
  (box3d "3D-CONTAINER" (+ ox 1000) (+ oy 13000) z_f1 (+ ox 7000) (+ oy 15600) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 1000) (+ oy 13000) z_f2 (+ ox 7000) (+ oy 15600) z_ctop)
  ;;    Pintu & jendela depan 20 ft (sesuai foto)
  (box3d "3D-DOOR" (+ ox 1600) (+ oy 12960) z_f1 (+ ox 2400) (+ oy 13010) (+ z_f1 2000))
  (box3d "3D-DOOR" (+ ox 4200) (+ oy 12960) (+ z_f1 950) (+ ox 5000) (+ oy 13010) (+ z_f1 1850))
  (box3d "3D-DOOR" (+ ox 1600) (+ oy 12960) z_f2 (+ ox 2400) (+ oy 13010) (+ z_f2 2000))
  (box3d "3D-DOOR" (+ ox 4200) (+ oy 12960) (+ z_f2 950) (+ ox 5000) (+ oy 13010) (+ z_f2 1850))
  ;;    40 ft Lt.1 (two-tone bawah hitam seperti foto!) & Lt.2
  (box3d "3D-CONT-DARK" (+ ox 7000) oy z_f1 (+ ox 9400) (+ oy 12000) (+ z_f1 950))
  (box3d "3D-CONTAINER" (+ ox 7000) oy (+ z_f1 950) (+ ox 9400) (+ oy 12000) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) oy z_f2 (+ ox 9400) (+ oy 12000) z_ctop)
  ;;    Pintu & jendela depan 40 ft (sesuai foto)
  (box3d "3D-DOOR" (+ ox 6960) (+ oy 600)  z_f1 (+ ox 7010) (+ oy 1400)  (+ z_f1 2000))
  (box3d "3D-DOOR" (+ ox 6960) (+ oy 4600) (+ z_f1 1050) (+ ox 7010) (+ oy 5400) (+ z_f1 1900))
  (box3d "3D-DOOR" (+ ox 6960) (+ oy 8800) z_f1 (+ ox 7010) (+ oy 9600)  (+ z_f1 2000))
  (box3d "3D-DOOR" (+ ox 6960) (+ oy 900)  z_f2 (+ ox 7010) (+ oy 1700)  (+ z_f2 2000))
  (box3d "3D-DOOR" (+ ox 6960) (+ oy 3900) (+ z_f2 1050) (+ ox 7010) (+ oy 4700) (+ z_f2 1900))
  (box3d "3D-DOOR" (+ ox 6960) (+ oy 6500) z_f2 (+ ox 7010) (+ oy 7300)  (+ z_f2 2000))
  (box3d "3D-DOOR" (+ ox 6960) (+ oy 9300) z_f2 (+ ox 7010) (+ oy 10100) (+ z_f2 2000))

  ;; 5. Balkon Lt.1 & Lt.2 + Railing R3 (NO baseplate/anchor, bukaan tangga baru!)
  (build-floor-3d z_f1 "LT1")
  (build-floor-3d z_f2 "LT2")

  ;; 6. 6 Kolom Kritis Balkon K1-K6 (Merah)
  (draw-crit-col ox           (+ oy 16600) z_g z_f1 z_f2)
  (draw-crit-col (+ ox 7100)  (+ oy 16600) z_g z_f1 z_f2)
  (draw-crit-col ox           (+ oy 12000) z_g z_f1 z_f2)
  (draw-crit-col (+ ox 6000)  (+ oy 12000) z_g z_f1 z_f2)
  (draw-crit-col (+ ox 6000)  (+ oy 6400)  z_g z_f1 z_f2)
  (draw-crit-col (+ ox 6000)  oy           z_g z_f1 z_f2)

  ;; 7. **ORIENTASI TANGGA FINAL**
  ;; 7A. TANGGA 1 (Dasar EL ±0.000 -> Lt.1 EL +2.000):
  ;;     **TETAP DI POSISI AWAL (sisi belakang 20 ft, Y=oy+16650..17360)**
  ;;     **ORIENTASI DIBALIK**: awal tangga mulai dari tembok KM (X=ox+7000) ->
  ;;     naik ke KIRI (-X) menuju Landing Lt.1 (X=ox+3500..4500, bukaan Seg 1!)
  (build-stair-x (+ oy 16650) (+ ox 7000) z_g (+ ox 4500) z_f1 11 250 3 "BACK")
  ;;     Landing Lt.1 (EL +2.000): X=ox+3500..4500, Y=oy+16650..17360
  (box3d "3D-STAIR-TREAD" (+ ox 3500) (+ oy 16650) (- z_f1 100) (+ ox 4500) (+ oy 17360) z_f1)
  (rail-seg-3d "X" (+ oy 17330) (+ ox 3500) (+ ox 4500) z_f1 (list (+ ox 3500) (+ ox 4500)))
  (rail-seg-3d "Y" (+ ox 3530) (+ oy 16650) (+ oy 17360) z_f1 (list (+ oy 16650) (+ oy 17360)))
  (box3d "3D-STAIR-SUP" (+ ox 3500) (+ oy 17280) z_g (+ ox 3580) (+ oy 17360) (- z_f1 100))
  (box3d "3D-STAIR-SUP" (+ ox 4420) (+ oy 17280) z_g (+ ox 4500) (+ oy 17360) (- z_f1 100))

  ;; 7B. TANGGA 2 (Lt.1 EL +2.000 -> Lt.2 EL +4.600):
  ;;     MULAI dari sisi depan 20 ft (X=ox+1750) -> naik ke kanan (+X) ke arah pertemuan 40ft & 20ft!
  ;;     Landing Awal Lt.1 (X=ox+800..1750, Y=oy+11200..12000, bukaan Seg 3 Lt.1!)
  (box3d "3D-STAIR-TREAD" (+ ox 800) (+ oy 11200) (- z_f1 100) (+ ox 1750) (+ oy 12000) z_f1)
  (rail-seg-3d "X" (+ oy 11230) (+ ox 800) (+ ox 1750) z_f1 (list (+ ox 800) (+ ox 1750)))
  (rail-seg-3d "Y" (+ ox 830) (+ oy 11200) (+ oy 12000) z_f1 (list (+ oy 11200) (+ oy 12000)))
  (box3d "3D-STAIR-SUP" (+ ox 800) (+ oy 11200) z_g (+ ox 880) (+ oy 11280) (- z_f1 100))
  ;;     Flight Tangga 2
  (build-stair-x (+ oy 11200) (+ ox 1750) z_f1 (+ ox 5000) z_f2 14 250 4 "FRONT")
  ;;     Landing Atas Lt.2 (X=ox+5000..6000, Y=oy+11200..12000) — membuka ke ruang PINTU KM!
  (box3d "3D-STAIR-TREAD" (+ ox 5000) (+ oy 11200) (- z_f2 100) (+ ox 6000) (+ oy 12000) z_f2)
  (rail-seg-3d "X" (+ oy 11230) (+ ox 5000) (+ ox 6000) z_f2 (list (+ ox 5000) (+ ox 6000)))
  (rail-seg-3d "Y" (+ ox 5970) (+ oy 11200) (+ oy 12000) z_f2 (list (+ oy 11200) (+ oy 12000)))
  (box3d "3D-STAIR-SUP" (+ ox 5000) (+ oy 11200) z_g (+ ox 5080) (+ oy 11280) (- z_f2 100))
  (box3d "3D-STAIR-SUP" (+ ox 5920) (+ oy 11200) z_g (+ ox 6000) (+ oy 11280) (- z_f2 100))

  ;; 8. **ATAP L SIMETRIS V3 (W=4400 mm kedua sayap, 10° ke dalam, 45° Balok Jurai + Talang 400 mm)**
  (box3d "3D-ROOF-BEAM" (+ ox 6960) (- oy 200) z_ctop (+ ox 7040) (+ oy 15650) z_sp)
  (box3d "3D-ROOF-BEAM" (+ ox 9360) (- oy 200) z_ctop (+ ox 9440) (+ oy 15650) z_sp)
  (box3d "3D-ROOF-BEAM" ox (+ oy 12960) z_ctop (+ ox 9440) (+ oy 13040) z_sp)
  (box3d "3D-ROOF-BEAM" ox (+ oy 15560) z_ctop (+ ox 9440) (+ oy 15640) z_sp)
  (foreach pt '((1000 13000) (1000 15600) (7000 13000) (7000 15600)
                (7000 0) (9400 0) (7000 12000) (9400 12000) (9400 15600))
    (box3d "3D-ROOF-CONN" (+ ox (car pt) -125) (+ oy (cadr pt) -125) (- z_ctop 12)
                          (+ ox (car pt) 125)  (+ oy (cadr pt) 125)  (+ z_ctop 22))
  )
  (valley-beam-45 "3D-ROOF-VBEAM" x0 y0 7790.0 4400.0 (* 4400.0 0.176327) 100.0 160.0)
  (box3d "3D-ROOF-CONN" (- x0 150) (- y0 150) 7740 (+ x0 150) (+ y0 150) 7970)
  (diag-web-xz "3D-ROOF-VBEAM" x0 7830 (+ ox 7000) 8020 y0 75.0 75.0)
  (diag-web-yz "3D-ROOF-VBEAM" y0 7830 (+ oy 13000) 8020 x0 75.0 75.0)

  (foreach y '(0 2400 4800 7200 9600 12000 14400) (draw-truss-wingA (+ oy y) ox oy))
  (foreach x_off '(5500 6233 6967 7700 8433 9167 9900)
    (setq xp (+ ox x_off) zp (roof-z-A xp ox))
    (box3d "3D-ROOF-PURLIN" (- xp 22) (- oy 300) zp (+ xp 22) (+ y0 (- xp x0)) (+ zp 100))
  )
  (foreach x '(0 1000 3000 5000 7000 8450 9900) (draw-truss-wingB (+ ox x) ox oy))
  (foreach y_off '(11500 12233 12967 13700 14433 15167 15900)
    (setq yp (+ oy y_off) zp (roof-z-B yp oy))
    (box3d "3D-ROOF-PURLIN" (- ox 400) (- yp 22) zp (+ x0 (- yp y0)) (+ yp 22) (+ zp 100))
  )

  (setq zL (+ (roof-z-A (+ ox 5500) ox) 100) zR (+ (roof-z-A (+ ox 9900) ox) 100))
  (setq entA (sloped-bar-xz "3D-ROOF-SHEET" (+ ox 5460) zL (+ ox 9950) zR (- oy 350) (+ oy 15950) 35))
  (slice-45 entA x0 y0 (list (+ ox 9000) (+ oy 4000) 8500.0))

  (setq zF (+ (roof-z-B (+ oy 11500) oy) 100) zB (+ (roof-z-B (+ oy 15900) oy) 100))
  (setq entB (sloped-bar-yz "3D-ROOF-SHEET" (+ oy 11460) zF (+ oy 15950) zB (- ox 450) (+ ox 9950) 35))
  (slice-45 entB x0 y0 (list (+ ox 3000) (+ oy 15000) 8500.0))

  (sloped-bar-xz "3D-ROOF-LAP" (+ ox 7700) (+ (roof-z-A (+ ox 7700) ox) 136)
                               (+ ox 7950) (+ (roof-z-A (+ ox 7950) ox) 136)
                               (- oy 320) (+ y0 2200) 8)
  (sloped-bar-yz "3D-ROOF-LAP" (+ oy 13700) (+ (roof-z-B (+ oy 13700) oy) 136)
                               (+ oy 13950) (+ (roof-z-B (+ oy 13950) oy) 136)
                               (- ox 420) (+ x0 2200) 8)

  (valley-beam-45 "3D-ROOF-VALLEY" x0 y0 7955.0 4400.0 (* 4400.0 0.176327) 400.0 95.0)
  (valley-beam-45 "3D-ROOF-CONN" x0 y0 (+ zL 36) 4400.0 (* 4400.0 0.176327) 180.0 10.0)

  (box3d "3D-ROOF-FASCIA" (+ ox 5420) (- oy 350) (- zL 220) (+ ox 5460) (+ oy 11500) (+ zL 45))
  (sloped-bar-xz "3D-ROOF-FASCIA" (+ ox 5420) (- zL 220) (+ ox 9980) (- zR 220) (- oy 385) (- oy 345) 265)
  (box3d "3D-ROOF-FASCIA" (+ ox 9940) (- oy 350) (- zR 220) (+ ox 9980) (+ oy 15980) (+ zR 45))
  (box3d "3D-ROOF-FASCIA" (- ox 450) (+ oy 11460) (- zF 220) (+ ox 5460) (+ oy 11500) (+ zF 45))
  (sloped-bar-yz "3D-ROOF-FASCIA" (+ oy 11460) (- zF 220) (+ oy 15980) (- zB 220) (- ox 485) (- ox 445) 265)
  (box3d "3D-ROOF-FASCIA" (- ox 485) (+ oy 15940) (- zB 220) (+ ox 9980) (+ oy 15980) (+ zB 45))

  (box3d "3D-ROOF-GUTTER" (+ ox 5460) (- oy 320) (- zL 110) (+ ox 5580) (+ oy 11500) (- zL 10))
  (box3d "3D-ROOF-GUTTER" (- ox 420) (+ oy 11500) (- zF 110) (+ ox 5580) (+ oy 11620) (- zF 10))
  ;; Downspout PVC Ø4" menempel rapi di sisi dalam kolom K4 (BEBAS dari Landing Lt.2 & T1!)
  (box3d "3D-ROOF-GUTTER" (+ ox 5900) (+ oy 11500) (- zL 110) (+ ox 6020) (+ oy 11620) (- zL 10))
  (box3d "3D-ROOF-GUTTER" (+ ox 6010) (+ oy 11900) z_g (+ ox 6120) (+ oy 12010) (- zL 10))

  ;; Default view: sudut foto lokasi user (halaman depan menghadap pertemuan 20ft-KM-40ft!)
  (command-s "_.VPOINT" "_non" "-1.25,-1.25,0.42")
  (command-s "_.ZOOM" "_E")

  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_3D_FINAL_FOTO selesai: KM 4 sisi penuh + Tangga 1&2 baru + Atap L V3!\n")
)
