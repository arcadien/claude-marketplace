# Changelog

## [0.24.0] - 2026-12-15

Code-quality audit reports (`audits/YYYY-MM-DD-code-quality-audit[-N].md`) join the RBD process, a request from tinySensor.

### Features

- feat(FUNC-PUSH-001): the push gate checks the newest audit report of each kind
  (`YYYY-MM-DD-[<kind>-]audit[-N].md`), so a same-day rbd audit and code-quality audit no longer hide each other
- feat(FUNC-AUDIT-001,FUNC-AUDIT-014,FUNC-AUDIT-017,FUNC-AUDIT-020): `/rbd-audit` reads only its own
  `YYYY-MM-DD-audit[-N].md` reports for its pre-flight, since-last-audit start, numbering and status command
- feat(FUNC-AUDIT-022,TECH-AUDIT-001): T9 check: a fixed code-quality finding lists at least one commit hash reachable
  from the audited commit, and any requirement it links exists and is not draft; `formats.md` documents the report
- feat(FUNC-REQ-011): a requirement born from a code-quality finding is linked from that finding's Status line, with no
  `docs/feedback.md` entry; implementation commits may carry the trailer `Finding: audits/<report>.md#<n>`

### Tests

- test(FUNC-PUSH-001,FUNC-AUDIT-001,FUNC-AUDIT-014,FUNC-AUDIT-017,FUNC-AUDIT-020,FUNC-AUDIT-022,TECH-AUDIT-001,FUNC-REQ-011):
  newest audit report of each kind, own reports, T9 and code-quality finding links
- test(FUNC-AUDIT-022): T9 leaves open findings to the push gate, flags draft links

## [0.23.0] - 2026-12-12

Feedback from printer-sidekick (parallel agents sharing one index, a `MECH` category), see `docs/feedback.md`.

### Features

- tech(TECH-COMMIT-001): `requirement-analyst`, `test-builder` and `code-builder` commit only the files they changed,
  by path (`git commit -m … -- <paths>`), never with `-a`, `git add -A` or a commit without paths
- tech(TECH-HOOK-003): when a commit names paths after `--`, the plan-file hook checks the changed files under these
  paths instead of the index; it falls back to the index when a path holds a space or a shell variable
- conf(CONF-CATEGORY-001): README and `references/formats.md` document how a project adds a category (for example
  `MECH`), with `feat(<ID>):` and `fix(<ID>):` commits and no new prefix; both now list `PLAT`
- conf(FUNC-REQ-001,FUNC-REVIEW-005,FUNC-METRICS-001): `requirement-analyst`, `rbd-review` and `rbd-metrics` handle
  the categories of `.rbd/config.yml`

### Fixes

- fix(TECH-COMMIT-001): agents read `git diff HEAD -- <paths>`, which also shows new files

### Tests

- test(TECH-COMMIT-001): the three committing agents state the explicit-path rules
- test(TECH-HOOK-003): files named after `--`, and the fallback to the index
- test(CONF-CATEGORY-001,FUNC-REVIEW-005,FUNC-REQ-001,FUNC-METRICS-001): project categories in the documents, agents
  and skills

## [0.22.0] - 2026-12-04

Feedback from Spit (history reworked into req → test → feat, pushes refused on a draft requirement).

### Features

- feat(FUNC-AUDIT-017): rbd-audit falls back to the merge base with the default branch when the last audited commit
  was rewritten (no longer an ancestor); the header says `Mode: since <merge base> (merge base: <hash> was rewritten)`
- feat(FUNC-PUSH-002): when the pre-push hook blocks a command that commits or amends before `git push`, the message
  says the commits were checked as they were before the command and to run `git push` in its own call
- feat(FUNC-PUSH-002): a push blocked on a draft requirement tells to revalidate it with a `req(<ID>):` commit

### Tests

- test(FUNC-AUDIT-017): rbd-audit states the merge base fallback after a history rewrite
- test(FUNC-PUSH-002): a blocked command that commits before git push gets the own-call hint
- test(FUNC-PUSH-002): a push blocked on a draft requirement names the req commit that revalidates it

## [0.21.0] - 2026-12-04

Feedback from Spit (a pre-commit hook running the full suite refused red `test(ID):` commits).

### Features

- req(CONF-RED-001): an optional expected-failure marker lets red tests pass a project's commit checks
- conf(CONF-RED-001): test-builder puts `test_tagging.red_marker` (`.rbd/config.yml`, e.g.
  `@pytest.mark.xfail(strict=True, reason='{id} not implemented')`) on new tests, code-builder removes it, and only
  it, in the implementation commit; without the key, nothing changes

### Tests

