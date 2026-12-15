# Technical Requirements

---

### TECH-HOOK-001

**Title:** PreToolUse Bash hook for git push interception

**Status:** validated

**Dependencies:** none

**Description:** The plugin registers a `PreToolUse` hook on Bash tool calls in its `hooks/hooks.json`, running the script from the installed plugin (`${CLAUDE_PLUGIN_ROOT}/hooks/`), so it follows plugin updates and needs no copy at init. The hook intercepts any command that runs `git push`, wherever it appears in the command line (for example after `cd dir &&` or `;`), and only those: text that merely contains the words, such as an `echo` argument or a commit message, does not trigger it. It runs the mechanical Phase 6 checks (audit findings, commit alignment) before allowing or blocking the push; the rbd-review safety net needs Claude and stays in Phase 6 of the `rbd` skill. When it blocks, it exits with code 2 and writes the reason to stderr, the only channel Claude Code shows for a blocking hook.

### TECH-HOOK-002

**Title:** Pre-push hook checks the repository being pushed, only when it is an RBD project

**Status:** validated

**Dependencies:** [TECH-HOOK-001](technical.md#tech-hook-001)

**Description:** The hook runs its checks on the repository the push targets, not on the session's starting directory. The target is the `<dir>` of `git -C <dir> push`, otherwise of the last `cd <dir>` before `git push`, otherwise the `cwd` of the PreToolUse payload; a relative `<dir>` is resolved against that `cwd`. An RBD project is a directory holding `.rbd/config.yml`: the repository root, or else every subdirectory with a tracked `.rbd/config.yml` (monorepo, such as a marketplace of plugins). Each commit is checked against the projects whose directories hold the files it changes, or against all of them when it changes no file inside any project: its prefix must be allowed by one of their configs, and each requirement ID it cites must be found in one of their `requirements/`. The audit check applies to each project changed by the commits being pushed. When the target is not inside a git repository, or the repository holds no RBD project, the push is allowed without any check.

### TECH-HOOK-003

**Title:** Plan file commit gate runs as a PreToolUse hook and as a git commit-msg hook

**Status:** validated

**Dependencies:** [TECH-HOOK-001](technical.md#tech-hook-001), [TECH-HOOK-002](technical.md#tech-hook-002)

**Description:** One script of the plugin, `hooks/rbd-plan-file-check.sh`, holds the check of [FUNC-COMMIT-001](functional.md#func-commit-001) and has two entry points. As a `PreToolUse` hook on Bash tool calls, registered in `hooks/hooks.json`, it acts on commands that run `git commit` with a `-m` message, and only those, detected as `git push` is in [TECH-HOOK-001](technical.md#tech-hook-001); it takes the subject from the message, including a heredoc message, and the files from the index, plus the tracked changes with `-a` and the paths of a `git add` earlier in the same command; when the commit names paths after `--`, it takes the changed files under these paths instead. The repository is found as in [TECH-HOOK-002](technical.md#tech-hook-002), and a repository with no RBD project is not checked. It blocks with exit code 2 and the reason on stderr. As a git `commit-msg` hook, called with the message file, it takes the subject from that file and the files from the index, and refuses with exit code 1 and the reason on stderr; this entry also covers commits made outside Claude, and each project installs it as a shim calling the plugin script. A commit with no `-m` message seen by the PreToolUse entry is left to the `commit-msg` entry.

### TECH-SEP-001

**Title:** test-builder must not modify production code

**Status:** validated

**Dependencies:** none

**Description:** The `test-builder` agent is strictly forbidden from writing to or editing any production code file. It may only create or modify test files: files under a `test`, `tests`, `spec` or `__tests__` directory, files named `test_*`, `*_test.*`, `*.test.*` or `*.spec.*`, and bench sheets. Every other source file is production code. Any violation of this constraint invalidates the TDD Red phase.

### TECH-SEP-002

**Title:** code-builder must not modify test files

**Status:** validated

**Dependencies:** none

**Description:** The `code-builder` agent is strictly forbidden from writing to or editing any test file (as defined in [TECH-SEP-001](technical.md#tech-sep-001)). It may only create or modify production code files. Any violation of this constraint invalidates the TDD Green phase.

### TECH-TAG-001

**Title:** Untagged test functions are a hard gate blocking commit

**Status:** deprecated

**Superseded by:** [FUNC-TEST-002](functional.md#func-test-002)

**Dependencies:** [TECH-SEP-001](technical.md#tech-sep-001)

**Description:** The presence of a valid requirement ID tag on every test function is a hard gate enforced by `test-builder` before every test commit. Any test function missing its tag causes the commit to be rejected. This check is also enforced by `audit-traceability` (T6a).

### TECH-FMT-001

**Title:** Non-plan commits must follow the prefix(ID): format

**Status:** validated

**Dependencies:** none

**Description:** Every commit that modifies requirements, tests, production code, or architecture must follow the format `prefix(ID): <description>` where `prefix` is one of: req, test, feat, tech, perf, ui, conf, plat, arch. Commits outside the RBD cycle use `plan`, `chore`, `fix`, `docs`, `style` or `refactor` (or an extra prefix of [CONF-PREFIX-001](configuration.md#conf-prefix-001)), which need no requirement ID.

### TECH-AUDIT-001

**Title:** Audit agents are strictly read-only

**Status:** validated

**Dependencies:** none

**Description:** The `audit-coherence` and `audit-traceability` agents must not write, edit, or delete any file. They only read requirement files, test files, audit reports, commit history, and the architecture document, then return a JSON array of findings.

### TECH-AGENT-001

**Title:** Each phase is delegated to a dedicated agent

**Status:** validated

**Dependencies:** none

**Description:** The orchestrator skill (`rbd`) contains no domain logic. All business decisions (requirement elicitation, test design, implementation strategy, audit analysis) are performed by dedicated agents. The orchestrator is responsible only for context assembly and signal routing.

### TECH-ANALYST-001

**Title:** arch-analyst write access limited to its output document

**Status:** validated

**Dependencies:** none

**Description:** The `arch-analyst` agent must not write, edit, or delete any requirement file (`requirements/*.md`), the architecture document (`docs/architecture.md`), or any source code file of the target project. Its only permitted write operation is creating or overwriting its output document at `docs/analysis-YYYY-MM-DD.md`.

### TECH-COMMIT-001

**Title:** Committing agents commit only the paths they changed

**Status:** validated

**Dependencies:** [TECH-FMT-001](technical.md#tech-fmt-001)

**Description:** `requirement-analyst`, `test-builder` and `code-builder` may share a working tree and its index with other agents. Each of them stages and commits only the files it created, modified or deleted for the requirement in progress, naming each path: `git add -- <paths>` for new files, then `git commit -m "<message>" -- <paths>`, so that files staged by another agent stay out of the commit. They never use `git commit -a`, `git add -A`, `git add -u`, `git add .` or a commit without paths. Before committing, the agent reads the diff of these paths; if one holds changes it did not make, it stops and tells the user instead of committing. Changes the orchestrator hands over to a resumed `code-builder` count as its own.
