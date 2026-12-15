# RBD File Formats

## .rbd/config.yml

```yaml
id_format:
  categories: [FUNC, TECH, PERF, UI, CONF, PLAT]
  levels: ["domain", "feature"]       # intermediate level names — negotiated at init
  example: "FUNC-AUTH-LOGIN-001"

test_tagging:
  language: python
  convention: "@pytest.mark.req('{id}')"  # {id} is replaced with the requirement ID at generation time
  bench_sheets: "tests/bench/{id}.md"     # optional, this is the default: manual hardware checks
  red_marker: "@pytest.mark.xfail(strict=True, reason='{id} not implemented')"  # optional: red tests pass commit checks

linter:
  command: "ruff check ."

rules:                                 # optional audit rules, off by default
  non_technical_without_code: true     # C2: FUNC, UI, CONF, PLAT name no class, method, variable, file path
```

## .rbd/plan-files.yml

```yaml
plan_files:
  # Project workflow files — always present at these paths
  - .rbd/config.yml
  - .rbd/plan-files.yml
  - requirements/functional.md
  - requirements/technical.md
  - requirements/performance.md
  - requirements/ui.md
  - requirements/configuration.md
  - requirements/platform.md
  - audits/exclusions.yml

  # Plugin skill files — add these only if the plugin is installed locally
  # in this project's .claude/ directory (not a global installation).
  # Paths depend on installation: check .claude/plugins/rbd/ or .claude/agents/.
  # Example (local install):
  #   - .claude/plugins/rbd/skills/rbd/SKILL.md
  #   - .claude/plugins/rbd/skills/rbd-audit/SKILL.md
  #   - .claude/plugins/rbd/skills/rbd-review/SKILL.md
  #   - .claude/agents/audit-traceability.md
  #   - .claude/agents/audit-coherence.md
  #   - .claude/agents/requirement-analyst.md
  #   - .claude/agents/test-builder.md
  #   - .claude/agents/code-builder.md
```

Optional: commit prefixes accepted instead of `plan:` (T4), or instead of `arch(ID):` for `docs/architecture.md` (T5).
Keys are paths or globs; files not listed keep the default.

```yaml
accepted_prefixes:
  docs/architecture.md: [arch, plan]   # plan = format-only pass, no single requirement behind it
  audits/exclusions.yml: [plan]
  requirements/*.md: [req, plan]
```

The same rules are applied at commit time by the plan file commit gate (`hooks/rbd-plan-file-check.sh`).

Update this file whenever a new workflow file is added to the project. The update itself is a `plan:` commit.

## Adding a category

A project may add its own categories (for example `MECH` for mechanical parts) next to the standard ones, in one `plan:` commit:

1. Add the category to `id_format.categories` in `.rbd/config.yml`.
2. Create its requirement file, for example `requirements/mechanical.md`.
3. List that file in `.rbd/plan-files.yml`, with `req` among its `accepted_prefixes`, next to `plan`:

```yaml
plan_files:
  - requirements/mechanical.md

accepted_prefixes:
  requirements/mechanical.md: [req, plan]
```

Implementation commits of an added category use `feat(<ID>):`, and corrections may use `fix(<ID>):`. No new commit prefix is created.

## `requirements/<category>.md`

Each category file has a header and one entry per requirement:

```markdown
# Functional Requirements

### FUNC-AUTH-LOGIN-001

**Title:** User can log in with email and password

**Status:** draft | validated | deprecated

**Dependencies:** TECH-DB-001

**Verification:** test

**Description:** A user authenticates with a valid email address and password, so that only account
owners reach their data. On success, a session token is returned. On failure, an error message is
shown that does not reveal whether the email or the password was wrong.

**Examples:** `alice@example.com` + right password → token; `alice@example.com` + wrong password →
"invalid credentials"; unknown email → "invalid credentials".
```

Put a blank line between fields, so each renders as its own paragraph; end a field line with neither trailing spaces
nor `\`. Readers find a field anywhere between the `###` heading and the next heading.

A requirement is a specification, not a plan: it is observable from outside the unit, names no class, method, file or
register (except a boundary interface), states its reason and is verifiable on its own. It carries no test
information (no `Test:`, `Verified by` or `Acceptance:` line, no test or bench status): tests and bench sheets point
to the requirement with their tag, not the other way round. `**Examples:**` (input → output) is optional.

