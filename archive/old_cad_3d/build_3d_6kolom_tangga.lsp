;; ============================================================================
;; MODEL 3D ASLI AUTOCAD — RAILING R3 + 6 KOLOM KRITIS K1-K6 + TANGGA BACK 20FT
;; Kontainer 20 ft + KM + 40 ft (2 Lantai: Lt.1 = +2.0m, Lt.2 = +4.6m)
;; UNP 100 eksisting @800 mm, L=1000 mm + Rim Beam tepi (UNP 150)
;; 6 Kolom Kritis K1-K6 (Merah) + Umpak 600x600x800
;; Railing R3: Hollow 60x40 / 40x20 + Mesh 2028 (LAS LANGSUNG - NO BASEPLATE/ANCHOR)
;; **BARU**: Tangga 2 Lantai di sisi BELAKANG (Back) 20 ft (eksterior, Y = 16650..17360)
;;   - Tangga 1 (Dasar -> Lt.1, H=2000): 11 R @181,8 | 10 T @250 | Run 2500 (X=350..2850)
;;   - Landing Lt.1 (EL +2.000): 1000 x 710 mm (X=2850..3850, bukaan railing Lt.1)
;;   - Tangga 2 (Lt.1 -> Lt.2, H=2600): 14 R @185,7 | 13 T @250 | Run 3250 (X=3850..7100)
;;   - Landing Lt.2 (EL +4.600): 1000 x 710 mm (X=7100..8100, akses sudut KM / K2)
;;   - Pijakan: 600 x 250 mm (lebar luar stringer UNP 120 = 710 mm)
;; Catatan STLOUT: semua solid di oktan positif (X>=0, Y>=0, Z>=0)
;; File: build_3d_6kolom_tangga.lsp | Satuan: mm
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

;; Buat 3DSOLID BOX dengan 2 sudut diagonal (WCS positif)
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

