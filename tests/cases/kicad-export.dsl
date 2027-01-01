# The board as a KiCad 9 file: poured copper, rules and what is refused
outline 30 20
fab-rules jlcpcb-2l
class power width=0.4 clearance=0.25
rule-area FINE 2 2 10 10 clearance=0.15 width=0.2
part R1 r_0603 x=8 y=10 value=10k
part U1 soic8 x=20 y=10 value="Sensor A"
part J1 custom kind=connector body=6x3 x=8 y=16
pad J1 1 -1.27 0 1.7 1.7 drill=1
pad J1 2 1.27 0 1.7 1.7 drill=1
net GND R1.1 U1.GND J1.1
net VCC R1.2 U1.VDD J1.2 class=power
hole 27 3 2.2
trace VCC 8.75 10 9.27 16 width=0.4
pour GND layer=F.Cu
pour GND layer=B.Cu
save k.fragua
pack k.kicad_pcb
pack k.kicad_pcb
pack out/ fab=kicad zones=outline
pack out/board.dxf
pack k.zip fab=pcbway
# sh: grep -c '(footprint ' k.kicad_pcb; grep -c '(filled_polygon' k.kicad_pcb; grep -c 'filled_polygon' out/k.kicad_pcb; grep -c '(segment ' k.kicad_pcb
# sh: grep -o '(generator_version [^)]*)\|(version 2[0-9]*)' k.kicad_pcb | head -1; grep -A2 'FINE clearance' k.kicad_dru
# sh: grep -o '"filename": "[^"]*"\|"netclass": "power"' k.kicad_pro | sort | uniq -c | tr -s ' '
# sh: "$F" pack k.fragua again.kicad_pcb >/dev/null; cmp k.kicad_pcb again.kicad_pcb && echo same file twice
# sh: unzip -l k.zip | grep -o 'k\.kicad_...' ; unzip -p k.zip README.txt | grep 'limits\|errors'
# sh: echo mine > k.kicad_pro; "$F" pack k.fragua k.kicad_pcb | grep kept; cat k.kicad_pro
# sh: "$F" pack k.fragua k.zip fab=kicad; "$F" pack k.fragua fab=nofab
