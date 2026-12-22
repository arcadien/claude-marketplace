# Generated hardware docs (patterns)

The hardware docs are generated from one source of truth and checked by scripts, never hand-edited in the KiCad
GUI or a drawing tool. A change touches the source, regenerates every output and passes the checks in the same
commit. KiCad specifics (CLI, pcbnew, schematic generator, reviews): `../hw-change/kicad.md`.

Scripts shipped with the plugin (`${CLAUDE_PLUGIN_ROOT}/scripts/`): `strip_exif.py`, `html2pdf.py`, `sexp.py`.

If the user has another repository that already implements these generators (the project CLAUDE.md may name it),
copy and adapt its generators rather than writing them from scratch: strip its data (parts, boards, routes), keep
the machinery and the checks.

## Layout of a project

| Path | Content |
|---|---|
| `tools/kicad_sch_gen.py` | schematic generator: parts + `nets` dicts → `hardware/kicad/<proj>.kicad_sch` |
| `hardware/kicad/lib_src/<Lib>__<Name>.kicad_sym` | stock symbols copied from the KiCad libraries, embedded in the schematic |
| `tools/boards.py` | hole-by-hole board plans → `renders/<proj>_board_*.svg`, with net checks |
| `tools/harness.py` | wiring guide (every wire, both ends, build order) → `hardware/<proj>_harness.html` + PDF |
| `hardware/design_notes.md` | placement, signals, wiring, colour code, power / ground notes |
| `hardware/bom.md`, `shopping_list.md`, `power_budget.md`, `measurements.md` | BOM, stock parts, a row per module (estimate now, measurement later), `MEASURE` values |
| `tests/bench/` | bring-up order, a bench test sheet per bench-only requirement |

A small project needs only part of this: don't build a harness guide for a dozen wires. One markdown table does:
`From | To | Net | Colour | Ends | Length`, plus a table of the parts on the wires (resistors, fuses, heat-shrink).

## Regenerate and check

- Schematic: `python3 -I -X utf8 tools/kicad_sch_gen.py` (writes, upgrades, compares the netlist, exports the
  PDF), then ERC as JSON: errors fail, warnings are listed (JSON: `sheets[].violations[]`, each with `severity`, `description`, `items[]`).
- Boards: `python3 -I tools/boards.py` checks every board, then draws it; it stops with the list of problems.
- Harness guide: `python3 -I tools/harness.py` writes the HTML, then the PDF through
  `python3 -I ${CLAUDE_PLUGIN_ROOT}/scripts/html2pdf.py page.html page.pdf [--portrait]` (headless Firefox, A4,
  standard library only).
- No blank PDF page: `gs -q -o - -sDEVICE=inkcov file.pdf`, every page must carry ink (or `pdftoppm` and look).
- Wire one stage per output in a check script (`make check`): rebuild what changed, fail on any problem, run the
  fast stages from a pre-commit hook and the slow ones (STL, renders) from pre-push.

## Board plans (assembly plans)

Each board is a dict, described hole by hole: column letter `A..` from the left of the component side, row `1..`
from the bottom. Fields: `size`, `grid`, `strips` (stripboard or pad board), `keep` (keep-out holes and why),
`parts` (`ref, kind, value, {pin: (hole, net)}, note`), `links` (solder bridges, bare buses, insulated jumpers),
`cuts` (strip cuts), `wires` (`hole, net, colour, AWG, rings, destination, [connector contacts]`). State which side
is the component side and which is the copper side.

Checks before drawing:
- every net is one connected group (strips + bridges + buses + jumpers), no group carries two nets;
- no two leads share a hole, no hole takes more than two wire ends, no lead under another part's body;
- nothing in a keep-out hole but what it allows; no thick (26 AWG) wire in an edge column;
- on pad boards, no hole of a power net next to a hole of another net (a solder blob must not short a supply);
- every part also in the schematic has its pins on the schematic's nets under the same names (an explicit `ALIAS`
  map for names that differ, e.g. `3V3` = `+3V3`), and every harness wire's net is a schematic net.

## Wire numbers

One numbering source for every document: multi-wire diagram, assembly guide, length table.

- A number identifies a wire, it is not a rank. It is given when the wire is created: in build order when there is
  a preferred one, otherwise in diagram order. The assembly guide then cites the numbers in its own order.
- Once given, a number never changes: a removed wire's number is never reused, a new wire takes the next free
  number. Gaps are allowed. Renumbering would mean re-marking wires already cut.
- Written `w1`, `w12` in the docs (guide, tables, notes); bare on the diagram.
- The generator keeps the numbers in its data (never derived from a sort) and fails on a duplicate number or a wire
  without one.

## Harness guide

Every wire has its number (above), both ends typed (soldered / Dupont / JST-XH, F / M), a colour, rings / band, and
a cut length (estimate + tolerance). Each build step has its diagram, its wire table and links to its bench test
(the test itself lives in `tests/bench/`, in the order of `bring-up.md`). Multi-wire diagram: `multiwire.md`.

## Several wires on one point

The joint depends on the type of end point:

| End point | Joint |
|---|---|
| module pad (small, can lift off when reheated) | splice the wires into one conductor 1 cm before the pad |
| hole of a hand-wired board (designed for it) | solder the wires together in the hole |
| crimp contact | crimp the wires together (more compact than a splice in a crowded tube) |

The generator derives the guide instruction, the table notes and the diagram's splice mark from the wire list:
every point with more than one wire end gets the joint of its type. Keep no list of junctions by hand.

## Rules worth adopting

- Power rails sharing the red / black pair carry a coloured heat-shrink band at both ends, on the + wire and its
  GND, one colour per rail (e.g. none for the cells B±, white for the charger output, orange for the system rail).
- Parts budget is spent: solutions use parts already in stock (`shopping_list.md`, *already in stock*). Ask before
  adding a part to buy.
- Values not yet measured are marked `MEASURE` in `measurements.md`; a branch relying on one is not merged until it
  is measured.
- Renders show connector detail on every connector and in open / exploded views.
- Windows with `core.autocrlf=true`: a check that hashes generated files can fail in a fresh worktree while `git diff`
  is empty (CRLF checkout, LF generator). `eol=lf` on these files in `.gitattributes` should avoid it (not tested).
