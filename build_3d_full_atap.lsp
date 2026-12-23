;; ============================================================================
;; MODEL 3D LENGKAP AUTOCAD — KONTAINER 20ft+KM+40ft + RAILING R3 + 6 KOLOM
;; + TANGGA BACK 20ft + **ATAP BAJA MONOPITCH (SHS 75x75 + CNP 125 + WF 200)**
;; Sesuai Lembar A-01, S-01, S-02, S-03 (diperpanjang PENUH sampai ke 20 ft!)
;;   - Bentang total kuda-kuda KK: X = ox+0 .. ox+10000 (tritisan kiri 1000,
;;     bentang Kolom C -> kanan 40ft, tritisan kanan 600)
;;   - Kemiringan: 10.1° turun ke kiri (-X), h_low=550 mm, h_high=1800 mm
;;   - 8 unit Kuda-kuda KK (KK-1 s/d KK-8) sepanjang Y = 0 .. 16600 mm
;;     + overhang belakang 1000 mm (Y=17600) melindungi tangga back 20 ft!
;;   - Balok Spreader WF 200x100 di atas Corner Casting 40ft/KM/20ft
;;   - Kolom Portal Baru C1-C8 (SHS 150x150x4.5, HIJAU) + Footing 800x800
;;   - Balok Ring WF 200x100 di atas C1-C8 + Talang Air di sisi rendah kiri
;;   - Gording CNP 125x50x20x3.2 @1000 mm + X-Bracing Rod Ø16 (2 bay ujung)
;;   - Penutup Atap UPVC/Spandek (layer 3D-ROOF-SHEET, bisa di-hide utk cek!)
;; File: build_3d_full_atap.lsp | Satuan: mm (semua solid oktan positif)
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

;; Balok miring dalam bidang XZ (tebal Y = y1..y2, tinggi vertikal h_v)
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

