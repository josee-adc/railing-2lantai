;; ============================================================================
;; MODEL 3D ASLI AUTOCAD (ACIS 3DSOLID) — RAILING R3 + 6 KOLOM KRITIS K1-K6
;; Kontainer 20 ft + KM + 40 ft (2 Lantai: Lt.1 = +2.0m, Lt.2 = +4.6m)
;; UNP 100 eksisting @800 mm, L=1000 mm + Rim Beam tepi
;; 6 Kolom Kritis K1-K6 (Z=0..4600 mm dari EL tanah) + Umpak 600x600x800
;; Railing R3: Handrail/Tiang/Bawah Hollow 60x40, Palang Atas 40x20, Mesh 2028
;;             **LAS LANGSUNG KE RIM BEAM — TANPA BASEPLATE & TANPA ANCHOR**
;; Catatan STLOUT: semua solid di oktan positif (X>=0, Y>=0, Z>=0)
;;   Ground EL. ±0.000 => Z = 800 mm | Umpak: Z = 0..800 mm
;;   Lt.1 FFL (+2.000) => Z = 2800 mm | Lt.2 FFL (+4.600) => Z = 5400 mm
;; File: build_3d_6kolom.lsp | Satuan: mm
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

;; Buat 3DSOLID BOX dengan 2 sudut diagonal (menggunakan WCS koordinat positif)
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

;; Gambar 1 segmen railing 3D lurus antara (x1,y1) dan (x2,y2) pada elevasi FFL z0
;; Orientasi: axis = "X" atau "Y", TANPA baseplate & TANPA anchor (tiang las langsung ke rim beam!)
(defun rail-seg-3d (axis pos a1 a2 z0 bay_pts / p_prev p_cur xL xR yL yR hw hd cx cy)
  ;; Handrail Hollow 60x40 datar (Z = z0+960 .. z0+1000), lebar 60 mm
  ;; Palang bawah Hollow 60x40 datar (Z = z0+100 .. z0+140), lebar 60 mm
  ;; Palang atas Hollow 40x20 datar (Z = z0+840 .. z0+860), lebar 40 mm
  ;; Mesh 2028 tipis (Z = z0+140 .. z0+840), tebal 10 mm agar tampil tegas di 3D!
  ;; Tiang Hollow 60x40 (muka 40 mm, dalam 60 mm) langsung las di Z = z0 .. z0+960!
  (if (= axis "X")
    (progn
      ;; Handrail
      (box3d "3D-RAIL-MAIN" a1 (- pos 30) (+ z0 960) a2 (+ pos 30) (+ z0 1000))
      ;; Palang bawah
      (box3d "3D-RAIL-MAIN" a1 (- pos 30) (+ z0 100) a2 (+ pos 30) (+ z0 140))
      ;; Palang atas
      (box3d "3D-RAIL-MAIN" a1 (- pos 20) (+ z0 840) a2 (+ pos 20) (+ z0 860))
      ;; Mesh 2028 panel per bay (strip vertikal & horizontal tipis atau solid tipis berongga)
      (foreach p bay_pts
        ;; Tiang Hollow 60x40 (LAS LANGSUNG KE RIM BEAM di Z=z0, TANPA BASEPLATE!)
        (box3d "3D-RAIL-POST" (- p 20) (- pos 30) z0 (+ p 20) (+ pos 30) (+ z0 960))
      )
      ;; Infill expanded metal tiap bay
      (setq p_prev (car bay_pts))
      (foreach p_cur (cdr bay_pts)
        (setq xL (+ p_prev 20) xR (- p_cur 20))
        ;; Panel kisi wajik 3D (batang tipis agar tidak menutupi pandangan, sekaligus jelas!)
        (draw-mesh-bars-x pos xL xR (+ z0 140) (+ z0 840))
        (setq p_prev p_cur)
      )
    )
    ;; axis = "Y"
    (progn
      ;; Handrail
      (box3d "3D-RAIL-MAIN" (- pos 30) a1 (+ z0 960) (+ pos 30) a2 (+ z0 1000))
      ;; Palang bawah
      (box3d "3D-RAIL-MAIN" (- pos 30) a1 (+ z0 100) (+ pos 30) a2 (+ z0 140))
      ;; Palang atas
      (box3d "3D-RAIL-MAIN" (- pos 20) a1 (+ z0 840) (+ pos 20) a2 (+ z0 860))
      ;; Tiang Hollow 60x40 (LAS LANGSUNG KE RIM BEAM di Z=z0, TANPA BASEPLATE!)
      (foreach p bay_pts
        (box3d "3D-RAIL-POST" (- pos 30) (- p 20) z0 (+ pos 30) (+ p 20) (+ z0 960))
      )
      ;; Infill expanded metal tiap bay
      (setq p_prev (car bay_pts))
      (foreach p_cur (cdr bay_pts)
        (setq yL (+ p_prev 20) yR (- p_cur 20))
        (draw-mesh-bars-y pos yL yR (+ z0 140) (+ z0 840))
        (setq p_prev p_cur)
      )
    )
  )
)