`**Verification:**` is optional; without it, verification is `test`. The other values are `build` and `inspection`,
optionally followed by `—` and details: an automatic check that is not a test, for example
`**Verification:** build — AVR registers, checked in the disassembly and the AVR builds`.
The audit does not require a test for such requirements. A manual hardware check is no verification value: it is a
bench sheet (below).

`deprecated` is used only when a requirement was historically validated and implemented, then later
superseded. Requirements split before any commit are deleted without trace — they have no history.
A deprecated requirement replaced by another one carries an optional line after `**Status:**`:

```markdown
**Status:** deprecated

**Superseded by:** [FUNC-AUTH-LOGIN-002](functional.md#func-auth-login-002)
```

## audits/exclusions.yml

```yaml
exclusions:
  - id: AUTH-OVERLAP-001
    finding: "FUNC-AUTH-001 and FUNC-AUTH-002 overlap semantically"
    justification: "FUNC-AUTH-002 is intentionally a specialization of FUNC-AUTH-001 covering a distinct authentication provider."
    date: 2026-05-27
```

## Code-quality audit report

A code-quality audit is written by hand or by another tool, not by `/rbd-audit`. It is not a `docs/feedback.md` entry.

- Name: `audits/YYYY-MM-DD-code-quality-audit[-N].md` (`-2`, `-3`… for a second report the same day).
- First line under the title: `Audited commit: <full hash>`.
- Numbered findings, each with a `**Status:**` line:
  - `fixed, [REQ-ID](link), <commit hashes> (PR N)`: at least one commit hash; the requirement link is optional
    (audit check T9).
  - `open: <reason or decision>`.

An open finding in the newest code-quality report blocks pushes unless the report is listed in
`audits/exclusions.yml`.

```markdown
# Code-quality audit — 2026-12-14

Audited commit: 0123456789abcdef0123456789abcdef01234567

### 1. Duplicated retry loop in the uploader

**Status:** fixed, [TECH-UPLOAD-002](../requirements/technical.md#tech-upload-002), 4f2a9c1 (PR 52)

### 2. Global logger configured at import time

**Status:** open: kept until the CLI is split
```

## Commit Format

```text
# Standard — one requirement
req(FUNC-AUTH-LOGIN-001): add login requirement
test(FUNC-AUTH-LOGIN-001): integration test for email/password login
feat(FUNC-AUTH-LOGIN-001): implement email/password login
tech(TECH-DB-001): implement connection pooling
perf(PERF-API-001): optimize query response time
ui(UI-FORM-001): implement login form
conf(CONF-HTTP-TIMEOUT-001): set HTTP request timeout to 30s
plat(PLAT-COMM-001): implement the MQTT transport on the ESP32 Wi-Fi stack
arch(FUNC-AUTH-001): add AuthService and IUserRepository to component diagram
plan: add Jest/TypeScript tagging support to rbd config

# Range — cites every ID from FUNC-OREGON-001 to FUNC-OREGON-015
req(FUNC-OREGON-001..015): Oregon protocol requirements

# Multi-requirement (avoid — suggest splitting instead)
feat: shared authentication middleware

Requirements: FUNC-AUTH-LOGIN-001, FUNC-AUTH-SSO-001
```

## Empty requirements file template

When creating `requirements/<category>.md` during init:

```markdown
# <Category> Requirements

<!-- Requirements are added here during Phase 2 of the RBD workflow. -->
<!-- Format: req(ID): title -->
```

During init, create one file per category: `functional.md`, `technical.md`, `performance.md`, `ui.md`, `configuration.md`,
`platform.md`.

## Test Structure

### Given / When / Then

Every test function uses three comment sections as structural markers:

```python
@pytest.mark.req('FUNC-AUTH-LOGIN-001')
def test_login_returns_token_on_valid_credentials():
    # Given
    user = User(email="alice@example.com", password_hash=hash("secret"))
    db.save(user)

    # When
    result = auth_service.login("alice@example.com", "secret")

    # Then
    assert result.token is not None
    assert result.user_id == user.id
```

One `When` per test. If you need two actions, it is two tests.

### Parametrized tests

Use a parameter table when the requirement has multiple input/output cases.
The tag goes on the parametrized function, not on individual cases.

**Python (pytest):**