;; Batang miring/diagonal 3D persegi dalam bidang XZ antara (x1,z1) -> (x2,z2)
;; Tebal dalam Y = w_y (sentris di y_c), tebal tegak lurus garis = t_p
(defun diag-web-xz (lay x1 z1 x2 z2 y_c w_y t_p / dx dz L nx nz hx hz y0)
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

;; ---- Helper: Elevasi garis atap bawah (top chord soffit) pada X ----
;; Slope = 1250 / 7000 = 0.1785714 (10.12°), di ox+0 tinggi truss = 550 mm
(defun roof-z-top (x ox z_bot / )
  (+ z_bot 550.0 (* (- (float x) ox) (/ 1250.0 7000.0)))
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

;; Kolom Penyangga Balkon K1-K6 (Merah)
(defun draw-crit-col (cx cy z_g z_f1 z_f2 / )
  (box3d "3D-CONC" (- cx 300) (- cy 300) 0 (+ cx 300) (+ cy 300) z_g)
  (box3d "3D-RIM-BEAM" (- cx 110) (- cy 110) z_g (+ cx 110) (+ cy 110) (+ z_g 14))
  (box3d "3D-COL-NEW" (- cx 50) (- cy 50) (+ z_g 14) (+ cx 50) (+ cy 50) z_f2)
  (box3d "3D-COL-NEW" (- cx 85) (- cy 85) (- z_f1 160) (+ cx 85) (+ cy 85) (- z_f1 100))
  (box3d "3D-COL-NEW" (- cx 85) (- cy 85) (- z_f2 160) (+ cx 85) (+ cy 85) (- z_f2 100))
)

;; Kolom Portal Atap Baru C1-C8 (SHS 150x150x4.5, HIJAU sesuai Lembar A-01 / S-02 Detail D!)
(defun draw-roof-col (cx cy z_g z_ring_bot / )
  ;; Footing beton K-250 (800x800x250 mm tertanam Z = 550..800 + pedestal pendek)
  (box3d "3D-CONC" (- cx 400) (- cy 400) (- z_g 260) (+ cx 400) (+ cy 400) (- z_g 10))
  (box3d "3D-CONC" (- cx 200) (- cy 200) (- z_g 10)  (+ cx 200) (+ cy 200) (+ z_g 120))
  ;; Base plate 300x300x12
  (box3d "3D-ROOF-BEAM" (- cx 150) (- cy 150) (+ z_g 120) (+ cx 150) (+ cy 150) (+ z_g 135))
  ;; Kolom SHS 150x150x4.5 menerus sampai bawah balok ring WF 200x100
  (box3d "3D-ROOF-COL" (- cx 75) (- cy 75) (+ z_g 135) (+ cx 75) (+ cy 75) z_ring_bot)
  ;; Pelat sambung atas 300x300x12
  (box3d "3D-ROOF-BEAM" (- cx 150) (- cy 150) (- z_ring_bot 15) (+ cx 150) (+ cy 150) z_ring_bot)
)

;; 1 Unit Kuda-Kuda Monopitch Tapered Pratt Truss (KK)
;; Batang Utama: SHS 75x75x3.2 | Web Vertical & Diagonal: SHS 50x50x3.0
(defun draw-truss-kk (yc ox z_bot / x_start x_end zL zR x1 x2 z1 z2)
  (setq x_start ox)               ;; ox + 0 (ujung kiri tritisan 1.0 m)
  (setq x_end   (+ ox 10000.0))   ;; ox + 10000 (ujung kanan tritisan 600 mm)
  (setq zL (roof-z-top x_start ox z_bot))
  (setq zR (roof-z-top x_end   ox z_bot))

  ;; Batang Bawah Horizontal (SHS 75x75)
  (box3d "3D-ROOF-TRUSS" x_start (- yc 37.5) z_bot x_end (+ yc 37.5) (+ z_bot 75))
  ;; Batang Atas Miring (SHS 75x75)
  (sloped-bar-xz "3D-ROOF-TRUSS" x_start (- zL 75) x_end (- zR 75) (- yc 37.5) (+ yc 37.5) 75)

  ;; Tiang Vertikal Web tiap 1000 mm (SHS 50x50)
  (foreach dx '(0 1000 2000 3000 4000 5000 6000 7000 8000 9000 10000)
    (setq x1 (+ ox dx))
    (setq z1 (roof-z-top x1 ox z_bot))
    (box3d "3D-ROOF-WEB" (- x1 25) (- yc 25) (+ z_bot 75) (+ x1 25) (+ yc 25) (- z1 75))
  )

  ;; Diagonal Web Pratt (SHS 50x50) dalam setiap bay 1000 mm
  (foreach dx '(0 1000 2000 3000 4000 5000 6000 7000 8000 9000)
    (setq x1 (+ ox dx))
    (setq x2 (+ ox dx 1000))
    (setq z1 (roof-z-top x1 ox z_bot))
    (setq z2 (roof-z-top x2 ox z_bot))
    ;; Diagonal naik ke kanan (arah gaya tekan/tarik optimal ke tumpuan kanan)
    (diag-web-xz "3D-ROOF-WEB" x1 (+ z_bot 65) x2 (- z2 65) yc 50.0 50.0)
  )
)

;; Tangga 2 Lantai Sisi Back 20 ft (UNP 120 + Pijakan 600x250 + Railing R3)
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

;; 1 Lantai Selasar + UNP 100 @800 + Rim Beam + Railing R3 (NO baseplate/anchor!)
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
;; MAIN ROUTINE: c:BUILD_3D_FULL_ATAP
;; ============================================================================
(defun c:BUILD_3D_FULL_ATAP ( / old_os old_cmd ox oy z_g z_f1 z_f2 z_ctop z_rb y_st dx xp zp yc y1 y2 zL zR)
  (setq old_os (getvar "OSMODE"))
  (setq old_cmd (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (setvar "OSMODE" 0)
  (setvar "FILEDIA" 0)
  (setvar "CMDDIA" 0)
  (setvar "INSUNITS" 4)
  (setvar "FACETRES" 2.0)

  ;; Layers (warna profesional sesuai Lembar A-01 / S-01 / S-02!)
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
  ;; Layer ATAP BAJA BARU (A-01 / S-01 / S-02)
  (mk-layer "3D-ROOF-COL"    3   "Continuous" 50)  ;; Kolom C1-C8 SHS 150x150x4.5 (HIJAU)
  (mk-layer "3D-ROOF-BEAM"   162 "Continuous" 45)  ;; WF 200x100 Spreader & Ring Beam (BIRU TUA)
  (mk-layer "3D-ROOF-TRUSS"  5   "Continuous" 45)  ;; Chord Kuda-kuda SHS 75x75 (BIRU)
  (mk-layer "3D-ROOF-WEB"    140 "Continuous" 25)  ;; Web Kuda-kuda SHS 50x50 (CYAN-BIRU)
  (mk-layer "3D-ROOF-PURLIN" 92  "Continuous" 25)  ;; Gording CNP 125x50x20x3.2 (HIJAU MUDA)
  (mk-layer "3D-ROOF-BRACE"  1   "Continuous" 20)  ;; X-Bracing Rod Ø16 mm (MERAH)
  (mk-layer "3D-ROOF-GUTTER" 4   "Continuous" 30)  ;; Talang Air Galvanis/UPVC (CYAN)
  (mk-layer "3D-ROOF-SHEET"  8   "Continuous" 13)  ;; Penutup Atap UPVC/Spandek (ABU-ABU)

  (setq ox 1000.0 oy 1000.0)
  (setq z_g    800.0)  ;; EL. ±0.000 (Tanah)
  (setq z_f1  2800.0)  ;; EL. +2.000 (Lt. 1 FFL)
  (setq z_f2  5400.0)  ;; EL. +4.600 (Lt. 2 FFL)
  (setq z_ctop 8000.0) ;; EL. +7.200 (Puncak atap Kontainer Lt. 2)
  (setq z_rb  8200.0)  ;; EL. +7.400 (Bawah Kuda-kuda KK = di atas WF 200x100!)
  (setq y_st (+ oy 16650.0))

  ;; 1. Pelat Lantai Tanah
  (box3d "3D-GROUND" 0 0 (- z_g 40) 11800 19800 z_g)

  ;; 2. Kolom Eksisting Bawah Kontainer (EL 0 -> Lt.1)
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

  ;; 3. Kontainer Eksisting 20 ft + KM + 40 ft (Lt.1 & Lt.2)
  (box3d "3D-CONTAINER" (+ ox 1000) (+ oy 13000) z_f1 (+ ox 7100) (+ oy 15600) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 1000) (+ oy 13000) z_f2 (+ ox 7100) (+ oy 15600) z_ctop)
  (box3d "3D-CONTAINER" (+ ox 7000) (+ oy 12000) z_f1 (+ ox 9400) (+ oy 15600) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) (+ oy 12000) z_f2 (+ ox 9400) (+ oy 15600) z_ctop)
  (box3d "3D-CONTAINER" (+ ox 7000) oy z_f1 (+ ox 9400) (+ oy 12000) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) oy z_f2 (+ ox 9400) (+ oy 12000) z_ctop)

  ;; 4. Balkon Lt.1 & Lt.2 + Railing R3 (Las Langsung, No Baseplate/Anchor)
  (build-floor-3d z_f1 "LT1")
  (build-floor-3d z_f2 "LT2")

  ;; 5. 6 Kolom Penyangga Balkon Kritis K1-K6 (Merah)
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
  ;; 7. **STRUKTUR ATAP BAJA MONOPITCH (DIOPERASIKAN PENUH SAMPAI KE 20 FT!)**
  ;; ==========================================================================

  ;; 7A. Kolom Portal Baru C1-C8 (SHS 150x150x4.5, HIJAU) di X = ox + 900
  ;;     (C1-C6 untuk area 40 ft/teras; C7-C8 perpanjangan penuh sampai ke 20 ft!)
  ;;     C8 di Y=16500 -> bersih 75 mm di depan Tangga 1 (Y=16650)!
  (foreach y '(0 2400 4800 7200 9600 12000 14250 16500)
    (draw-roof-col (+ ox 900) (+ oy y) z_g z_ctop)
  )

  ;; 7B. Balok Ring WF 200x100 di atas Kolom C1-C8 (X = ox+900, Z = 8000..8200)
  (box3d "3D-ROOF-BEAM" (+ ox 850) oy z_ctop (+ ox 950) (+ oy 17500) z_rb)

  ;; 7C. Balok Spreader WF 200x100 di atas Corner Casting 40 ft & KM (Detail C S-02!)
  ;;     Sisi kiri 40ft/KM (X = ox + 7000) & sisi kanan 40ft/KM (X = ox + 9400)
  (box3d "3D-ROOF-BEAM" (+ ox 6950) oy z_ctop (+ ox 7050) (+ oy 17500) z_rb)
  (box3d "3D-ROOF-BEAM" (+ ox 9350) oy z_ctop (+ ox 9450) (+ oy 17500) z_rb)
  ;; Spreader melintang di atas Corner Casting 20 ft (Y = oy+13000 & Y = oy+15600)
  (box3d "3D-ROOF-BEAM" (+ ox 900) (+ oy 12950) z_ctop (+ ox 7050) (+ oy 13050) z_rb)
  (box3d "3D-ROOF-BEAM" (+ ox 900) (+ oy 15550) z_ctop (+ ox 9450) (+ oy 15650) z_rb)

  ;; 7D. 8 Unit Kuda-Kuda Monopitch KK-1 s/d KK-8 (Y = 0 .. 16500 mm, penuh sampai 20 ft!)
  (foreach y '(0 2400 4800 7200 9600 12000 14250 16500)
    (draw-truss-kk (+ oy y) ox z_rb)
  )

  ;; 7E. 11 Jalur Gording CNP 125x50x20x3.2 @1000 mm (Y = oy-200 .. oy+17500 melindungi tangga!)
  (foreach dx '(0 1000 2000 3000 4000 5000 6000 7000 8000 9000 10000)
    (setq xp (+ ox dx))
    (setq zp (roof-z-top xp ox z_rb))
    (box3d "3D-ROOF-PURLIN" (- xp 25) (- oy 200) zp (+ xp 25) (+ oy 17500) (+ zp 125))
  )

  ;; 7F. X-Bracing Ikatan Angin Rod Ø16 mm (2 bay ujung: KK-1<->KK-2 & KK-7<->KK-8)
  (foreach y_pair '((0 2400) (14250 16500))
    (setq y1 (+ oy (car y_pair)))
    (setq y2 (+ oy (cadr y_pair)))
    (foreach dx_pair '((1000 4000) (4000 7000))
      (setq xp (+ ox (car dx_pair)))
      (setq zp (roof-z-top xp ox z_rb))
      (box3d "3D-ROOF-BRACE" xp y1 (+ zp 20) (+ xp 22) y2 (+ zp 42)) ;; ties visual rod
    )
    ;; Diagonal rod di bidang atap (tampak jelas saat sheet di-hide)
    (setq zL (+ (roof-z-top (+ ox 1000) ox z_rb) 15))
    (setq zR (+ (roof-z-top (+ ox 7000) ox z_rb) 15))
    (set-lay "3D-ROOF-BRACE")
    (command-s "_.LINE" (list (+ ox 1000) y1 zL) (list (+ ox 7000) y2 zR) "")
    (command-s "_.LINE" (list (+ ox 7000) y1 zR) (list (+ ox 1000) y2 zL) "")
  )

  ;; 7G. Talang Air Galvanis/UPVC di Sisi Rendah Kiri (X = ox - 180 .. ox, Y = oy-200..oy+17500)
  (setq zL (roof-z-top ox ox z_rb))
  (box3d "3D-ROOF-GUTTER" (- ox 180) (- oy 200) (+ zL 20) ox (+ oy 17500) (+ zL 155))

  ;; 7H. Penutup Atap UPVC Double Layer / Spandek 0.45 mm (di atas Gording CNP 125!)
  ;;     Diperpanjang penuh Y = oy-250 .. oy+17600 (melindungi 40ft + Teras + 20ft + KM + Tangga!)
  (setq zL (+ (roof-z-top ox ox z_rb) 125))
  (setq zR (+ (roof-z-top (+ ox 10000) ox z_rb) 125))
  (sloped-bar-xz "3D-ROOF-SHEET" (- ox 120) zL (+ ox 10150) zR (- oy 250) (+ oy 17600) 40)

  ;; Default view: Isometric depan-kiri (mirip foto lokasi user)
  (command-s "_.VPOINT" "_non" "-1.15,-1.40,0.68")
  (command-s "_.ZOOM" "_E")

  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_3D_FULL_ATAP selesai: 40ft + 20ft + KM + Railing R3 + 6 Kolom + Tangga + ATAP!\n")
)
