---
name: hw-change
description: Drive any change that touches hardware in a maker repository (OpenSCAD models, KiCad schematic or PCB, wiring / harness, parts, enclosures) end to end - repo conventions in CLAUDE.md, model + schematic update, renders and printable wiring PDF, README / HTML / BOM / shopping list, a cross-checking review loop, then granular commits. Use when the user says /hw-change, /hardware-rbd-extension:hw-change, "hardware change", or asks to change wiring, connectors, parts, dimensions, a PCB / schematic or a printed part in a hardware repo.
argument-hint: "<description of the hardware change>"
---

# Hardware change workflow

The change to make is: **$ARGUMENTS**
If it is empty, ask the user to describe the change before doing anything else.

You orchestrate this workflow. Subagents edit files. **Only you commit and push.**

Plugin files: `${CLAUDE_PLUGIN_ROOT}` is the root of this plugin (`scripts/`, `skills/`, `agents/`). If the variable
is not expanded, it is two directories above this file. Read next to this file as needed:
- `kicad.md`: KiCad headless (CLI, pcbnew scripting, text edits of schematics, generated schematics, reviews);
- `../hw-doc/patterns.md`: generated hardware docs (project layout, board plans, wiring guides, wire numbers, check
  stages), and `../hw-doc/multiwire.md` for a multi-wire diagram (both owned by the `hw-doc` skill);
- `printing.md`: rules and default limits for 3D-printed parts, whenever a printed part changes.

**The project's `CLAUDE.md` wins** over every default in this plugin: colour code, connector types, wire gauges,
doc language, commit prefixes, where the review checklist lives.

## 0. Preflight (you, sequential)

1. `git status` and `git log --oneline -10`. If the tree is dirty with unrelated work, stop and offer to work in a
   separate git worktree. If on the default branch and the project works on branches, create one first.
2. Read the git hooks (`.git/hooks/`, `core.hooksPath`, a `make hook` target, and Claude Code hooks of other plugins,
   such as an RBD pre-push check) and note the **exact** commit prefixes they accept. Use only those prefixes. If the
   project uses requirement-based development (`.rbd/config.yml` present), a hardware change needs a validated
   requirement first: stop and run that workflow before step 2. Take the extra prefixes from the
   `extra_commit_prefixes: [hw, ...]` key of `.rbd/config.yml` rather than guessing them from the hook code, and list
   each bench-only requirement the change touches: its sheet `tests/bench/<ID>.md` is created or updated in step 2.
   Without `.rbd/config.yml`, skip all of this.
3. Locate the sources: `*.scad`, `*.kicad_sch` / `*.kicad_pcb` / `*.kicad_pro`, schematic or board generators, render
   outputs, wiring guide and its generator, `README*`, `*.html`, BOM / shopping list (`bom*`, `shopping*`, `*.csv`),
   the review checklist (step 3). Note any build script, `Makefile` or check script and use it rather than ad-hoc
   commands.
4. Check tools: `openscad`, `kicad-cli`, `pdfinfo`, `pdftoppm`, `pdftotext` (poppler), Ghostscript if the check
   script uses it. If a tool that a later step needs is missing, tell the user now and say which output can't be
   regenerated. Don't pretend that output was updated.
5. Hardware safety: flashing firmware, power-cycling a device, or touching USB / network on a live host needs the
   user's confirmation first. Warn and wait.

## 1. Repo conventions: CLAUDE.md (you)

If the repo's `CLAUDE.md` lacks hardware conventions, propose the defaults below, adapted to what the repo already
does. Merge into the existing file; never overwrite it. If the repo already uses a colour or connector differently,
flag it to the user rather than silently adopting either. Commit it on its own (docs prefix) after the user agrees,
before the change work starts.

```markdown
## Hardware conventions

### Wire colours
Power goes in pairs (thick wire):
| Pair (+ / −)  | Use |
|---------------|-----|
| red / black   | battery and 5 V / 12 V rails: B+/B−, VBAT, switched battery rail, VUSB |
| white / blue  | regulated or stepped voltages: 3V3, buck / boost outputs (never yellow) |
| grey          | speaker |

Signals (thin wire), by role:
| Colour | Use |
|--------|-----|
| yellow | clocks: SCK, BCLK, SCL, SD_CLK |
| green  | data: MOSI, DIN, SDA, SD_D0 |
| purple | select / frame: CS, LRC/WS, SD_CMD |
| red    | status: DC, interrupts, PIR out |
| orange | reset, detect (RST, USB_DET) |
| brown  | enables / analog: BL_EN, VBAT/2, *_SD, *_EN |

**Blue is reserved for power** (regulated GND) and never carries a signal. When several buses share colours, tell
them apart with 1 / 2 / 3 heat-shrink rings at each end (list which bus gets which count).

### Wire ends
Label every wire end as **soldered**, **Dupont** or **JST-XH** (with F/M contact), on both ends, and give each
wire's length, in every doc and diagram.

### Resistors
Current-limiting and pull resistors sit **at the board end**, never at the LED or the sensor.

### Images
Strip EXIF/GPS from every image before committing: the `strip_exif.py` script of the `hardware-rbd-extension` plugin
(`--check` to verify).

### Commits
Use only the prefixes the hooks accept: <list them here>. Granular commits, one per area.
```

## 2. Implement the change (subagents)

Phase A must finish before B and C start: renders, the wiring PDF and the docs are all derived from the model and
schematic. Running them at the same time would produce stale outputs.

