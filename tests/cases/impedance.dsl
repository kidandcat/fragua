# Impedance and fast pairs on the real stackup
outline 50 20
layer 4l in1=GND in2=+3V3
part J1 custom kind=j body=1x1 x=5 y=10
pad J1 P 0 0 0.3 0.3
pad J1 N 0 -0.4 0.3 0.3
net USB_P J1.P
net USB_N J1.N
diff USB_P USB_N
trace USB_P 5 10 45 10 width=0.2
trace USB_N 5 9.6 40 9.6 width=0.2
impedance USB_P
si-check skew=1
