# Technical Requirements

---

### TECH-SCR-001

**Title:** Scripts use the Python standard library only  
**Status:** validated  
**Dependencies:** [FUNC-SCR-001](functional.md#func-scr-001), [FUNC-SCR-002](functional.md#func-scr-002), [FUNC-SCR-003](functional.md#func-scr-003)  
**Description:** The plugin's scripts run with `python3 -I` and the standard library only (no Pillow, no Selenium), on Linux and Windows (Git Bash).

### TECH-PATH-001

**Title:** Plugin files found from the skills  
**Status:** validated  
**Dependencies:** [FUNC-CHG-001](functional.md#func-chg-001), [FUNC-REV-001](functional.md#func-rev-001)  
**Description:** The skills reach the plugin's scripts, checklist and agent through `${CLAUDE_PLUGIN_ROOT}`, and fall back to the path two directories above the skill file when the variable is not expanded.

### TECH-TEST-001

**Title:** Self-tests of the scripts  
**Status:** validated  
**Dependencies:** [TECH-SCR-001](technical.md#tech-scr-001)  
**Description:** `sh tests/run.sh` runs the scripts' self-tests (metadata stripping on generated JPEG and PNG samples, S-expression parse / dump round trip, `html2pdf.py` compiles) and exits non-zero on the first failure.