;; Kisi transparan 3D Expanded Metal (batang tipis hor/vert -> tembus pandang di 3D Viewer!)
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

;; Buat 1 Kolom Penyangga Kritis (Umpak Beton + Base Plate Kolom + Hollow 100x100 + Knee Brace)
(defun draw-crit-col (cx cy z_g z_f1 z_f2 / )
  ;; Umpak Beton 600x600x800 (Z = 0 .. 800 = z_g)
  (box3d "3D-CONC" (- cx 300) (- cy 300) 0 (+ cx 300) (+ cy 300) z_g)
  ;; Base Plate KOLOM UTAMA (hanya untuk kolom struktur tanah! 220x220x12 mm)
  (box3d "3D-RIM-BEAM" (- cx 110) (- cy 110) z_g (+ cx 110) (+ cy 110) (+ z_g 14))
  ;; Kolom Baja Hollow 100x100 / WF 100 menerus dari Dasar -> Lt.1 -> Lt.2 (bawah rim beam)
  (box3d "3D-COL-NEW" (- cx 50) (- cy 50) (+ z_g 14) (+ cx 50) (+ cy 50) z_f2)
  ;; Stiffener gusset / cap plate di level Lt.1 & Lt.2
  (box3d "3D-COL-NEW" (- cx 85) (- cy 85) (- z_f1 160) (+ cx 85) (+ cy 85) (- z_f1 100))
  (box3d "3D-COL-NEW" (- cx 85) (- cy 85) (- z_f2 160) (+ cx 85) (+ cy 85) (- z_f2 100))
)

