#!/bin/sh
# Command tests: every tests/cases/NAME.dsl runs in an empty folder and what it prints has to
# match NAME.out. Lines `# sh: COMMAND` run afterwards in that folder and their output counts
# too; $F is the program and $FIX the fixtures. `tests/run_cases.sh BIN --update` rewrites
# the expected output. No test touches the network or the user's library.
set -u
here=$(cd "$(dirname "$0")" && pwd)
F=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
update=${2:-}
FIX=$here/fixtures
work=$here/../build/cases
rm -rf "$work"; mkdir -p "$work"
pass=0; fail=0
for src in "$here"/cases/*.dsl; do
  name=$(basename "$src" .dsl)
  dir=$work/$name; mkdir -p "$dir"
  cp -R "$FIX/models" "$dir/models"
  FRAGUA_MODEL_CACHE=$dir/models
  FRAGUA_LIBRARY=$dir/lib FRAGUA_EASYEDA_DIR=$FIX/easyeda FRAGUA_KICAD_LIBS=$FIX/kicad FRAGUA_OFFLINE=1
  export F FIX FRAGUA_MODEL_CACHE FRAGUA_LIBRARY FRAGUA_EASYEDA_DIR FRAGUA_KICAD_LIBS FRAGUA_OFFLINE
  sed "s#@FIX@#$FIX#g" "$src" > "$dir/in.dsl"
  ( cd "$dir" && "$F" script in.dsl; sed -n 's/^# sh: //p' in.dsl > after.sh; sh after.sh ) 2>&1 |
    sed "s#$FIX#@FIX@#g" > "$dir/out.txt"
  if [ "$update" = --update ]; then cp "$dir/out.txt" "$here/cases/$name.out"; fi
  if cmp -s "$dir/out.txt" "$here/cases/$name.out"; then pass=$((pass+1))
  else fail=$((fail+1)); echo "FAIL $name"; command diff "$here/cases/$name.out" "$dir/out.txt" | head -20; fi
done
echo "command tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
