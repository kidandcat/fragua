# Schematic render, help per verb, engine=topo rejection, legacy lib syntax, render3d CLI flags
lib my_ic desc="Legacy IC" mpn=MYIC
  pad 1 -2 0 1 1 name=VCC
  pad 2 2 0 1 1 name=GND
  silk-line top -1.5 -1.5 1.5 -1.5 width=0.12
  silk-text top 0 0 "{REF}" size=0.6 anchor=middle
confirm-lib my_ic
body-rect my_ic -2.5 -2.0 2.5 2.0
edge-mount my_ic left
outline 30 20
fab-rules jlcpcb-2l
part U1 my_ic x=15 y=10
part R1 r_0603 x=22 y=10 value=10k
net VCC U1.VCC R1.1
net GND U1.GND R1.2
render sch.svg view=schematic
render sch.png view=schematic width=400
help route
save s.fragua
# sh: grep -c '<svg' sch.svg; od -An -tx1 -j16 -N8 sch.png | tr -d ' \n'; echo
# sh: "$F" help route | head -1
# sh: "$F" help nonexistent >/dev/null 2>&1; echo unknown_help_exit=$?
# sh: printf 'outline 20 20\nroute engine=topo\n' | "$F" script - | grep -c 'topo'
# sh: "$F" render3d s.fragua --width 240 --height 160 --models none --offline >/dev/null && test -f s-3d.png && echo render3d_default_ok
# sh: "$F" render s.fragua --3d -o flag.png --width=240 --height=160 --models=none --model-cache="$PWD/models" --offline >/dev/null && test -f flag.png && echo render_flags_ok
