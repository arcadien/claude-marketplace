#!/usr/bin/env bash
# RBD pre-push gate — type: "command" PreToolUse hook
#
# Protocol: read JSON from stdin. Allow: exit 0 with JSON on stdout (at least {}).
# Block: exit 2 with the reason on stderr — Claude Code ignores stdout on exit 2 (TECH-HOOK-001).

set +e

INPUT=$(cat 2>/dev/null || true)

allow() { printf '{}'; exit 0; }
block() { printf '%s\n' "$1" >&2; exit 2; }

# Fast path: only act on commands that run git push (TECH-HOOK-001): at the start of the
# command or after a shell separator, optionally as git -C <dir>; not when it is only text
CMD_START='("command"[[:space:]]*:[[:space:]]*"|;|&&|[|]|\\n|[(`])'
GIT_PUSH='[[:space:]]*git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+push([[:space:]]|\\|"|$)'
if ! printf '%s' "$INPUT" | grep -qE "${CMD_START}${GIT_PUSH}" 2>/dev/null; then
  allow
fi

# Repository being pushed (TECH-HOOK-002): the last cd <dir> or git -C <dir> before push,
# resolved against the payload cwd, falling back to that cwd.
# shortcut: paths with spaces or escaped quotes are not parsed; use jq if they show up.
CWD=$(printf '%s' "$INPUT" | grep -oE '"cwd"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed -E 's/.*"([^"]*)"$/\1/')
[ -z "$CWD" ] && CWD=$PWD
CMD=$(printf '%s' "$INPUT" | grep -oE '"command"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' | head -1)
BEFORE_PUSH=$(printf '%s' "$CMD" | sed -E 's/[[:space:]]+push([[:space:]]|\\|"|$).*//')
# The hook runs before the command: a commit or amend chained before the push is not checked yet (FUNC-PUSH-002)
block_commit() {
  printf '%s' "$BEFORE_PUSH" | grep -qE 'git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+commit([[:space:]]|$)' \
    && block "$1 (commits checked as they were before this command: run git push in its own call)"
  block "$1"
}
TARGET=$(printf '%s' "$BEFORE_PUSH" \
  | grep -oE '(^|[";&|(`[:space:]]|\\n)(cd|-C)[[:space:]]+(\\"|'"'"')?[^[:space:];&|)`\\"'"'"']+' \
  | tail -1 | sed -E 's/.*(cd|-C)[[:space:]]+(\\"|'"'"')?//')
case "$TARGET" in
  "") TARGET=$CWD ;;
  "~"*) TARGET="$HOME${TARGET#\~}" ;;
  /*) ;;
  *) TARGET="$CWD/$TARGET" ;;
esac

REPO_ROOT=$(git -C "$TARGET" rev-parse --show-toplevel 2>/dev/null || true)
[ -z "$REPO_ROOT" ] && allow

# RBD projects, relative to the repository root ("." for the root): .rbd/config.yml at the root,
# else every tracked one in a subdirectory (monorepo)
if [ -f "$REPO_ROOT/.rbd/config.yml" ]; then
  PROJECTS="."
else
  PROJECTS=$(git -C "$REPO_ROOT" ls-files '*/.rbd/config.yml' 2>/dev/null | sed 's|/\.rbd/config\.yml$||')
  [ -z "$PROJECTS" ] && allow
fi
git() { command git -C "$REPO_ROOT" "$@"; }

BASE=$(git rev-parse --verify origin/HEAD 2>/dev/null \
    || git rev-parse --verify origin/main 2>/dev/null \
    || git rev-parse --verify main 2>/dev/null \
    || true)

[ -z "$BASE" ] && { printf '{"systemMessage":"Pre-push checks passed (no base ref)."}'; exit 0; }

# only commits about to be pushed (FUNC-PUSH-002): published history is never re-checked
RANGE=$(git rev-parse --verify -q "@{u}" 2>/dev/null || printf '%s' "$BASE")
COMMITS=$(git log --oneline --no-merges "$RANGE"..HEAD 2>/dev/null || true)

