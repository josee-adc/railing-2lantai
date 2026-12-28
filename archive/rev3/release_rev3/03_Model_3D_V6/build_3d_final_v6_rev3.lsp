;; ============================================================================
;; MODEL 3D FINAL V6 (REV. 3) — ATAP MONOPITCH + 6 KOLOM + PERBAIKAN STRUKTUR SNI
;; Revisi sesuai permintaan pengguna (23 Des 2026):
;;   1. Atap kembali ke desain awal railing_3d_full_atap (Monopitch Pratt Truss
;;      SHS 75x75 + web SHS 50x50 + CNP 125 + WF 200 spreader, 10.1° ke kiri)
;;   2. SEMUA kolom atap C1-C8 & footing DIHAPUS -> area parkiran bersih!
;;   3. Lebar atap (dari ujung kanan ox+10000, overhang kanan 600 mm):
;;      - Bagian 40 ft (Y=-200..12000) : 8.0 m (X = ox+2000 .. ox+10000)
;;      - Bagian 20 ft (Y=12000..17500): 9.5 m (X = ox+500  .. ox+10000)
;;      -> membentuk SIKU 1.5 m tepat di pertemuan 20 ft (Y=oy+12000)!
;;   4. 6 Kolom Kritis K1-K6 DIPERTAHANKAN dari tanah/Lt.1 sampai Balkon Lt.2:
;;      - K1 & K3: Pipa Carbon Steel 3 inch (OD 88.9 mm, Magenta)
;;      - K2, K4, K5, K6: Hollow 50x100x3.0 mm (Merah, Lt.1->Lt.2 saja, tidak sentuh tanah) + Highlight REV.3
;;   5. Tetap: KM 4 sisi penuh, Railing R3 las langsung (0 baseplate/anchor),
;;      Rim Hollow 50x100, Tangga 1 (blkg 20ft dr KM, landing 800mm) & Tangga 2
;;      (dpn 20ft ke P.KM) tanpa 5 tiang bantu merah.
;; File: build_3d_final_v6_rev3.lsp (Rev. 3) | Satuan: mm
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

(defun cyl3d (lay cx cy z1 z2 rad / h)
  (setq h (float (abs (- z2 z1))))
  (if (and (> h 1.0) (> rad 0.5))
    (progn
      (set-lay lay)
      (command-s "_.CYLINDER" (list (float cx) (float cy) (float (min z1 z2))) (float rad) h)
    )
  )
)

;; Kolom Kritis K1 & K3: Pipa Carbon Steel 3" SCH 40 (OD 88.9 mm -> r=44.45 mm, Magenta)
;; DARI DASAR (z_g) SAMPAI ATAP (z_rb) + bracket pengunci 500 mm ke rangka atap 20 ft!
(defun draw-pipe3-col (cx cy z_g z_f1 z_f2 z_rb / )
  (box3d "3D-REV3-UMPAK" (- cx 350) (- cy 350) 0 (+ cx 350) (+ cy 350) z_g)
  (box3d "3D-RIM-BEAM" (- cx 110) (- cy 110) z_g (+ cx 110) (+ cy 110) (+ z_g 14))
  (cyl3d "3D-COL-PIPE3" cx cy (+ z_g 14) z_rb 44.45)
  ;; Krah pengikat pipa pada Balkon Lt.1, Lt.2 & Head Plate Atap
  (cyl3d "3D-COL-PIPE3" cx cy (- z_f1 120) (- z_f1 60) 60.0)
  (cyl3d "3D-COL-PIPE3" cx cy (- z_f2 120) (- z_f2 60) 60.0)
  (box3d "3D-ROOF-BEAM" (- cx 100) (- cy 100) (- z_rb 14) (+ cx 100) (+ cy 100) z_rb)
  (box3d "3D-ROOF-BEAM" cx (- cy 50) (- z_rb 150) (+ cx 550) (+ cy 50) z_rb)
)

;; Elevasi atap monopitch penuh (identik dengan build_3d_full_atap.lsp: 10.1° turun ke kiri)
(defun roof-z-mono (x ox z_rb / )
  (+ (float z_rb) 550.0 (* (- (float x) (float ox)) (/ 1250.0 7000.0)))
)

