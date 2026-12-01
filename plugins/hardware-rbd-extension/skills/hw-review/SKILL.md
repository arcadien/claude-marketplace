---
name: hw-review
description: Review the builder-facing hardware documentation of a maker repository (wiring guide, harness PDF, wiring diagrams, design notes, BOM, shopping list, bring-up and bench sheets) against its sources (schematic, generators, model) and the repo conventions. Read-only; dispatches the doc-reviewer agent and walks the findings with the user. Use for /hw-review, /hardware-rbd-extension:hw-review, "review the wiring doc", "check the harness guide", "review the hardware docs".
argument-hint: "[all | <doc path> … ]  (default: all)"
---

# Hardware documentation review

Scope: **$ARGUMENTS** (empty means `all`).

This skill is **read-only**: it never edits docs, generators or requirements. Fixes go through the project's normal
change workflow afterwards (`/hardware-rbd-extension:hw-change`, RBD if the project uses it), with the user.

Checklists:
- generic: `checklist.md` next to this file (`${CLAUDE_PLUGIN_ROOT}/skills/hw-review/checklist.md`);
- project: the path named in the project CLAUDE.md, default `hardware/review-checklist.md`. If there is none, offer
  to create it from the template at the end of this file before the review, filled from what the repo holds.

## 1. Dispatch

Launch the `doc-reviewer` agent of this plugin with:
- the scope above;
- the paths of both checklists (the agent applies every check of both and every accepted exception);
- a scratch directory for page renders (the session scratchpad).

Only one agent: a review needs the whole picture (one wire is in the board plan, the guide, the diagram and the BOM).

## 2. Report

Show the agent's table as is, then a two-line summary in the user's language: number of findings per severity, and
the source most findings point to. The fix location is the **source** (a generator, the schematic, a markdown doc),
never a generated file.

## 3. Process findings with the user

For each finding, in order: explain it in one or two sentences, then let the user choose:
- **Fix**: done later, through the project's change workflow. Do not start it without the user's go.
- **Accepted**: the deviation is intentional. Add it to *Accepted exceptions* of the project checklist (what, where,
  why, date), so the next review does not report it again.
- **False positive**: the check is wrong or too broad. Sharpen it: in the project checklist if it is a project
  check, otherwise there too as an override, and tell the user the generic check may need the same fix upstream.

## 4. Grow the project checklist

The project checklist is the memory of this skill. After a review, add to it:
- a check for any defect the user found that the agent missed;
- the sharpened wording of a check that gave a false positive;
- the exceptions accepted in step 3.

One line per check, grouped by concern; a check names what to compare and where the truth lives. Commit it with a
docs / chore prefix the project's hooks accept.

## Project checklist template

```markdown
# Hardware documentation checklist (<project>)

Project part of the review; the generic checks come from the `hardware-rbd-extension` plugin.

## Sources of truth
- Nets: <schematic or generator>.
- Wires, ends, lengths, build steps: <generator or table>.
- Conventions: `CLAUDE.md` (*Hardware conventions*).
- Values: <requirements, measurements>.

## Documents in scope
<list of docs>

## Project checks
<one line per check specific to this project>

## Accepted exceptions
Format: `- <file / item>: <deviation> — <why it is intended> (<date>)`.
```