Give each subagent: the change description, the CLAUDE.md conventions, **the exact list of files it owns** (it may
not edit others), and this instruction: "Do not commit. Report the files you changed and any assumption you made."

**A. Sources** (one subagent)
- Update the OpenSCAD model(s) and the KiCad schematic / PCB (or their generators) for the change.
- Keep part names, connector types, wire colours and dimensions consistent between SCAD and KiCad, and follow the
  resistor-placement rule. A PCB follows its schematic, never the reverse.
- Make sure every SCAD file still renders with no WARNING (`openscad -o out.stl <file>`, or `--export-format png`
  for 2D) and that the KiCad ERC (and DRC with schematic parity, for a PCB) passes: see `kicad.md`.
- Printed parts: apply `printing.md`, turn the limits the model can compute into assertions, and report each rule as
  met, not met or not checked.
- Output a short **change manifest**: parts added, removed or renamed, connectors, wires (colour, from → to, end
  types, length), and dimensions changed.

**Printed parts** (you, after A, before B and C). Skip it when no printed part changed.

1. A slicer project (`*.3mf`) is arranged by the user: never regenerate or rearrange its plates, positions or
   settings. To refresh its meshes, ask the user to close it in the slicer, run the project's own tool, then ask them
   to reopen it: an open session would save the old meshes over the new ones. Without such a tool, export the meshes
   and list the parts to reload.
2. Before committing a printed part, ask the user to slice it and look at the first layer, supports, bridges and
   dropped thin features. Wait for the answer. A problem goes back to A. Ask again if
   the part changes after this check, for example in the review loop.

**B. Generated outputs** and **C. Docs** run **in parallel** (two subagents in one message). Pass both the A
manifest.

B:
- Regenerate **all** renders, not only the ones that look affected, plus the printable wiring guide PDF with wire
  lengths, using the repo's build scripts (`../hw-doc/patterns.md` if the repo has none yet).
- Check the PDF: `pdfinfo` for the page count and size (A4 unless the project says otherwise). Rasterize each page
  with `pdftoppm -r 50 -png` and look at it.
  - Remove blank or near-blank pages by fixing their cause in the generator; don't just delete them from the output.
  - Labels must be readable at print size (≥ 7 pt effective). Split or rescale diagrams that are too dense.
- Every wire in the PDF shows its number, colour and both end types, and its length in the guide or the length
  table (never on a multi-wire diagram). A wire keeps its number: `../hw-doc/patterns.md`, *Wire numbers*.
- Strip metadata from every new or changed image: `python3 -I ${CLAUDE_PLUGIN_ROOT}/scripts/strip_exif.py <paths>`.

C:
- Update the README, HTML pages, BOM and shopping list.
- Shopping list: add or remove parts with quantity, connector type and spec. Keep the existing format and links.
- Wiring tables use the conventions: colour, from → to, end types, resistor at the board.
- Don't touch generated files; those belong to B. Reference the renders by their existing paths.

## 3. Review loop (subagent)

Once B and C finish, dispatch a **fresh** `doc-reviewer` agent of this plugin (read-only) with:
- scope: the files A, B and C touched, plus the docs that quote what changed;
- the checklists: `${CLAUDE_PLUGIN_ROOT}/skills/hw-review/checklist.md` (generic) and the project checklist (path
  named in the project CLAUDE.md, default `hardware/review-checklist.md`; none is fine);
- the A manifest, as the expected change;
- a scratch directory for page renders.

If `FINDINGS > 0` for errors or warnings, send each one to the subagent that owns that file (A, B or C rules). If
the source itself is wrong, fix A first, then re-run B. Then dispatch a **new** reviewer.

Stop after **3 rounds** if findings remain. Show the user the remaining table and ask how to proceed; don't loop
forever. A finding the user calls intentional goes into *Accepted exceptions* of the project checklist (create it
if needed), so later reviews accept it.

## 4. Commit (you)

Only when the reviewer reports no error or warning (or the user accepts the remainder):

1. Review `git diff --stat`. No stray files, no build caches, no images with metadata
   (`strip_exif.py --check` on the changed images).
2. One commit per area, each with an allowed prefix:
   - sources: `*.scad`, `*.kicad_*`, generators
   - generated: renders and the wiring PDF (with their source if the hooks require it)
   - docs: README and HTML
   - bench sheets: `tests/bench/<ID>.md` (rbd projects), with the requirement ID in the message
   - BOM: the shopping list
   Skip the empty ones. The messages say *what changed in the hardware*, not "update files".
3. Push after each commit if the project CLAUDE.md says so; otherwise ask once before the first push.
4. If a hook rejects a commit, read its message and fix the cause (prefix, missing requirement, failing check). For an
   unpushed commit, `git commit --amend` is fine. Never use `--no-verify`.

## 5. Report

Keep the report short: what changed, the commits (hash and subject) and whether they are pushed, tools that were
missing and the outputs they left un-regenerated, the number of review rounds, and any exception added to the
project checklist.

## 6. Print and bench feedback

When the user reports the result of a print or a bench test:

- measured values go to the project's measurements document, with the date, the filament and the print settings;
- what was observed, and the change it led to, goes to the project's feedback log (default `docs/feedback.md`);
- requirements and models keep only the current rule or value. If the result contradicts a requirement, amend it
  through the rbd workflow before the model changes.
