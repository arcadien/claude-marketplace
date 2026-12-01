# KiCad headless (CLI and Python)

KiCad 10: on Linux the AppImage `~/bin/kicad-*.AppImage` (glob for it, the version changes); on Windows
`C:/Program Files/KiCad/*/bin/kicad-cli.exe` (newest) or `kicad-cli` on the PATH; `$KICAD` overrides both.
No KiCad found is an error, not a skip.

## kicad-cli

`<AppImage> kicad-cli ...` runs directly, with no extraction needed. Useful commands:

- `sch erc --severity-all -o erc.rpt <sch>`
- `sch export netlist|pdf|svg <sch>`
- `sch upgrade <sch>`: converts the file to the current format. Do this before adding stock symbols as text.
- `pcb drc --schematic-parity --refill-zones -o drc.rpt <pcb>`: "0 Footprint errors" means the schematic and the PCB match.
- `pcb render --side top|bottom -w 1600 -h 1100 -o x.png <pcb>`, and `pcb export svg|pdf|gerbers|drill`

## Python + pcbnew (scripted PCB edits)

1. Extract the AppImage once, into a scratch directory: `<AppImage> --appimage-extract`.
2. Run `squashfs-root/bin/python3.11 script.py`, which can `import pcbnew`.

Stock libraries:
- Footprints: `squashfs-root/usr/share/kicad/footprints/<Lib>.pretty`
- Symbols: `squashfs-root/usr/share/kicad/symbols/<Lib>.kicad_symdir/<Name>.kicad_sym`. One file per symbol; `extends` points to another file and must be flattened when embedding.

Pitfalls:
- **Removals:** SWIG proxies of footprints break after an early `board.Remove()`. Collect removals and do them all just before saving.
- **Library nickname:** `FootprintLoad()` leaves the nickname empty, so call `fp.SetFPID(pcbnew.LIB_ID(lib, name))`. Otherwise parity reports a footprint mismatch.
- **Back side:** a footprint flipped to B.Cu reverses its pad order. Read pad positions after placing it, or assign nets by position.
- **Rotation:** `Rotate(center, …)` turns about the given point. A THT footprint's anchor is usually pad 1, so turn a part about the midpoint between its pads.
- **Saving:** `SaveBoard` also writes the design rules into the `.kicad_pro`, for example `min_copper_edge_clearance`.
- **Zones:** refill before checking with `pcbnew.ZONE_FILLER(b).Fill(b.Zones())`. Keep-out bands split the pour, so add bridges.
- **Schematic parity:**
  - Set `fp.SetPath(KIID_PATH('/<symbol uuid>'))` on each footprint.
  - Pins marked no-connect must carry the `unconnected-(REF-Pin_N-PadN)` net.
  - The safest approach is to set every pad's net from the netlist exported by `kicad-cli`.

## Schematic edits as text

- No Python API: edit the S-expressions after `sch upgrade`, with `${CLAUDE_PLUGIN_ROOT}/scripts/sexp.py` (`parse`, `dump`, `kid`,
  `kids`, `prop`, `prop_val`; quoted atoms are `Q`).
- Connect new parts with labels or power symbols placed exactly on the pin ends. Sheet coordinates are `(X + px, Y - py)` at rotation 0.
- Keep coordinates on the 1.27 mm grid.

The PCB follows the schematic, never the reverse: a sync script sets each footprint's path (symbol UUID), value, BOM
flag and pad nets from the exported netlist; a change made only on the board is drift. Experiments (a cropped board, a variant) go on a scratch copy.

## Generated schematic

For a hand-wired build with no PCB, the schematic is generated from Python, not drawn:
- Every pin of every part gets a net in its part's `nets` dict (`"NC"` for no-connect). The wires only decide how it is
  drawn; a pin left undrawn gets a net label and a warning.
- Breakout modules get their own rectangular symbol (project library `<proj>.kicad_sym`, written by the generator with
  its `sym-lib-table`); stock parts use symbols copied into `hardware/kicad/lib_src/` and embedded.
- After writing: `sch upgrade`, `sch export netlist`, and **compare the exported netlist with the `nets` dicts** (an
  accidental short or a missed wire fails the run); then `sch export pdf` with `/CreationDate` pinned, so an unchanged
  schematic gives the same bytes. UUIDs from `uuid5` for the same reason.
- Warn on a point touching the middle of a wire and on zero-length wires; add junctions where 3+ ends meet.

## Reviews (schematic, PCB)

Run the tools, triage, then write a report in `hardware/<board>/review/<YYYY-MM-DD>/` (`schematic_review.md`,
`pcb_review.md`) with the raw reports next to it (`erc.rpt`, `drc_*.rpt`, `netlist.txt`, `schematic.pdf`). Nothing in
the design changes during a review.
- Schematic: ERC, netlist, PDF. Cross-check the MCU pinout against the firmware pin map and build flags. Look for an
  ADC / GPIO pin that can see more than VCC (clamp diode: series resistor or divider + 100 nF), reverse polarity on
  battery inputs, pull-ups back-powering a switched rail in sleep, floating inputs of always-powered parts, LED / diode
  orientation.
- PCB: DRC with parity and refill, layer exports, 3D render. Check zone islands (a pad on an isolated pour fragment:
  `unconnected_items`, `starved_thermal`), unconnected pads, footprints only on one side of the parity, and the
  mechanical coordinates (holes, connectors) against the enclosure model.
- Triage: `lib_symbol_mismatch`, `lib_footprint_mismatch`, `footprint_symbol_field_mismatch` and stale embedded symbols
  are library noise: count them, don't list them.
- Findings: `**P1 — critical — <area> — <claim>**` (critical / major / minor), each with *Evidence* (coordinates, net,
  report line, firmware file:line), *Why it matters*, *Fix*, *Effort* (S / M / L). Open with a summary: tools and
  versions, board facts, violation counts before triage, verdict (ready to order or not, and why).
