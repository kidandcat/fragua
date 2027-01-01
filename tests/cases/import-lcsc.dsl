# LCSC parts from saved EasyEDA answers: pins, lands, order codes, locating holes
outline 40 30
part C2040 as=U1 x=20 y=15
part C1525 as=C1 x=10 y=10
part C25804 as=R1 x=10 y=20 side=bottom
part LCSC:C165948 as=J1 x=32 y=20
list-lib
pack b.zip
save b.fragua
# sh: unzip -p b.zip b-NPTH.drl | tail -5
# sh: unzip -p b.zip b-pos.csv
# sh: unzip -p b.zip b-bom.csv
# sh: grep -c 327 /dev/null; unzip -p b.zip b-ipc-d-356.ipc | grep -c J1