- test(CONF-RED-001): formats, test-builder and code-builder state the red marker rule

## [0.20.0] - 2026-12-03

Feedback from tinySensor (requirements carrying dated bench evidence) and Windows / monorepo fixes.

### Features

- feat(FUNC-REQ-010): requirement-analyst keeps requirements timeless (no dates, no bench or field narrative, no
  former values) and moves the dated evidence to a feedback journal, `docs/feedback.md`, one dated entry per
  observation linking the requirements it supports; format in `references/formats.md`

### Fixes

- fix(TECH-HOOK-002): in a repository with several RBD projects (a marketplace of plugins), the pre-push hook checks
  each commit against the projects it changes, or all of them when it changes none, instead of the first project
  found; the plan file gate checks the plan files of every project
- fix(FUNC-LINKS-001): rbd-links writes `/` in link paths on Windows too (it wrote `..\requirements\...`, a broken
  link once rendered)

### Tests

- test(FUNC-REQ-010): requirement-analyst and formats state the no-history rule and the feedback journal
- test(TECH-HOOK-002): several RBD projects in one repository, each commit checked against the projects it changes

## [0.19.0] - 2026-11-24

Feature request from the SPIT audit of 2026-11-24 (finding 10).

### Features

- feat(FUNC-COMMIT-001,TECH-HOOK-003): plan file commit gate: a commit changing a file of `.rbd/plan-files.yml` is
  refused unless its prefix is `plan:` or accepted for that file in `accepted_prefixes:`; runs as a PreToolUse hook
  on `git commit -m`, and as a git `commit-msg` hook once installed (see the README)

### Tests

- Prefix cases per plan file through the commit-msg entry, real commits through the shim (merge not checked),
  PreToolUse commands (`-a`, `git add`, heredoc, `cd`, `-C`, text only, monorepo)

## [0.18.0] - 2026-11-23

Feedback from tinySensor on 0.17.0.

### Features

- tech(TECH-FMT-001,FUNC-PUSH-002): new `plat(ID):` prefix for PLAT requirements, accepted by the pre-push hook
  (an ID is required)
- feat(FUNC-REVIEW-005,FUNC-REVIEW-006): rbd-review maps `PLAT-*` to `plat(ID):` and counts it as an implementation
- feat(FUNC-AUDIT-010): T3 counts `plat(ID):`, and an implementation commit citing a deprecated requirement whose
  `**Superseded by:**` names X counts as an implementation commit of X
- ui(UI-DOC-003): requirement template with a blank line between fields, so each field renders as its own paragraph;
  requirement-analyst writes that layout; audit agents find a field anywhere in the requirement block

### Tests

- Hook cases for `plat(PLAT-ID)` and a status read after a blank line; contract cases for the three changes

### Configuration

- The plugin's own `requirements/*.md` use the new field layout (whitespace only)

## [0.17.0] - 2026-11-20

