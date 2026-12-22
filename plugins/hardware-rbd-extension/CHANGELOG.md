# Changelog

## [0.3.0] - 2026-12-22

### Features

- feat(hw-doc): add FUNC-DOC-004, joint of several wires on one point
- feat(hw-doc): join several wires on one point by end point type, mark splices, review joints

### Tests

- test(hw-doc): contract for FUNC-DOC-004, joint chosen by end point type

## [0.2.1] - 2026-12-22

### Fixes

- fix(hw-doc): draw module-header connector halves and check both halves
- fix(sexp): decode \n escapes so multi-line KiCad text survives a round trip
- fix(html2pdf): fail the handshake when Firefox closes the socket instead of spinning
- fix(strip_exif): report a truncated JPEG and go on instead of aborting the run
- fix(strip_exif): skip JPEG fill bytes so metadata after them is still stripped
- fix(strip_exif): write through a temp file so a failed write keeps the original image

### Tests

- test(hw-doc): state the module-header connector rule in FUNC-DOC-002 and its contract

## [0.2.0] - 2026-12-22

Builder documents get their own skill, `hw-doc`, with the multi-wire diagram tried in SPIT; 3D-printed parts get
their rules and a slicer check by the user.

### Features

- feat(FUNC-DOC-001..003): `/hardware-rbd-extension:hw-doc` skill, multi-wire diagram rules (`multiwire.md`), frozen
  wire numbers (`w12` in docs, bare on the diagram, never reused); `patterns.md` moves from hw-change to hw-doc
- feat(FUNC-PRT-001..004,FUNC-REV-004,FUNC-CHG-002): printing rules (`printing.md`), slicer check before committing
  a printed part, slicer projects left as arranged, print and bench feedback recorded, bench sheets cite existing
  build steps, worktree offered on unrelated dirty work

### Fixes

- fix(FUNC-DOC-002): `multiwire.md` is the only source of the diagram rules (the review checklist links to it)

### Tests

- test(FUNC-DOC-001..003): contracts of hw-doc, the multi-wire rules and frozen wire numbers
- test(FUNC-PRT-001..004,FUNC-REV-004,FUNC-CHG-002): contracts of the printing rules and the workflow steps
- test(FUNC-PRT-002): the slicer check is asked again when the part changes after it

### Documentation

- docs: patterns, hashed generated files under `core.autocrlf`

## 0.1.0

- `/hardware-rbd-extension:hw-change`: end-to-end hardware change workflow (preflight, CLAUDE.md conventions, sources → generated
  outputs + docs subagents, review loop, granular commits).
- `/hardware-rbd-extension:hw-review` and the `doc-reviewer` agent: read-only review against a generic checklist and the
  project's own checklist (default `hardware/review-checklist.md`).
- References: `kicad.md` (headless KiCad, pcbnew, generated schematics, schematic / PCB reviews), `patterns.md`
  (generated docs, board plans, wiring guides, check stages).
- Scripts: `strip_exif.py` (lossless, standard library), `html2pdf.py` (headless Firefox), `sexp.py` (KiCad
  S-expressions).
- rbd projects: commit prefixes from `extra_commit_prefixes` in `.rbd/config.yml`, a bench sheet
  `tests/bench/<ID>.md` per bench-only requirement.
