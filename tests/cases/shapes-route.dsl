# Shaped concave board with cutout: DRC, pours, stitching, and both routers (default & fine)
outline-poly 0 0 40 0 40 20 24 20 24 32 0 32
cutout 10 8 18 8 18 16 10 16 label=slot
hole 35 5 3.0 label=M3
fab-rules jlcpcb-2l
# Pad inside cutout and outside concave notch must fail DRC
part R_BAD r_0603 x=14 y=12
part R_OUT r_0603 x=32 y=26
drc
delete R_BAD R_OUT
# Route with default engine around cutout & notch
part R1 r_0603 x=6 y=12
part R2 r_0603 x=22 y=12
part R3 r_0603 x=12 y=26
net S1 R1.1 R2.1
net GND R1.2 R2.2 R3.2
route max_seconds=20 engine=grid
pour GND layer=B.Cu stitch=true
stitch
drc
# Re-route with fine engine
clear-pour
clear-route
route max_seconds=20 engine=fine grid=0.1
drc
save shaped.fragua
# sh: "$F" pack shaped.fragua shaped.kicad_pcb >/dev/null && grep -c 'gr_line.*Edge.Cuts' shaped.kicad_pcb
# sh: "$F" pack shaped.fragua shaped.dxf >/dev/null && grep -c 'CUTOUTS' shaped.dxf