;; Buat balok miring 3D (stringer / handrail miring) pada sumbu X-Z antara (x1,z1) dan (x2,z2)
;; Tebal arah Y = [y1..y2], tinggi vertikal potongan = h_v (diekstrusi sejajar bidang XZ)
(defun sloped-bar-xz (lay x1 z1 x2 z2 y1 y2 h_v / p1 p2 p3 p4 depth)
  (setq depth (float (abs (- y2 y1))))
  (set-lay lay)
  ;; Buat polyline tertutup pada bidang XZ dengan menggunakan UCS sementara atau 3DFACE->REGION->EXTRUDE?
  ;; Paling aman & cepat di accoreconsole: command-s UCS lalu LWPOLYLINE + EXTRUDE, lalu UCS W!
  ;; Alternatif super cepat & 100% bulletproof: buat segmen kotak rapat (8 segmen) atau gunakan UCS + EXTRUDE!
  (command-s "_.UCS" "_X" "90")
  ;; Setelah UCS rotate X +90:
  ;;   UCS X = WCS X
  ;;   UCS Y = WCS Z
  ;;   UCS Z = -WCS Y  (jadi posisi Y WCS = -Z UCS)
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

;; Kisi transparan 3D Expanded Metal
(defun draw-mesh-bars-x (pos xL xR zB zT / w sx n i)
  (setq w (- xR xL))
  (setq n (max 2 (fix (/ w 150.0))))
  (setq i 1)
  (while (< i n)
    (setq sx (+ xL (* i (/ w (float n)))))
    (box3d "3D-RAIL-MESH" (- sx 4) (- pos 4) zB (+ sx 4) (+ pos 4) zT)
    (setq i (1+ i))
  )
  (foreach frac '(0.25 0.50 0.75)
    (box3d "3D-RAIL-MESH" xL (- pos 4) (+ zB (* frac (- zT zB)) -4)
                          xR (+ pos 4) (+ zB (* frac (- zT zB)) 4))
  )
)

(defun draw-mesh-bars-y (pos yL yR zB zT / w sy n i)
  (setq w (- yR yL))
  (setq n (max 2 (fix (/ w 150.0))))
  (setq i 1)
  (while (< i n)
    (setq sy (+ yL (* i (/ w (float n)))))
    (box3d "3D-RAIL-MESH" (- pos 4) (- sy 4) zB (+ pos 4) (+ sy 4) zT)
    (setq i (1+ i))
  )
  (foreach frac '(0.25 0.50 0.75)
    (box3d "3D-RAIL-MESH" (- pos 4) yL (+ zB (* frac (- zT zB)) -4)
                          (+ pos 4) yR (+ zB (* frac (- zT zB)) 4))
  )
)

;; Gambar 1 segmen railing 3D lurus TANPA baseplate & TANPA anchor
;; Mendukung skip-bay dengan filter daftar bay_skip '(x_start x_end) bila ada bukaan tangga!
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

;; Buat 1 Kolom Penyangga Kritis (Umpak Beton + Base Plate Kolom + Hollow 100x100)
(defun draw-crit-col (cx cy z_g z_f1 z_f2 / )
  (box3d "3D-CONC" (- cx 300) (- cy 300) 0 (+ cx 300) (+ cy 300) z_g)
  (box3d "3D-RIM-BEAM" (- cx 110) (- cy 110) z_g (+ cx 110) (+ cy 110) (+ z_g 14))
  (box3d "3D-COL-NEW" (- cx 50) (- cy 50) (+ z_g 14) (+ cx 50) (+ cy 50) z_f2)
  (box3d "3D-COL-NEW" (- cx 85) (- cy 85) (- z_f1 160) (+ cx 85) (+ cy 85) (- z_f1 100))
  (box3d "3D-COL-NEW" (- cx 85) (- cy 85) (- z_f2 160) (+ cx 85) (+ cy 85) (- z_f2 100))
)

;; Buat 1 Flight Tangga 3D (UNP 120 Stringer + Pijakan 600x250 + Railing Miring R3 las langsung)
;; y_in = sisi dalam dekat kontainer (mis. oy + 16650)
;; lebar luar = 710 mm (stringer 55 + pijakan 600 + stringer 55)
(defun build-stair-flight-3d (x0 z0 y_in n_risers rise_tot tread_a n_posts /
                              r_h tot_run x1 z1 y_out i px0 pz0 frac post_x post_z)
  (setq r_h (/ (float rise_tot) (float n_risers)))
  (setq tot_run (* (1- n_risers) (float tread_a)))
  (setq x1 (+ x0 tot_run))
  (setq z1 (+ z0 (float rise_tot)))
  (setq y_out (+ y_in 710.0)) ;; lebar luar UNP 120 (55 + 600 + 55)

  ;; 2x Ibu Tangga / Stringer UNP 120 (tebal flange 55 mm, tinggi vertikal ~145 mm)
  (sloped-bar-xz "3D-STAIR-STR" x0 (- z0 155) x1 (- z1 155) y_in (+ y_in 55) 145)
  (sloped-bar-xz "3D-STAIR-STR" x0 (- z0 155) x1 (- z1 155) (- y_out 55) y_out 145)

  ;; Anak Tangga / Pijakan 600 x 250 mm (plat bordes + rangka siku, tebal 44 mm)
  (setq i 1)
  (while (< i n_risers)
    (setq px0 (+ x0 (* (1- i) tread_a)))
    (setq pz0 (+ z0 (* i r_h)))
    (box3d "3D-STAIR-TREAD" (- px0 15) (+ y_in 55) (- pz0 44) (+ px0 tread_a) (- y_out 55) pz0)
    (setq i (1+ i))
  )

  ;; Railing Tangga Sisi Luar (selaras R3: Hollow 60x40 + 40x20, H=900 mm, LAS LANGSUNG ke stringer!)
  (sloped-bar-xz "3D-RAIL-MAIN" x0 (+ z0 860) x1 (+ z1 860) (- y_out 57) (+ y_out 3) 40) ;; Handrail 60x40
  (sloped-bar-xz "3D-RAIL-MAIN" x0 (+ z0 740) x1 (+ z1 740) (- y_out 47) (- y_out 7) 20) ;; Palang atas 40x20
  (sloped-bar-xz "3D-RAIL-MAIN" x0 (+ z0 100) x1 (+ z1 100) (- y_out 47) (- y_out 7) 20) ;; Palang bawah 40x20
  ;; Tiang vertikal Hollow 60x40 (las langsung ke sisi luar stringer!)
  (setq i 0)
  (while (<= i n_posts)
    (setq frac (/ (float i) (float n_posts)))
    (setq post_x (+ x0 (* frac tot_run)))
    (setq post_z (+ z0 (* frac (float rise_tot))))
    (box3d "3D-RAIL-POST" (- post_x 20) (- y_out 57) (- post_z 40) (+ post_x 20) (+ y_out 3) (+ post_z 860))
    (setq i (1+ i))
  )
)

;; Buat 1 lantai lengkap (UNP 100 @800 + Deck + Rim Beam + Railing R3 dengan BUKAAN TANGGA!)
;; seg1_mode = "LT1" (bukaan landing Lt.1 di X=2850..3850) atau "LT2" (akses sudut K2)
(defun build-floor-3d (z0 seg1_mode / ox oy x y)
  (setq ox 1000.0 oy 1000.0)

  ;; --- A. UNP 100 EKSISTING (@ 800 mm c/c, L = 1000 mm) ---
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

  ;; --- B. DECK SELASAR ---
  (box3d "3D-DECK" ox (+ oy 15600) (- z0 20) (+ ox 7100) (+ oy 16600) z0)
  (box3d "3D-DECK" ox (+ oy 13000) (- z0 20) (+ ox 1000) (+ oy 15600) z0)
  (box3d "3D-DECK" ox (+ oy 12000) (- z0 20) (+ ox 7000) (+ oy 13000) z0)
  (box3d "3D-DECK" (+ ox 6000) oy (- z0 20) (+ ox 7000) (+ oy 12000) z0)

  ;; --- C. RIM BEAM TEPI (UNP 150) ---
  (box3d "3D-RIM-BEAM" ox (+ oy 16525) (- z0 150) (+ ox 7100) (+ oy 16625) z0)
  (box3d "3D-RIM-BEAM" (- ox 25) (+ oy 12000) (- z0 150) (+ ox 75) (+ oy 16625) z0)
  (box3d "3D-RIM-BEAM" ox (+ oy 11975) (- z0 150) (+ ox 6075) (+ oy 12075) z0)
  (box3d "3D-RIM-BEAM" (+ ox 5975) (- oy 25) (- z0 150) (+ ox 6075) (+ oy 12075) z0)
  (box3d "3D-RIM-BEAM" (+ ox 5975) (- oy 25) (- z0 150) (+ ox 7000) (+ oy 75) z0)

  ;; --- D. RAILING R3 (LAS LANGSUNG - NO BASEPLATE / NO ANCHOR) ---
  ;; Seg 1 (Belakang 20 ft):
  (if (= seg1_mode "LT1")
    (progn
      ;; Kiri bukaan (0..2850) & kanan bukaan (3850..7100) -> BUKAAN 1000 mm untuk akses Tangga 1 -> Landing Lt.1!
      (rail-seg-3d "X" (+ oy 16600) ox (+ ox 2850) z0
        (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 2850)))
      (rail-seg-3d "X" (+ oy 16600) (+ ox 3850) (+ ox 7100) z0
        (mapcar '(lambda (v) (+ ox v)) '(3850 4800 5600 6400 7100)))
    )
    ;; LT2: Seg 1 utuh (akses Tangga 2 masuk lewat sisi kanan K2 / ujung KM!)
    (rail-seg-3d "X" (+ oy 16600) ox (+ ox 7100) z0
      (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3200 4000 4800 5600 6400 7100)))
  )
  ;; Seg 2 (Kiri)
  (rail-seg-3d "Y" ox (+ oy 12000) (+ oy 16600) z0
    (mapcar '(lambda (v) (+ oy v)) '(12000 12600 13400 14200 15000 15800 16600)))
  ;; Seg 3 (Bawah 20 ft)
  (rail-seg-3d "X" (+ oy 12000) ox (+ ox 6000) z0
    (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3200 4000 4800 5600 6000)))
  ;; Seg 4 (Sisi luar 40 ft)
  (rail-seg-3d "Y" (+ ox 6000) oy (+ oy 12000) z0
    (mapcar '(lambda (v) (+ oy v)) '(0 800 1600 2400 3200 4000 4800 5600 6400 7200 8000 8800 9600 10400 11200 12000)))
  ;; Seg 5 (Ujung 40 ft)
  (rail-seg-3d "X" oy (+ ox 6000) (+ ox 7000) z0
    (list (+ ox 6000) (+ ox 7000)))
)

