# hw-doc: builder documents skill (design)

Date: 2026-12-21. Plugin: `hardware-rbd-extension`. Status: approved.

## Intent

A new builder document, the electrician-style multi-wire diagram, was tried in a maker project (SPIT) and its rules
validated by the user. The rules belong in the plugin so every project draws it the same way, and the plugin's
document rules, today buried in `hw-change`, get a skill of their own that `hw-change` and `hw-review` both use.

## Goals

- A `hw-doc` skill: create or update a builder document (wiring guide, multi-wire diagram, length table, board
  plans) without a hardware change, from the project's own generators.
- The multi-wire diagram rules, stated as checks a generator can assert and `doc-reviewer` can verify.
- One wire numbering rule across every document.

## Non-goals

- No generator in the plugin: it stays in the project (SPIT, branch `hw-multiwire`). A neutral wire data format and
  a shipped generator are later work, after more than one project uses the diagram.
- No project-specific content (SPIT names, folios) in the plugin.

## Approaches

- **A. Rules only (picked).** `hw-doc` ships references (`multiwire.md`, `patterns.md` moved from `hw-change`);
  generators are copied and adapted from a project that has them, as `patterns.md` already says. Small, usable now.
- **B. Rules + generic generator** in `scripts/` (standard library, neutral data format, rule 8 checks built in).
  Reusable, but a real project, and it would freeze a data format after one trial.

The user picked A.

## Design

- `skills/hw-doc/SKILL.md`: when to use, which document fits which project size, regenerate and check, references.
- `skills/hw-doc/multiwire.md`: rules 1-9 of the multi-wire diagram (below) and the numbering rule.
- `skills/hw-change/patterns.md` moves to `skills/hw-doc/patterns.md`; its "`W1…` in build order" line becomes the
  numbering rule. `hw-change` points to `hw-doc` for documents.
- `doc-reviewer` and `skills/hw-review/checklist.md` check the multi-wire rules and the numbering.
- Requirements `FUNC-DOC-001..003`, contracts in `tests/test_contracts.sh`, plugin 0.2.0.

### Wire numbering (validated)

- A number identifies a wire, it is not a rank. It is given when the wire is created: in build order when there is
  a preferred one, otherwise in multi-wire diagram order. The assembly guide then cites numbers in its own order.
- Frozen once given: a removed wire's number is never reused, a new wire takes the next free number. Gaps are
  therefore allowed (validated: "missing number" means a wire without a number, not a gap).
- Written `w1`, `w12` in the docs (guide, tables); bare numbers on the diagram.
- A generator fails on a duplicate number or a wire without one.

### Multi-wire diagram rules (validated on trials)

1. One number per wire from one connection point to the next (through a connector pair: two numbers). A wire that
   changes folio keeps its number.
2. One numbering source for diagram, assembly guide and length table.
3. Wires drawn black; a small ring of the wire's colour at each end, next to the number.
4. GND and every supply drawn wire by wire, no common bars.
5. End symbols: filled disc JST male, circle JST female, filled square Dupont male, hollow square Dupont female,
   filled triangle soldered.
6. One physical zone per A4 landscape folio; frame split in 10 numbered columns; cross-reference `n → f.c` at the
   frame edge (wire n continues on folio f, column c).
7. Wire lengths in a separate table on its own folio.
8. Readability, asserted by the generator: never two wires on one vertical or end to end on one track; both block
   rows share one interleaved grid, neighbouring verticals ≥ 2.5 mm apart on A4; no wire under a cross-reference
   label; a block is at least as wide as its name.
9. A connector pair is two adjacent blocks (male / female) on the folio where it sits: a disconnection point, not a
   folio boundary.

## Left to the builder

Wording, order of sections in `SKILL.md`, exact contract regexes.