# projects_of <hash>: the projects holding files the commit changes, else all of them (TECH-HOOK-002)
projects_of() {
  [ "$PROJECTS" = "." ] && { printf '.\n'; return; }
  local found
  found=$(git diff-tree --no-commit-id --name-only -r --root "$1" 2>/dev/null | while IFS= read -r f; do
    printf '%s\n' "$PROJECTS" | while IFS= read -r p; do case "$f" in "$p"/*) printf '%s\n' "$p" ;; esac; done
  done | sort -u)
  printf '%s\n' "${found:-$PROJECTS}"
}

# config_list <key> <project>...: the [a, b] list of a .rbd/config.yml key, merged over the projects, as a|b
config_list() {
  local key=$1 p; shift
  for p in "$@"; do
    sed -n "s/^[[:space:]]*$key:[[:space:]]*\[\(.*\)\].*/\1/p" "$REPO_ROOT/$p/.rbd/config.yml" 2>/dev/null
  done | tr -d ' "'"'"'\r' | tr ',' '\n' | grep -v '^$' | sort -u | paste -sd'|' -
}

# ── 1. Audit check, for each project changed by the pushed commits ──────────
CHANGED_PROJECTS=$(printf '%s\n' "$COMMITS" | while read -r HASH _; do
  [ -n "$HASH" ] && projects_of "$HASH"; done | sort -u)
while IFS= read -r PROJECT; do
[ -z "$PROJECT" ] && continue
AUDITS_DIR="$REPO_ROOT/$PROJECT/audits"
if [ -d "$AUDITS_DIR" ]; then
  # audits are named YYYY-MM-DD-[<kind>-]audit.md, then -audit-2.md, -audit-3.md... the same day: sort -audit.md
  # as -audit-1.md, by kind (the name between the date and "audit"), and keep the newest of each kind
  # review reports (*-review-*.md) are not audit reports (FUNC-PUSH-001)
  NEWEST=$(ls "$AUDITS_DIR"/*-audit*.md 2>/dev/null \
    | awk '{ n = $0; sub(/.*\//, "", n); kind = substr(n, 12); sub(/audit(-[0-9]+)?\.md$/, "", kind)
             key = $0; sub(/-audit\.md$/, "-audit-1.md", key); print kind "\t" key "\t" $0 }' \
    | sort -V | awk -F'\t' '{ last[$1] = $3 } END { for (k in last) print last[k] }')
  while IFS= read -r REPORT; do
    [ -n "$REPORT" ] && grep -qiE "status.{0,5}open" "$REPORT" 2>/dev/null || continue
    EXCLUSIONS="$AUDITS_DIR/exclusions.yml"
    BASENAME=$(basename "$REPORT")
    if [ ! -f "$EXCLUSIONS" ] || ! grep -q "$BASENAME" "$EXCLUSIONS" 2>/dev/null; then
      block "RBD: open findings in $PROJECT/audits/$BASENAME — run /rbd-audit first"
    fi
  done <<< "$NEWEST"
fi
done <<< "$CHANGED_PROJECTS"

# ── 2. Commit format + requirement ID check, against the projects each commit changes ──
NEEDS_REQ='^(req|test|feat|tech|perf|ui|conf|plat|arch)[:(]'

# expand_ids: one ID per line on stdin; a range FUNC-X-001..015 becomes FUNC-X-001 to FUNC-X-015, same digit count
expand_ids() {
  local id prefix first last n
  while IFS= read -r id; do
    case "$id" in
      *..*)
        last=${id##*..}; id=${id%..*}; prefix=${id%-*}; first=${id##*-}
        for n in $(seq "$((10#$first))" "$((10#$last))"); do printf '%s-%0*d\n' "$prefix" "${#first}" "$n"; done ;;
      *) printf '%s\n' "$id" ;;
    esac
  done
}

# req_status <id> <requirement file>...: the **Status:** line under its "### <ID>" heading, empty when absent
req_status() {
  local id=$1; shift
  awk -v id="$id" '$0 == "### " id { found = 1; next }
    found && /^###/ { found = 0 }
    found && /^\*\*Status:\*\*/ { sub(/^\*\*Status:\*\*[[:space:]]*/, ""); sub(/[[:space:]]+$/, ""); print; exit }' \
    "$@" 2>/dev/null
}

while IFS= read -r LINE; do
  [ -z "$LINE" ] && continue
  HASH=$(printf '%s' "$LINE" | awk '{print $1}')
  MSG=$(printf '%s' "$LINE" | cut -d' ' -f2-)
  mapfile -t CPROJ < <(projects_of "$HASH")

  # extra_commit_prefixes: [hw, ...] in .rbd/config.yml (CONF-PREFIX-001)
  EXTRA=$(config_list extra_commit_prefixes "${CPROJ[@]}")
  VALID_PREFIX="^(req|test|feat|tech|perf|ui|conf|plat|arch|plan|chore|fix|docs|style|refactor${EXTRA:+|$EXTRA})[:(]"
  # draft_ok_prefixes: [test, ...]: these prefixes may also cite draft requirements (CONF-DRAFT-001)
  DRAFT_OK=$(config_list draft_ok_prefixes "${CPROJ[@]}")
  CATEGORIES=$(config_list categories "${CPROJ[@]}")
  REQ_ID_PATTERN="(${CATEGORIES:-FUNC|TECH|PERF|UI|CONF|PLAT})(-[A-Z0-9]+)*-[0-9]+"
  REQ_FILES=()
  for P in "${CPROJ[@]}"; do REQ_FILES+=("$REPO_ROOT/$P"/requirements/*.md); done

  if ! printf '%s' "$MSG" | grep -qE "$VALID_PREFIX" 2>/dev/null; then
    block_commit "RBD: $HASH has invalid prefix — $MSG"
  fi

  if printf '%s' "$MSG" | grep -qE "$NEEDS_REQ" 2>/dev/null; then
    IDS=$(printf '%s' "$MSG" | grep -oE "${REQ_ID_PATTERN}(\.\.[0-9]+)?" 2>/dev/null | expand_ids || true)
    [ -z "$IDS" ] && block_commit "RBD: $HASH needs a requirement ID — $MSG"
    case "$MSG" in req*) continue ;; esac  # a req commit may create or delete its requirement
    ALLOWED='validated|deprecated'
    [ -n "$DRAFT_OK" ] && printf '%s' "$MSG" | grep -qE "^($DRAFT_OK)[:(]" && ALLOWED='validated|deprecated|draft'
    for REQ_ID in $IDS; do
      STATUS=$(req_status "$REQ_ID" "${REQ_FILES[@]}")
      [ -z "$STATUS" ] && block_commit "RBD: $HASH references $REQ_ID not found in requirements/"
      printf '%s' "$STATUS" | grep -qxE "$ALLOWED" && continue
      [ "$STATUS" = draft ] && block_commit "RBD: $HASH references $REQ_ID with status draft, not validated: revalidate $REQ_ID with a req($REQ_ID): commit before pushing"
      block_commit "RBD: $HASH references $REQ_ID with status $STATUS, not validated"
    done
  fi
done <<< "$COMMITS"

printf '{"systemMessage":"Pre-push checks passed."}'; exit 0
