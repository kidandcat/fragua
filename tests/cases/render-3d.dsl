# Heights, and the 3D picture with a model, with a typical body and with a measured one
outline-poly 0 0 40 0 40 20 22 20 22 34 0 34
cutout 8 8 13 8 13 13 8 13 label=slot
hole 36 4 3
lib-import kicad @FIX@/kicad
part R1 R_0603_1608Metric x=30 y=6
part J1 PinHeader_1x04_P2.54mm_Vertical x=5 y=29 rot=90
part Q2 SOT-23_v9 x=25 y=14 side=bottom
part K1 custom kind=r body=8x6 x=5 y=20
pad K1 1 -3 0 1.5 1.5 drill=0.8
pad K1 2 3 0 1.5 1.5 drill=0.8
height K1 4.2
height list
render top.png view=3d width=300 height=200 samples=1
render bot.png view=3d side=bottom width=300 height=200 samples=1 models=none
save b.fragua
# sh: "$F" render b.fragua cli.png view=3d width=300 height=200 samples=1
# sh: for f in top bot cli; do od -An -tx1 -j16 -N8 $f.png | tr -d ' \n'; echo; done
# sh: cmp top.png cli.png && echo same picture from a script and from the command
# sh: cmp -s top.png bot.png || echo the two sides differ
# sh: "$F" render b.fragua x.png view=3d side=left; echo exit $?
