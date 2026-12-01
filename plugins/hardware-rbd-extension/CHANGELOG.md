# Changelog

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
