#!/usr/bin/env bash
# The orchestrator is split: skills/team/SKILL.md, the skeleton, holds what
# every turn needs, and skills/team/references/ holds one file per workflow,
# the orchestrator's moment files (clients, preflight, start, agent calls,
# closing) and the shared mechanics a step names. The split drifts silently:
# a workflow gains no file, a section creeps back into SKILL.md, a pointer
# names a file that was renamed, a file is left that nothing names, the
# skeleton loses its pointer to a moment file or outgrows MAX_SKILL, or the
# skeleton, one workflow and agent-calls.md together outgrow what a turn
# should load. This exits 1 and names the failure.
#
#   verify-team-references.sh      (run from anywhere; it locates the team
#                                   root from its own path)
#
# Workflow keys come from the sticky marker block in SKILL.md, transformed as
# checks/verify-role-consistency.sh transforms them: lower case, spaces as
# underscores. Sizes are counted with CR removed, so a CRLF checkout measures
# the committed size.
set -uo pipefail
export LC_ALL=C

cd "$(dirname "$0")/.." || exit 1

# 4.5.0: the sticky section describes the closed state, read every turn by design.
# 4.6.0: the Quick Fix rows in Step 0, the references table and the marker block.
# 4.8.0: the Review Changes rows in Step 0 and the references table, the advisory rule.
# 5.0.0: the team root line and the qualified role name a plugin needs.
# 5.1.0: skeleton split; the load counts SKILL.md, the largest workflow file and references/agent-calls.md, the files the hook names after a summary; set to the measured sum plus 600, rounded up to a hundred.
MAX_PER_TURN=32200
# 5.1.0: SKILL.md alone, the skeleton loaded on every turn; room for the next release's pointer is inside it.
MAX_SKILL=13700
# Moment files the skeleton itself must name; a workflow file naming them does not count.
SKELETON_REFS="clients preflight start agent-calls closing"
SKILL=skills/team/SKILL.md
REFS=skills/team/references
status=0
fail() { echo "FAIL: $*" >&2; status=1; }

# --- 1. the references directory exists -------------------------------------
if [ ! -d "$REFS" ]; then
  echo "FAIL: $REFS/ does not exist" >&2
  exit 1
fi
if [ ! -f "$SKILL" ]; then
  echo "FAIL: $SKILL not found" >&2
  exit 1
fi

# --- 2. one file per workflow -------------------------------------------------
wf_marker="$(tr -d '\r' < "$SKILL" | sed -n 's/^workflow={\(.*\)}.*/\1/p')"
keys="$(echo "$wf_marker" | tr '|' '\n' | sed 's/^ *//; s/ *$//' | grep -v '^$' | tr 'A-Z ' 'a-z_')"
if [ -z "$keys" ]; then
  fail "could not read the workflow enum from the marker block in $SKILL"
fi
workflow_files=""
for key in $keys; do
  found=0
  for f in "$REFS/$key.md" "$REFS/$key"-*.md; do
    [ -f "$f" ] || continue
    found=1
    workflow_files="$workflow_files $f"
  done
  [ "$found" = 1 ] || fail "no workflow file for $key: expected $REFS/$key.md or $REFS/$key-*.md"
done

# --- 3. no workflow section left in SKILL.md ----------------------------------
while IFS= read -r hit; do
  [ -n "$hit" ] || continue
  fail "$SKILL:$hit still holds a workflow section; it belongs in $REFS/"
done <<< "$(tr -d '\r' < "$SKILL" | grep -n '^## Workflow:')"

# --- 4. every named file exists; every file is named somewhere ------------------
for name in $(tr -d '\r' < "$SKILL" | grep -o 'references/[a-z_-]*\.md' | sed 's|^references/||' | sort -u); do
  [ -f "$REFS/$name" ] || fail "$SKILL names references/$name, which does not exist"
done
# A "Read first:" line in a reference names bare <name>.md files beside it.
for f in "$REFS"/*.md; do
  [ -f "$f" ] || continue
  for name in $(tr -d '\r' < "$f" | grep '^Read first:' | grep -o '[A-Za-z0-9_-]*\.md' | sort -u); do
    [ -f "$REFS/$name" ] || fail "$f names $name, which does not exist"
  done
done
for f in "$REFS"/*.md; do
  [ -f "$f" ] || continue
  name="${f##*/}"
  pat="(^|[^a-z_-])${name//./\\.}"
  reached=0
  if tr -d '\r' < "$SKILL" | grep -E "$pat" >/dev/null; then
    reached=1
  else
    for other in "$REFS"/*.md; do
      [ "$other" = "$f" ] && continue
      if tr -d '\r' < "$other" | grep -E "$pat" >/dev/null; then reached=1; break; fi
    done
  fi
  [ "$reached" = 1 ] || fail "$f is reachable from nowhere"
done

# --- 4b. the skeleton names each moment file --------------------------------
for name in $SKELETON_REFS; do
  tr -d '\r' < "$SKILL" | grep -F "references/$name.md" >/dev/null \
    || fail "$SKILL does not name references/$name.md; the skeleton must point to it"
done

# --- 5. per-turn load: the skeleton, the largest workflow file and agent-calls.md ---
skill_size="$(tr -d '\r' < "$SKILL" | wc -c | tr -d ' ')"
largest=""; largest_size=0
for f in $workflow_files; do
  s="$(tr -d '\r' < "$f" | wc -c | tr -d ' ')"
  if [ "$s" -gt "$largest_size" ]; then largest="$f"; largest_size="$s"; fi
done
calls_size=0
if [ -f "$REFS/agent-calls.md" ]; then
  calls_size="$(tr -d '\r' < "$REFS/agent-calls.md" | wc -c | tr -d ' ')"
fi
total=$(( skill_size + largest_size + calls_size ))
if [ "$total" -gt "$MAX_PER_TURN" ]; then
  fail "per-turn load $total exceeds $MAX_PER_TURN ($SKILL $skill_size + $largest $largest_size + $REFS/agent-calls.md $calls_size)"
fi

# --- 6. the skeleton's own size ---------------------------------------------
if [ "$skill_size" -gt "$MAX_SKILL" ]; then
  fail "$SKILL is $skill_size bytes, over MAX_SKILL $MAX_SKILL: move text to a file under $REFS/ and name it in the skeleton"
fi

[ "$status" = 0 ] && echo "team references: ok"
exit "$status"
