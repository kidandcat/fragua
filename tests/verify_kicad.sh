#!/bin/sh
# Cross-verify Fragua's KiCad 9 export against kicad-cli (DRC + Gerbers + drills)
# and compare KiCad's Gerbers/drills with Fragua's own fab ZIP.
# Usage: tests/verify_kicad.sh [build/fragua] [extra_board.fragua ...]
set -eu

F_BIN=${1:-build/fragua}
if [ $# -ge 1 ]; then shift; fi
if [ ! -x "$F_BIN" ]; then
  echo "verify_kicad: binary not executable: $F_BIN" >&2
  exit 1
fi
F=$(cd "$(dirname "$F_BIN")" && pwd)/$(basename "$F_BIN")

if ! command -v kicad-cli >/dev/null 2>&1; then
  echo "verify_kicad: kicad-cli not found in PATH" >&2
  exit 1
fi

TMP=$(mktemp -d "${TMPDIR:-/tmp}/fragua-kicad-XXXXXX")
trap 'rm -rf "$TMP"' EXIT

# Build a shaped board with polygon outline, cutout, NPTH hole, rule-area, class, and pour
cat > "$TMP/shaped.dsl" <<'EOF'
outline-poly 0 0 40 0 40 20 22 20 22 32 0 32
cutout 8 8 14 8 14 14 8 14 label=slot
hole 35 5 3.0 label=M3
fab-rules jlcpcb-2l
class power width=0.4 clearance=0.25
rule-area FINE 20 2 32 14 clearance=0.15 width=0.2
part R1 r_0603 x=6 y=22 value=10k
part R2 r_0603 x=16 y=22 value=10k
part C1 c_0603 x=26 y=10 value=100nF
part J1 custom kind=conn body=6x3 x=12 y=28
pad J1 1 -1.27 0 1.7 1.7 drill=1.0
pad J1 2 1.27 0 1.7 1.7 drill=1.0
net GND R1.1 R2.1 C1.2 J1.1
net VCC R1.2 R2.2 C1.1 J1.2 class=power
route max_seconds=30
pour GND layer=B.Cu stitch=true
stitch
drc
save shaped.fragua
EOF
(cd "$TMP" && "$F" script shaped.dsl >/dev/null)

EXTRA_BOARDS=""
for b in "$@"; do
  EXTRA_BOARDS="${EXTRA_BOARDS}${b}
"
done

export F TMP EXTRA_BOARDS
python3 - <<'PY'
import json, os, re, subprocess, sys, zipfile
from collections import Counter

F = os.environ["F"]
TMP = os.environ["TMP"]
items = [("demo", "demo", True), ("shaped", os.path.join(TMP, "shaped.fragua"), True)]
for idx, raw in enumerate(os.environ.get("EXTRA_BOARDS", "").splitlines(), 1):
    path = raw.strip()
    if not path:
        continue
    stem = os.path.splitext(os.path.basename(path))[0]
    items.append((f"{stem}_{idx}", path, False))

def gerber_bbox(path):
    xs, ys = [], []
    scale = 1e-6
    with open(path, "r", errors="replace") as fh:
        for line in fh:
            if line.startswith("%FSLAX"):
                m = re.search(r"X(\d)(\d)Y(\d)(\d)", line)
                if m:
                    scale = 10.0 ** (-int(m.group(2)))
            m = re.match(r"X(-?\d+)Y(-?\d+)D0[123]\*", line.strip())
            if m:
                xs.append(int(m.group(1)) * scale)
                ys.append(int(m.group(2)) * scale)
    if not xs:
        return None
    return (min(xs), min(ys), max(xs), max(ys))

def drill_counts(paths):
    tools = {}
    hits = Counter()
    for p in paths:
        cur = None
        metric = True
        with open(p, "r", errors="replace") as fh:
            for raw in fh:
                line = raw.strip()
                if line.startswith("INCH"):
                    metric = False
                m = re.match(r"^(T\d+)C([0-9.]+)", line)
                if m:
                    d = float(m.group(2)) * (1.0 if metric else 25.4)
                    tools[m.group(1)] = round(d, 3)
                    continue
                if re.match(r"^T\d+$", line):
                    cur = line
                    continue
                if cur in tools and re.match(r"^X-?[0-9.]+Y-?[0-9.]+", line):
                    hits[tools[cur]] += 1
    return hits

def copper_layer_count(names):
    pat = re.compile(r"(F|B|In\d+)[._]Cu\.(gtl|gbl|g\d+|gbr)$", re.I)
    return sum(1 for n in names if pat.search(os.path.basename(n)))

def gerber_flash_count(path):
    n = 0
    with open(path, "r", errors="replace") as fh:
        for line in fh:
            if line.strip().endswith("D03*"):
                n += 1
    return n

failures = 0
for label, src, strict_drc in items:
    bdir = os.path.join(TMP, label)
    kdir = os.path.join(bdir, "kc")
    fdir = os.path.join(bdir, "fg")
    os.makedirs(kdir, exist_ok=True)
    os.makedirs(fdir, exist_ok=True)
    kpcb = os.path.join(bdir, "board.kicad_pcb")
    fzip = os.path.join(bdir, "fragua.zip")
    drc_json = os.path.join(bdir, "drc.json")

    r1 = subprocess.run([F, "pack", src, kpcb], capture_output=True, text=True)
    r2 = subprocess.run([F, "pack", src, fzip], capture_output=True, text=True)
    if r1.returncode != 0 or r2.returncode != 0:
        print(f"FAIL {label}: pack failed\n  kicad: {r1.stderr.strip()}\n  zip:   {r2.stderr.strip()}")
        failures += 1
        continue

    with zipfile.ZipFile(fzip) as zf:
        zf.extractall(fdir)

    subprocess.run(
        ["kicad-cli", "pcb", "drc", "--format", "json", "--severity-error", "-o", drc_json, kpcb],
        capture_output=True, text=True, check=False,
    )
    subprocess.run(
        ["kicad-cli", "pcb", "export", "gerbers", "-o", kdir, kpcb],
        capture_output=True, text=True, check=True,
    )
    subprocess.run(
        ["kicad-cli", "pcb", "export", "drill", "-o", kdir, kpcb],
        capture_output=True, text=True, check=True,
    )

    with open(drc_json) as fh:
        drc = json.load(fh)
    viols = drc.get("violations", [])
    unconn = drc.get("unconnected_items", [])
    vcounts = Counter(v.get("type", "?") for v in viols)

    fg_files = os.listdir(fdir)
    kc_files = os.listdir(kdir)
    fg_cu = copper_layer_count(fg_files)
    kc_cu = copper_layer_count(kc_files)

    fg_edge = [os.path.join(fdir, n) for n in fg_files if "Edge_Cuts" in n]
    kc_edge = [os.path.join(kdir, n) for n in kc_files if "Edge_Cuts" in n]
    fb = gerber_bbox(fg_edge[0]) if fg_edge else None
    kb = gerber_bbox(kc_edge[0]) if kc_edge else None
    fw = round(fb[2] - fb[0], 3) if fb else -1
    fh_ = round(fb[3] - fb[1], 3) if fb else -1
    kw = round(kb[2] - kb[0], 3) if kb else -1
    kh = round(kb[3] - kb[1], 3) if kb else -1

    fg_drl = [os.path.join(fdir, n) for n in fg_files if n.lower().endswith(".drl")]
    kc_drl = [os.path.join(kdir, n) for n in kc_files if n.lower().endswith(".drl")]
    fd = drill_counts(fg_drl)
    kd = drill_counts(kc_drl)

    fg_fcu = [os.path.join(fdir, n) for n in fg_files if "F_Cu" in n]
    kc_fcu = [os.path.join(kdir, n) for n in kc_files if "F_Cu" in n]
    fflash = gerber_flash_count(fg_fcu[0]) if fg_fcu else -1
    kflash = gerber_flash_count(kc_fcu[0]) if kc_fcu else -1

    geom_ok = (fg_cu == kc_cu and abs(fw - kw) <= 0.05 and abs(fh_ - kh) <= 0.05 and fd == kd and len(unconn) == 0)
    ok = geom_ok and (len(viols) == 0 if strict_drc else True)
    status = "OK" if ok else "DIFF"
    print(f"{status} {label}: cu={fg_cu}/{kc_cu} edge=({fw}x{fh_})/({kw}x{kh}) drills_fg={sum(fd.values())} drills_kc={sum(kd.values())} flash_fcu={fflash}/{kflash} kc_err={len(viols)} kc_unconn={len(unconn)}")
    if vcounts:
        print(f"   kc violations: {dict(vcounts)}")
        for v in viols[:5]:
            print(f"     - {v.get('type')}: {v.get('description')}")
    if unconn:
        for u in unconn[:5]:
            print(f"     - unconnected: {u.get('description')}")
    if fd != kd:
        print(f"   drills fg={dict(sorted(fd.items()))}")
        print(f"   drills kc={dict(sorted(kd.items()))}")
    if not ok:
        failures += 1

print(f"verify_kicad: {len(items) - failures} clean, {failures} with diffs/errors")
sys.exit(0 if failures == 0 else 1)
PY