```python
@pytest.mark.req('FUNC-AUTH-LOGIN-001')
@pytest.mark.parametrize("email,password,expected_error", [
    ("alice@example.com", "wrong",   "invalid_credentials"),
    ("nobody@example.com", "secret", "user_not_found"),
    ("alice@example.com", "",        "password_required"),
], ids=["wrong-password", "unknown-user", "empty-password"])
def test_login_error_cases(email, password, expected_error):
    # Given
    db.save(User(email="alice@example.com", password_hash=hash("secret")))

    # When
    result = auth_service.login(email, password)

    # Then
    assert result.error == expected_error
```

**JavaScript (Jest/Vitest):**

```javascript
const cases = [
  { id: "wrong-password",  email: "alice@example.com",  password: "wrong",  error: "invalid_credentials" },
  { id: "unknown-user",    email: "nobody@example.com", password: "secret", error: "user_not_found" },
];

test.each(cases)("login error: $id — req:FUNC-AUTH-LOGIN-001", async ({ email, password, error }) => {
  // Given
  await db.save({ email: "alice@example.com", passwordHash: hash("secret") });

  // When
  const result = await authService.login(email, password);

  // Then
  expect(result.error).toBe(error);
});
```

Adding a new edge case = adding one row to the table. No new function, no duplication.

## Bench sheet

When a behaviour can only be checked by hand on the hardware (wiring, measurements, sleep current), its test file is a
bench sheet at `test_tagging.bench_sheets` (default `tests/bench/<ID>.md`), run by hand before each release. Its tag is one
`<!-- @req <ID> -->` line per requirement covered, at the top, whatever the test tagging convention.

```markdown
<!-- @req TECH-HAL-004 -->
# Bench — TECH-HAL-004 sleep current

**Requirement:** [TECH-HAL-004](../../requirements/technical.md#tech-hal-004)

## Equipment

- Multimeter in µA range, in series with the battery

## Setup

1. Flash the release build; disconnect the programmer.

## Steps

1. Power on, wait for the first transmission, then 10 s.
2. Read the current.

## Pass criteria

- Sleep current below 5 µA.

## Results

| Date | Release (tag / commit) | measurements | Pass | By | Notes |
|------|------------------------|--------------|------|----|-------|
| 2026-11-20 | v1.2.0 | 3.8 µA | ✅ | AL | |
```

Add one Results row per release run. `Pass` is `yes`/`✅` or `no`/`❌`.

### bring-up.md

`bring-up.md`, next to the sheets, is the release checklist: the order in which the sheets are run before each
release. `/rbd release <tag>` follows it.

```markdown
# Bench bring-up — release checklist

Run these sheets in order before tagging a release; record one Results row per sheet for the release.

1. [TECH-HAL-004 sleep current](TECH-HAL-004.md)
2. [FUNC-RADIO-002 transmission range](FUNC-RADIO-002.md)
```

## docs/feedback.md

Dated field and bench observations behind the requirements (FUNC-REQ-010). Requirements stay timeless; the evidence
lives here, newest last. Created by `requirement-analyst` with its first entry.

```markdown
# Feedback journal

Dated field and bench observations behind the requirements. Requirements state the timeless what and why; the
observations that led to them live here, newest last. A requirement may link here, but never copies a date or a
bench narrative.

## 2026-11-12 — Weak sensor rejected by the decoder

A weak sensor gave highs ~80 µs short and lows ~80 µs long; the 600 µs threshold rejected them (5 frames decoded vs
203 by a reference gateway over 2 h). The threshold moved to 732 µs.

Requirements: [FUNC-DECODE-004](../requirements/functional.md#func-decode-004)
```

## docs/architecture.md

Created during Phase 3 (first requirement). Updated after every requirement change.

```markdown
# Architecture

Last updated: YYYY-MM-DD — requirement: ID

## Component Diagram

```mermaid
graph TD
  ComponentA -->|IServiceX| ComponentB
  ComponentB -->|IRepositoryY| ComponentC
```

## Component Responsibilities

| Component | Responsibility | Requirement(s) |
|-----------|----------------|----------------|
| ComponentA | Handles authentication | FUNC-AUTH-001 |

## Dependency Injection Map

| Component | Receives | Interface | Requirement |
|-----------|----------|-----------|-------------|
| AuthService | UserRepository | IUserRepository | TECH-DI-001 |

## Requirement → Component Traceability

| Requirement | Component(s) | Notes |
|-------------|-------------|-------|
| FUNC-AUTH-001 | AuthService | entry point for login flow |

```text

`docs/architecture.md` is tracked separately from `plan-files.yml`. Every modification must have an `arch(ID):` commit where `ID` is the triggering requirement. The traceability agent checks this via T5.
