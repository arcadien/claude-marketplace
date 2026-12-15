---
name: rbd-audit
description: Runs a read-only audit of the requirement-based development state: by default what changed since the last report, the whole repository with --full. Invoke when the user types /rbd-audit, asks to "audit the codebase", "check requirements coverage", "run rbd audit", or "is everything aligned". Dispatches two parallel agents — one for traceability (requirements vs tests and code), one for requirement coherence (overlaps, precision, dependencies). Produces a timestamped report in audits/.
---

# RBD Audit

This skill is **read-only**. It never modifies code, tests, or requirements.
It produces a Markdown report. The user processes each finding together with Claude.

## Pre-Flight Check

Before running a new audit:

1. List the reports of `/rbd-audit` in `audits/`, named `YYYY-MM-DD-audit[-N].md`, and find its own latest report:
   highest date in the filename, then highest same-day suffix (`-audit.md`, then `-audit-2.md`, `-audit-3.md`…;
   `-audit-10.md` comes after `-audit-2.md`). Reports of another kind, such as `code-quality` audits, are not
   considered here (the push gate checks them).
2. Check that the summary table and the details agree on every finding's status. A mismatched finding counts as `open`.
   If the latest report contains any finding with status `open` → **block the audit**.
   - Tell the user: "The previous audit from [date] has [N] open finding(s). Resolve them before running a new audit."
   - List the open findings from the previous report.
3. Load `audits/exclusions.yml`. Keep this in context for the merge step.
4. Record the audited commit: `git rev-parse HEAD`, the current branch, and its PR/MR if one exists (`gh pr view --json number,url`).

## Audit Scope

By default, `/rbd-audit` audits what changed since its own latest report. `/rbd-audit --full` audits the whole
repository: skip steps 1–3 below and dispatch the agents without a range.

1. Read the `Audited commit:` hash from that report. If there is no previous report or no hash, run a full
   audit instead. If `git merge-base --is-ancestor <hash> <audited>` fails, the history was rewritten since: use
   `git merge-base <audited> origin/HEAD` (else `origin/main`) as `<hash>` in step 2.
2. Compute `git log --oneline <hash>..<audited>` and `git diff <hash>..<audited> -- requirements docs <code and test directories>`,
   where `<audited>` is the commit recorded in step 4 above.
3. Pass both to the agents with the instruction `since-last`. They focus their checks on the changed requirements,
   tests, code and commits; `audits/exclusions.yml` still applies to the whole history.
4. Write the mode in the report header: `Mode: since <hash>`, `Mode: since <merge base> (merge base: <hash> was rewritten)`
   or `Mode: full`.

## Dispatch Parallel Agents

Launch both agents simultaneously using the Agent tool.
These are named Claude Code agents installed at `.claude/agents/`:

- **`audit-traceability`** (`agent file: .claude/agents/audit-traceability.md`) — checks requirements vs tests and commits
- **`audit-coherence`** (`agent file: .claude/agents/audit-coherence.md`) — checks requirements against each other

Invoke each with `subagent_type: "claude"` and use the agent file's content as the prompt,
or dispatch by agent name if your Claude Code version supports named agent dispatch.
The agents read a fixed commit, not the working tree, so a branch switch or an edit during the audit changes nothing:

1. Create a worktree at the audited commit: `git worktree add --detach "$(mktemp -d)/audit" <hash>`.
2. Give both agents its path as the audited tree, and the hash.
3. Once both agents have returned, remove it: `git worktree remove --force <path>`.

The report is written to `audits/` of the working tree, not of the audited tree.

Wait for both to complete. Collect their JSON finding arrays.
If an agent returns non-JSON output or fails, treat it as zero findings and add a warning
to the report header: "Agent `<name>` failed to return valid output."

## Merge and Deduplicate Findings

1. Combine findings from both agents into a single list. Count the raw entries.
2. Group entries that share a check and a cause into one finding listing all their requirement IDs
   (for example 40 "test commit without implementation commit" entries for pre-RBD code become one finding).
3. Move `info` entries to the Info section: they need no action, get no number and no status.
4. Assign a sequential finding number to each remaining finding (1, 2, 3…).
5. Cross-reference with `audits/exclusions.yml`: for each finding, check if an exclusion entry matches (by requirement ID(s) and issue description). If a match exists → set status to `excluded` and add the exclusion ref.
6. All remaining findings start with status `open`.

## Write the Report

Save to `audits/YYYY-MM-DD-audit.md` using today's date. If that file exists, use the next free suffix among its own
`YYYY-MM-DD-audit[-N].md` reports: `YYYY-MM-DD-audit-2.md`, then `-audit-3.md`, and so on.

```markdown
# Audit Report — YYYY-MM-DD

Audited commit: <full hash> — branch `<branch>` — PR #<n> (omit the PR when there is none)

Mode: since <hash> (or: Mode: full)

<N> raw entries merged into <M> findings.

## Summary

| # | Finding | Status |
|---|---------|--------|
| 1 | FUNC-AUTH-LOGIN-001 has no associated test | open |
| 2 | FUNC-AUTH-001 and FUNC-AUTH-002 overlap semantically | excluded |

## Findings

### Finding 1
**Type:** Traceability — test coverage
**Requirement:** FUNC-AUTH-LOGIN-001
**Issue:** No test tagged with this requirement ID was found in the test files.
**Status:** open

### Finding 2
**Type:** Coherence — semantic overlap
**Requirements:** FUNC-AUTH-001, FUNC-AUTH-002
**Issue:** Both requirements describe overlapping authentication behaviors.
**Status:** excluded
**Exclusion ref:** AUTH-OVERLAP-001

## Info (no action required)

- T1: bench check pending for release v1.2.0: tests/bench/TECH-HAL-004.md, tests/bench/TECH-HAL-005.md.
```

## Post-Audit: Process Findings With the User

Present the summary table. For each `open` finding:

1. Explain the issue in plain language.
2. Offer two options:
   - **Fix** — work on the issue together (add missing tests, clarify requirement, etc.).
     Once the fix is confirmed, run `/rbd-audit status <n> fixed`.
   - **Exclude** — add an entry to `audits/exclusions.yml` with a required justification,
     then run `/rbd-audit status <n> excluded --ref <EXCLUSION-ID>`.
3. Never modify code, tests, or requirements autonomously. Act only with explicit user direction.

All findings must reach `fixed` or `excluded` status before this audit is considered complete.

## Status Command

`/rbd-audit status <n>[,<n>…] fixed|excluded [--ref <EXCLUSION-ID>]` updates its own latest report:

1. For each listed finding, set the status in both places: its row in the summary table and its `**Status:**` line.
2. For `excluded`, `--ref` is required and its ID must exist in `audits/exclusions.yml`;
   add `**Exclusion ref:** <EXCLUSION-ID>` under the `**Status:**` line.
3. Re-read the report and check that the table and the details agree for every finding.
   List any mismatch to the user and fix it before going on.