;; 1 Unit Kuda-kuda Monopitch Tapered Pratt Truss (SHS 75x75 + web SHS 50x50)
;; Mendukung bentang berbeda (8.0 m di 40 ft & 9.5 m di 20 ft) dalam 1 bidang miring mulus!
(defun draw-truss-mono (yc x_left x_right ox z_rb / zL zR dx x1 x2 z2)
  (setq zL (roof-z-mono x_left ox z_rb))
  (setq zR (roof-z-mono x_right ox z_rb))
  ;; Batang Bawah Horizontal (SHS 75x75)
  (box3d "3D-ROOF-TRUSS" x_left (- yc 37.5) z_rb x_right (+ yc 37.5) (+ z_rb 75))
  ;; Batang Atas Miring (SHS 75x75)
  (sloped-bar-xz "3D-ROOF-TRUSS" x_left (- zL 75) x_right (- zR 75) (- yc 37.5) (+ yc 37.5) 75)
  ;; Tiang Vertikal Web (SHS 50x50) tiap 1000 mm dari grid kanan ox+10000
  (foreach x_off '(500 1000 2000 3000 4000 5000 6000 7000 8000 9000 10000)
    (setq x1 (+ ox x_off))
    (if (and (>= x1 (- x_left 1.0)) (<= x1 (+ x_right 1.0)))
      (box3d "3D-ROOF-WEB" (- x1 25) (- yc 25) (+ z_rb 75) (+ x1 25) (+ yc 25) (- (roof-z-mono x1 ox z_rb) 75))
    )
  )
  ;; Diagonal Web Pratt (SHS 50x50)
  (foreach x_pair '((500 1000) (1000 2000) (2000 3000) (3000 4000) (4000 5000)
                    (5000 6000) (6000 7000) (7000 8000) (8000 9000) (9000 10000))
    (setq x1 (+ ox (car x_pair)) x2 (+ ox (cadr x_pair)))
    (if (and (>= x1 (- x_left 1.0)) (<= x2 (+ x_right 1.0)))
      (progn
        (setq z2 (roof-z-mono x2 ox z_rb))
        (diag-web-xz "3D-ROOF-WEB" x1 (+ z_rb 65) x2 (- z2 65) yc 50.0 50.0)
      )
    )
  )
)