;; ============================================================================
;; MAIN ROUTINE: c:BUILD_3D_6KOLOM_TANGGA
;; ============================================================================
(defun c:BUILD_3D_6KOLOM_TANGGA ( / old_os old_cmd ox oy z_g z_f1 z_f2 y_st)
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

  (setq ox 1000.0 oy 1000.0)
  (setq z_g  800.0)   ;; EL. ±0.000
  (setq z_f1 2800.0)  ;; EL. +2.000 (Lt. 1 FFL)
  (setq z_f2 5400.0)  ;; EL. +4.600 (Lt. 2 FFL)
  (setq y_st (+ oy 16650.0)) ;; Sisi luar belakang 20 ft (tepat di luar rim beam Seg 1!)

  ;; 1. Pelat Lantai Tanah (diperluas ke belakang agar mencakup tangga & landing)
  (box3d "3D-GROUND" 200 200 (- z_g 40) 11400 19400 z_g)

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
  (box3d "3D-CONTAINER" (+ ox 1000) (+ oy 13000) z_f2 (+ ox 7100) (+ oy 15600) (+ z_f2 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) (+ oy 12000) z_f1 (+ ox 9400) (+ oy 15600) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) (+ oy 12000) z_f2 (+ ox 9400) (+ oy 15600) (+ z_f2 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) oy z_f1 (+ ox 9400) (+ oy 12000) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) oy z_f2 (+ ox 9400) (+ oy 12000) (+ z_f2 2600))

  ;; 4. Lantai 1 & Lantai 2 (dengan bukaan railing akses tangga pada Lt.1!)
  (build-floor-3d z_f1 "LT1")
  (build-floor-3d z_f2 "LT2")

  ;; 5. **6 KOLOM PENYANGGA KRITIS (K1 - K6)**
  (draw-crit-col ox           (+ oy 16600) z_g z_f1 z_f2) ;; K1
  (draw-crit-col (+ ox 7100)  (+ oy 16600) z_g z_f1 z_f2) ;; K2
  (draw-crit-col ox           (+ oy 12000) z_g z_f1 z_f2) ;; K3
  (draw-crit-col (+ ox 6000)  (+ oy 12000) z_g z_f1 z_f2) ;; K4
  (draw-crit-col (+ ox 6000)  (+ oy 6400)  z_g z_f1 z_f2) ;; K5
  (draw-crit-col (+ ox 6000)  oy           z_g z_f1 z_f2) ;; K6

  ;; 6. **TANGGA BESI 2 LANTAI DI SISI BACK 20 ft (eksterior Y = 16650..17360)**
  ;; 6A. Tangga 1: Dasar (EL ±0.000) -> Landing Lt.1 (EL +2.000), Run 2500 mm (X = 350..2850)
  (build-stair-flight-3d (+ ox 350) z_g y_st 11 2000 250 3)

  ;; 6B. Landing Lt.1 (1000 x 710 mm, X = 2850..3850, EL +2.000) + Railing Belakang Landing
  (box3d "3D-STAIR-TREAD" (+ ox 2850) y_st (- z_f1 100) (+ ox 3850) (+ y_st 710) z_f1)
  (rail-seg-3d "X" (+ y_st 680) (+ ox 2850) (+ ox 3850) z_f1 (list (+ ox 2850) (+ ox 3850)))
  ;; Tiang bantu bawah landing Lt.1 (warna ungu 3D-STAIR-SUP agar beda dari 6 kolom utama K1-K6!)
  (box3d "3D-STAIR-SUP" (+ ox 2850) (+ y_st 630) z_g (+ ox 2930) (+ y_st 710) (- z_f1 100))
  (box3d "3D-STAIR-SUP" (+ ox 3770) (+ y_st 630) z_g (+ ox 3850) (+ y_st 710) (- z_f1 100))

  ;; 6C. Tangga 2: Landing Lt.1 (EL +2.000) -> Landing Lt.2 (EL +4.600), Run 3250 mm (X = 3850..7100)
  (build-stair-flight-3d (+ ox 3850) z_f1 y_st 14 2600 250 4)

  ;; 6D. Landing Lt.2 (1000 x 710 mm, X = 7100..8100, EL +4.600, akses sudut KM / K2) + Railing
  (box3d "3D-STAIR-TREAD" (+ ox 7100) y_st (- z_f2 100) (+ ox 8100) (+ y_st 710) z_f2)
  ;; Jembatan kecil 1000 mm dari Landing Lt.2 ke sudut kanan walkway Lt.2 (Y = 15600..16650)
  (box3d "3D-STAIR-TREAD" (+ ox 7100) (+ oy 15600) (- z_f2 100) (+ ox 8100) y_st z_f2)
  (rail-seg-3d "X" (+ y_st 680) (+ ox 7100) (+ ox 8100) z_f2 (list (+ ox 7100) (+ ox 8100)))
  (rail-seg-3d "Y" (+ ox 8070) (+ oy 15600) (+ y_st 680) z_f2 (list (+ oy 15600) (+ oy 16500) (+ y_st 680)))
  ;; Tiang bantu bawah landing Lt.2 (menerus dari tanah ke EL +4.600 di ujung luar X=8100)
  (box3d "3D-STAIR-SUP" (+ ox 8020) (+ y_st 630) z_g (+ ox 8100) (+ y_st 710) (- z_f2 100))

  ;; 7. Set default pandangan ke Sisi BELAKANG 20 ft (agar tangga langsung terlihat jelas!)
  (command-s "_.VPOINT" "_non" "-0.85,1.45,0.72")
  (command-s "_.ZOOM" "_E")

  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_3D_6KOLOM_TANGGA selesai: 6 Kolom K1-K6 + Railing R3 + Tangga Back 20ft!\n")
)
