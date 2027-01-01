# A board that is not a rectangle: outline, slot, pour, edge errors, drill and DXF
outline-poly 0 0 40 0 40 20 20 20 20 30 0 30
cutout 8 8 12 8 12 12 8 12 label=slot
hole 36 4 3
part R1 custom kind=r body=2x1 x=30 y=19.9
pad R1 1 -0.8 0 1 1
pad R1 2 0.8 0 1 1
part R2 custom kind=r body=2x1 x=30 y=10
pad R2 1 -0.8 0 1 1
pad R2 2 0.8 0 1 1
net GND R1.1 R2.1
trace GND 5 10 15 10 width=0.3
pour GND layer=F.Cu
drc
# sh: "$F" version >/dev/null 2>&1; true
pack b.zip
save b.fragua
outline-poly -5 0 10 0 10 10
# sh: unzip -p b.zip b-Edge_Cuts.gbr | grep -c D01
# sh: unzip -p b.zip b-mechanical.dxf | grep -c LINE
# sh: "$F" render b.fragua b.png >/dev/null && ls b*.png | head -2