;; Kolom Kritis K2, K4, K5, K6: Hollow 50x100x3.0 mm (Merah)
;; HANYA DARI BALKON LT.1 (z_f1) KE BALKON LT.2 (z_f2) — TIDAK MENYENTUH TANAH!
(defun draw-crit-col (cx cy orient z_f1 z_f2 / dx dy)
  (if (= orient "X")
    (setq dx 50.0 dy 25.0)  ;; sisi 100 mm arah X
    (setq dx 25.0 dy 50.0)  ;; sisi 100 mm arah Y
  )
  (box3d "3D-COL-NEW" (- cx dx) (- cy dy) (- z_f1 100) (+ cx dx) (+ cy dy) (- z_f2 100))
  (box3d "3D-COL-NEW" (- cx (+ dx 25)) (- cy (+ dy 25)) (- z_f1 120) (+ cx (+ dx 25)) (+ cy (+ dy 25)) (- z_f1 95))
  (box3d "3D-COL-NEW" (- cx (+ dx 25)) (- cy (+ dy 25)) (- z_f2 125) (+ cx (+ dx 25)) (+ cy (+ dy 25)) (- z_f2 100))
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

;; ---- TANGGA 1 & 2 (ARAH X): Lebar luar 800 mm (80 cm), Stringer UNP 100, Railing R3 KIRI & KANAN! ----
(defun build-stair-x (y_ref x_start z_start x_end z_end n_risers tread_a n_posts side_flag /
                      r_h dx dir i px0 pz0 y1 y2 yr frac post_x post_z)
  (setq r_h (/ (float (- z_end z_start)) (float n_risers)))
  (setq dx (- (float x_end) (float x_start)))
  (setq dir (if (> dx 0.0) 1.0 -1.0))
  (setq y1 (float y_ref))
  (setq y2 (+ y1 800.0)) ;; Lebar tangga ujung-ke-ujung = 800 mm (80 cm)!

  ;; 2x Stringer UNP 100 arah XZ (flens 50 mm, tinggi 100 mm)
  (sloped-bar-xz "3D-STAIR-STR" x_start (- z_start 125) x_end (- z_end 125) y1 (+ y1 50) 115)
  (sloped-bar-xz "3D-STAIR-STR" x_start (- z_start 125) x_end (- z_end 125) (- y2 50) y2 115)

  ;; Pijakan Expanded Metal F 2028 + Rangka Hollow 60x40 ALL WELDED (lebar bersih 700 mm x 250 mm)
  (setq i 1)
  (while (< i n_risers)
    (setq px0 (+ x_start (* dir (1- i) tread_a)))
    (setq pz0 (+ z_start (* i r_h)))
    (box3d "3D-STAIR-TREAD" px0 (+ y1 50) (- pz0 44) (+ px0 (* dir tread_a)) (- y2 50) pz0)
    (setq i (1+ i))
  )

  ;; Railing Tangga SISI KIRI & KANAN (desain sama dgn Railing R3 miring!)
  (foreach yr (list y1 (- y2 60.0))
    (sloped-bar-xz "3D-RAIL-MAIN" x_start (+ z_start 960) x_end (+ z_end 960) yr (+ yr 60) 40)
    (sloped-bar-xz "3D-RAIL-MAIN" x_start (+ z_start 840) x_end (+ z_end 840) (+ yr 10) (+ yr 50) 20)
    (sloped-bar-xz "3D-RAIL-MAIN" x_start (+ z_start 100) x_end (+ z_end 100) yr (+ yr 60) 40)
    ;; Sloped mesh infill bars (Expanded Metal F 2028)
    (foreach z_off '(280 460 650)
      (sloped-bar-xz "3D-RAIL-MESH" x_start (+ z_start z_off) x_end (+ z_end z_off) (+ yr 26) (+ yr 34) 8)
    )
    (setq i 0)
    (while (<= i n_posts)
      (setq frac (/ (float i) (float n_posts)))
      (setq post_x (+ x_start (* frac dx)))
      (setq post_z (+ z_start (* frac (- z_end z_start))))
      (box3d "3D-RAIL-POST" (- post_x 20) yr (- post_z 40) (+ post_x 20) (+ yr 60) (+ post_z 960))
      (setq i (1+ i))
    )
  )
)

;; ---- Balkon Lt.1 / Lt.2 + UNP 80 @800 (Lt.2 eksisting) + Rim 50x100 + Railing R3 ----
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
  ;; Lantai Kalsifloor 20 mm LEBAR 80 cm dimulai tepat dari TITIK 0 (rapat dinding kontainer!)
  (box3d "3D-DECK" (+ ox 200) (+ oy 15600) (- z0 20) (+ ox 7100) (+ oy 16400) z0)
  (box3d "3D-DECK" (+ ox 200) (+ oy 13000) (- z0 20) (+ ox 1000) (+ oy 15600) z0)
  (box3d "3D-DECK" (+ ox 200) (+ oy 12200) (- z0 20) (+ ox 7000) (+ oy 13000) z0)
  (box3d "3D-DECK" (+ ox 6200) oy          (- z0 20) (+ ox 7000) (+ oy 12200) z0)
  ;; Rim Beam HOLLOW 50x100x3.0 mm (termasuk penutup ujung 20 ft X=ox+7100 seperti ujung 40 ft!)
  (box3d "3D-RIM-BEAM" ox (+ oy 16575) (- z0 100) (+ ox 7125) (+ oy 16625) z0)
  (box3d "3D-RIM-BEAM" (+ ox 7075) (+ oy 15600) (- z0 100) (+ ox 7125) (+ oy 16625) z0)
  (box3d "3D-RIM-BEAM" (- ox 25) (+ oy 12000) (- z0 100) (+ ox 25) (+ oy 16625) z0)
  (box3d "3D-RIM-BEAM" ox (+ oy 11975) (- z0 100) (+ ox 6025) (+ oy 12025) z0)
  (box3d "3D-RIM-BEAM" (+ ox 5975) (- oy 25) (- z0 100) (+ ox 6025) (+ oy 12025) z0)
  (box3d "3D-RIM-BEAM" (+ ox 5975) (- oy 25) (- z0 100) (+ ox 7000) (+ oy 25) z0)

  ;; Seg 1 (Belakang 20 ft): Bukaan Landing Lt.1 di X=3700..4500 (800 mm, REVISI A-203!)
  (if (= mode "LT1")
    (progn
      (rail-seg-3d "X" (+ oy 16600) ox (+ ox 3700) z0
        (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3200 3700)))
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

  ;; Seg 5 (Ujung 40 ft) & Seg 1B (RAILING PENUTUP UJUNG 20 ft di X=ox+7100 seperti di 40 ft!)
  (rail-seg-3d "X" oy (+ ox 6000) (+ ox 7000) z0 (list (+ ox 6000) (+ ox 7000)))
  (rail-seg-3d "Y" (+ ox 7100) (+ oy 15600) (+ oy 16600) z0 (list (+ oy 15600) (+ oy 16600)))
)

;; ============================================================================
;; MAIN ROUTINE: c:BUILD_3D_FINAL_V6_REV3
;; ============================================================================
(defun c:BUILD_3D_FINAL_V6_REV3 ( / old_os old_cmd ox oy z_g z_f1 z_f2 z_ctop z_rb
                               xp zp y1 y2 zL zR zL20 zL40)
  (setq old_os (getvar "OSMODE"))
  (setq old_cmd (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (setvar "OSMODE" 0)
  (setvar "FILEDIA" 0)
  (setvar "CMDDIA" 0)
  (setvar "INSUNITS" 4)
  (setvar "FACETRES" 2.0)

  (mk-layer "3D-CONTAINER"   140 "Continuous" 25) ;; Biru Baja Kontainer
  (mk-layer "3D-CONT-DARK"   250 "Continuous" 25) ;; Cat bawah hitam Lt.1 40ft (sesuai foto!)
  (mk-layer "3D-KM-WALL"     51  "Continuous" 35) ;; Krem Hangat KM 4 Sisi (kontras!) ;; Tembok KM 4 sisi penuh sampai bawah!
  (mk-layer "3D-DOOR"        34  "Continuous" 25) ;; Cokelat Tua Pintu & Jendela ;; Pintu & jendela (sesuai foto!)
  (mk-layer "3D-EXST-COL"    250 "Continuous" 35)
  (mk-layer "3D-UNP-EXST"    144 "Continuous" 25)
  (mk-layer "3D-DECK"        94  "Continuous" 18)
  (mk-layer "3D-RIM-BEAM"    40  "Continuous" 35)
  (mk-layer "3D-COL-NEW"     1   "Continuous" 50)
  (mk-layer "3D-COL-PIPE3"   6   "Continuous" 50) ;; K1 & K3: Pipa Carbon 3 inch (OD 88.9 mm, Magenta)
  (mk-layer "3D-CONC"        252 "Continuous" 25)
  (mk-layer "3D-RAIL-MAIN"   250 "Continuous" 35)
  (mk-layer "3D-RAIL-POST"   30  "Continuous" 35)
  (mk-layer "3D-RAIL-MESH"   254 "Continuous" 13)
  (mk-layer "3D-STAIR-STR"   5   "Continuous" 40)
  (mk-layer "3D-STAIR-TREAD" 4   "Continuous" 35)
  (mk-layer "3D-STAIR-SUP"   6   "Continuous" 40)
  (mk-layer "3D-GROUND"      96  "Continuous" 18)
  (mk-layer "3D-ROOF-BEAM"   162 "Continuous" 45)
  (mk-layer "3D-ROOF-TRUSS"  5   "Continuous" 45)
  (mk-layer "3D-ROOF-WEB"    140 "Continuous" 25)
  (mk-layer "3D-ROOF-PURLIN" 92  "Continuous" 25)
  (mk-layer "3D-ROOF-BRACE"  1   "Continuous" 20)
  (mk-layer "3D-ROOF-GUTTER" 4   "Continuous" 30)
  (mk-layer "3D-ROOF-FASCIA" 250 "Continuous" 40)
  (mk-layer "3D-ROOF-SHEET"  8   "Continuous" 13)
  (mk-layer "3D-REV3-BRACE"  3   "Continuous" 45) ;; REV.3: Knee Brace Lt.1 & Fly-Brace Atap (Hijau Terang)
  (mk-layer "3D-REV3-UMPAK"  4   "Continuous" 40) ;; REV.3: Umpak K1/K3 700x700 (Cyan Terang)
  (mk-layer "3D-REV3-ANCHOR" 1   "Continuous" 45) ;; REV.3: Twist-Lock & Angkur Uplift 40ft (Merah Terang)

  (setq ox 1000.0 oy 1000.0)
  (setq z_g    800.0)
  (setq z_f1  2800.0)
  (setq z_f2  5400.0)
  (setq z_ctop 8000.0)
  (setq z_rb  8200.0)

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

  ;; 6. **6 KOLOM KRITIS K1-K6:**
  ;;    - K1 & K3: Pipa Carbon Steel 3" SCH 40 DARI TANAH SAMPAI ATAP (z_g -> z_rb)!
  ;;    - K2, K4, K5, K6: Hollow 50x100x3.0 mm HANYA BALKON LT.1 KE LT.2 (TIDAK SENTUH TANAH!)
  (draw-pipe3-col ox           (+ oy 16600) z_g z_f1 z_f2 z_rb) ;; K1 (Pipa 3" SCH 40 -> Atap)
  (draw-crit-col  (+ ox 7100)  (+ oy 16600) "Y" z_f1 z_f2)      ;; K2 (Balkon 1 -> 2 saja!)
  (draw-pipe3-col ox           (+ oy 12000) z_g z_f1 z_f2 z_rb) ;; K3 (Pipa 3" SCH 40 -> Atap)
  (draw-crit-col  (+ ox 6000)  (+ oy 12000) "X" z_f1 z_f2)      ;; K4 (Balkon 1 -> 2 saja!)
  (draw-crit-col  (+ ox 6000)  (+ oy 6400)  "X" z_f1 z_f2)      ;; K5 (Balkon 1 -> 2 saja!)
  (draw-crit-col  (+ ox 6000)  oy           "X" z_f1 z_f2)      ;; K6 (Balkon 1 -> 2 saja!)

  ;; 7. **TANGGA 1 & 2 (LEBAR 80 CM, UNP 100, RAILING KIRI-KANAN — TANPA BRACE MELAYANG!)**
  ;; 7A. TANGGA 1 (Belakang 20 ft, dr KM -> kiri, Landing 800x800 mm ditopang 2x Outrigger UNP 80 + Knee Brace L50 REV.3)
  (build-stair-x (+ oy 16650) (+ ox 7000) z_g (+ ox 4500) z_f1 11 250 3 "BACK")
  (box3d "3D-STAIR-TREAD" (+ ox 3700) (+ oy 16650) (- z_f1 100) (+ ox 4500) (+ oy 17450) z_f1)
  (rail-seg-3d "X" (+ oy 17420) (+ ox 3700) (+ ox 4500) z_f1 (list (+ ox 3700) (+ ox 4500)))
  (rail-seg-3d "Y" (+ ox 3730) (+ oy 16650) (+ oy 17450) z_f1 (list (+ oy 16650) (+ oy 17450)))
  ;; REV.3: Outrigger Landing T1 diperkuat Double UNP 80 Box Las (90x80 mm, 0 tiang tanah, 0 brace melayang)
  (box3d "3D-REV3-BRACE" (+ ox 3680) (+ oy 15600) (- z_f1 100) (+ ox 3770) (+ oy 17450) (- z_f1 20))
  (box3d "3D-REV3-BRACE" (+ ox 4430) (+ oy 15600) (- z_f1 100) (+ ox 4520) (+ oy 17450) (- z_f1 20))

  ;; 7B. TANGGA 2 (Depan 20 ft, lebar 800 mm, Railing Kiri-Kanan; Landing Awal pakai Outrigger UNP 80 + Knee Brace L50 REV.3)
  (box3d "3D-STAIR-TREAD" (+ ox 800) (+ oy 11200) (- z_f1 100) (+ ox 1750) (+ oy 12000) z_f1)
  (rail-seg-3d "X" (+ oy 11230) (+ ox 800) (+ ox 1750) z_f1 (list (+ ox 800) (+ ox 1750)))
  (rail-seg-3d "Y" (+ ox 830) (+ oy 11200) (+ oy 12000) z_f1 (list (+ oy 11200) (+ oy 12000)))
  ;; REV.3: Outrigger Landing Awal T2 diperkuat Double UNP 80 Box Las (90x80 mm, 0 brace melayang!)
  (box3d "3D-REV3-BRACE" (+ ox 780)  (+ oy 11200) (- z_f1 100) (+ ox 870)  (+ oy 13000) (- z_f1 20))
  (box3d "3D-REV3-BRACE" (+ ox 1680) (+ oy 11200) (- z_f1 100) (+ ox 1770) (+ oy 13000) (- z_f1 20))

  (build-stair-x (+ oy 11200) (+ ox 1750) z_f1 (+ ox 5000) z_f2 14 250 4 "FRONT")
  (box3d "3D-STAIR-TREAD" (+ ox 5000) (+ oy 11200) (- z_f2 100) (+ ox 6000) (+ oy 12000) z_f2)
  (rail-seg-3d "X" (+ oy 11230) (+ ox 5000) (+ ox 6000) z_f2 (list (+ ox 5000) (+ ox 6000)))
  (rail-seg-3d "Y" (+ ox 5970) (+ oy 11200) (+ oy 12000) z_f2 (list (+ oy 11200) (+ oy 12000)))
  ;; Outrigger Landing Atas Lt.2 dari sasis 20 ft (oy+13000) + 2x Siku bertumpu ke K4 (koridor Lt.1 ke P.KM tetap bebas 2,5 m!)
  (box3d "3D-STAIR-STR" (+ ox 5000) (+ oy 11200) (- z_f2 100) (+ ox 5050) (+ oy 13000) z_f2)
  (box3d "3D-STAIR-STR" (+ ox 5950) (+ oy 11200) (- z_f2 100) (+ ox 6000) (+ oy 13000) z_f2)
  (diag-web-xz "3D-COL-NEW" (+ ox 5050) (- z_f2 100) (+ ox 5975) (- z_f2 750) (+ oy 11975) 50.0 55.0)
  (diag-web-yz "3D-COL-NEW" (+ oy 11250) (- z_f2 100) (+ oy 12000) (- z_f2 750) (+ ox 5975) 50.0 55.0)

  ;; 8. **ATAP MONOPITCH FULL (DESAIN AWAL railing_3d_full_atap.stl) — TANPA KOLOM ATAP C1-C8!**
  ;;    - 40 ft (Y=-200..12000) : X = ox+2000 .. ox+10000 = 8.0 m tepat!
  ;;    - 20 ft (Y=12000..17600): X = ox+500  .. ox+10000 = 9.5 m tepat! (SIKU 1.5 m di Y=oy+12000)
  ;;    - Kemiringan kontinu 10.1° turun ke kiri (-X), bebas kolom di seluruh area parkiran!

  ;; 8A. Balok Spreader WF 200x100 di atas Corner Casting 40 ft, KM & 20 ft (TANPA kolom C1-C8!)
  (box3d "3D-ROOF-BEAM" (+ ox 6950) oy z_ctop (+ ox 7050) (+ oy 17500) z_rb)
  (box3d "3D-ROOF-BEAM" (+ ox 9350) oy z_ctop (+ ox 9450) (+ oy 17500) z_rb)
  (box3d "3D-ROOF-BEAM" (+ ox 500) (+ oy 12950) z_ctop (+ ox 7050) (+ oy 13050) z_rb)
  (box3d "3D-ROOF-BEAM" (+ ox 500) (+ oy 15550) z_ctop (+ ox 9450) (+ oy 15650) z_rb)

  ;; 8B. Kuda-kuda Monopitch Pratt Truss (KK-1..KK-6 = 8.0 m di 40 ft; KK-6b..KK-8 = 9.5 m di 20 ft!)
  (foreach y '(0 2400 4800 7200 9600)
    (draw-truss-mono (+ oy y) (+ ox 2000) (+ ox 10000) ox z_rb)
  )
  ;; Kuda-kuda tepat di siku pertemuan Y = oy+12000 & area 20 ft + KM (lebar 9.5 m!)
  (foreach y '(12000 14250 16500)
    (draw-truss-mono (+ oy y) (+ ox 500) (+ ox 10000) ox z_rb)
  )

  ;; 8C. Gording CNP 125x50x20x3.2 @1000 mm
  ;;     - Jalur 20 ft saja (dx = 500, 1000) -> Y = oy+12000 .. oy+17500
  (foreach dx '(500 1000)
    (setq xp (+ ox dx) zp (roof-z-mono xp ox z_rb))
    (box3d "3D-ROOF-PURLIN" (- xp 25) (+ oy 12000) zp (+ xp 25) (+ oy 17500) (+ zp 125))
  )
  ;;     - Jalur penuh 40 ft + 20 ft (dx = 2000..10000) -> Y = oy-200 .. oy+17500
  (foreach dx '(2000 3000 4000 5000 6000 7000 8000 9000 10000)
    (setq xp (+ ox dx) zp (roof-z-mono xp ox z_rb))
    (box3d "3D-ROOF-PURLIN" (- xp 25) (- oy 200) zp (+ xp 25) (+ oy 17500) (+ zp 125))
  )

  ;; 8D. X-Bracing Ikatan Angin Rod Ø16 mm (2 bay ujung)
  (foreach y_pair '((0 2400) (14250 16500))
    (setq y1 (+ oy (car y_pair)) y2 (+ oy (cadr y_pair)))
    (foreach dx_pair '((2000 5000) (5000 7000))
      (setq xp (+ ox (car dx_pair)) zp (roof-z-mono xp ox z_rb))
      (box3d "3D-ROOF-BRACE" xp y1 (+ zp 20) (+ xp 22) y2 (+ zp 42))
    )
    (setq zL (+ (roof-z-mono (+ ox 2000) ox z_rb) 15))
    (setq zR (+ (roof-z-mono (+ ox 7000) ox z_rb) 15))
    (set-lay "3D-ROOF-BRACE")
    (command-s "_.LINE" (list (+ ox 2000) y1 zL) (list (+ ox 7000) y2 zR) "")
    (command-s "_.LINE" (list (+ ox 7000) y1 zR) (list (+ ox 2000) y2 zL) "")
  )

  ;; 8E. Talang Air Sisi Rendah Kiri + Siku + Downspout PVC Ø4" (diklem rapi di sudut 40 ft)
  (setq zL40 (roof-z-mono (+ ox 2000) ox z_rb))
  (setq zL20 (roof-z-mono (+ ox 500)  ox z_rb))
  (box3d "3D-ROOF-GUTTER" (+ ox 1820) (- oy 200) (+ zL40 20) (+ ox 2000) (+ oy 12000) (+ zL40 155))
  (box3d "3D-ROOF-GUTTER" (+ ox 320) (+ oy 12000) (+ zL20 20) (+ ox 500) (+ oy 17500) (+ zL20 155))
  ;; Downspout vertikal 20 ft ditarik ke samping pipa carbon 3" K3 (X=ox+0, bebas parkiran & tangga!)
  (box3d "3D-ROOF-GUTTER" (+ ox 45) (+ oy 11960) (- zL20 90) (+ ox 430) (+ oy 12070) (+ zL20 20))
  (box3d "3D-ROOF-GUTTER" (+ ox 45) (+ oy 11960) z_g (+ ox 155) (+ oy 12070) (+ zL20 20))
  ;; Downspout 40 ft ditarik horizontal di bawah ujung depan Y=oy-120 langsung ke kolom sudut kontainer 40 ft (X=ox+7000, TIDAK ada pipa sentuh tanah di K6!)
  (box3d "3D-ROOF-GUTTER" (+ ox 1820) (- oy 120) (- zL40 90) (+ ox 7000) (- oy 10) (+ zL40 20))
  (box3d "3D-ROOF-GUTTER" (+ ox 6890) (- oy 120) z_g (+ ox 7000) (- oy 10) (+ zL40 20))

  ;; 8F. Penutup Atap UPVC / Spandek 0.45 mm — 2 segmen mulus membentuk SIKU 1.5 m tepat di Y=oy+12000!
  ;;     - Bagian 40 ft: 8.0 m (X = ox+2000 .. ox+10000, Y = oy-250 .. oy+12000)
  ;;     - Bagian 20 ft: 9.5 m (X = ox+500  .. ox+10000, Y = oy+12000 .. oy+17600)
  (setq zL40 (+ (roof-z-mono (+ ox 2000) ox z_rb) 125))
  (setq zL20 (+ (roof-z-mono (+ ox 500)  ox z_rb) 125))
  (setq zR   (+ (roof-z-mono (+ ox 10000) ox z_rb) 125))
  (sloped-bar-xz "3D-ROOF-SHEET" (+ ox 2000) zL40 (+ ox 10000) zR (- oy 250) (+ oy 12000) 40)
  (sloped-bar-xz "3D-ROOF-SHEET" (+ ox 500)  zL20 (+ ox 10000) zR (+ oy 12000) (+ oy 17600) 40)
  ;; Listplank/Fascia tepi siku Y = oy+12000 (X = ox+500 .. ox+2000)
  (sloped-bar-xz "3D-ROOF-FASCIA" (+ ox 500) (- zL20 120) (+ ox 2000) (- zL40 120) (+ oy 11965) (+ oy 12005) 160)


  ;; 9. **REV. 3 PENAMBAHAN STRUKTUR SNI (DITANDAI WARNA KHUSUS):**
  ;; 9A. 4x Outrigger Lt.1 sudah diperkuat Double UNP 80 Box Las (di 7A & 7B) — 0 besi melayang, brace hanya di K4!

  ;; 9B. 12x Fly-Brace Bottom Chord Atap @2.0 m (L40x40x4, X=ox+3000 & ox+5000 pd KK-1..KK-6)
  (foreach y_kk '(0 2400 4800 7200 9600 12000)
    (foreach dx_fb '(3000 5000)
      (diag-web-xz "3D-REV3-BRACE" (+ ox dx_fb) (+ z_rb 35) (+ ox dx_fb 450) (- (roof-z-mono (+ ox dx_fb 450) ox z_rb) 20) (+ oy y_kk) 40.0 40.0)
    )
  )

  ;; 9C. Angkur Mati & Twist-Lock Anti-Uplift Kaki Kanan Kontainer 40 ft (tahan uplift 77.3 kN, Layer 3D-REV3-ANCHOR = Merah)
  (foreach y_anc '(0 6000 12000)
    (box3d "3D-REV3-ANCHOR" (+ ox 9150) (+ oy y_anc -80) (- z_g 40) (+ ox 9450) (+ oy y_anc 280) (+ z_g 120))
    (box3d "3D-REV3-ANCHOR" (+ ox 9180) (+ oy y_anc -20) (- z_f2 90) (+ ox 9420) (+ oy y_anc 220) (+ z_f2 90))
  )

  ;; Default view: sudut foto lokasi user (halaman depan menghadap siku atap 8m/9.5m!)
  (command-s "_.VPOINT" "_non" "-1.30,-1.20,0.48")
  (command-s "_.ZOOM" "_E")

  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_3D_FINAL_V6_REV3 selesai: Kontras KM vs Kontainer + Highlight REV.3 (Hijau=Brace, Cyan=Umpak 700, Merah=Angkur Uplift)!\n")
)
