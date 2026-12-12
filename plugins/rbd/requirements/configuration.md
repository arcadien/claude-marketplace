# Configuration Requirements

---

### CONF-IDLVL-001

**Title:** Configurable intermediate ID classification levels

**Status:** validated

**Dependencies:** none

**Description:** The ID format must support zero or more intermediate classification levels between the category prefix and the sequence number (e.g. with levels `["domain", "feature"]`, IDs look like `FUNC-AUTH-LOGIN-001`). Levels are negotiated interactively during Phase 1 and stored in `.rbd/config.yml`.

### CONF-TAG-001

**Title:** Configurable test tagging convention per language and framework

**Status:** validated

**Dependencies:** none

**Description:** The test tagging convention (decorator, comment, or annotation syntax) is configurable per project and stored in `.rbd/config.yml`. The `{id}` placeholder in the convention string is replaced with the requirement ID at test generation time. The language and convention are negotiated during Phase 1.

### CONF-LINT-001

**Title:** Configurable linter command per project

**Status:** validated

**Dependencies:** none

**Description:** The linting command is configurable per project and stored in `.rbd/config.yml`. It is used by both `test-builder` (before test commits) and `code-builder` (before implementation commits). The command is elicited during Phase 1.

### CONF-PLAT-001

**Title:** PLAT as a recognized requirement category in config

**Status:** validated

**Dependencies:** [CONF-IDLVL-001](configuration.md#conf-idlvl-001)

**Description:** The `.rbd/config.yml` categories list must include `PLAT` alongside `FUNC`, `TECH`, `PERF`, `UI`, and `CONF`. The `PLAT` category designates Platform-Specific Model (PSM) requirements in MDA terms: behavioral requirements that specify HOW a PIM requirement (FUNC or TECH) is realized on a concrete technology target (protocol, library, runtime). PLAT requirements use the same domain-based intermediate level convention as other categories (e.g. `PLAT-COMM-001`). The `init-agent` must present `PLAT` as an available category during Phase 1 ID format negotiation.

### CONF-PREFIX-001

**Title:** Project-specific extra commit prefixes

**Status:** validated

**Dependencies:** [TECH-FMT-001](technical.md#tech-fmt-001)

**Description:** A project may declare extra commit prefixes for changes outside the RBD code cycle (for example `hw` for hardware files) in `.rbd/config.yml`, as `extra_commit_prefixes: [hw, ...]`. The pre-push hook accepts `prefix:` and `prefix(...)` for each of them in addition to the built-in list. They never require a requirement ID. Without the key, only the built-in prefixes are accepted.

### CONF-RULES-001

**Title:** Optional rule: no code names in non-technical requirements

**Status:** validated

**Dependencies:** [FUNC-AUDIT-004](functional.md#func-audit-004)

**Description:** With `rules: { non_technical_without_code: true }` in `.rbd/config.yml`, `audit-coherence` reports under C2 every FUNC, UI, CONF or PLAT requirement whose text names a class, method, function, variable, file path or memory layout: these requirements state observable behaviour or hardware use, and code names belong to TECH. Without the key, the rule is off.

### CONF-DRAFT-001

**Title:** Commit prefixes allowed to cite draft requirements

**Status:** validated

**Dependencies:** [CONF-PREFIX-001](configuration.md#conf-prefix-001)

**Description:** A project may list, in `.rbd/config.yml` as `draft_ok_prefixes: [test, ...]`, commit prefixes whose cited requirements may also have status `draft` (for example bench test sheets written before the measurement that validates their requirement). For these prefixes the pre-push hook accepts `validated`, `deprecated` or `draft`; the existence check and the at-least-one-ID rule still apply. Without the key, only `validated` and `deprecated` are accepted, as before.

### CONF-BENCH-001

**Title:** Configurable bench sheet path

**Status:** validated

**Dependencies:** [CONF-TAG-001](configuration.md#conf-tag-001)

**Description:** `test_tagging.bench_sheets` in `.rbd/config.yml` gives the path of a bench sheet, `{id}` standing for the requirement ID (for example `tests/bench/{id}.md`). The bench sheets are the files matching that path with `{id}` read as `*`, and `bring-up.md` sits in their directory. Without the key, bench sheets are `tests/bench/*.md`, except `bring-up.md`. Whatever the test tagging convention, a bench sheet is tagged by a `<!-- @req <ID> -->` line.

### CONF-RED-001

**Title:** Expected-failure marker for red tests

**Status:** validated

**Dependencies:** [CONF-TAG-001](configuration.md#conf-tag-001), [FUNC-TEST-002](functional.md#func-test-002)

**Description:** A project whose commit checks refuse any failing test (a pre-commit hook running the whole suite) may declare, in `.rbd/config.yml` as `test_tagging.red_marker`, a marker that makes the test runner expect a failure, `{id}` standing for the requirement ID (for example `@pytest.mark.xfail(strict=True, reason='{id} not implemented')`). `test-builder` puts the marker on every new test function next to its tag, so the `test(<ID>):` commit passes those checks while its tests are still red. `code-builder` removes the marker, and only the marker, from the tests of the requirement in the implementation commit: that is the one change it may make to a test file. A strict marker turns a marker left behind into a failure once the test passes. Without the key, tests are committed red without a marker, as before.

### CONF-CATEGORY-001

**Title:** Project-specific requirement categories

**Status:** validated

**Dependencies:** [CONF-PLAT-001](configuration.md#conf-plat-001), [TECH-FMT-001](technical.md#tech-fmt-001), [FUNC-COMMIT-001](functional.md#func-commit-001)

**Description:** A project may add its own requirement categories (for example `MECH` for mechanical parts) to `id_format.categories` in `.rbd/config.yml`, next to the standard ones. The README and `references/formats.md` document the procedure: in one `plan:` commit, add the category to `id_format.categories`, create its requirement file (for example `requirements/mechanical.md`) and list that file in `.rbd/plan-files.yml`, with `req` among its `accepted_prefixes`. Implementation commits of an added category use `feat(<ID>):`, and corrections may use `fix(<ID>):`; no commit prefix is created. `requirement-analyst` offers the categories of `.rbd/config.yml`, not a fixed list. Both documents list all six standard categories, `PLAT` included.
