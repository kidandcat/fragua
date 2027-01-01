# Auto-place, seating pending parts, anchors, edge placement, component clearance, and compact
outline 40 30
fab-rules jlcpcb-2l
sym U1 ic key=soic8
  pin 1 L VCC role=power_in
  pin 2 L GND role=power_in
  pin 3 R SIG role=bidir
sym R1 r key=r_0603 value=10k
sym C1 c key=c_0603 value=100nF
net GND U1.GND R1.2 C1.2
net VCC U1.VCC C1.1
net SIG U1.SIG R1.1
palette U1 soic8
palette R1 r_0603 value=10k
palette C1 c_0603 value=100nF
place U1 16 15
part R2 r_0603 value=4.7k
part J1 header_1x04_2.54mm
edge-place J1 bottom
auto-place seed=42
save a.fragua
drc
# Second run with the same seed gives identical positions
reset
outline 40 30
fab-rules jlcpcb-2l
sym U1 ic key=soic8
  pin 1 L VCC role=power_in
  pin 2 L GND role=power_in
  pin 3 R SIG role=bidir
sym R1 r key=r_0603 value=10k
sym C1 c key=c_0603 value=100nF
net GND U1.GND R1.2 C1.2
net VCC U1.VCC C1.1
net SIG U1.SIG R1.1
palette U1 soic8
palette R1 r_0603 value=10k
palette C1 c_0603 value=100nF
place U1 16 15
part R2 r_0603 value=4.7k
part J1 header_1x04_2.54mm
edge-place J1 bottom
auto-place seed=42
save b.fragua
# Component clearance rules: passive near module ok at body_gap, two modules need module_gap
reset
outline 40 20
fab-rules jlcpcb-2l body_gap=0.5 module_gap=1.5 courtyard=0.25
lib mod_box module=true body=6x6
  pad 1 0 0 1 1
part M1 mod_box x=10 y=10
part M2 mod_box x=16.8 y=10
part C_BYP c_0603 x=5.5 y=10 value=100nF
drc
# Edge-plan, place-legal, and compact
reset
outline 30 20
fab-rules jlcpcb-2l
part J1 header_1x04_2.54mm x=10 y=10
part J2 header_1x04_2.54mm x=20 y=10
part R1 r_0603 x=15 y=10 value=10k
part R2 r_0603 x=20 y=15 value=10k
net A J1.1 R1.1
net B J2.1 R1.2 R2.1
net GND J1.2 J2.2 R2.2
edge-plan J1 J2
place-legal R2
compact step=2 seed=42 route_seconds=5 max_seconds=15
status
# sh: python3 -c 'import json; a=json.load(open("a.fragua")); b=json.load(open("b.fragua")); pa=[(f["ref"],f["x_nm"],f["y_nm"]) for f in a["board"]["footprints"]]; pb=[(f["ref"],f["x_nm"],f["y_nm"]) for f in b["board"]["footprints"]]; print("deterministic:", pa==pb, "u1_kept:", [x for x in pa if x[0]=="U1"]==[("U1",16000000,15000000)])'
