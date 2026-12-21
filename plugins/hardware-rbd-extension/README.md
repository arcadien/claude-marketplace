# hardware-rbd-extension

A Claude Code plugin for maker repositories that keep their hardware as sources: OpenSCAD models, KiCad schematics or
PCBs, wiring guides and BOMs. It drives a hardware change end to end and reviews the builder-facing docs against
their sources.

## Skills

| Skill | Use |
|---|---|
| `/hardware-rbd-extension:hw-change <description>` | Change wiring, parts, connectors, dimensions, a schematic / PCB or a printed part: preflight (hooks, tools, RBD), conventions in `CLAUDE.md`, sources then generated outputs and docs (subagents), a slicer check by you before a printed part is committed, review loop (max 3 rounds), one commit per area, print and bench feedback recorded. |
| `/hardware-rbd-extension:hw-doc <document>` | Create or update a builder document without a hardware change: wiring guide, multi-wire diagram (`multiwire.md`), wire length table, board plans. Owns the document rules (`patterns.md`) and the frozen wire numbers (`w1`, `w12`). The generator stays in the project. |
| `/hardware-rbd-extension:hw-review [all \| <docs>]` | Read-only review of the wiring guide, PDFs, diagrams, design notes, BOM and bench sheets; walks the findings with you and grows the project checklist. |

Agent: `doc-reviewer` (read-only, findings table with `FINDINGS: n`).

## Project setup

- `CLAUDE.md`, *Hardware conventions*: wire colours, wire ends (soldered / Dupont / JST-XH, lengths), resistor
  placement, commit prefixes. `/hardware-rbd-extension:hw-change` proposes defaults when they are missing; the project's file always
  wins.
- `hardware/review-checklist.md` (or the path the `CLAUDE.md` names): sources of truth, documents in scope, project
  checks, accepted exceptions. `/hardware-rbd-extension:hw-review` offers a template.

## Scripts

Under `scripts/`, standard library only:

| Script | Use |
|---|---|
| `strip_exif.py [--check] [paths]` | Strip EXIF / XMP / text metadata from JPEG and PNG, lossless; directories walked; `--check` exits 1 if any image still carries metadata. |
| `html2pdf.py page.html page.pdf [--portrait]` | Print an HTML page to an A4 PDF with headless Firefox. |
| `sexp.py` | Read / write KiCad S-expressions (`parse`, `dump`, `kid`, `kids`, `prop_val`). |

## Tools used when present

`openscad`, `kicad-cli` (KiCad 10), poppler (`pdfinfo`, `pdftoppm`, `pdftotext`), Ghostscript, Firefox. A missing
tool is reported with the outputs it leaves un-regenerated.

## Tests

`sh tests/run.sh`: self-tests of the scripts. `bash tests/test_contracts.sh`: rules the skills, the agent and the
checklists must state.
