# Lands worked out from the package: pin 1, pitch and the order of the other side
outline 60 60
lib-gen S23 family=sot23
lib-gen S235 family=sot23-5
lib-gen S223 family=sot223
lib-gen S89 family=sot89
lib-gen R0603 family=chip size=0603
lib-gen Q16 family=qfn pins=16 pitch=0.5 body=3 ep=1.7
lib-gen S8 family=soic pins=8
lib-gen H4 family=header pins=4
part U1 S235 x=10 y=10
part U2 S89 x=30 y=30
part U3 Q16 x=40 y=40
net A U1.4
net B U1.5
save b.fragua
# sh: python3 -c "import json;d=json.load(open('b.fragua'));print('read back', len(d) > 5)"
# sh: "$F" pack b.fragua b.zip >/dev/null; unzip -p b.zip 'b-ipc*' | grep '^3.7'
