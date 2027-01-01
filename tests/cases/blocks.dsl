# Parts typed by hand: sym and lib blocks, palette, sides, silk, nets and teardrops
outline 30 20
lib MY_IC kind=ic value=X9 body=4x4
  pad 1 -2 1 1 0.5 name=VDD
  pad 2 -2 -1 1 0.5 name=GND
  pad 3 2 0 1.6 1.6 name=OUT drill=0.8
sym U1 ic key=MY_IC value=X9
  pin 1 left VDD role=power_in
  pin 2 left GND role=power_in
  pin 3 right OUT role=output
palette U1 MY_IC
place U1 10 10 rot=90
part U2 MY_IC x=22 y=10 side=bottom
net N U1.3 U2.3
trace N 10 12 22 12 width=0.2
trace N 22 12 20 10 width=0.2
teardrop
silk-text 3 3 "{REF} {REV}" size=1
silk-text 3 17 "abajo" layer=B.Cu
fiducial 27 3
list-lib MY
status
save b.fragua
move U1 11 10
unplace U2
delete U2
status
frobnicate 1
# sh: "$F" script - </dev/null >/dev/null 2>&1; "$F" pack b.fragua b.zip >/dev/null; unzip -p b.zip 'b-ipc*' | grep '^3.7'
