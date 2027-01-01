# KiCad footprints and symbols from files and folders
outline 40 30
lib-import kicad @FIX@/kicad
lib-import kicad @FIX@/kicad/SOT-23.kicad_mod key=MY_SOT
lib-import kicad @FIX@/kicad/R_Small.kicad_sym key=R_0603_1608Metric
part R1 R_0603_1608Metric x=5 y=5
part J1 PinHeader_1x04_P2.54mm_Vertical x=20 y=10
part Q1 MY_SOT x=30 y=10
list-lib
save b.fragua
