# Inventory: Fragua 1.x (Go) vs 3.1.0 (Kernite)

Source: `origin/legacy/1.x` (`40845a5`) against `3.0.0` (`5e6379b`) and `3.1.0`.
Status values: `ported`, `discarded` (with reason), `n/a` (new in 2.x/3.x).

## Command line

| 1.x | 3.0.0 | 3.1.0 | Notes |
|---|---|---|---|
| `fragua` / `fragua run [file]` (HTTP server + web UI) | – | discarded | UI and HTTP daemon dropped by decision |
| `fragua help [verb]` | `help` only | ported | Per-verb usage, description and example; exit 1 if unknown |
| `fragua mcp [file]` | yes | ported | Stdio JSON-RPC 2.0 server; autosaves when opened with a file |
| `fragua mcp --connect / --control / --addr` | – | discarded | Only existed to attach to the removed HTTP/UI host |
| `fragua init [dir] [--force]` | – | ported | Writes `AGENTS.md` (`## Fragua` section, fence-aware), `CLAUDE.md`, `.claude/skills/fragua/SKILL.md`, `.cursor/rules/fragua.mdc`, and merges `.mcp.json` |
| `fragua bench [dir\|file] [--seed --budget --json --md --strict]` | – | ported | Runs place -> route -> DRC, writes Markdown and JSON tables |
| `fragua render FILE` / `render3d` (`--3d`, `-o`, `--out`, `--width`, `--height`, `--models`, `--model-cache`, `--offline`) | 2D only | ported | Both 3.x positional `view=3d` and 1.x flags accepted; default output `<stem>-3d.png` |
| – | `script`, `drc`, `si`, `route`, `pack`, `render` (2D SVG/PNG), `demo` | n/a | Retained; `route` and `pack` accept full options |

Environment variables: `FRAGUA_OFFLINE`, `FRAGUA_KICAD_LIBS`, `FRAGUA_MODEL_CACHE`, `FRAGUA_LIBRARY`, `FRAGUA_EASYEDA_DIR`.
`FRAGUA_API_ADDR` and `FRAGUA_NO_BROWSER` are discarded (HTTP/UI only).

## HTTP API

| 1.x | 3.1.0 | Reason |
|---|---|---|
| `/help /health /screenshot /events /state /schematic /drc /erc /summary /part /script /save /cancel /app /ui/` | discarded | No HTTP server or browser UI in 3.x; every non-UI operation is available through CLI subcommands and MCP stdio tools |

## MCP

| 1.x tool / resource | 3.0.0 | 3.1.0 | Notes |
|---|---|---|---|
| `fragua_help` (`verb`) | without `verb` | ported | Optional `verb` parameter |
| `fragua_status`, `fragua_script`, `fragua_save`, `fragua_drc` | yes | ported | Autosaves when bound to a file |
| `fragua_state` (`section`) | whole document | ported | Supports `name`, `rules`, `board`, `schematic`, `symbols`, `nets`, `palette`, `drc` |
| `fragua_route` (`max_seconds`, `clearance`, `organic`, `teardrop`, `engine`, `nets`, `grid`, `passes`) | fixed options | ported | `engine`: `grid`/`auto` (default) or `fine` (negotiated congestion); `topo` rejected with hint |
| `fragua_screenshot` | SVG board | ported | Supports `view=schematic` and copper/layer views |
| `fragua_render` | 2D PNG | ported | Supports `view=top\|bottom\|copper\|<LAYER>\|all\|schematic\|3d` with height report |
| resources `fragua://help`, `fragua://state` | – | ported | `resources/list` and `resources/read` |
| `fragua_stitch`, `fragua_si`, `fragua_pack` | yes | n/a | Retained; `fragua_pack` supports `fab=jlcpcb\|pcbway\|generic\|kicad\|dxf` |

## Script language (DSL)