;; Buat 1 lantai lengkap (UNP 100 @800 + Deck + Rim Beam + Railing R3 tanpa baseplate/anchor)
(defun build-floor-3d (z0 / ox oy x y)
  (setq ox 1000.0 oy 1000.0)

  ;; --- A. UNP 100 EKSISTING (@ 800 mm c/c, L = 1000 mm, tinggi profil 100 mm) ---
  ;; Seg 1 (Atas 20 ft): Y = 15600..16600
  (foreach x '(0 800 1600 2400 3200 4000 4800 5600 6400 7100)
    (box3d "3D-UNP-EXST" (+ ox x -25) (+ oy 15600) (- z0 100) (+ ox x 25) (+ oy 16600) z0)
  )
  ;; Seg 2 (Kiri 20 ft): X = 0..1000
  (foreach y '(15800 15000 14200 13400 12600 12000)
    (box3d "3D-UNP-EXST" ox (+ oy y -25) (- z0 100) (+ ox 1000) (+ oy y 25) z0)
  )
  ;; Seg 3 (Bawah 20 ft): Y = 12000..13000
  (foreach x '(800 1600 2400 3200 4000 4800 5600 6000)
    (box3d "3D-UNP-EXST" (+ ox x -25) (+ oy 12000) (- z0 100) (+ ox x 25) (+ oy 13000) z0)
  )
  ;; Seg 4 (Sisi luar 40 ft - 15 x 800 = 12000 mm!): X = 6000..7000
  (foreach y '(11200 10400 9600 8800 8000 7200 6400 5600 4800 4000 3200 2400 1600 800 0)
    (box3d "3D-UNP-EXST" (+ ox 6000) (+ oy y -25) (- z0 100) (+ ox 7000) (+ oy y 25) z0)
  )

  ;; --- B. DECK SELASAR / BALKON (Plat bordes / GRC t = 20 mm di atas UNP 100) ---
  (box3d "3D-DECK" ox (+ oy 15600) (- z0 20) (+ ox 7100) (+ oy 16600) z0)
  (box3d "3D-DECK" ox (+ oy 13000) (- z0 20) (+ ox 1000) (+ oy 15600) z0)
  (box3d "3D-DECK" ox (+ oy 12000) (- z0 20) (+ ox 7000) (+ oy 13000) z0)
  (box3d "3D-DECK" (+ ox 6000) oy (- z0 20) (+ ox 7000) (+ oy 12000) z0)

  ;; --- C. BALOK TEPI / RIM BEAM UNP 150 (150x75 mm, keliling ujung kantilever) ---
  (box3d "3D-RIM-BEAM" ox (+ oy 16525) (- z0 150) (+ ox 7100) (+ oy 16625) z0)
  (box3d "3D-RIM-BEAM" (- ox 25) (+ oy 12000) (- z0 150) (+ ox 75) (+ oy 16625) z0)
  (box3d "3D-RIM-BEAM" ox (+ oy 11975) (- z0 150) (+ ox 6075) (+ oy 12075) z0)
  (box3d "3D-RIM-BEAM" (+ ox 5975) (- oy 25) (- z0 150) (+ ox 6075) (+ oy 12075) z0)
  (box3d "3D-RIM-BEAM" (+ ox 5975) (- oy 25) (- z0 150) (+ ox 7000) (+ oy 75) z0)

  ;; --- D. RAILING R3 (TANPA BASEPLATE & TANPA ANCHOR — TIANG LAS LANGSUNG!) ---
  ;; Seg 1 (Atas): Y = 16600, X = 0 .. 7100
  (rail-seg-3d "X" (+ oy 16600) ox (+ ox 7100) z0
    (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3200 4000 4800 5600 6400 7100)))
  ;; Seg 2 (Kiri): X = 0, Y = 12000 .. 16600
  (rail-seg-3d "Y" ox (+ oy 12000) (+ oy 16600) z0
    (mapcar '(lambda (v) (+ oy v)) '(12000 12600 13400 14200 15000 15800 16600)))
  ;; Seg 3 (Bawah): Y = 12000, X = 0 .. 6000
  (rail-seg-3d "X" (+ oy 12000) ox (+ ox 6000) z0
    (mapcar '(lambda (v) (+ ox v)) '(0 800 1600 2400 3200 4000 4800 5600 6000)))
  ;; Seg 4 (Sisi luar S4): X = 6000, Y = 0 .. 12000 (EXACT 15 x 800!)
  (rail-seg-3d "Y" (+ ox 6000) oy (+ oy 12000) z0
    (mapcar '(lambda (v) (+ oy v)) '(0 800 1600 2400 3200 4000 4800 5600 6400 7200 8000 8800 9600 10400 11200 12000)))
  ;; Seg 5 (Ujung S4): Y = 0, X = 6000 .. 7000
  (rail-seg-3d "X" oy (+ ox 6000) (+ ox 7000) z0
    (list (+ ox 6000) (+ ox 7000)))
)

