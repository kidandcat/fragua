# Fragua

**Fragua** is an AI-native PCB design engine, CLI, and MCP server written in [Kernite](https://github.com/kidandcat/kernite). It compiles to strict ISO C99 with zero garbage collection, zero reference counting, and zero third-party runtime dependencies.

An AI coding agent drives schematic capture, real part import (LCSC/EasyEDA and KiCad), multilayer stackup configuration, auto-placement, 45° and fine-pitch autorouting, copper pours, stitching vias, DRC/ERC verification, impedance checks, and manufacturing export (Gerber, Excellon, DXF, IPC-D-356A, KiCad 9) through a deterministic DSL, CLI, or MCP JSON-RPC 2.0 stdio server. There is no graphical interface: you inspect the board through 2D PNG/SVG, schematic, and 3D renders drawn from the same geometry that goes into the Gerbers.

![Top side of the 4-layer esp32-lora-4l carrier board: parts, reference names, pads, tracks, vias and mounting holes](docs/img/esp32-lora-4l.png)

*4-layer ESP32-S3 + SX1262 LoRa + BME280 carrier (`esp32-lora-4l`): 88.0 × 38.0 mm, 11 parts, 15/15 nets, 109 traces, 33 vias (31 stitching), 3 copper pours, 0 DRC errors — built, routed, verified, and packed into a 19-file fab ZIP in ~13 ms.*

---

## Renders

```sh
fragua render board.fragua board.png                       # top side
fragua render board.fragua board.png view=bottom           # seen from below
fragua render board.fragua board.png view=copper           # all copper layers, one colour each
fragua render board.fragua board.png view=In1.Cu           # one copper layer
fragua render board.fragua board.png view=all              # every view: board-top.png, board-F.Cu.png, ...
fragua render board.fragua board.svg width=3000            # SVG instead of PNG
fragua render board.fragua zoom.png crop=30,40,55,65 net=SDA
```

| Option | Meaning |
| --- | --- |
| `view=` | `top` (default), `bottom`, `copper`, a copper layer name, or `all` |
| `width=` / `scale=` | Image width in px, or px per mm |
| `crop=x0,y0,x1,y1` | Only that window, in mm |
| `net=` | Highlight one net |
| `marks=off` | Leave out DRC errors and unjoined nets |
| `refs=off` | Leave out reference names |

DRC errors and warnings are circled and numbered on the board, with their text below it. Nets that are not fully joined get a dashed line between the pieces:

![Board with four nets left unjoined: each one has a numbered circle, a dashed line to the nearest copper it should reach, and its error text below](docs/img/marked-errors.png)

| All copper layers (`view=copper`) | 2-layer board, top side |
| --- | --- |
| ![Copper of the 4-layer demo board, one colour per layer](docs/img/esp32-lora-4l-copper.png) | ![2-layer fecha-door-nfc-rev2 board, top side](docs/img/fecha-door-nfc.png) |

Schematic and 3D views are built in too:

```sh
fragua render board.fragua sch.svg view=schematic             # schematic SVG (or .png)
fragua render board.fragua shot.png view=3d width=2000        # 3D PNG (KiCad .wrl / EasyEDA .obj + bodies)
fragua render3d board.fragua -o shot.png --models kicad,easyeda --offline
```

Component heights can be stated explicitly (`height J1 8.5` or `height=` on `part`/`lib`) or estimated from the package name. `height list` and every 3D render report distinguish real (`given`) heights from estimated ones, and leave bare solder/test pads flat. The same drawings are available from the DSL (`render ...`) and over MCP (`fragua_render` returns the image, `fragua_screenshot` returns SVG).

---

## Capabilities

- **Dynamic N-Layer Stackup (`2L`, `4L`, `6L+`)**: Fixed-point nanometre geometry (`I64`, 1 mm = 1,000,000 nm) supporting arbitrary inner signal and power/ground planes (`F.Cu`, `In1.Cu`, `In2.Cu`, …, `B.Cu`), board outlines with rounded corners, mounting holes (NPTH), keepout zones, regional DRC rule areas, net classes, differential pairs, custom silkscreen lines, and fab presets (`jlcpcb-2l`, `jlcpcb-4l`).
- **8-Direction Octilinear (45°) A\* Autorouter**: Deterministic auto-placer and multilayer 45° A\* router with Prim MST net decomposition, 45° chamfering, collinear segment merging, dedicated reference-plane protection, exposed thermal pad 2×2 via arrays, pad-local GND/power fanout stitching, and board-wide GND stitching lattices.
- **Copper Planes, Thermal Reliefs & Stitching**: True `G36*`/`G37*` copper pours with `%LPC*%` clearance/antipad/keepout cutouts and `%LPD*%` 4-spoke or solid thermal relief bridges.
- **Deterministic N-Layer DRC & Schematic ERC**: Pad/trace/via clearances (with net-class and regional `RuleArea` overrides), short circuits, narrow traces, minimum drill and annular rings, hole-to-hole drill spacing, copper keepout intrusion, unstitched pour detection, board edge clearances, component body overlaps, NPTH keepouts, and N-layer Union-Find connectivity across traces, vias, and copper planes. Pours are checked as the fab will cut them: a plane split into separate islands does not connect its net, pads of the same footprint are checked against each other, and pads are checked against copper keepouts.
- **Closed-Form Signal Integrity & Impedance (`IPC-2141`)**: Microstrip and stripline characteristic impedance (`Z0`) calculation, trace length totals, via counts, and differential pair skew audit.
- **Fab-Ready Manufacturing ZIP Exporter**: Pure Kernite PKZIP writer (`std/deflate` + IEEE CRC-32) outputting `15 + N` manufacturing files (17 on 2L, 19 on 4L, 21 on 6L):
  - N-layer **Gerber RS-274X / X2** (`F_Cu`, `In1_Cu`, …, `B_Cu`, `F_Mask`, `B_Mask`, `F_SilkS`, `B_SilkS`, `F_Paste`, `B_Paste`, `Edge_Cuts`)
  - **Excellon** drill files (`PTH.drl`, `NPTH.drl`, `METRIC,LZ,000.000`)
  - **Mechanical R12 ASCII DXF** (`mechanical.dxf`)
  - **IPC-D-356** netlist test file (`ipc-d-356.ipc`)
  - **BOM** (`bom.csv`), **Pick-and-Place CPL** (`pos.csv`), `netlist.txt`, `README.txt`
- **Fine-Pitch Negotiated Router**: `route grid=<mm> [passes=N]` routes on a 0.02-0.1 mm grid with rip-up and learned congestion, keeps hand-drawn copper, and respects per-net widths and per-layer keepouts. Made for boards only a few mm wide.
- **Custom Parts & Rules from the DSL**: `part <REF> custom` + `pad …` define any land pattern; `rules clearance=… via=…` override single design rules; `keepout … layers=In1.Cu,B.Cu` limits a zone to some layers.
- **Agent DSL & MCP JSON-RPC 2.0 Stdio Server**: 12 structured MCP tools (`fragua_script`, `fragua_help`, `fragua_status`, `fragua_state`, `fragua_drc`, `fragua_route`, `fragua_stitch`, `fragua_si`, `fragua_render`, `fragua_screenshot`, `fragua_pack`, `fragua_save`) plus full CLI script execution.
- **Board, Schematic & 3D Renders (`fragua render` / `render3d`)**: PNG and SVG of each side, every copper layer, and the schematic, plus software 3D PNG renders using cached KiCad `.wrl` and EasyEDA `.obj` models (or plain bodies tracking real vs estimated heights). Written in Kernite, no graphics library.
- **Shaped Boards & Cutouts**: Arbitrary polygon outlines (`outline-poly`) and interior milled openings (`cutout`, `clear-cutouts`) honoured by DRC, copper planes, stitching, both routers, Gerber `Edge_Cuts`, DXF, KiCad export, and 2D/3D renders.
- **Real Part Import & Land Generator**: Import footprints, symbols, and metadata from LCSC/EasyEDA (`part C2040`), local KiCad libraries (`part kicad:Lib:Name sym=Lib:Sym`, `lib-import kicad`), and IPC-7351 land generators (`lib-gen`). Offline mode via `FRAGUA_OFFLINE=1`.
- **Full Auto-Placement & Compaction**: `auto-place` (ePlace + annealing + decoupling, deterministic per `seed`), pending `sym`/`palette` seating, `edge-place`, overlap-aware `edge-plan`, `place-legal`, and rectangular board `compact`.
- **KiCad 9 Export**: `pack board.kicad_pcb` (and included inside fab ZIPs) writes `.kicad_pcb`, `.kicad_dru`, and `.kicad_pro` with pre-filled zones and rule areas, cross-verified against `kicad-cli`.
- **Onboarding & Benchmarking**: `fragua init [dir] [--force]` writes `AGENTS.md`, Claude Code skill, Cursor rule, and merges `.mcp.json`. `fragua bench [dir] [--seed] [--budget] [--json] [--md] [--strict]` runs place -> route -> DRC suites.

---

## Architecture

| Module | Role |
| --- | --- |
| `kern.mod` | Module manifest referencing `github.com/kidandcat/kernite` (`std/json`, `std/deflate`, `std/fs`, `std/io`, `std/str`, `std/result`) |
| `src/model.kn` | Fixed-point nanometre schematic & N-layer PCB model, stackup, pours, keepouts, rule areas, net classes, linear ownership (`Project linear`), `.fragua` JSON serialization |
| `src/library.kn` | Built-in IPC-7351B footprint & symbol library (`r_0603`, `c_0603`, `r_0805`, `c_0805`, `r_1206`, `led_0603`, `sot23`, `soic8`, `qfn16`, `header_1x04_2.54mm`, `header_1x06_2.54mm`, `screw_term_5mm`, `esp32_s3_zero`, `lora_sx1262`) and 4-layer ESP32-S3 LoRa demo board |
| `src/drc.kn` | Deterministic N-layer geometric DRC, schematic ERC, and Union-Find connectivity checker |
| `src/router.kn` | Legalizing auto-placer, 8-direction 45° A\* autorouter, thermal pad via arrays, and GND/power stitching |
| `src/si.kn` | Closed-form IPC-2141 microstrip/stripline `Z0` calculator and signal integrity audit |
| `src/fab.kn` | Gerber RS-274X/X2, Excellon, R12 DXF, IPC-D-356, BOM, CPL, and PKZIP exporter |
| `src/fineroute.kn` | Fine-pitch negotiated-congestion router (`route grid=0.05`) for narrow boards and 0.5-0.65 mm pitch parts |
| `src/script.kn` | Agent DSL parser and command dispatcher |
| `src/mcp.kn` | MCP JSON-RPC 2.0 stdio server exposing 12 tools |
| `src/render.kn` | PNG and SVG board renders: sides, copper layers, error marks, unjoined nets |
| `src/main.kn` | Unified CLI (`help [verb]`, `demo`, `script`, `drc`, `si`, `route`, `pack`, `render`, `render3d`, `init`, `bench`, `mcp`) |
| `src/init.kn` | Agent onboarding writer (`fragua init`) |
| `src/bench.kn` | Place -> route -> DRC benchmark runner (`fragua bench`) |
| `src/render3d.kn` / `src/heights.kn` / `src/model3d.kn` | 3D PNG renderer, real vs estimated part heights, KiCad `.wrl` & EasyEDA `.obj` loader |
| `src/easyeda.kn` / `src/kicad_in.kn` / `src/libgen.kn` | LCSC/EasyEDA import, KiCad footprint/symbol import, IPC land generator |
| `src/kicad_out.kn` | KiCad 9 `.kicad_pcb` / `.kicad_dru` / `.kicad_pro` exporter |
| `src/placer.kn` / `src/eplace.kn` | Full auto-placer, edge placement, legalizer, compaction |
| `src/schematic.kn` | Schematic SVG/PNG renderer |

---

## Build, Test & Run

Requires the [Kernite](https://github.com/kidandcat/kernite) compiler (cloned as `../qtt-lang` by default, using `../qtt-lang/build/kern`; override with `KERN=/path/to/kern`) and a C99 compiler (`clang`).

```sh
# Type-check, verify linearity, and check formatting
make check

# Run unit & end-to-end test suite (compiled with strict C99 -Wall -Wextra -Wconversion -pedantic -Werror)
make test

# Build the CLI/MCP binary (build/fragua)
make cli
```

### CLI Examples

```sh
# Build, route, verify DRC, export 19-file fab ZIP, and draw the 4L demo board
./build/fragua demo /tmp/esp32-lora-4l-fab.zip /tmp/esp32-lora-4l.png

# Run closed-form IPC-2141 impedance & signal integrity audit
./build/fragua si demo

# Run DRC and ERC on a board (exit code 1 if there are errors)
./build/fragua drc board.fragua

# Route an existing .fragua board and run N-layer DRC
./build/fragua route board.fragua board-routed.fragua

# Export manufacturing ZIP (Gerbers, Excellon, DXF, IPC-356, BOM, CPL)
./build/fragua pack board-routed.fragua board-fab.zip

# Draw every view of the board, the schematic, and a 3D product shot
./build/fragua render board-routed.fragua board.png view=all
./build/fragua render board-routed.fragua sch.svg view=schematic
./build/fragua render board-routed.fragua board-3d.png view=3d

# Export KiCad 9 board file (cross-verified with kicad-cli)
./build/fragua pack board-routed.fragua board.kicad_pcb

# Write agent onboarding files or run the benchmark suite
./build/fragua init .
./build/fragua bench bench/boards --seed 42 --budget 60
```

### Agent DSL Example

```text
outline 50 30 radius=2
layer 4l
fab-rules jlcpcb-4l
part U1 qfn16 x=25 y=15 value=MCU
part R1 r_0603 x=12 y=15 value=10k
net GND U1.EP R1.1
net SIG U1.1 R1.2
pour GND layer=In1.Cu relief=spokes4 stitch=true
pour +3V3 layer=In2.Cu relief=spokes4 stitch=true
route
drc
si-check
pack out-fab.zip
save board.fragua
```

Run any DSL script from a file or stdin:

```sh
./build/fragua script design.txt
```

### MCP Server Setup

Start Fragua as a JSON-RPC 2.0 MCP server over stdio:

```sh
./build/fragua mcp demo
# or against a project file:
./build/fragua mcp path/to/board.fragua
```

Example MCP client configuration:

```json
{
  "mcpServers": {
    "fragua": {
      "command": "/path/to/fragua/build/fragua",
      "args": ["mcp", "demo"]
    }
  }
}
```

---

## Older Versions

Fragua 1.x was written in Go and had a browser interface and an HTTP API. Its last code is in the [`legacy/1.x`](https://github.com/kidandcat/fragua/tree/legacy/1.x) branch. Fragua 2.0 shipped a macOS desktop application (`fragua-ui`); 3.0 removed it in favour of `fragua render`. Fragua 3.1 completes parity with all non-UI 1.x features — see [`docs/parity-1x.md`](docs/parity-1x.md).

---

## License

MIT — see [LICENSE](LICENSE).
