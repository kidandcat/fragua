# Fragua

**Fragua** is an AI-native PCB design engine, CLI, MCP server, and native desktop CAD application written in [Kernite](https://github.com/kidandcat/kernite). It compiles to strict ISO C99 with zero garbage collection, zero reference counting, and zero third-party runtime dependencies.

An AI coding agent drives schematic capture, multilayer stackup configuration, placement, 45° autorouting, copper pours, stitching vias, DRC/ERC verification, impedance checks, and manufacturing export through a deterministic DSL or MCP JSON-RPC 2.0 tools — while you inspect and steer the live board in a native Metal desktop UI.

![Fragua desktop UI showing the 4-layer esp32-lora-4l carrier board with F.Cu traces, In1.Cu GND plane, In2.Cu +3V3 plane, thermal reliefs, stitching vias, RF keepout, and component inspector](docs/img/esp32-lora-4l.png)

*4-layer ESP32-S3 + SX1262 LoRa + BME280 carrier (`esp32-lora-4l`): 88.0 × 38.0 mm, 11 parts, 15/15 nets, 109 traces, 33 vias (31 stitching), 3 copper pours, 0 DRC errors — built, routed, verified, and packed into a 19-file fab ZIP in ~13 ms.*

---

## Real Board Captures

| 4-Layer Access Controller (`fecha-door-c3`) | 2-Layer Industrial NFC Controller (`fecha-door-nfc-rev2`) |
| --- | --- |
| ![4-layer fecha-door-c3 board in Fragua UI](docs/img/fecha-door-c3.png) | ![2-layer fecha-door-nfc-rev2 board in Fragua UI](docs/img/fecha-door-nfc.png) |
| **96.0 × 24.0 mm · 4L** (`F.Cu`, `In1.Cu` GND, `In2.Cu` `+3V3`, `B.Cu`) · 15 parts · 20/20 nets · 251 traces · 67 vias (47 stitch) · 4 pours · **0 DRC errors** · route + DRC in ~13 ms | **72.0 × 106.0 mm · 2L** (`F.Cu`, `B.Cu`) · 40 parts · 31/31 nets · 404 traces · 90 vias (46 stitch) · 2 pours · **0 DRC errors** · route + DRC in ~30 ms |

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
  - **BOM** (`bom.csv`), **Pick-and-Place CPL** (`pos.csv`), `netlist.txt`, `README.txt`, and vector SVG preview
- **Fine-Pitch Negotiated Router**: `route grid=<mm> [passes=N]` routes on a 0.02-0.1 mm grid with rip-up and learned congestion, keeps hand-drawn copper, and respects per-net widths and per-layer keepouts. Made for boards only a few mm wide.
- **Custom Parts & Rules from the DSL**: `part <REF> custom` + `pad …` define any land pattern; `rules clearance=… via=…` override single design rules; `keepout … layers=In1.Cu,B.Cu` limits a zone to some layers.
- **Agent DSL & MCP JSON-RPC 2.0 Stdio Server**: 11 structured MCP tools (`fragua_script`, `fragua_help`, `fragua_status`, `fragua_state`, `fragua_drc`, `fragua_route`, `fragua_stitch`, `fragua_si`, `fragua_screenshot`, `fragua_pack`, `fragua_save`) plus full CLI script execution.
- **Native Desktop CAD UI (`std/ui`)**: Backend-agnostic interactive desktop interface with dynamic layer toggles, copper plane/relief/stitch visualization, Board and Schematic views, Parts/Nets browser, Component Inspector, DRC table, SI/`Z0` tab, and one-click ZIP export — rendered interactively on macOS via Metal (`build/fragua-ui`) and headlessly to PNG via the pure Kernite software rasterizer (`std/ui_sw`).

---

## Architecture

| Module | Role |
| --- | --- |
| `kern.mod` | Module manifest referencing `github.com/kidandcat/kernite` (`std/ui`, `std/ui_sw`, `std/json`, `std/deflate`, `std/fs`, `std/io`, `std/str`, `std/result`) |
| `src/model.kn` | Fixed-point nanometre schematic & N-layer PCB model, stackup, pours, keepouts, rule areas, net classes, linear ownership (`Project linear`), `.fragua` JSON serialization |
| `src/library.kn` | Built-in IPC-7351B footprint & symbol library (`r_0603`, `c_0603`, `r_0805`, `c_0805`, `r_1206`, `led_0603`, `sot23`, `soic8`, `qfn16`, `header_1x04_2.54mm`, `header_1x06_2.54mm`, `screw_term_5mm`, `esp32_s3_zero`, `lora_sx1262`) and 4-layer ESP32-S3 LoRa demo board |
| `src/drc.kn` | Deterministic N-layer geometric DRC, schematic ERC, and Union-Find connectivity checker |
| `src/router.kn` | Legalizing auto-placer, 8-direction 45° A\* autorouter, thermal pad via arrays, and GND/power stitching |
| `src/si.kn` | Closed-form IPC-2141 microstrip/stripline `Z0` calculator and signal integrity audit |
| `src/fab.kn` | Gerber RS-274X/X2, Excellon, R12 DXF, IPC-D-356, SVG, BOM, CPL, and PKZIP exporter |
| `src/fineroute.kn` | Fine-pitch negotiated-congestion router (`route grid=0.05`) for narrow boards and 0.5-0.65 mm pitch parts |
| `src/script.kn` | Agent DSL parser and command dispatcher |
| `src/mcp.kn` | MCP JSON-RPC 2.0 stdio server exposing 11 tools |
| `src/ui_app.kn` | Interactive desktop UI (Board, Schematic, Stackup, Inspector, DRC, SI/`Z0`) over `std/ui` |
| `src/main.kn` | Unified CLI (`help`, `demo`, `script`, `drc`, `si`, `route`, `pack`, `render-png`, `mcp`) |
| `ui_metal/` | macOS Metal window adapter (`sokol_fragua_adapter.c`, `sokol_impl.m`, `fragua_ui_entry.kn`) |

---

## Build, Test & Run

Requires the [Kernite](https://github.com/kidandcat/kernite) compiler (cloned as `../qtt-lang` by default, using `../qtt-lang/build/kern`; override with `KERN=/path/to/kern`) and a C99 compiler (`clang`).

```sh
# Type-check, verify linearity, and check formatting
make check

# Run unit & end-to-end test suite (compiled with strict C99 -Wall -Wextra -Wconversion -pedantic -Werror)
make test

# Build CLI/MCP binary (build/fragua) and native macOS Metal desktop app (build/fragua-ui)
make all
```

### CLI Examples

```sh
# Build, route, verify DRC, export 19-file fab ZIP, and render 1440x900 UI PNG of the 4L demo board
./build/fragua demo /tmp/esp32-lora-4l-fab.zip /tmp/esp32-lora-4l.png

# Run closed-form IPC-2141 impedance & signal integrity audit
./build/fragua si demo

# Run DRC and ERC on a board (exit code 1 if there are errors)
./build/fragua drc board.fragua

# Route an existing .fragua board and run N-layer DRC
./build/fragua route board.fragua board-routed.fragua

# Export manufacturing ZIP (Gerbers, Excellon, DXF, IPC-356, BOM, CPL)
./build/fragua pack board-routed.fragua board-fab.zip

# Render a headless UI screenshot via std/ui_sw
./build/fragua render-png board-routed.fragua board-ui.png

# Launch the interactive macOS Metal desktop UI
./build/fragua-ui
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

## License

MIT — see [LICENSE](LICENSE).
