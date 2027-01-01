part C99
# sh: for s in 'part kicad:Nope:Nada' 'lib-import kicad /etc/hosts' 'lib-gen X family=foo' 'lib-gen Q family=qfn pins=48 pitch=0.5 body=3' 'part C1525 as=C1 side=up'; do echo "$s" > e.dsl; "$F" script e.dsl; done
