;; ============================================================================
;; MODEL 3D FINAL V3 — ATAP BENTUK L 100% SIMETRIS (W = 4400 mm KEDUA SAYAP!)
;; Perbaikan sesuai komentar user:
;;   - Sayap A (40 ft) & Sayap B (20 ft) SAMA PERSIS lebar W = 4400 mm:
;;       * Sayap A: X = ox+5500 .. ox+9900 (Z: 7950 -> 8726 mm, 10.0°)
;;       * Sayap B: Y = oy+11500 .. oy+15900 (Z: 7950 -> 8726 mm, 10.0°)
;;   - 7 pasang gording CNP 100 (@733,3 mm) bertemu PAS 1-ke-1 tepat di garis
;;     diagonal 45° (Balok Jurai Dalam WF 150x75 + Talang 400 mm + Flashing)!
;;   - Tidak ada gording/atap 20 ft yang menonjol melewati jurai 45° atau lebih
;;     tinggi dari 40 ft — 100% cermin simetris!
;;   - Tidak ada kolom portal tambahan C1-C8; 6 kolom kritis K1-K6 & Railing R3 tetap!
;; File: build_3d_atap_L_v2.lsp | Satuan: mm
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

;; Balok miring sepanjang diagonal 45° dari (x0,y0,z0) ke (x0+len,y0+len,z1)
;; Menggunakan rotasi UCS Z +45° lalu X +90° -> profil mulus TANPA anak tangga!
(defun valley-beam-45 (lay x0 y0 z0 len_xy rise_z width_perp h_v / L_diag)
  (setq L_diag (* (float len_xy) (sqrt 2.0)))
  (set-lay lay)
  ;; Pindah origin ke (x0, y0, z0), putar Z +45°, lalu X +90°
  ;; Dalam UCS ini: X = s (sepanjang diagonal), Y = Z vertikal, Z = -perp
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

;; ---- Rumus Elevasi IDENTIK (Slope = 10.0° = tan 10° = 0.176327) ----
;; Sudut dalam L: (x0, y0) = (ox + 5500, oy + 11500) => Z_low = 7950 mm
(defun roof-z-A (x ox / )
  (+ 7950.0 (* (- (float x) (+ ox 5500.0)) 0.176327))
)
(defun roof-z-B (y oy / )
  (+ 7950.0 (* (- (float y) (+ oy 11500.0)) 0.176327))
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

;; Kuda-kuda Sayap A (40 ft + KM) — X = ox+5500 .. ox+9900 (4.40 m)
(defun draw-truss-wingA (yc ox oy / xL xR zL zR x1 x2 z2)
  (setq xL (+ ox 5500.0))
  (if (> yc (+ oy 11500.0))
    (setq xL (max xL (+ ox 5500.0 (- yc (+ oy 11500.0)))))
  )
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
        (if (>= x1 xL)
          (box3d "3D-ROOF-WEB" (- x1 25) (- yc 25) 8225 (+ x1 25) (+ yc 25) (- (roof-z-A x1 ox) 75))
        )
      )
      (foreach pair '((7800 8600) (8600 9400))
        (setq x1 (+ ox (car pair)))
        (setq x2 (+ ox (cadr pair)))
        (if (>= x1 xL)
          (diag-web-xz "3D-ROOF-WEB" x1 8215 x2 (- (roof-z-A x2 ox) 65) yc 50.0 50.0)
        )
      )
    )
  )
)

