# Feedback journal

Dated field and bench observations behind the requirements. Requirements state the timeless what and why; the
observations that led to them live here, newest last. A requirement may link here, but never copies a date or a
bench narrative.

## 2026-12-12 — Parallel agents swept each other's work into their commits

During an enclosure change in the printer-sidekick project with parallel rbd agents, two of them
(`requirement-analyst` and `test-builder`) used `git commit -a` and swept other agents' uncommitted work into their
commits. They undid it with a soft reset. Reported by that project's session; the commits were not inspected here.

Requirements: [TECH-COMMIT-001](../requirements/technical.md#tech-commit-001)

## 2026-12-12 — Plan-file hook ignores the paths of a commit

A test in a throwaway repository showed that the plan-file hook (`PreToolUse` entry) ignores the paths of
`git commit -- <paths>`: a `feat` commit of an unstaged plan file named by path was allowed, and a commit of one
source file was refused because another plan file was staged.

Requirements: [TECH-HOOK-003](../requirements/technical.md#tech-hook-003)

## 2026-12-12 — No documented way to add a requirement category

The printer-sidekick project needed a `MECH` category. Adding it took a `plan:` commit on `config.yml` and
`plan-files.yml` that no document described, and the review check and the metrics knew only the six fixed categories.

Requirements: [CONF-CATEGORY-001](../requirements/configuration.md#conf-category-001),
[FUNC-REVIEW-005](../requirements/functional.md#func-review-005),
[FUNC-REQ-001](../requirements/functional.md#func-req-001),
[FUNC-METRICS-001](../requirements/functional.md#func-metrics-001)
