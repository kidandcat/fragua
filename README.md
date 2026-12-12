# Fragua 2.0 — 100% Pure Kernite

AI-native PCB design engine & desktop CAD application rewritten **100% in [Kernite](https://github.com/kidandcat/kernite)** (strict ISO C99 output, zero GC, zero RC, zero third-party runtime dependencies, verified `0 leaks`).

## Architecture

- **`kern.mod`**: Go-style Kernite module pointing to `github.com/kidandcat/kernite` (`std/ui`, `std/ui_sw`, `std/json`, `std/deflate`, `std/fs`, `std/io`, `std/str`, `std/result`).
- **`src/model.kn`**: Fixed-point nanometre (`I64`, 1 mm = 1,000,000 nm) schematic + multilayer PCB model (`F.Cu`, `B.Cu`, `Edge.Cuts`, `Silk`, `Mask`, `Paste`), linear arena ownership (`Project linear`), and `.fragua` JSON serialization/deserialization.
- **`src/library.kn`**: Built-in IPC-7351B footprint & symbol library (`r_0603`, `c_0603`, `r_0805`, `c_0805`, `r_1206`, `led_0603`, `sot23`, `soic8`, `header_1x04_2.54mm`, `header_1x06_2.54mm`, `screw_term_5mm`, `esp32_s3_zero`, `lora_sx1262`) + realistic 11-part, 15-net **ESP32-S3 LoRa + BME280 Sensor Carrier** demo board.
- **`src/drc.kn`**: Deterministic geometric DRC & schematic ERC — pad/trace/via clearances, short circuits, narrow traces, minimum drill & annular rings, board edge clearances, component body overlaps, NPTH keepouts, and Union-Find net connectivity (`unconnected_pad` / `net_split`).
- **`src/router.kn`**: Deterministic legalizing auto-placer + 2-layer (`F.Cu`/`B.Cu`) 8-direction octilinear (45°) A* grid autorouter with Prim MST multi-pin decomposition, clearance-inflated obstacle bitmaps, automatic plated vias, collinear segment merging, and rip-up-and-retry.
- **`src/fab.kn`**: Fab-ready manufacturing exporter (100% pure Kernite):
  - Gerber RS-274X / X2 (`F_Cu`, `B_Cu`, `F_Mask`, `B_Mask`, `F_SilkS`, `B_SilkS`, `F_Paste`, `B_Paste`, `Edge_Cuts`)
  - Excellon drill (`PTH.drl`, `NPTH.drl`, `METRIC,LZ,000.000`)
  - JLCPCB-compatible `bom.csv`, Pick-and-Place `pos.csv` (CPL), `netlist.txt`, `README.txt`
  - Standard PKZIP archive writer built directly over `std/deflate.kn` + IEEE CRC-32.
- **`src/script.kn` & `src/mcp.kn`**: Agent DSL (`outline`, `part`, `place`, `move`, `rotate`, `net`, `pour`, `hole`, `auto-place`, `route`, `drc`, `erc`, `status`, `pack`, `save`) and **MCP JSON-RPC 2.0 stdio server** (`fragua_script`, `fragua_help`, `fragua_status`, `fragua_state`, `fragua_drc`, `fragua_route`, `fragua_pack`, `fragua_save`).
- **`src/ui_app.kn` + `ui_metal/`**: Backend-agnostic interactive desktop CAD UI built over `std/ui.kn` (toolbar, Board/Schematic tabs, layer toggles, Parts/Nets browser, interactive pan+zoom 2D canvas, Inspector, clickable DRC error table, status bar, Export ZIP), rendered identically by:
  - `std/ui_sw.kn` (pure Kernite software rasterizer & PNG encoder, 0 external deps)
  - `ui_metal/sokol_fragua_adapter.c` (isolated macOS Metal interactive window).

## Build, Test & Run

Requires the Kernite toolchain (`../qtt-lang/build/kern` by default, override with `KERN=...`):

```sh
make check       # kern check + kern fmt --check
make test        # 7/7 unit & E2E tests (strict C99 -Wall -Wextra -Wconversion -pedantic -Werror)
make all         # builds build/fragua (CLI/MCP) and build/fragua-ui (macOS Metal app)

# Run demo board (ESP32-S3 LoRa Carrier: 11 parts, 15/15 nets, 0 DRC errors)
./build/fragua demo /tmp/fragua-demo-fab.zip /tmp/fragua-kernite-ui.png

# Launch interactive macOS Metal CAD UI
./build/fragua-ui

# Run MCP JSON-RPC 2.0 server on stdio
./build/fragua mcp demo
```