Feedback from tinySensor (PR #94): bench test sheets count as coverage, requirements carry no test information.

### Breaking

- `**Verification:**` accepts only `test`, `build` or `inspection`. `bench` and `bench (pending)` are gone: a manual
  hardware check is a bench sheet. Audit C2 flags the old values.

### Features

- feat(FUNC-TEST-007,CONF-BENCH-001): test-builder writes a bench sheet (`tests/bench/<ID>.md`, tagged
  `<!-- @req <ID> -->`, one Results row per release) and its `bring-up.md` entry for a manual hardware check;
  `test_tagging.bench_sheets` sets the path; templates in `references/formats.md`
- feat(FUNC-RELEASE-001): `/rbd release <tag>` lists the bench sheets in bring-up order and creates the tag only when
  each has a passing row for that release
- feat(FUNC-AUDIT-008,FUNC-AUDIT-009,FUNC-AUDIT-010,FUNC-AUDIT-013): a tagged bench sheet covers its requirement (T1);
  sheet tags checked by T2 (deprecated → warning), T3 (a `test(ID):` commit on a sheet is the test commit) and T6a;
  sheets with no passing row for the latest release tag are listed as info, never as findings
- feat(FUNC-REQ-009,FUNC-AUDIT-004): requirement-analyst checks a requirement is a specification (observable, survives
  a refactor, states its reason, verifiable on its own), sends the how to `docs/architecture.md`, writes no test
  information; C2 flags `Test:`, `Verified by`, `Acceptance:` and TECH requirements that only name code
- feat(FUNC-REQ-007): optional `**Superseded by:**` line on a deprecated requirement, checked by T8
- feat(FUNC-METRICS-001): rbd-metrics counts bench-only coverage apart (`(N bench)`, `"bench"` in JSON)

### Fixes (from the 0.17.0 full audit)

- fix(FUNC-AUDIT-009): a bench sheet tag citing a draft requirement is info, not a warning
- fix(FUNC-AUDIT-010): a requirement covered only by bench sheets needs no implementation commit
- fix(CONF-BENCH-001,FUNC-RELEASE-001): sheet enumeration for a custom path; HEAD matched by a hash prefix of 7+ characters
- fix(FUNC-ORCH-003): rbd routes `REVIEW PASSED` / `REVIEW FAILED`; the signal list is complete
- fix(CONF-DRAFT-001): dependency cycle with FUNC-PUSH-002 removed; hook requirements traced in `docs/architecture.md`
- fix(FUNC-PUSH-001): pre-push hook ignores review reports (`*-review-*.md`) when picking the latest audit report
- fix(FUNC-REVIEW-003,FUNC-REVIEW-005,FUNC-REVIEW-006): rbd-review accepts what the pre-push hook accepts
  (deprecated IDs, draft for `draft_ok_prefixes`, extra prefixes, multi-category commits); build/inspection need no test
- TECH-TAG-001 deprecated, superseded by FUNC-TEST-002; overlapping requirements narrowed; PLAT in init and elicitation;
  thresholds (100 words, 400 test lines, 600 code lines), phase mapping and test file definition made explicit
- Contract cases for the 46 requirements that had none
- First full audit report committed, `audits/2026-11-20-audit.md`; pre-convention findings excluded in `audits/exclusions.yml`

### Tests

- Contract cases for bench sheets, the release gate and the spec rules; `!` cases for text that must be gone

### Docs

- README: bench sheets, `/rbd release`, multi-ID and range commits in the pre-push hook

## [0.16.0] - 2026-11-17

Feedback from using rbd 0.14.0 on tinySensor (#23–#38).

### Breaking

- `/rbd-audit` now audits what changed since the latest report (its `Audited commit:`); use `/rbd-audit --full` for the whole repository. Without a previous hash, it runs a full audit.

### Features

- feat(FUNC-AUDIT-014,FUNC-REVIEW-007,FUNC-AUDIT-017): audit and review reports record the audited commit; the report header states the mode (#23)
- feat(FUNC-AUDIT-018): audit agents read a temporary worktree at the audited commit (#24)
- feat(FUNC-AUDIT-019): findings grouped by check and cause, `info` items in their own section (#25)
- feat(FUNC-AUDIT-020): `/rbd-audit status <n> fixed|excluded [--ref ID]` updates table and details together (#26)
- feat(FUNC-AUDIT-014,FUNC-AUDIT-001): same-day reports named `-audit-2.md`…, latest by date then suffix (#27)
- feat(FUNC-REQ-008,FUNC-AUDIT-008,FUNC-AUDIT-010): `**Verification:**` field; T1/T3 skip the test for non-test verification (#28)
- feat(FUNC-TEST-006,FUNC-ORCH-003): `NO NATIVE TEST` signal routes to Phase 5 (#29)
- feat(FUNC-PUSH-002): audit-traceability and rbd-review expand ID ranges (#30)
- feat(FUNC-PUSH-005): warning for stacked PRs whose base is not the default branch (#31)
- feat(FUNC-AUDIT-009,FUNC-AUDIT-005): T2 warns on draft tags, C3 flags dependencies on draft (#32)
- feat(FUNC-AUDIT-011,FUNC-AUDIT-012): `accepted_prefixes:` per plan file for T4/T5 (#33)
- feat(FUNC-AUDIT-010): T3 recognises tag-only test commits (#34)
- feat(FUNC-ARCH-001,FUNC-AUDIT-007): traceability row follows the requirement text, C5 flags stale rows (#35)
- feat(FUNC-LINKS-001,FUNC-AUDIT-021,CONF-RULES-001): `/rbd-links` skill (`rbd_links.py`, apply and `--check`), T8 link check, optional `rules.non_technical_without_code` (#36)
- feat(FUNC-REQ-005): `User validation:` block relayed by the orchestrator (#37)
- feat(FUNC-ORCH-006): resume after an interrupted Phase 5, `Checks:` line in the implementation commit (#38)

### Fixes

- fix(FUNC-PUSH-001): pre-push hook orders same-day audit reports by their `-N` suffix
- fix(FUNC-PUSH-002): pre-push hook expands ID ranges and checks every ID in them
- fix(FUNC-LINKS-001): `rbd_links.py` matches IDs next to an underscore (italic)

### Tests

- New `tests/test_skill_agent_contracts.sh` (instruction contract cases) and `tests/test_func_links_001.sh`; hook cases for ranges and same-day ordering

### Configuration

- `.markdownlint.jsonc`: the linter of `.rbd/config.yml` passes; rules contradicting the plugin conventions are off, the rest is fixed
- README documents the pre-push hook timing and draft handling

## [0.15.0] - 2026-11-12

### Features

- req(CONF-DRAFT-001,FUNC-PUSH-002): prefixes listed in `draft_ok_prefixes` (`.rbd/config.yml`) may cite draft requirements
- fix(CONF-DRAFT-001): pre-push hook accepts draft requirements for those prefixes; without the key, nothing changes

### Tests

- test(CONF-DRAFT-001): `test(draft)` blocked without the key, accepted with `draft_ok_prefixes: [test]`; `feat(draft)`, unknown IDs and missing IDs still blocked

### Docs

- README lists the `draft_ok_prefixes` key; the Design section points to the requirements and architecture (spec file removed)

## [0.14.0] - 2026-11-06

### Breaking

- `req`, `test`, `feat`, `tech`, `perf`, `ui`, `conf`, `arch` commits without a requirement ID now block the push.
- The hook runs from the plugin (`${CLAUDE_PLUGIN_ROOT}`): delete the old copy `~/.claude/hooks/rbd-pre-push-check.sh`.
- Repositories without `.rbd/config.yml` are no longer checked.

### Fixes

- fix(FUNC-PUSH-001): pre-push hook picks the latest audit by file name
- fix(FUNC-PUSH-002): pre-push hook checks every cited ID of any category, with validated or deprecated status
- fix(FUNC-PUSH-004): remove the validation cache from hook, skill and gitignore
- fix(TECH-HOOK-001): run the pre-push hook from the plugin, drop the init copy step
- fix(FUNC-PUSH-002): pre-push hook skips merge commits
- fix(TECH-HOOK-001): pre-push hook writes the blocking reason to stderr
- fix(TECH-HOOK-002): pre-push hook checks the pushed repository and skips non-RBD repos
- fix(FUNC-PUSH-002,TECH-HOOK-001,CONF-PREFIX-001): pre-push hook checks only unpushed commits, detects git push anywhere, reads extra prefixes

### Tests

- test(FUNC-PUSH-001): latest audit is chosen by file name, not mtime
- test(FUNC-PUSH-002): deprecated requirement may be referenced
- test(FUNC-PUSH-002): requirement IDs of every category are checked
- test(FUNC-PUSH-004): remove the validation cache tests
- test(TECH-HOOK-001): hook runs from the plugin directory
- test(FUNC-PUSH-002): merge commits are not checked
- test(TECH-HOOK-001): blocking reason is written to stderr
- test(TECH-HOOK-002): hook checks the pushed repository, skips non-RBD repos, finds subdirectory projects
- test(FUNC-PUSH-002,TECH-HOOK-001,CONF-PREFIX-001): hook behaviour on throwaway repos

### Requirements and architecture

- arch(FUNC-PUSH-003): rbd-review is invoked by rbd Phase 6, the hook invokes nothing
- req(FUNC-PUSH-003,TECH-HOOK-001): rbd-review safety net belongs to Phase 6, not to the command hook
- req(FUNC-PUSH-001): latest audit is the last by file name
- req(FUNC-PUSH-002): deprecated requirements may still be referenced, to remove their tests and code
- req(FUNC-PUSH-004): deprecate instead of delete, per the RBD deletion convention
- req(FUNC-PUSH-002): every cited ID of any category is checked, ID-bearing prefixes must cite one
- arch(FUNC-PUSH-004): drop the validation cache from the architecture
- req(FUNC-PUSH-004): delete the pre-push validation cache, the command hook is instant
- req(TECH-HOOK-001): hook runs from the installed plugin, no copy at init
- req(FUNC-PUSH-002): merge commits are not checked
- req(TECH-HOOK-001): blocking reason goes to stderr
- req(TECH-HOOK-002): RBD project may live in a subdirectory of the repository
- req(TECH-HOOK-002): pre-push hook checks the repository being pushed, only in RBD projects
- req(FUNC-PUSH-002,TECH-HOOK-001,CONF-PREFIX-001): push gate checks only unpushed commits, detects git push anywhere, accepts project prefixes

### Documentation

- docs(FUNC-PUSH-003): skills say Phase 6 runs rbd-review, the hook runs the mechanical checks
- docs(TECH-HOOK-002): mark the single RBD project per repository as a shortcut
- docs(rbd): extra_commit_prefixes in .rbd/config.yml

## [0.13.1] - 2026-06-19

### Fixes

- fix(rbd): accept prefix: and prefix(ID): in VALID_PREFIX regex

### Documentation

- docs(rbd): fix markdown line breaks in requirement files