;; ============================================================================
;; MAIN ROUTINE: c:BUILD_3D_6KOLOM
;; ============================================================================
(defun c:BUILD_3D_6KOLOM ( / old_os old_cmd ox oy z_g z_f1 z_f2 ss)
  (setq old_os (getvar "OSMODE"))
  (setq old_cmd (getvar "CMDECHO"))
  (setvar "CMDECHO" 0)
  (setvar "OSMODE" 0)
  (setvar "FILEDIA" 0)
  (setvar "CMDDIA" 0)
  (setvar "INSUNITS" 4)
  (setvar "FACETRES" 2.0)

  ;; Layers warna kontras untuk 3D Shaded & CAD Viewport
  (mk-layer "3D-CONTAINER" 253 "Continuous" 25)
  (mk-layer "3D-EXST-COL"  250 "Continuous" 35)
  (mk-layer "3D-UNP-EXST"  144 "Continuous" 25)
  (mk-layer "3D-DECK"      94  "Continuous" 18)
  (mk-layer "3D-RIM-BEAM"  40  "Continuous" 35)
  (mk-layer "3D-COL-NEW"   1   "Continuous" 50)
  (mk-layer "3D-CONC"      252 "Continuous" 25)
  (mk-layer "3D-RAIL-MAIN" 250 "Continuous" 35)
  (mk-layer "3D-RAIL-POST" 30  "Continuous" 35)
  (mk-layer "3D-RAIL-MESH" 254 "Continuous" 13)
  (mk-layer "3D-GROUND"    96  "Continuous" 18)

  (setq ox 1000.0 oy 1000.0)
  (setq z_g  800.0)   ;; EL. ±0.000 (Tanah)
  (setq z_f1 2800.0)  ;; EL. +2.000 (Lt. 1 FFL)
  (setq z_f2 5400.0)  ;; EL. +4.600 (Lt. 2 FFL)

  ;; 1. Pelat Lantai Tanah Tipis (Referensi Visual EL ±0.000)
  (box3d "3D-GROUND" 200 200 (- z_g 40) 11400 18600 z_g)

  ;; 2. Struktur Kolom Eksisting Bawah Kontainer (EL 0 -> Lt.1)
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
  ;; Kontainer 20 ft: (1000..7100, 13000..15600)
  (box3d "3D-CONTAINER" (+ ox 1000) (+ oy 13000) z_f1 (+ ox 7100) (+ oy 15600) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 1000) (+ oy 13000) z_f2 (+ ox 7100) (+ oy 15600) (+ z_f2 2600))
  ;; KM (Kamar Mandi): (7000..9400, 12000..15600)
  (box3d "3D-CONTAINER" (+ ox 7000) (+ oy 12000) z_f1 (+ ox 9400) (+ oy 15600) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) (+ oy 12000) z_f2 (+ ox 9400) (+ oy 15600) (+ z_f2 2600))
  ;; Kontainer 40 ft: (7000..9400, 0..12000)
  (box3d "3D-CONTAINER" (+ ox 7000) oy z_f1 (+ ox 9400) (+ oy 12000) (+ z_f1 2600))
  (box3d "3D-CONTAINER" (+ ox 7000) oy z_f2 (+ ox 9400) (+ oy 12000) (+ z_f2 2600))

  ;; 4. Lantai 1 & Lantai 2 (UNP 100 @800 + Deck + Rim Beam + Railing R3 LAS LANGSUNG!)
  (build-floor-3d z_f1)
  (build-floor-3d z_f2)

  ;; 5. **6 KOLOM PENYANGGA KRITIS (K1 - K6)**
  (draw-crit-col ox           (+ oy 16600) z_g z_f1 z_f2) ;; K1: Sudut luar kiri-atas (Seg 1 & 2)
  (draw-crit-col (+ ox 7100)  (+ oy 16600) z_g z_f1 z_f2) ;; K2: Ujung kanan Seg 1 (dekat KM)
  (draw-crit-col ox           (+ oy 12000) z_g z_f1 z_f2) ;; K3: Sudut luar kiri-bawah (Seg 2 & 3)
  (draw-crit-col (+ ox 6000)  (+ oy 12000) z_g z_f1 z_f2) ;; K4: Sudut temu kritis Seg 3 & 4
  (draw-crit-col (+ ox 6000)  (+ oy 6400)  z_g z_f1 z_f2) ;; K5: Tengah bentang 12m Seg 4 (pas UNP!)
  (draw-crit-col (+ ox 6000)  oy           z_g z_f1 z_f2) ;; K6: Ujung bawah Seg 4 & Seg 5

  ;; 6. **Set sudut pandang 3D Isometrik (mirip sudut foto lokasi user!)**
  (command-s "_.VPOINT" "_non" "-1.1,-1.45,0.78")
  (command-s "_.ZOOM" "_E")

  (setvar "OSMODE" old_os)
  (setvar "CMDECHO" old_cmd)
  (princ "\n[OK] BUILD_3D_6KOLOM selesai: 3D Solids + 6 Kolom K1-K6 + Railing Las Langsung!\n")
)
