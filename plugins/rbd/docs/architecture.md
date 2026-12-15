# Architecture — RBD Plugin

Last updated: 2026-12-15 — triggering requirement: [FUNC-REQ-011](../requirements/functional.md#func-req-011)

---

## Component Diagram

```text
┌────────────────────────────────────────────────────────────────────┐
│  Claude Code Plugin: RBD                                           │
│                                                                    │
│  Skills (entry points)          Agents (delegated logic)           │
│  ─────────────────────          ──────────────────────             │
│                                                                    │
│  ┌──────────────────┐           ┌─────────────────────────┐        │
│  │  rbd (ORCH)      │──────────▶│  init-agent (INIT)      │        │
│  │                  │           └─────────────────────────┘        │
│  │  - phase detect  │           ┌─────────────────────────┐        │
│  │  - signal route  │──────────▶│  requirement-analyst    │        │
│  │  - context assem │           │  (REQ + ARCH)           │        │
│  └──────────────────┘           └─────────────────────────┘        │
│                                 ┌─────────────────────────┐        │
│                                 │  test-builder (TEST)    │        │
│                          ───────▶                         │        │
│                                 └─────────────────────────┘        │
│                                 ┌─────────────────────────┐        │
│                                 │  code-builder (IMPL)    │        │
│                          ───────▶                         │        │
│                                 └─────────────────────────┘        │
│                                                                    │
│  ┌──────────────────┐           ┌─────────────────────────┐        │
│  │  rbd-audit       │──────────▶│  audit-coherence        │        │
│  │  (AUDIT skill)   │    ┌─────▶│  (read-only, C1–C5)     │        │
│  │                  │────┘      └─────────────────────────┘        │
│  │  - merge findings│           ┌─────────────────────────┐        │
│  │  - report gen    │──────────▶│  audit-traceability     │        │
│  │  - resolution    │           │  (read-only, T1–T9)     │        │
│  └──────────────────┘           └─────────────────────────┘        │
│                                                                    │
│  ┌──────────────────┐                                              │
│  │  rbd-review      │  (R1–R4 checks, report generation)          │
│  │  (REVIEW skill)  │                                              │
│  └──────────────────┘                                              │
│                                                                    │
│  ┌──────────────────┐           ┌─────────────────────────┐        │
│  │  rbd-arch-analyze│──────────▶│  arch-analyst           │        │
│  │  (ANALYZE skill) │           │  (read-only, diagrams)  │        │
│  │                  │           └─────────────────────────┘        │
│  │  - dispatch agent│                                              │
│  │  - report path   │                                              │
│  └──────────────────┘                                              │
│                                                                    │
│  ┌──────────────────┐                                              │
│  │  rbd-metrics     │  (coverage metrics, req-to-green latency)   │
│  │  (METRICS skill) │  stdout only; --json and --latency flags     │
│  └──────────────────┘                                              │
│                                                                    │
│  ┌──────────────────┐                                              │
│  │  rbd-links       │  (rbd_links.py: link requirement IDs,        │
│  │  (LINKS skill)   │  --check for broken or missing links)        │
│  └──────────────────┘                                              │
│                                                                    │
│  ┌──────────────────┐                                              │
│  │  pre-push hook   │  (PreToolUse on Bash, git push intercept)   │
│  │  (PUSH)          │  audit + commit checks (command script)      │
│  └──────────────────┘                                              │
│                                                                    │
│  ┌──────────────────┐                                              │
│  │  plan-file hook  │  (PreToolUse on git commit + commit-msg)     │
│  │  (COMMIT)        │  plan files need plan: or accepted prefix    │
│  └──────────────────┘                                              │
│                                                                    │
│  Shared data (filesystem)                                          │
│  ─────────────────────────                                         │
│  .rbd/config.yml          .rbd/plan-files.yml                      │
│  requirements/*.md        docs/architecture.md                     │
│  audits/*.md              audits/exclusions.yml                    │
└────────────────────────────────────────────────────────────────────┘
```

---

## Component Descriptions

| Component | Type | Responsibilities |
|---|---|---|
| `rbd` | Skill / Orchestrator | Phase detection from config and git state; assembles context; routes agent return signals including `ARCH MISMATCH` (re-dispatches `requirement-analyst` to fix architecture or revise requirement); `/rbd release <tag>` gate on bench sheets; no domain logic ([TECH-AGENT-001](../requirements/technical.md#tech-agent-001)) |
| `init-agent` | Agent | Negotiates ID format, language/framework, linter; generates all initial project files; performs initial commit |
| `requirement-analyst` | Agent | Requirement elicitation via dialogue, offering the categories of `.rbd/config.yml`; challenge (size, overlap, consistency, specification not plan); architecture coherence check; DI constraint identification; links a requirement born from a code-quality finding from that finding; updates `docs/architecture.md` |
| `test-builder` | Agent | Generates integration tests in GWT structure, or a tagged bench sheet and its `bring-up.md` entry for a manual hardware check; emits `NO NATIVE TEST` for build or inspection verification; enforces requirement ID tags; runs linter before commit; emits `TOO_LARGE` signal; never touches production code |
| `code-builder` | Agent | Reads test contracts; proposes design alternatives; verifies architectural boundary before writing any file (emits `ARCH MISMATCH` if a planned file cannot be mapped to a declared component); implements production code; runs full test suite and linter before commit; emits `SCOPE TOO WIDE` signal; never touches test files |
| `rbd-audit` | Skill | Dispatches `audit-coherence` and `audit-traceability` in parallel; merges and deduplicates findings; generates timestamped report; resolves findings with user |
| `audit-coherence` | Agent | Read-only; performs C1 (overlap), C2 (precision, no test information), C3 (dependency validity), C4 (circular deps), C5 (architecture coherence) checks |
| `audit-traceability` | Agent | Read-only; performs T1 (test coverage, software tests or bench sheets), T2 (tag validity), T3 (impl coverage), T4 (plan file coverage), T5 (architecture currency), T6 (test structure), T7 (PLAT derives_from traceability), T8 (requirement ID links, via `rbd_links.py --check`), T9 (fixed code-quality findings traceable) checks |
| `rbd-metrics` | Skill | Reads all requirement files and git log; computes validated requirement counts and `test(ID):` commit coverage per category listed in `.rbd/config.yml` and per subcategory, bench-only coverage counted apart; prints ASCII structured report to stdout; supports `--json` and `--latency` flags; strictly read-only |
| `rbd-review` | Skill | Triggered manually by MR/PR number or by `rbd` Phase 6; performs R1–R4 checks; generates review report; emits `REVIEW PASSED` or `REVIEW FAILED` |
| `rbd-links` | Skill + script | Runs `rbd_links.py`: links every cited requirement ID in `requirements/*.md` and `docs/architecture.md` to its heading; `--check` lists broken or missing links without writing |
| `pre-push hook` | Hook (PreToolUse) | Intercepts `git push` Bash calls; checks open findings in the newest audit report of each kind; validates commit alignment |
| `plan-file hook` | Hook (PreToolUse + git commit-msg) | Refuses a commit changing a plan file unless its prefix is `plan:` or accepted for that file in `.rbd/plan-files.yml`; checks the paths named after `--` when the commit has them, the index otherwise |
| `rbd-arch-analyze` | Skill | Dispatches `arch-analyst`; provides full project context (requirements and `docs/architecture.md` of the target project); confirms output path to the user |
| `arch-analyst` | Agent | Read-only; infers software components of the target project from requirement files and `docs/architecture.md`; produces `docs/analysis-YYYY-MM-DD.md` containing one global component partitioning diagram (`graph LR` or `classDiagram`) and one per-component diagram (`flowchart` or `stateDiagram`) for each identified software component |

---

## Requirement Categories

| Category | MDA Level | Purpose | derives_from required |
|---|---|---|---|
| `FUNC` | PIM | Behavioral requirements (what the system does) | no |
| `TECH` | PIM | Technical constraints and DI bindings | no |
| `PERF` | PIM | Performance and scalability requirements | no |
| `UI` | PIM | User-interface and documentation conventions | no |
| `CONF` | PIM | Configuration structure and negotiation | no |
| `PLAT` | PSM | Platform-specific realization of a FUNC or TECH requirement on a concrete technology target (protocol, library, runtime). Every validated PLAT requirement must carry a `derives_from:` field linking to the parent FUNC or TECH requirement it realizes. | yes |
| Added by the project (e.g. `MECH`) | — | Any category the project adds to `id_format.categories` in `.rbd/config.yml`, with its own requirement file; implementation commits use `feat` ([CONF-CATEGORY-001](../requirements/configuration.md#conf-category-001)) | no |

---

## Dependency Injection Map

No runtime DI bindings are required at this stage. The RBD plugin is a Claude Code plugin composed of skills (YAML entry points) and agents (YAML + prompt definitions). Component interactions happen through:

1. **Skill → Agent dispatch**: the orchestrator skill invokes agents by name with a context payload. No interface abstraction is needed at this layer — agent names are stable string identifiers in the plugin manifest.
2. **Agent → Filesystem**: all agents read/write shared state through the filesystem (requirement files, config, architecture doc). No injectable repository interface is needed.
3. **Skill → Skill invocation**: `rbd` Phase 6 invokes `rbd-review` by name when a remote MR exists. The pre-push hook is a command script and invokes nothing.

If a future requirement introduces a component that depends on an external service (e.g. a GitHub/GitLab API client injected into `rbd-review`), a corresponding `TECH-*` DI constraint requirement will be created at that point.

---

## Requirement → Component Traceability

| Requirement ID | Title (abbreviated) | Component(s) |
|---|---|---|
| [FUNC-ORCH-001](../requirements/functional.md#func-orch-001) | Phase detection at invocation | `rbd` |
| [FUNC-ORCH-002](../requirements/functional.md#func-orch-002) | Ambiguous phase resolution | `rbd` |
| [FUNC-ORCH-003](../requirements/functional.md#func-orch-003) | Inter-phase routing via agent return signals | `rbd` |
| [FUNC-ORCH-004](../requirements/functional.md#func-orch-004) | Exclusive delegation to specialized agents | `rbd` |
| [FUNC-ORCH-005](../requirements/functional.md#func-orch-005) | Orchestrator handles ARCH MISMATCH signal | `rbd` |
| [FUNC-ORCH-006](../requirements/functional.md#func-orch-006) | Resume after an interrupted Phase 5 | `rbd`, `code-builder` |
| [FUNC-INIT-001](../requirements/functional.md#func-init-001) | Interactive ID format negotiation | `init-agent` |
| [FUNC-INIT-002](../requirements/functional.md#func-init-002) | Test framework and language elicitation | `init-agent` |
| [FUNC-INIT-003](../requirements/functional.md#func-init-003) | Linter command elicitation | `init-agent` |
| [FUNC-INIT-004](../requirements/functional.md#func-init-004) | Creation of all project files and initial commit | `init-agent` |
| [FUNC-REQ-001](../requirements/functional.md#func-req-001) | Requirement elicitation via dialogue, categories read from the config | `requirement-analyst` |
| [FUNC-REQ-002](../requirements/functional.md#func-req-002) | Requirement size challenge | `requirement-analyst` |
| [FUNC-REQ-003](../requirements/functional.md#func-req-003) | Semantic overlap challenge | `requirement-analyst` |
| [FUNC-REQ-004](../requirements/functional.md#func-req-004) | Consistency challenge | `requirement-analyst` |
| [FUNC-REQ-005](../requirements/functional.md#func-req-005) | User validation before commit | `requirement-analyst` |
| [FUNC-REQ-006](../requirements/functional.md#func-req-006) | Requirement splitting when too large | `rbd` |
| [FUNC-REQ-007](../requirements/functional.md#func-req-007) | Requirement deletion | `requirement-analyst` |
| [FUNC-REQ-008](../requirements/functional.md#func-req-008) | Verification field: build or inspection | `requirement-analyst`, `audit-traceability` |
| [FUNC-REQ-009](../requirements/functional.md#func-req-009) | A requirement is a specification, not a plan | `requirement-analyst`, `audit-coherence` |
| [FUNC-REQ-010](../requirements/functional.md#func-req-010) | Requirements carry no history; dated evidence goes in a feedback journal | `requirement-analyst` |
| [FUNC-REQ-011](../requirements/functional.md#func-req-011) | Requirement born from a code-quality finding is linked from it | `requirement-analyst` |
| [FUNC-ARCH-001](../requirements/functional.md#func-arch-001) | Component assignment for each requirement | `requirement-analyst` |
| [FUNC-ARCH-002](../requirements/functional.md#func-arch-002) | DI constraint identification → TECH requirement | `requirement-analyst` |
| [FUNC-ARCH-003](../requirements/functional.md#func-arch-003) | docs/architecture.md update with arch(ID) commit | `requirement-analyst` |
| [FUNC-ARCH-004](../requirements/functional.md#func-arch-004) | Architecture coherence gate before tests | `requirement-analyst` |
| [FUNC-TEST-001](../requirements/functional.md#func-test-001) | Integration test generation with GWT structure | `test-builder` |
| [FUNC-TEST-002](../requirements/functional.md#func-test-002) | Mandatory requirement ID tag on every test function, hard gate | `test-builder`, `audit-traceability` |
| [FUNC-TEST-003](../requirements/functional.md#func-test-003) | Parametrized tests for multiple cases | `test-builder` |
| [FUNC-TEST-004](../requirements/functional.md#func-test-004) | TOO_LARGE signal when requirement is too large | `test-builder` |
| [FUNC-TEST-005](../requirements/functional.md#func-test-005) | Test file linting before commit | `test-builder` |
| [FUNC-TEST-006](../requirements/functional.md#func-test-006) | NO NATIVE TEST route for build and inspection | `test-builder`, `rbd`, `code-builder` |
| [FUNC-TEST-007](../requirements/functional.md#func-test-007) | Bench sheet for behaviour no software test can observe | `test-builder` |
| [FUNC-IMPL-001](../requirements/functional.md#func-impl-001) | Design pattern analysis with alternative proposals | `code-builder` |
| [FUNC-IMPL-002](../requirements/functional.md#func-impl-002) | Production code implementation | `code-builder` |
| [FUNC-IMPL-003](../requirements/functional.md#func-impl-003) | Full test suite green gate before commit | `code-builder` |
| [FUNC-IMPL-004](../requirements/functional.md#func-impl-004) | Production code linting before commit | `code-builder` |
| [FUNC-IMPL-005](../requirements/functional.md#func-impl-005) | SCOPE TOO WIDE signal | `code-builder` |
| [FUNC-IMPL-006](../requirements/functional.md#func-impl-006) | Architectural boundary check before writing any code | `code-builder` |
| [FUNC-AUDIT-001](../requirements/functional.md#func-audit-001) | Block audit if its own latest report has open findings | `rbd-audit` |
| [FUNC-AUDIT-002](../requirements/functional.md#func-audit-002) | Parallel dispatch of coherence and traceability agents | `rbd-audit` |
| [FUNC-AUDIT-003](../requirements/functional.md#func-audit-003) | C1 check — semantic overlap | `audit-coherence` |
| [FUNC-AUDIT-004](../requirements/functional.md#func-audit-004) | C2 check — precision, testability, no test information | `audit-coherence` |
| [FUNC-AUDIT-005](../requirements/functional.md#func-audit-005) | C3 check — dependency validity | `audit-coherence` |
| [FUNC-AUDIT-006](../requirements/functional.md#func-audit-006) | C4 check — circular dependency detection | `audit-coherence` |
| [FUNC-AUDIT-007](../requirements/functional.md#func-audit-007) | C5 check — architecture coherence | `audit-coherence` |
| [FUNC-AUDIT-008](../requirements/functional.md#func-audit-008) | T1 check — coverage by a test or a bench sheet | `audit-traceability` |
| [FUNC-AUDIT-009](../requirements/functional.md#func-audit-009) | T2 check — tag validity in tests and bench sheets | `audit-traceability` |
| [FUNC-AUDIT-010](../requirements/functional.md#func-audit-010) | T3 check — implementation coverage, Superseded by followed | `audit-traceability` |
| [FUNC-AUDIT-011](../requirements/functional.md#func-audit-011) | T4 check — plan file coverage | `audit-traceability` |
| [FUNC-AUDIT-012](../requirements/functional.md#func-audit-012) | T5 check — architecture document currency | `audit-traceability` |
| [FUNC-AUDIT-013](../requirements/functional.md#func-audit-013) | T6 check — test structure conventions, bench sheet tag | `audit-traceability` |
| [FUNC-AUDIT-014](../requirements/functional.md#func-audit-014) | Timestamped audit report generation | `rbd-audit` |
| [FUNC-AUDIT-015](../requirements/functional.md#func-audit-015) | Finding resolution with the user | `rbd-audit` |
| [FUNC-AUDIT-017](../requirements/functional.md#func-audit-017) | Since-last-audit mode by default, `--full` | `rbd-audit`, `audit-coherence`, `audit-traceability` |
| [FUNC-AUDIT-018](../requirements/functional.md#func-audit-018) | Audit of a fixed commit | `rbd-audit`, `audit-coherence`, `audit-traceability` |
| [FUNC-AUDIT-019](../requirements/functional.md#func-audit-019) | Findings grouped by cause, info items apart | `rbd-audit` |
| [FUNC-AUDIT-020](../requirements/functional.md#func-audit-020) | Finding status command | `rbd-audit` |
| [FUNC-REVIEW-001](../requirements/functional.md#func-review-001) | Manual review trigger by MR number or URL | `rbd-review` |
| [FUNC-REVIEW-003](../requirements/functional.md#func-review-003) | R1 check — cited IDs have a status the hook accepts | `rbd-review` |
| [FUNC-REVIEW-004](../requirements/functional.md#func-review-004) | R2 check — uncovered behaviors via inference | `rbd-review` |
| [FUNC-REVIEW-005](../requirements/functional.md#func-review-005) | R3 check — commit prefix consistency, `feat` for added categories | `rbd-review` |
| [FUNC-REVIEW-006](../requirements/functional.md#func-review-006) | R4 check — test presence for each impl commit, build/inspection exempt | `rbd-review` |
| [FUNC-REVIEW-007](../requirements/functional.md#func-review-007) | Review report generation | `rbd-review` |
| [FUNC-PUSH-001](../requirements/functional.md#func-push-001) | Block push if the newest audit report of any kind has open findings (review reports ignored) | `pre-push hook` |
| [FUNC-PUSH-002](../requirements/functional.md#func-push-002) | Commit alignment validation | `pre-push hook` |
| [FUNC-PUSH-003](../requirements/functional.md#func-push-003) | rbd-review safety net trigger when remote MR exists | `rbd`, `rbd-review` |
| [FUNC-PUSH-005](../requirements/functional.md#func-push-005) | Warning for stacked PRs | `rbd`, `rbd-review` |
| [FUNC-COMMIT-001](../requirements/functional.md#func-commit-001) | Plan file changes only under plan: or an accepted prefix | `plan-file hook` |
| [PERF-AUDIT-001](../requirements/performance.md#perf-audit-001) | Coherence and traceability audit agents run in parallel | `rbd-audit` |
| [TECH-HOOK-001](../requirements/technical.md#tech-hook-001) | PreToolUse Bash hook for git push interception | `pre-push hook` |
| [TECH-HOOK-002](../requirements/technical.md#tech-hook-002) | Hook checks the repository being pushed, only an RBD project | `pre-push hook` |
| [TECH-HOOK-003](../requirements/technical.md#tech-hook-003) | Plan file gate as PreToolUse hook on git commit and as git commit-msg hook; paths after `--` replace the index | `plan-file hook` |
| [TECH-SEP-001](../requirements/technical.md#tech-sep-001) | test-builder must not modify production code | `test-builder` |
| [TECH-SEP-002](../requirements/technical.md#tech-sep-002) | code-builder must not modify test files | `code-builder` |
| [TECH-TAG-001](../requirements/technical.md#tech-tag-001) | Untagged test functions are a hard gate (deprecated, superseded by [FUNC-TEST-002](../requirements/functional.md#func-test-002)) | — |
| [TECH-FMT-001](../requirements/technical.md#tech-fmt-001) | RBD-cycle commits follow prefix(ID): (plat for PLAT); plan, chore, fix, docs, style, refactor need no ID | `pre-push hook`, `rbd-review`, `test-builder`, `code-builder` |
| [TECH-COMMIT-001](../requirements/technical.md#tech-commit-001) | Committing agents commit only the paths they changed | `requirement-analyst`, `test-builder`, `code-builder` |
| [TECH-AUDIT-001](../requirements/technical.md#tech-audit-001) | Audit agents are strictly read-only | `audit-coherence`, `audit-traceability` |
| [TECH-AGENT-001](../requirements/technical.md#tech-agent-001) | Each phase is delegated to a dedicated agent | `rbd` |
| [CONF-IDLVL-001](../requirements/configuration.md#conf-idlvl-001) | Configurable intermediate ID classification levels | `init-agent`, `rbd` |
| [CONF-TAG-001](../requirements/configuration.md#conf-tag-001) | Configurable test tagging convention | `init-agent`, `test-builder` |
| [CONF-BENCH-001](../requirements/configuration.md#conf-bench-001) | Configurable bench sheet path | `test-builder`, `audit-traceability`, `rbd` |
| [CONF-RED-001](../requirements/configuration.md#conf-red-001) | Expected-failure marker for red tests | `test-builder`, `code-builder` |
| [CONF-LINT-001](../requirements/configuration.md#conf-lint-001) | Configurable linter command per project | `init-agent`, `test-builder`, `code-builder` |
| [UI-DOC-001](../requirements/ui.md#ui-doc-001) | Markdown hyperlinks for all requirement ID references | `requirement-analyst`, `rbd-links` |
| [FUNC-ANALYZE-001](../requirements/functional.md#func-analyze-001) | rbd-arch-analyze skill triggers the arch-analyst agent | `rbd-arch-analyze` |
| [FUNC-ANALYZE-002](../requirements/functional.md#func-analyze-002) | arch-analyst generates a global component partitioning diagram | `arch-analyst` |
| [FUNC-ANALYZE-003](../requirements/functional.md#func-analyze-003) | arch-analyst generates per-component Mermaid diagrams | `arch-analyst` |
| [FUNC-ANALYZE-004](../requirements/functional.md#func-analyze-004) | arch-analyst performs a code-vs-architecture coherence scan | `arch-analyst` |
| [TECH-ANALYST-001](../requirements/technical.md#tech-analyst-001) | arch-analyst write access limited to output document | `arch-analyst` |
| [CONF-PLAT-001](../requirements/configuration.md#conf-plat-001) | PLAT as a recognized requirement category in config | `init-agent`, `rbd` |
| [CONF-CATEGORY-001](../requirements/configuration.md#conf-category-001) | Project-specific requirement categories | `rbd`, `requirement-analyst`, `code-builder` |
| [FUNC-AUDIT-016](../requirements/functional.md#func-audit-016) | T7 check — derives_from traceability for PLAT requirements | `audit-traceability` |
| [UI-DOC-002](../requirements/ui.md#ui-doc-002) | Markdown hyperlinks for derives_from references in PLAT requirements | `requirement-analyst` |
| [UI-DOC-003](../requirements/ui.md#ui-doc-003) | Requirement fields as separate paragraphs | `requirement-analyst`, `pre-push hook`, `rbd-links`, `audit-traceability` |
| [FUNC-METRICS-001](../requirements/functional.md#func-metrics-001) | Coverage metrics report per configured category and subcategory, bench counted apart | `rbd-metrics` |
| [FUNC-METRICS-002](../requirements/functional.md#func-metrics-002) | Opt-in req-to-green latency per requirement | `rbd-metrics` |
| [FUNC-RELEASE-001](../requirements/functional.md#func-release-001) | Release gate on bench sheets | `rbd` |
| [FUNC-LINKS-001](../requirements/functional.md#func-links-001) | rbd-links skill links every cited requirement ID | `rbd-links` |
| [FUNC-AUDIT-021](../requirements/functional.md#func-audit-021) | T8 check — requirement ID links | `audit-traceability`, `rbd-links` |
| [FUNC-AUDIT-022](../requirements/functional.md#func-audit-022) | T9 check — fixed code-quality findings are traceable | `audit-traceability` |
| [CONF-PREFIX-001](../requirements/configuration.md#conf-prefix-001) | Project-specific extra commit prefixes | `pre-push hook` |
| [CONF-DRAFT-001](../requirements/configuration.md#conf-draft-001) | Commit prefixes allowed to cite draft requirements | `pre-push hook`, `audit-traceability` |
| [CONF-RULES-001](../requirements/configuration.md#conf-rules-001) | Optional rule: no code names in non-technical requirements | `audit-coherence` |
