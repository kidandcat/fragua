# Finer rules under a dense part: same tracks fail outside the area and pass inside
outline 40 20
rules clearance=0.2 min-width=0.2
rule-area FINE 0 0 20 20 clearance=0.1 width=0.1
trace A 5 5 15 5 width=0.12
trace B 5 5.25 15 5.25 width=0.12
trace A 25 5 35 5 width=0.12
trace B 25 5.25 35 5.25 width=0.12
drc
part R9 custom kind=r body=1x1 x=38 y=15
pad R9 1 0 0 0.5 0.5
class fast clearance=0.5 width=0.3
net B R9.1 class=fast
drc