;; Kuda-kuda Sayap B (20 ft) — Y = oy+11500 .. oy+15900 (EXACT W=4400 mm MIRROR SAYAP A!)
(defun draw-truss-wingB (xc ox oy / yF yB zF zB y1 y2)
  (setq yF (+ oy 11500.0))
  (if (> xc (+ ox 5500.0))
    (setq yF (+ oy 11500.0 (- xc (+ ox 5500.0))))
  )
  (setq yB (+ oy 15900.0))
  (if (> (- yB yF) 300.0)
    (progn
      (setq zF (roof-z-B yF oy))
      (setq zB (roof-z-B yB oy))
      (sloped-bar-yz "3D-ROOF-TRUSS" yF (- zF 75) yB (- zB 75) (- xc 37.5) (+ xc 37.5) 75)
      (box3d "3D-ROOF-TRUSS" (- xc 37.5) (max yF (+ oy 13000)) 8150 (+ xc 37.5) yB 8225)
      ;; Pengaku diagonal kantilever depan (Seg 3) — cermin persis Sayap A!
      (if (< yF (+ oy 12800))
        (diag-web-yz "3D-ROOF-WEB" (+ yF 100) (- (roof-z-B (+ yF 100) oy) 65)
                                   (+ oy 13000) 8020 xc 50.0 50.0)
      )
      (foreach y_off '(13000 13800 14600 15400 15900)
        (setq y1 (+ oy y_off))
        (if (>= y1 yF)
          (box3d "3D-ROOF-WEB" (- xc 25) (- y1 25) 8225 (+ xc 25) (+ y1 25) (- (roof-z-B y1 oy) 75))
        )
      )
      ;; Diagonal web dalam di atas 20 ft (CERMIN IDENTIK Sayap A!)
      (foreach pair '((13800 14600) (14600 15400))
        (setq y1 (+ oy (car pair)))
        (setq y2 (+ oy (cadr pair)))
        (if (>= y1 yF)
          (diag-web-yz "3D-ROOF-WEB" y1 8215 y2 (- (roof-z-B y2 oy) 65) xc 50.0 50.0)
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
;; MAIN ROUTINE: c:BUILD_3D_ATAP_L_V2
;; ============================================================================
(defun c:BUILD_3D_ATAP_L_V2 ( / old_os old_cmd ox oy x0 y0 z_g z_f1 z_f2 z_ctop z_sp y_st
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
  ;; Atap L Simetris + Sambungan Aman
  (mk-layer "3D-ROOF-BEAM"   162 "Continuous" 45) ;; Spreader WF 150x75
  (mk-layer "3D-ROOF-VBEAM"  6   "Continuous" 50) ;; Balok Jurai Dalam 45° (UNGU)
  (mk-layer "3D-ROOF-CONN"   2   "Continuous" 40) ;; Plat Sambung / Gusset & Corner Casting (KUNING)
  (mk-layer "3D-ROOF-TRUSS"  5   "Continuous" 45) ;; Rafter SHS 75x75
  (mk-layer "3D-ROOF-WEB"    140 "Continuous" 25) ;; Web SHS 50x50
  (mk-layer "3D-ROOF-PURLIN" 92  "Continuous" 25) ;; Gording CNP 100
  (mk-layer "3D-ROOF-VALLEY" 1   "Continuous" 40) ;; Talang Jurai Dalam 400 mm mulus (MERAH)
  (mk-layer "3D-ROOF-GUTTER" 4   "Continuous" 30) ;; Talang Dalam & Downspout Ø4" (CYAN)
  (mk-layer "3D-ROOF-FASCIA" 250 "Continuous" 40) ;; Lisplang SERAGAM 220 mm + Capping
  (mk-layer "3D-ROOF-SHEET"  8   "Continuous" 13) ;; Penutup Atap UPVC/Spandek
  (mk-layer "3D-ROOF-LAP"    40  "Continuous" 25) ;; Pita End-Lap SNI 250 mm

  (setq ox 1000.0 oy 1000.0)
  (setq x0 (+ ox 5500.0))
  (setq y0 (+ oy 11500.0))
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

  ;; 4. Balkon Lt.1 & Lt.2 + Railing R3 (Las Langsung, NO baseplate/anchor)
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
  ;; 7. **ATAP L SIMETRIS + BALOK JURAI 45° + PLAT SAMBUNG / TIE-DOWN AMAN**
  ;; ==========================================================================

  ;; 7A. Balok Spreader WF 150x75 + Pelat Tie-Down di 8 ISO Corner Casting (KUNING!)
  (box3d "3D-ROOF-BEAM" (+ ox 6960) (- oy 200) z_ctop (+ ox 7040) (+ oy 15650) z_sp)
  (box3d "3D-ROOF-BEAM" (+ ox 9360) (- oy 200) z_ctop (+ ox 9440) (+ oy 15650) z_sp)
  (box3d "3D-ROOF-BEAM" ox (+ oy 12960) z_ctop (+ ox 9440) (+ oy 13040) z_sp)
  (box3d "3D-ROOF-BEAM" ox (+ oy 15560) z_ctop (+ ox 9440) (+ oy 15640) z_sp)
  ;; Pelat sambung kuning 250x250x12 + baut M16 Gr.8.8 di semua Corner Casting utama
  (foreach pt '((1000 13000) (1000 15600) (7000 13000) (7000 15600)
                (7000 0) (9400 0) (7000 12000) (9400 12000) (9400 15600))
    (box3d "3D-ROOF-CONN" (+ ox (car pt) -125) (+ oy (cadr pt) -125) (- z_ctop 12)
                          (+ ox (car pt) 125)  (+ oy (cadr pt) 125)  (+ z_ctop 22))
  )

  ;; 7B. **BALOK JURAI DALAM DIAGONAL 45° (VALLEY BEAM WF 150x75, UNGU)**
  ;;     Menerima seluruh ujung gording CNP 100 & rafter dari KEDUA sayap!
  (valley-beam-45 "3D-ROOF-VBEAM" x0 y0 7790.0 4400.0 (* 4400.0 0.176327) 100.0 160.0)
  ;;     Balok Tie Horizontal & Pelat Gusset sudut dalam K4 (tahan uplift & puntir!)
  (box3d "3D-ROOF-CONN" (- x0 150) (- y0 150) 7740 (+ x0 150) (+ y0 150) 7970)
  (diag-web-xz "3D-ROOF-VBEAM" x0 7830 (+ ox 7000) 8020 y0 75.0 75.0)
  (diag-web-yz "3D-ROOF-VBEAM" y0 7830 (+ oy 13000) 8020 x0 75.0 75.0)

  ;; 7C. Rafter/Truss Sayap A (40 ft + KM) — EXACT W = 4400 mm (X = ox+5500 .. ox+9900)
  (foreach y '(0 2400 4800 7200 9600 12000 14400)
    (draw-truss-wingA (+ oy y) ox oy)
  )
  ;; 7 Gording CNP 100 Sayap A (@733,3 mm) — bertemu 1-ke-1 dengan Sayap B di garis 45°!
  (foreach x_off '(5500 6233 6967 7700 8433 9167 9900)
    (setq xp (+ ox x_off))
    (setq zp (roof-z-A xp ox))
    (box3d "3D-ROOF-PURLIN" (- xp 22) (- oy 300) zp (+ xp 22) (+ y0 (- xp x0)) (+ zp 100))
  )

  ;; 7D. Rafter/Truss Sayap B (20 ft + KM) — EXACT W = 4400 mm (Y = oy+11500 .. oy+15900)!
  (foreach x '(0 1000 3000 5000 7000 8450 9900)
    (draw-truss-wingB (+ ox x) ox oy)
  )
  ;; 7 Gording CNP 100 Sayap B (@733,3 mm) — CERMIN IDENTIK bertemu PAS di garis 45°!
  (foreach y_off '(11500 12233 12967 13700 14433 15167 15900)
    (setq yp (+ oy y_off))
    (setq zp (roof-z-B yp oy))
    (box3d "3D-ROOF-PURLIN" (- ox 400) (- yp 22) zp (+ x0 (- yp y0)) (+ yp 22) (+ zp 100))
  )

  ;; 7E. Penutup Atap Sayap A & B — **EXACT W=4400 mm, TRUE 45° MITERED SLICE!**
  (setq zL (+ (roof-z-A (+ ox 5500) ox) 100))
  (setq zR (+ (roof-z-A (+ ox 9900) ox) 100))
  (setq entA (sloped-bar-xz "3D-ROOF-SHEET" (+ ox 5460) zL (+ ox 9950) zR (- oy 350) (+ oy 15950) 35))
  (slice-45 entA x0 y0 (list (+ ox 9000) (+ oy 4000) 8500.0))

  (setq zF (+ (roof-z-B (+ oy 11500) oy) 100))
  (setq zB (+ (roof-z-B (+ oy 15900) oy) 100))
  (setq entB (sloped-bar-yz "3D-ROOF-SHEET" (+ oy 11460) zF (+ oy 15950) zB (- ox 450) (+ ox 9950) 35))
  (slice-45 entB x0 y0 (list (+ ox 3000) (+ oy 15000) 8500.0))

  ;; 7F. Pita Penanda End-Lap SNI 250 mm (EXACT simetris di tengah W=4400: +2200 mm!)
  (sloped-bar-xz "3D-ROOF-LAP" (+ ox 7700) (+ (roof-z-A (+ ox 7700) ox) 136)
                               (+ ox 7950) (+ (roof-z-A (+ ox 7950) ox) 136)
                               (- oy 320) (+ y0 2200) 8)
  (sloped-bar-yz "3D-ROOF-LAP" (+ oy 13700) (+ (roof-z-B (+ oy 13700) oy) 136)
                               (+ oy 13950) (+ (roof-z-B (+ oy 13950) oy) 136)
                               (- ox 420) (+ x0 2200) 8)

  ;; 7G. **Talang Jurai Dalam 400 mm Mulus + Flashing Penutup Atas (EXACT sampai ujung 4400!)**
  (valley-beam-45 "3D-ROOF-VALLEY" x0 y0 7955.0 4400.0 (* 4400.0 0.176327) 400.0 95.0)
  (valley-beam-45 "3D-ROOF-CONN" x0 y0 (+ zL 36) 4400.0 (* 4400.0 0.176327) 180.0 10.0)

  ;; 7H. **Lisplang / Fascia SERAGAM 220 mm di SEMUA SISI** (bertemu tepat di ox+9980, oy+15980!)
  ;;     Sayap A: kiri, depan, dan kanan
  (box3d "3D-ROOF-FASCIA" (+ ox 5420) (- oy 350) (- zL 220) (+ ox 5460) (+ oy 11500) (+ zL 45))
  (sloped-bar-xz "3D-ROOF-FASCIA" (+ ox 5420) (- zL 220) (+ ox 9980) (- zR 220) (- oy 385) (- oy 345) 265)
  (box3d "3D-ROOF-FASCIA" (+ ox 9940) (- oy 350) (- zR 220) (+ ox 9980) (+ oy 15980) (+ zR 45))
  ;;     Sayap B: depan, kiri, dan belakang (Z_B = Z_R = 8726 mm IDENTIK!)
  (box3d "3D-ROOF-FASCIA" (- ox 450) (+ oy 11460) (- zF 220) (+ ox 5460) (+ oy 11500) (+ zF 45))
  (sloped-bar-yz "3D-ROOF-FASCIA" (+ oy 11460) (- zF 220) (+ oy 15980) (- zB 220) (- ox 485) (- ox 445) 265)
  (box3d "3D-ROOF-FASCIA" (- ox 485) (+ oy 15940) (- zB 220) (+ ox 9980) (+ oy 15980) (+ zB 45))

  ;;     Talang Dalam Menghadap Teras + Pipa Buang Ø4" di K4
  (box3d "3D-ROOF-GUTTER" (+ ox 5460) (- oy 320) (- zL 110) (+ ox 5580) (+ oy 11500) (- zL 10))
  (box3d "3D-ROOF-GUTTER" (- ox 420) (+ oy 11500) (- zF 110) (+ ox 5580) (+ oy 11620) (- zF 10))
  (box3d "3D-ROOF-GUTTER" (+ ox 5480) (+ oy 11490) z_g (+ ox 5590) (+ oy 11600) (- zL 10))

  ;; Default view: Isometric depan-kiri
  (command-s "_.VPOINT" "_non" "-1.15,-1.40,0.75")
  (command-s "_.ZOOM" "_E")

  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_3D_ATAP_L_V2 selesai: Sayap 20ft & 40ft SIMETRIS + Balok Jurai 45° + Sambungan Aman!\n")
)