| Verb / feature | 3.0.0 | 3.1.0 | Notes |
|---|---|---|---|
| `outline W H [radius]` | yes | ported | Rectangular board with optional corner radius |
| `outline-poly X1 Y1 X2 Y2 ...` | – | ported | Arbitrary polygon across DRC, planes, both routers, stitching, Gerber, DXF, KiCad, 2D & 3D renders |
| `cutout ... [label=]`, `clear-cutouts` | – | ported | Interior milled openings across entire engine |
| `hole X Y D [label]`, `clear-holes` | `hole` | ported | Unplated holes with copper keepout ring |
| `keepout X1 Y1 X2 Y2 [layers=]` | yes | ported | Per-layer keepouts checked for pads, traces, vias, and pours |
| `lib KEY` + indented `pad`, `silk-line`, `silk-text` | – | ported | Saves to project and disk library; honors `body=WxH` and `height=` |
| `confirm-lib`, `body-rect`, `edge-mount` | – | ported | Legacy script compatibility |
| `sym REF KIND` + indented `pin` (`role=`, `nc`) | – | ported | Schematic symbols with pin names and roles |
| `part LCSC:Cn` / `part Cn` / `part kicad:Lib:Name` (`sym=`) | own `part` form | ported | Live EasyEDA/LCSC + local KiCad footprint/symbol import (offline cache supported); unplaced `part` waits for `auto-place` |
| `lib-gen family=...` | – | ported | `chip`, `sot23*`, `sot223`, `sot89`, `soic`, `tssop`, `ssop`, `msop`, `qfn`, `dfn`, `qfp`, `lqfp`, `wlp`, `dip`, `header` |
| `lib-import kicad FILE\|DIR` | – | ported | Imports `.kicad_mod`, `.pretty` directories, and `.kicad_sym` symbols (1.x did not import `.kicad_pcb` boards) |
| `list-parts`, `list-lib`, `palette` | – | ported | Disk + project + built-in library listing and footprint binding |
| `net`, `class`/`net-class`, `nc`, `diff` | partial | ported | Class `width`, `clearance`, `impedance`, `diff`, `via_drill`, `via_dia`, `skew`, plus legacy `pour=` validation |
| `place`, `move`, `rotate`, `pin`, `unpin`, `unplace`, `delete`, `clear-board`, `fiducial` | `place` | ported | Rotations strictly restricted to multiples of 90 degrees |
| `auto-place [REF...] seed= iters= ...` | simple | ported | Seats pending parts, honors anchors, ePlace + annealing + decoupling, deterministic per seed |
| `edge-place`, `edge-plan`, `place-legal`, `compact` | – | ported | `edge-plan` avoids overlapping connectors and pins them; `compact` shrinks rectangular boards |
| `route` (`nets=`, `grid=`, `passes=`, `max_seconds=`, `clearance=`, `organic=`, `teardrop=`, `engine=`) | fixed | ported | `engine=topo` (experimental in 1.x) discarded in favor of `engine=fine` (`grid=MM`) |
| `trace`, `via`, `delete-trace`, `delete-via`, `clear-route`, `clear-net` | partial | ported | Preserves manual copper when routing |
| `pour`, `auto-pour`, `clear-pour`, `stitch`, `teardrop`, `escape` | partial | ported | Polygon-clipped pours, 4-spoke/solid thermals, stitching, teardrop fillets, via-in-pad |
| `impedance`, `si-check` | `si` | ported | Closed-form IPC-2141 microstrip/stripline Z0, length, vias, skew, return path |
| `silk-line`, `silk-text`, `clear-silk` | `silk-line` | ported | Top/bottom silkscreen lines and vector text |
| `rule-area`, `fab-rules`, `rules`, `layer`/`stackup` | partial | ported | Per-region clearances/widths/vias and component clearance rules (`courtyard`, `body_gap`, `module_gap`) |
| `height REF MM` / `height list` | – | ported | Real (`given`) vs estimated heights by package; flat copper pads excluded from 3D bodies |
| `render view=schematic` / `view=3d` | 2D only | ported | Schematic SVG/PNG and software 3D PNG with KiCad `.wrl` & EasyEDA `.obj` models |
| `pack` (`fab=jlcpcb\|pcbway\|generic\|kicad\|dxf`, `zones=`, `teardrop=`, `force=`) | ZIP + DXF | ported | Exports KiCad 9 `.kicad_pcb` + `.kicad_dru` + `.kicad_pro` (verified with `kicad-cli`), standard IPC-D-356A |
| `drc`, `erc`, `status`/`view`, `save`, `reset`, `help` | partial | ported | Full JSON round trip including 1.x loader |

## Project file (`.fragua`)

3.1.0 preserves symbols, pins, roles, `pinned`, `fiducial`, net classes, teardrops, polygon outlines, cutouts, outline origin, schematic, silkscreen, palette, MPN, manufacturer, and component heights (`real` vs `estimated`). Loads 1.x `.fragua` files natively.

## Intentional differences and bug fixes vs 1.x

- **No inner-layer short bug **: re-exported KiCad/Gerber copper has 0 shorts under `kicad-cli` DRC; the unconnected `C2.1` pad and `VBUS` power conflict are reported.
- **Round pads stay round **: DRC and Gerber export treat round pads as round, catching the 0.11 mm pin-3 MOSI gap that 1.x's square-pad export hid.
- **Stricter, exact DRC**: checks split copper pours, intra-footprint pad-to-pad clearance, pads inside keepouts, zero-tolerance connection contact, and exact clearance (`0.0993 mm < 0.1000 mm` now fails both Fragua and `kicad-cli`).
- **Component height tracking**: every 3D report distinguishes `real` (explicit `height=`) from `estimated` (package heuristic) and leaves bare solder/test pads (`*_pads`, `pad_1`, `solderpad`, `wirepad`, `testpoint`) flat.
- **Rotations restricted to 90-degree multiples**: avoids non-orthogonal SMD pad issues.
- **Experimental `engine=topo` discarded**: superseded by the deterministic negotiated fine-pitch router (`engine=fine` / `grid=MM`).
- **`edge-plan` overlap avoidance**: checks footprint bounding boxes across slots along each edge and pins the placed connector so multiple connectors do not stack on top of each other.
- **Standard IPC-D-356A** output and **`lib` `body=WxH`** honored.
