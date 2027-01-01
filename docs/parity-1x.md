# Inventory: Fragua 1.x (Go) vs 3.0.0 (Kernite)

Source: `origin/legacy/1.x` (40845a5) against 3.0.0 (5e6379b). "3.0.0" says what
that version did; "Now" is kept up to date as functions are ported
(`yes`, `dropped`, `pending`).

## Command line

| 1.x | 3.0.0 | Now |
|---|---|---|
| `fragua` / `fragua run [file]` (HTTP server + web UI) | – | dropped (UI) |
| `fragua help [verb]` | `help` only | pending |
| `fragua mcp [file]` | yes | yes |
| `fragua mcp --connect / --control / --addr` (attach to a running UI) | – | pending decision |
| `fragua init [dir] [--force]` | – | pending |
| `fragua bench [dir] --seed --budget --json --md --strict` | – | pending |
| `fragua render FILE` / `render3d` (3D PNG, `--models`, `--model-cache`, `--offline`) | 2D only | pending |
| – | `script`, `drc`, `si`, `route`, `pack`, `render` (2D SVG/PNG), `demo` | yes |

Environment: `FRAGUA_API_ADDR`, `FRAGUA_NO_BROWSER` (UI/HTTP only),
`FRAGUA_OFFLINE`, `FRAGUA_KICAD_LIBS`.

## HTTP API

`/help /health /screenshot /events /state /schematic /drc /erc /summary /part
/script /save /cancel /app /ui/` — pending decision (see below).

## MCP

| 1.x tool | 3.0.0 | Now |
|---|---|---|
| fragua_help (verb) | without `verb` | pending |
| fragua_status, fragua_script, fragua_save, fragua_drc, fragua_screenshot | yes | yes |
| fragua_state (section) | whole document only | pending |
| fragua_route (max_seconds, clearance, organic, teardrop, engine) | fixed options | pending |
| resources: script reference, project state | – | pending |
| – | fragua_stitch, fragua_si, fragua_render, fragua_pack | yes |
| 3D render | – (CLI only in 1.x) | pending |

## Script language

| Verb (aliases) | 3.0.0 | Now |
|---|---|---|
| outline W H [radius] | yes | yes |
| outline-poly x y … | – | pending |
| cutout x y … [label=], clear-cutouts | – | pending |
| hole X Y D [label], clear-holes | hole | pending |
| keepout x1 y1 x2 y2 […] | yes | yes |
| lib KEY + indented pads (lcsc= mpn= value= model= module=) | – | pending |
| sym REF KIND + indented pins (role=) | – | pending |
| part LCSC:Cn / kicad:Lib:Name | – (own `part` form) | pending |
| lib-gen family=chip, sot*, soic, qfn, wlp, qfp, dip, header | – | pending |
| lib-import kicad FILE or DIR (.kicad_mod, .pretty, .kicad_sym) | – | pending |
| list-parts, list-lib | – | pending |
| palette REF KEY, palette list | – | pending |
| net NAME REF.PIN … class= | partial | pending |
| class NAME …, net-class NET CLASS | – | pending |
| place, move, rotate, unplace, delete, clear-board | place | pending |
| auto-place [REF…] seed= iters= (ePlace + annealing + decoupling) | simple | pending |
| place-legal, edge-place, edge-plan | – | pending |
| route (max_seconds clearance organic teardrop engine nets=) | fixed | pending |
| clear-route, clear-net, delete-trace, delete-via | partial | pending |
| trace, via, pour, auto-pour, clear-pour, stitch | partial | pending |
| nc, fiducial, diff, teardrop | partial | pending |
| impedance, si-check | si | pending |
| silk-line, silk-text | silk-line | pending |
| rule-area, fab-rules, escape, layer, stackup | partial | pending |
| drc, erc, status/view, save, reset, screenshot | partial | pending |
| compact | – | pending |
| pack fab=jlcpcb/pcbway/generic, fab=kicad, fab=dxf, export DIR | zip with DXF | pending |

## Project file

3.0.0 loses on save: symbols, pins, roles, `pinned`, `fiducial`, net classes and
the teardrop flag. Its 1.x loader ignores polygon outlines, cutouts, the outline
origin, the schematic, silkscreen, palette, MPN and body heights. All pending.
