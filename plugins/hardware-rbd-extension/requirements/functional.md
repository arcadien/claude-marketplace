# Functional Requirements

---

### FUNC-CHG-001

**Title:** Hardware change workflow skill  
**Status:** validated  
**Dependencies:** none  
**Description:** `/hardware-rbd-extension:hw-change <description>` drives a hardware change in a maker repository end to end: preflight, repo conventions, source changes, regenerated outputs and docs, review loop, commits, report. With an empty description it asks for one before doing anything else.

### FUNC-CHG-002

**Title:** Preflight before any hardware change  
**Status:** validated  
**Dependencies:** [FUNC-CHG-001](functional.md#func-chg-001)  
**Description:** Before changing anything, hw-change checks the git state (on unrelated dirty work, stops and offers to work in a separate git worktree), reads the git hooks and notes the exact commit prefixes they accept, locates the hardware sources and generators, lists the tools present (`openscad`, `kicad-cli`, poppler, Ghostscript, Firefox) and names the outputs a missing tool leaves un-regenerated. Flashing firmware or power-cycling a device needs the user's confirmation.

### FUNC-CHG-003

**Title:** Repo hardware conventions in CLAUDE.md  
**Status:** validated  
**Dependencies:** [FUNC-CHG-001](functional.md#func-chg-001)  
**Description:** When the project's `CLAUDE.md` has no hardware conventions, hw-change proposes the plugin defaults (wire colours, wire end types and lengths, resistor placement at the board end, image metadata stripping, commit prefixes), merged into the existing file after the user agrees. The project's file always wins over the plugin defaults.

### FUNC-CHG-004

**Title:** Sources before generated outputs, via subagents  
**Status:** validated  
**Dependencies:** [FUNC-CHG-001](functional.md#func-chg-001)  
**Description:** hw-change updates the sources (OpenSCAD models, KiCad schematic or PCB, or their generators) in a first subagent that returns a change manifest; only then do two subagents run in parallel: one regenerates every render and the wiring PDF, the other updates README, HTML pages, BOM and shopping list. Each subagent edits only the files it owns and never commits.

### FUNC-CHG-005

**Title:** Bounded review loop and granular commits  
**Status:** validated  
**Dependencies:** [FUNC-CHG-004](functional.md#func-chg-004), [FUNC-REV-002](functional.md#func-rev-002)  
**Description:** After the outputs and docs, hw-change dispatches a fresh `doc-reviewer` with the change manifest; errors and warnings go back to the subagent owning the file, then a new reviewer runs. After 3 rounds with findings left, it shows the remaining table and asks the user. It then commits one commit per area (sources, generated, docs, BOM) with the accepted prefixes, never with `--no-verify`, and pushes only if the project says so or the user agrees.

### FUNC-PRT-001

**Title:** 3D printing rules reference

**Status:** validated

**Dependencies:** [FUNC-CHG-001](functional.md#func-chg-001)

**Description:** The plugin ships `printing.md`, next to `kicad.md`, read by hw-change whenever a printed part changes. It gives rules, with default limits, for: print orientation (rotate, never mirror, and compare the part with the assembly), bed size and overhangs, minimum feature size on each axis, walls, text on the bed face and on vertical faces, clearances, and splitting parts so that boards are soldered before they go in. A limit not backed by enough prints is marked `to calibrate`. The limits of the project win over these defaults.

### FUNC-PRT-002

**Title:** Printability check before committing a printed part

**Status:** validated

**Dependencies:** [FUNC-PRT-001](functional.md#func-prt-001), [FUNC-CHG-005](functional.md#func-chg-005)

**Description:** When a change touches a printed part, the subagent editing the sources checks it against `printing.md` and reports each rule as met, not met or not checked. Limits the model can compute become assertions in the model. Before any commit of the part, hw-change asks the user to slice it and look at the first layer, supports, bridges and dropped thin features, and waits for the answer. Neither the subagent nor `doc-reviewer` declares a part printable, or free of supports, from the model source alone.

### FUNC-PRT-003

**Title:** Slicer projects are the user's sources

**Status:** validated

**Dependencies:** [FUNC-CHG-004](functional.md#func-chg-004)

**Description:** hw-change treats a slicer project file as arranged by the user: plates, positions and settings are never regenerated or rearranged. Only the meshes inside it are refreshed, with the project's own tool when there is one; otherwise hw-change tells the user which parts to reload. Before rewriting the file, it asks the user to close it in the slicer, and afterwards to reopen it, since an open session would save the old meshes over the new ones.

### FUNC-PRT-004

**Title:** Print and bench feedback recorded after a change

**Status:** validated

**Dependencies:** [FUNC-CHG-001](functional.md#func-chg-001), [FUNC-RBD-001](functional.md#func-rbd-001)

**Description:** When the user reports the result of a print or a bench test, hw-change records measured values in the project's measurements document, with the date, the filament and the print settings, and what was observed in its feedback log (default `docs/feedback.md`), with the change it led to. Requirements and models keep only the current rule or value. If the result contradicts a requirement, the requirement is amended through the rbd workflow before the model changes.

### FUNC-REV-001

**Title:** Read-only hardware documentation review skill (hw-review)  
**Status:** validated  
**Dependencies:** none  
**Description:** `/hardware-rbd-extension:hw-review [all | <docs>]` reviews the builder-facing hardware docs (wiring guide, harness PDF, diagrams, design notes, BOM, bring-up and bench sheets) against their sources and the repo conventions. It never edits docs, generators or requirements; fixes go through the project's change workflow afterwards.

### FUNC-REV-002

**Title:** doc-reviewer agent and findings format  
**Status:** validated  
**Dependencies:** [FUNC-REV-001](functional.md#func-rev-001)  
**Description:** The `doc-reviewer` agent is read-only. It applies every check of the plugin's generic checklist and of the project checklist (the project one wins on conflicts; accepted exceptions are never reported), points each defect to its source (a generator or markdown file, never a generated file), names the checks it could not run, and returns a findings table ending with `FINDINGS: <n> (errors <e>, warnings <w>, nits <k>)`.

### FUNC-REV-003

**Title:** Findings walked with the user, project checklist grown  
**Status:** validated  
**Dependencies:** [FUNC-REV-001](functional.md#func-rev-001)  
**Description:** After a review the skill walks each finding with the user: fix (later, through the change workflow), accepted (added to the project checklist's accepted exceptions with what, where, why and date), or false positive (the check is sharpened in the project checklist). It offers to create the project checklist (default `hardware/review-checklist.md`) from a template when none exists.

### FUNC-REV-004

**Title:** Bench sheets cite existing build steps

**Status:** validated

**Dependencies:** [FUNC-REV-002](functional.md#func-rev-002)

**Description:** The generic review checklist checks that every build step number cited in a bench sheet or in the bring-up order exists in the assembly or wiring guide and still names the step meant.

### FUNC-SCR-001

**Title:** Lossless image metadata stripping  
**Status:** validated  
**Dependencies:** none  
**Description:** `scripts/strip_exif.py [--check] [paths]` removes EXIF, XMP and text metadata from JPEG (APP1-APP15, COM) and PNG (eXIf, tEXt, zTXt, iTXt, tIME) without re-encoding the image, walks directories (skipping `.git`), and with `--check` lists the images still carrying metadata and exits 1. A file it cannot parse is reported and left untouched.

### FUNC-SCR-002

**Title:** HTML page to A4 PDF  
**Status:** validated  
**Dependencies:** none  
**Description:** `scripts/html2pdf.py page.html page.pdf [--portrait]` prints an HTML page to an A4 PDF with headless Firefox (landscape by default).

### FUNC-SCR-003

**Title:** KiCad S-expression read and write  
**Status:** validated  
**Dependencies:** none  
**Description:** `scripts/sexp.py` parses a KiCad S-expression file into nested lists and dumps it back so that parsing the dump gives the same tree, with helpers to find child nodes and property values (`kid`, `kids`, `prop`, `prop_val`).

### FUNC-RBD-001

**Title:** Companion of the rbd workflow  
**Status:** validated  
**Dependencies:** [FUNC-CHG-002](functional.md#func-chg-002)  
**Description:** When the project uses rbd (`.rbd/config.yml` present), hw-change requires a validated requirement before changing hardware, uses the commit prefixes of `.rbd/config.yml` (`extra_commit_prefixes`, e.g. `hw`) instead of guessing them from the hooks, and creates or updates the bench test sheet `tests/bench/<ID>.md` of each requirement that can only be verified on the bench. Without rbd, the plugin works on its own.

### FUNC-DOC-001

**Title:** Builder documents skill (hw-doc)

**Status:** validated

**Dependencies:** [FUNC-CHG-004](functional.md#func-chg-004), [FUNC-REV-002](functional.md#func-rev-002)

**Description:** `/hardware-rbd-extension:hw-doc <document>` creates or updates a builder document (wiring guide, multi-wire diagram, wire length table, board plans) from the project's own generators, without a hardware change. It owns the document references (`patterns.md`, `multiwire.md`); hw-change follows them when a change regenerates a document, and `doc-reviewer` checks documents against them. The plugin ships no generator: one is copied and adapted from a project that has it.

### FUNC-DOC-002

**Title:** Multi-wire diagram rules

**Status:** validated

**Dependencies:** [FUNC-DOC-001](functional.md#func-doc-001), [FUNC-DOC-003](functional.md#func-doc-003)

**Description:** `multiwire.md` states the rules of the electrician-style multi-wire diagram: one number per wire from one connection point to the next, kept across folios; wires drawn black with a ring of the wire's colour at each end; GND and every supply drawn wire by wire, no common bars; end symbols (filled disc JST male, circle JST female, filled square Dupont male, hollow square Dupont female, filled triangle soldered); one physical zone per A4 landscape folio, frame split in 10 numbered columns, cross-references `n → f.c` at the frame edge; wire lengths in a separate table on its own folio; a connector pair drawn as two adjacent male / female blocks on the folio where it sits, including a half that is a module's own header (no harness wire), with its pins in the mating order and the module named in the folio key. Readability rules are asserted by the generator, which refuses to output otherwise: never two wires on one vertical or end to end on one track, neighbouring verticals at least 2.5 mm apart on A4, no wire under a cross-reference label, a block at least as wide as its name, every connector with both halves adjacent in one row. The reviewer checks connector halves against the connector list, not only against the wires.

### FUNC-DOC-003

**Title:** Frozen wire numbers

**Status:** validated

**Dependencies:** [FUNC-DOC-001](functional.md#func-doc-001)

**Description:** A wire number identifies a wire and is shared by every document (multi-wire diagram, assembly guide, length table). It is given when the wire is created, in build order when there is a preferred one, otherwise in diagram order; the assembly guide then cites numbers in its own order. Once given, a number never changes: a removed wire's number is never reused and a new wire takes the next free number, so gaps are allowed. Numbers are written `w1`, `w12` in the docs and bare on the diagram. A generator fails on a duplicate number or a wire without one.

### FUNC-DOC-004

**Title:** Joint of several wires on one point

**Status:** validated

**Dependencies:** [FUNC-DOC-002](functional.md#func-doc-002), [FUNC-DOC-003](functional.md#func-doc-003)

**Description:** `patterns.md` states how several wire ends on one point are joined, chosen by the type of end point: on a module pad (small, can lift off when reheated) the wires are spliced into one conductor 1 cm before the pad; in a hole of a hand-wired board they are soldered together in the hole; in a crimp contact they are crimped together. The generator derives the guide instruction, the table notes and the diagram's splice mark from the wire list; no list of junctions is kept by hand. `multiwire.md` marks a splice with a `· splice` tag on the pad's terminal, in the legend. The reviewer lists every point with more than one wire end and checks that the guide gives one consistent joint instruction for each (step text and table notes agree).
