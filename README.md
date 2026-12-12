# Fragua 2.0 (100% Pure Kernite)

AI-native PCB design engine & desktop CAD application rewritten **100% in [Kernite](https://github.com/kidandcat/kernite)** (strict ISO C99 output, zero GC, zero RC, zero third-party runtime dependencies, verified `0 leaks` and clean ASan/UBSan).

## Architecture (7,960 lines of pure Kernite)

- **`kern.mod`**: Go-style Kernite module pointing to `github.com/kidandcat/kernite` (`std/ui`, `std/ui_sw`, `std/json`, `std/deflate`, `std/fs`, `std/io`, `std/str`, `std/result`).
- **`src/model.kn`**: Fixed-point nanometre (`I64`, 1 mm = 1,000,000 nm) schematic + **dynamic N-layer PCB stackup** (`2L`, `4L`, `6L+`: `F.Cu`, `In1.Cu`, `In2.Cu`, ..., `B.Cu`, `Edge.Cuts`, `Silk`, `Mask`, `Paste`), copper pours/planes with 4-spoke/solid thermal reliefs, keepout zones, rule areas, net classes, differential pairs, custom silk lines, fab presets (`jlcpcb-2l`, `jlcpcb-4l`), linear arena ownership (`Project linear`), and full `.fragua` JSON roundtrip.
- **`src/library.kn`**: Built-in IPC-7351B footprint & symbol library (`r_0603`, `c_0603`, `r_0805`, `c_0805`, `r_1206`, `led_0603`, `sot23`, `soic8`, `qfn16` with exposed GND `EP`, `header_1x04_2.54mm`, `header_1x06_2.54mm`, `screw_term_5mm`, `esp32_s3_zero`, `lora_sx1262` with exposed GND `EP`) + realistic **4-layer ESP32-S3 LoRa + BME280 Sensor Carrier** demo board (`In1.Cu` GND plane, `In2.Cu` `+3V3` plane, `B.Cu` GND pour, `RF-ANT-KO` keepout).
- **`src/drc.kn`**: Deterministic N-layer geometric DRC & schematic ERC — pad/trace/via clearances (with regional `RuleArea` and net overrides), short circuits, narrow traces, minimum drill & annular rings, hole-to-hole drill spacing, copper keepout intrusion, unstitched pour checks, board edge clearances, component body overlaps, NPTH keepouts, and N-layer Union-Find connectivity (including copper pours and through-vias).
- **`src/router.kn`**: Deterministic legalizing auto-placer + **N-layer 8-direction octilinear (45°) A\* autorouter** with dedicated reference-plane protection, Prim MST decomposition, 45° chamfering, collinear merging, **exposed thermal pad 2×2 via arrays**, pad-local GND/power fanout stitching, and board-wide GND stitching via lattice.
- **`src/si.kn`**: Pure Kernite closed-form IPC-2141 microstrip & stripline characteristic impedance (`Z0`) calculator, net length / via count / differential pair skew audit.
- **`src/fab.kn`**: Fab-ready manufacturing exporter (100% pure Kernite):
  - **N-layer Gerber RS-274X / X2** (`F_Cu`, `In1_Cu`, `In2_Cu`, ..., `B_Cu`, `F_Mask`, `B_Mask`, `F_SilkS`, `B_SilkS`, `F_Paste`, `B_Paste`, `Edge_Cuts`) with true `G36*`/`G37*` copper planes, `%LPC*%` clearance/antipad/keepout cutouts, and `%LPD*%` **4-spoke thermal relief bridges**
  - Excellon drill (`PTH.drl`, `NPTH.drl`, `METRIC,LZ,000.000`)
  - Mechanical R12 ASCII DXF (`mechanical.dxf`), IPC-D-356 netlist test file (`ipc-d-356.ipc`), vector SVG preview, JLCPCB-compatible `bom.csv`, Pick-and-Place `pos.csv` (CPL), `netlist.txt`, `README.txt`
  - Standard PKZIP archive writer built directly over `std/deflate.kn` + IEEE CRC-32 (`15 + N` fab files: 19 on 4L, 17 on 2L, 21 on 6L).
- **`src/script.kn` & `src/mcp.kn`**: Full parity Agent DSL (`outline`, `layer`, `fab-rules`, `part`, `place`, `move`, `rotate`, `net`, `pour`, `auto-pour`, `clear-pour`, `stitch`, `trace`, `via`, `keepout`, `rule-area`, `class`, `hole`, `silk-line`, `clear-route`, `clear-net`, `auto-place`, `route`, `drc`, `erc`, `impedance`, `si-check`, `list-lib`, `status`, `pack`, `pack-dxf`, `save`) and **MCP JSON-RPC 2.0 stdio server** (11 tools: `fragua_script`, `fragua_help`, `fragua_status`, `fragua_state`, `fragua_drc`, `fragua_route`, `fragua_stitch`, `fragua_si`, `fragua_screenshot`, `fragua_pack`, `fragua_save`).
- **`src/ui_app.kn` + `ui_metal/`**: Backend-agnostic interactive desktop CAD UI built over `std/ui.kn` (dynamic N-layer stackup color toggles, copper planes + antipads + 4-spoke thermal reliefs + exposed thermal pads + distinct GND/power stitching vias + hatched keepouts, Board/Schematic views with power/GND symbols & bus wires, Parts/Nets browser, Inspector + Stackup/Planes summary + clickable DRC table + SI/Z0 tab, status bar, Export ZIP), rendered identically by:
  - `std/ui_sw.kn` (pure Kernite software rasterizer & PNG encoder, 0 external deps)
  - `ui_metal/sokol_fragua_adapter.c` (isolated macOS Metal interactive window).

## Build, Test & Run

Requires the Kernite toolchain (`../qtt-lang/build/kern` by default, override with `KERN=...`):

```sh
make check       # kern check + kern fmt --check
make test        # 10/10 unit & E2E tests (strict C99 -Wall -Wextra -Wconversion -pedantic -Werror)
make all         # builds build/fragua (CLI/MCP) and build/fragua-ui (macOS Metal app)

# Run 4-layer demo board (ESP32-S3 LoRa Carrier: 11 parts, 15/15 nets, 3 planes, 31 stitch vias, 0 DRC errors)
./build/fragua demo /tmp/fragua-demo-fab.zip /tmp/fragua-kernite-ui.png

# Run closed-form impedance & SI audit
./build/fragua si demo

# Launch interactive macOS Metal CAD UI
./build/fragua-ui

# Run MCP JSON-RPC 2.0 server on stdio
./build/fragua mcp demo
```
