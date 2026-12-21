# Hardware documentation checklist (generic)

Applied by the `doc-reviewer` agent on every review, together with the project checklist (path named in the
project CLAUDE.md, default `hardware/review-checklist.md`). The project checklist names the sources of truth, the
documents in scope, its own checks and its accepted exceptions; where it contradicts this file, it wins.
Each check: what to compare, and where the truth lives.

## Sources of truth (defaults, when the project checklist names none)

- Nets and parts: the KiCad schematic (or the generator that writes it), never a doc.
- Wires, ends, lengths, build steps: the wiring guide's generator or its source table.
- Mechanical positions (holes, connectors, cut-outs): the OpenSCAD model.
- Conventions: the project `CLAUDE.md` (*Hardware conventions*, colour code).
- Values and limits: requirements if the project has them; measured values: the measurements doc.

## Checks

### Agreement with the sources
- Every wire of the source appears in the wiring guide with the same identifier, colour, rings, both ends and length.
- Every net named in a doc exists in the schematic under the same name; no doc names a net the schematic lacks.
- Module, board and connector names are the same in the guide, the diagrams, the design notes and the BOM.
- A value quoted in a doc (voltage, resistor, current, length) matches its source, or the doc links to it instead of
  copying it. Wire lengths and totals quoted in prose (notes, bench sheets, BOM, shopping list) drift most: check them.
- A generated doc that disagrees with its generator is stale: the fix is "regenerate", not "edit".
- BOM and shopping list cover every part of the schematic and the guide (quantity, value, package, connector type).

### Wiring conventions (as stated in the project CLAUDE.md)
- Each wire end is typed soldered / Dupont / JST-XH (F / M for connectors) and each wire has a length.
- Power pairs and signal colours follow the project table; blue never on a signal.
- Buses sharing colours carry their ring count at both ends.
- Resistors sit on the board or harness side, never at the LED or module.

### Builder usability (a beginner follows it)
- Each build step states its first action, the tools and parts it needs, and ends with its test (or a link to it).
- Steps follow the bring-up order; no step uses a wire or board not built yet.
- Every build step number cited in a bench sheet or in the bring-up order exists in the assembly or wiring guide and
  still names the step meant: renumbering the guide breaks them silently.
- One test chronology: one document owns the test order, procedures are written once and linked.
- Every abbreviation and part code (P1, J1, w12…) is defined at first use or in a legend.
- Wire numbers (`skills/hw-doc/patterns.md`, *Wire numbers*): one number per wire, the same in every document, no
  duplicate, no wire without one; a removed wire's number is never reused (compare with the previous version of the
  generator's data: a wire that kept its ends but changed number is a finding).
- Every link and cross-reference resolves (file exists, anchor exists).
- Safety notes (polarity, cell handling, fuse, mains, hot plug) stand before the step that needs them.

### Diagrams and print output
- PDFs: no blank page, the expected paper size, text extractable (`pdftotext -layout`).
- Rendered pages (`pdftoppm -r 100`): labels readable at print size, no overlap, every symbol in the legend, wire
  colours tell apart in print.
- An HTML page and its PDF tell the same thing (same step count, same wire count).
- Images carry no EXIF/GPS: `python3 -I ${CLAUDE_PLUGIN_ROOT}/scripts/strip_exif.py --check <paths>`.

### Multi-wire diagram (`skills/hw-doc/multiwire.md`)
- Every wire drawn black, a ring of its colour at each end, its number next to it; GND and supplies wire by wire.
- Every end symbol matches the end type of the guide (JST / Dupont, male / female, soldered) and is in the legend.
- Every cross-reference `n → f.c` lands on wire `n` at folio `f`, frame column `c`; no length on the drawing.
- Readability: no two wires on one vertical or end to end on one track, no wire under a cross-reference label, block
  names inside their block.

### Language
- The project's doc language everywhere, generated drawings included (titles, labels, abbreviations); one decimal
  separator throughout; units with a space (`3.3 V`, `26 AWG`).
