---
name: hw-doc
description: Create or update a builder-facing hardware document of a maker repository (wiring / assembly guide, electrician-style multi-wire diagram, wire length table, board plans) from the project's own generators, without a hardware change. Owns the plugin's document rules (patterns.md, multiwire.md, wire numbering). Use for /hw-doc, /hardware-rbd-extension:hw-doc, "multi-wire diagram", "schéma multifilaire", "wire length table", "regenerate the harness guide", "add a board plan".
argument-hint: "<document: guide | multiwire | lengths | board <name> | …>"
---

# Builder documents

The document to create or update is: **$ARGUMENTS**
If it is empty, ask the user which document before doing anything else.

Use this skill to make or refresh a document without a hardware change. When the hardware changes too, run
`/hardware-rbd-extension:hw-change`: it follows the same references when it regenerates a document.

References next to this file (`${CLAUDE_PLUGIN_ROOT}/skills/hw-doc/`; if the variable is not expanded, this file's
directory):
- `patterns.md`: project layout, generators, regenerate and check, board plans, harness guide, **wire numbers**;
- `multiwire.md`: the multi-wire diagram rules and the readability checks its generator asserts.

**The project's `CLAUDE.md` wins** over every default here.

## 1. Preflight

Same as hw-change step 0 (`${CLAUDE_PLUGIN_ROOT}/skills/hw-change/SKILL.md`): git state, hooks and exact commit
prefixes, tools present. If the project uses rbd (`.rbd/config.yml`), a new document type or a new generator check
needs a validated project requirement first: run that workflow, then come back.

## 2. Pick the document

Read the reference for it. Size it to the project (`patterns.md`, *Layout of a project*): a dozen wires need one
markdown table, not a guide and a diagram.

## 3. Generator

The plugin ships no generator. Use the project's own generator and its wire data. If the project has none, copy and
adapt one from a repository that has it (the project `CLAUDE.md` may name it): strip its data, keep the machinery
and the checks. The generator:
- keeps the wire numbers in its data and fails on a duplicate number or a wire without one (`patterns.md`);
- for a multi-wire diagram, asserts the readability rules of `multiwire.md` and refuses to output otherwise.

## 4. Regenerate and check

Regenerate every document that reads the changed data (one numbering source: the diagram, the guide and the length
table move together). Check as `patterns.md` says: no blank page, A4, render each page and look at it.

## 5. Review and commit

Dispatch a fresh `doc-reviewer` with the documents in scope and both checklists, as hw-review does. Fix the findings
at their source, then dispatch a new reviewer; after 3 rounds with findings left, show the table and ask the user.
Commit the generator and the generated documents with the accepted prefixes, never with `--no-verify`.
