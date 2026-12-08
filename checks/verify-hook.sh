#!/usr/bin/env bash
# Exercises hooks/team-mode-prompt, hooks/session-start and hooks/guard-command
# against scratch project directories, directly, through hooks/run-hook.cmd,
# and through the commands hooks/hooks.json registers: the "command" form a
# harness runs under bash and the "powershell" form, as Claude Code and
# GitHub Copilot run them.
#
#   verify-hook.sh     (run from anywhere; it locates the team root from its own path)
#
# Each case builds a throwaway project, feeds a hook its payload on stdin
# (UserPromptSubmit, SessionStart or PreToolUse) with CLAUDE_PROJECT_DIR, or
# the COPILOT_* variables, pointing at it, and
# asserts on the text the hook prints. No JSON parser: the assertions are greps on the exact
# strings the skill and the harness depend on. The PowerShell cases run where
# a PowerShell exists (DREAM_TEAM_TEST_POWERSHELL, else pwsh, else
# powershell.exe) and print one skip line elsewhere. Exit 0 = every case passed,
# 1 = at least one failed; each failure names its case.
set -uo pipefail
export LC_ALL=C
# Copilot's variables switch the prompt hook's output form: a case sets them itself.
unset COPILOT_PROJECT_DIR COPILOT_PLUGIN_ROOT

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HOOK="$ROOT/hooks/team-mode-prompt"
GUARD="$ROOT/hooks/guard-command"
SESSION="$ROOT/hooks/session-start"
LAUNCHER="$ROOT/hooks/run-hook.cmd"
CONFIG="$ROOT/hooks/hooks.json"
TMP="$(mktemp -d)" || exit 1
trap 'rm -rf "$TMP"' EXIT

fails=0
fail() { echo "FAIL [$1] $2" >&2; fails=$((fails + 1)); }

# run CASE PROJECT PROMPT -> sets OUT and RC
run() {
  OUT="$(printf '{"session_id":"s","prompt":%s}' "$3" | CLAUDE_PROJECT_DIR="$2" bash "$HOOK")"; RC=$?
}
project() { local p="$TMP/$1"; mkdir -p "$p"; printf '%s' "$p"; }
marker() { # dir context_id phase
  mkdir -p "$1/.dream-team-tracking"
  printf 'context_id=%s\nworkflow=Bug Fix\nphase=%s\nlanguage=Russian\nstarted=2026-10-08\n' "$2" "$3" > "$1/.dream-team-tracking/.team-mode"
}
status() { # dir context_id first-line
  mkdir -p "$1/.dream-team-tracking/$2"
  printf '%s\n\n**Workflow:** Bug Fix\n' "$3" > "$1/.dream-team-tracking/$2/status.md"
}
is_exec() { # team-root path -> 0 when the file is executable
  # The index is authoritative: Git Bash derives -x from a shebang. A file in
  # no index (an installed plugin has no .git) falls back to -x; on Windows
  # shells that bit cannot be read, so an existing file passes with a note.
  local mode
  mode="$(git -C "$1" ls-files -s -- "$2" 2>/dev/null | head -1)"; mode="${mode%% *}"
  if [ -n "$mode" ]; then [ "$mode" = 100755 ]; return; fi
  [ -x "$1/$2" ] && return 0
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*)
      if [ -f "$1/$2" ]; then echo "note [exec-bit] $2 is in no git index; $(uname -s) cannot show its executable bit, not checked"; return 0; fi ;;
  esac
  return 1
}
# The guard's deny is one line in two forms: the top-level permissionDecision
# GitHub Copilot reads, then the hookSpecificOutput Claude Code reads.
DENY_TOP='{"permissionDecision":"deny","permissionDecisionReason":"'
DENY_NESTED='"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny"'
two_form_deny() { # TEXT [KEYWORD] -> 0 when TEXT is the deny in both forms, KEYWORD inside the first reason
  case "$1" in "$DENY_TOP"*"${2:-}"*"$DENY_NESTED"*) return 0 ;; esac
  return 1
}
two_form_deny '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"r"}}' \
  && fail deny-form "the nested form alone passes as the deny"
two_form_deny '{"permissionDecision":"deny","permissionDecisionReason":"r"}' \
  && fail deny-form "the top-level form alone passes as the deny"
two_form_deny '{"permissionDecision":"deny","permissionDecisionReason":"r","hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"r"}}' \
  || fail deny-form "the deny in both forms does not pass"

# 1. nothing to say
p="$(project empty)"
run empty "$p" '"hello"'
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail empty "expected silence, got exit $RC: $OUT"

# 2. open run, plain prompt
p="$(project open)"; marker "$p" bug_fix_x_2026-10-08 "3 Design"; status "$p" bug_fix_x_2026-10-08 "# Status: x"
run open "$p" '"hello"'
case "$OUT" in *'"hookEventName": "UserPromptSubmit"'*) ;; *) fail open "no hookEventName: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-ACTIVE*bug_fix_x_2026-10-08*"3 Design"*) ;; *) fail open "no active block: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-STALE*|*TEAM-LEGACY-STATE*) fail open "unexpected block: $OUT" ;; esac
# The block names the workflow's own file, so a summarised session reads it again.
case "$OUT" in *"skills/team/references/bug_fix.md"*) ;; *) fail open-workflow-file "the workflow's file is not named: $OUT" ;; esac
# So is SKILL.md: a skill loaded before a summary has no text left after it.
case "$OUT" in *"begins with a summary"*"skills/team/SKILL.md in full first"*) ;; *) fail open-skill-file "SKILL.md is not named: $OUT" ;; esac
# And so is agent-calls.md, read before the next Agent call: the model and handoff limits are there.
case "$OUT" in *"skills/team/references/agent-calls.md"*"before the next Agent call"*) ;; *) fail open-agent-calls-file "agent-calls.md is not named before the next Agent call: $OUT" ;; esac
printf 'context_id=bug_fix_x_2026-10-08\nworkflow=No Such Workflow\nphase=1\n' > "$p/.dream-team-tracking/.team-mode"
run open-unknown-workflow "$p" '"hello"'
case "$OUT" in *TEAM-MODE-ACTIVE*) ;; *) fail open-unknown-workflow "no active block: $OUT" ;; esac
case "$OUT" in *"skills/team/references/no_such_workflow.md"*|*"The steps of this workflow"*) fail open-unknown-workflow "a file that does not exist is named: $OUT" ;; esac
# SKILL.md exists whatever the marker's workflow line says: it is still named.
case "$OUT" in *"skills/team/SKILL.md in full first"*) ;; *) fail open-unknown-workflow-rereads "SKILL.md is not named: $OUT" ;; esac
case "$OUT" in *"skills/team/references/agent-calls.md"*) ;; *) fail open-unknown-workflow-rereads "agent-calls.md is not named: $OUT" ;; esac
# A workflow line that is not one of the eight names reaches no path.
for wf in 'Bug Fix ' 'Bug-Fix' '../references/bug_fix' 'bug_fix\..\quick_fix' 'Closing'; do
  printf 'context_id=bug_fix_x_2026-10-08\nworkflow=%s\nphase=1\n' "$wf" > "$p/.dream-team-tracking/.team-mode"
  run open-odd-workflow "$p" '"hello"'
  case "$OUT" in *"The steps of this workflow"*) fail open-odd-workflow "a workflow file is named for '$wf': $OUT" ;; esac
  case "$OUT" in *"skills/team/SKILL.md in full first"*) ;; *) fail open-odd-workflow "SKILL.md is not named for '$wf': $OUT" ;; esac
  case "$OUT" in *"skills/team/references/agent-calls.md"*) ;; *) fail open-odd-workflow "agent-calls.md is not named for '$wf': $OUT" ;; esac
done
# Each name of the marker's workflow list in skills/team/SKILL.md maps to its
# file, so a new workflow fails here until the hook's own list knows its key.
wf_names="$(sed -n 's/^workflow={\(.*\)}.*/\1/p' "$ROOT/skills/team/SKILL.md" \
  | tr '|' '\n' | sed 's/^ *//; s/ *$//' | grep -v '^$')"
[ -n "$wf_names" ] || fail open-workflow-map "could not read the workflow list of the marker in skills/team/SKILL.md"
while IFS= read -r wf; do
  [ -n "$wf" ] || continue
  key="$(printf '%s' "$wf" | tr 'A-Z ' 'a-z_')"
  printf 'context_id=bug_fix_x_2026-10-08\nworkflow=%s\nphase=1\n' "$wf" > "$p/.dream-team-tracking/.team-mode"
  run open-workflow-map "$p" '"hello"'
  case "$OUT" in *"skills/team/references/${key}.md"*) ;; *) fail open-workflow-map "no file named for '$wf': $OUT" ;; esac
  case "$OUT" in *"full text of the team skill is not in your context"*) ;; *) fail open-workflow-map "item 1 lost its wording: $OUT" ;; esac
done <<< "$wf_names"
marker "$p" bug_fix_x_2026-10-08 "3 Design"

# 3. slash prompt is never captured
run slash "$p" '"/team status"'
[ -z "$OUT" ] || fail slash "expected silence: $OUT"

# 4. whitespace before the slash, raw and JSON-escaped
run slash-space "$p" '"  /team status"'
[ -z "$OUT" ] || fail slash-space "expected silence: $OUT"
run slash-newline "$p" '"\n/team status"'
[ -z "$OUT" ] || fail slash-newline "expected silence: $OUT"

# 5. marker of a closed run (4.4.x marker, no state line): warm, never stale
p="$(project done)"; marker "$p" bug_fix_y_2026-10-08 "9 Close"; status "$p" bug_fix_y_2026-10-08 "# [DONE] 2026-10-08 — shipped"
run done "$p" '"hello"'
case "$OUT" in *TEAM-MODE-ACTIVE*|*TEAM-MODE-STALE*) fail done "closed run reported active or stale: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-CLOSED*bug_fix_y_2026-10-08*'result unknown'*'0 Verify by hand'*'references/follow-up.md'*) ;; *) fail done "no closed block: $OUT" ;; esac
case "$OUT" in *'rm -f .dream-team-tracking/.team-mode'*) fail done "closed block tells to delete the marker: $OUT" ;; esac
# The closed block names SKILL.md after a summary too, inside item 1 and before item 2.
case "$OUT" in *TEAM-MODE-CLOSED*"1. If the full text of the team skill is not in your context"*) ;; *) fail closed-skill-wording "item 1 lost its wording: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-CLOSED*"begins with a summary"*"skills/team/SKILL.md in full first"*"2. Read .dream-team-tracking/"*) ;; *) fail closed-skill-file "SKILL.md is not named in item 1: $OUT" ;; esac
# A closed run has no next step: no workflow file, though the marker's workflow is a valid name.
case "$OUT" in *"The steps of this workflow"*|*"skills/team/references/bug_fix.md"*) fail closed-no-workflow-file "a workflow file is named in the closed block: $OUT" ;; esac
# A closed run still makes Agent calls: agent-calls.md is named inside item 1, before item 2.
case "$OUT" in *TEAM-MODE-CLOSED*"skills/team/references/agent-calls.md"*"2. Read .dream-team-tracking/"*) ;; *) fail closed-agent-calls-file "agent-calls.md is not named in item 1: $OUT" ;; esac
run closed-slash "$p" '"/team status"'
[ -z "$OUT" ] || fail closed-slash "expected silence: $OUT"

# 6. marker of a run with no status.md
p="$(project nostatus)"; marker "$p" bug_fix_z_2026-10-08 "1 Clarify"
run nostatus "$p" '"hello"'
case "$OUT" in *TEAM-MODE-ACTIVE*) fail nostatus "run without status.md still active: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-STALE*bug_fix_z_2026-10-08*missing*) ;; *) fail nostatus "no stale block: $OUT" ;; esac
case "$OUT" in *"agent-calls.md"*) fail nostatus-no-agent-calls "the stale block names agent-calls.md: $OUT" ;; esac

# 6b. closed marker with every field
closed_marker() { # dir context_id result closed verify_open [parent]
  mkdir -p "$1/.dream-team-tracking"
  { printf 'context_id=%s\nworkflow=Bug Fix\nphase=9 Close\nstate=closed\nlanguage=Russian\nstarted=2026-10-20\nclosed=%s\nresult=%s\nverify_open=%s\n' "$2" "$4" "$3" "$5"
    [ -z "${6:-}" ] || printf 'parent=%s\n' "$6"; } > "$1/.dream-team-tracking/.team-mode"
}
p="$(project closed-fields)"; closed_marker "$p" bug_fix_c_2026-10-30 "COMMITTED abc1234" 2026-10-30 3 bug_fix_p_2026-10-20
status "$p" bug_fix_c_2026-10-30 "[DONE] 2026-10-30 — COMMITTED abc1234: fixed"
run closed-fields "$p" '"still broken on prod"'
case "$OUT" in *'Run bug_fix_c_2026-10-30 closed 2026-10-30 with result COMMITTED abc1234; 3 Verify by hand lines open; parent bug_fix_p_2026-10-20.'*) ;; *) fail closed-fields "closed sentence wrong: $OUT" ;; esac
case "$OUT" in *"full text of the team skill is not in your context"*"skills/team/SKILL.md in full first"*) ;; *) fail closed-fields-skill-file "SKILL.md is not named: $OUT" ;; esac
case "$OUT" in *"The steps of this workflow"*) fail closed-fields-skill-file "a workflow file is named in the closed block: $OUT" ;; esac
case "$OUT" in *"skills/team/references/agent-calls.md"*) ;; *) fail closed-fields-agent-calls-file "agent-calls.md is not named: $OUT" ;; esac
p="$(project closed-noparent)"; closed_marker "$p" bug_fix_n_2026-10-30 BUILT 2026-10-30 0
status "$p" bug_fix_n_2026-10-30 "[DONE] 2026-10-30 — BUILT: done"
run closed-noparent "$p" '"hello"'
case "$OUT" in *'0 Verify by hand lines open.'*) ;; *) fail closed-noparent "expected no parent clause: $OUT" ;; esac
case "$OUT" in *'parent'*) fail closed-noparent "parent clause without a parent: $OUT" ;; esac
# 6c. first lines closed by older teams in prose
p="$(project closed-prose-done)"; marker "$p" bugfix_a_2026-08-14 "9 Close"; status "$p" bugfix_a_2026-08-14 "**[DONE — 2026-08-14]** shipped"
run closed-prose-done "$p" '"hello"'
case "$OUT" in *TEAM-MODE-CLOSED*) ;; *) fail closed-prose-done "expected closed: $OUT" ;; esac
p="$(project closed-prose-complete)"; marker "$p" analyze_b_2026-08-11 "4 Close"; status "$p" analyze_b_2026-08-11 "# [Analyze] Complete — report written"
run closed-prose-complete "$p" '"hello"'
case "$OUT" in *TEAM-MODE-CLOSED*) ;; *) fail closed-prose-complete "expected closed: $OUT" ;; esac
p="$(project open-complete-word)"; marker "$p" bug_fix_o_2026-10-30 "5 Implement"; status "$p" bug_fix_o_2026-10-30 "# Status: Complete the import flow"
run open-complete-word "$p" '"hello"'
case "$OUT" in *TEAM-MODE-ACTIVE*) ;; *) fail open-complete-word "'Complete' without the dash must stay open: $OUT" ;; esac
p="$(project open-done-list)"; marker "$p" bug_fix_d_2026-10-30 "5 Implement"; status "$p" bug_fix_d_2026-10-30 "# Status: in progress; see [DONE-list]"
run open-done-list "$p" '"hello"'
case "$OUT" in *TEAM-MODE-ACTIVE*) ;; *) fail open-done-list "'[DONE' inside a word must stay open: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-CLOSED*) fail open-done-list "'[DONE' inside a word read as closed: $OUT" ;; esac

# 6d. a team root without skills/: neither block names SKILL.md or a workflow
#     file, and the rest of each block stays.
bare="$TMP/team without skills"; mkdir -p "$bare"
p="$(project noskills-open)"; marker "$p" bug_fix_s_2026-10-30 "3 Design"; status "$p" bug_fix_s_2026-10-30 "# Status: s"
OUT="$(printf '{"prompt":"hello"}' | CLAUDE_PLUGIN_ROOT="$bare" CLAUDE_PROJECT_DIR="$p" bash "$HOOK")"
case "$OUT" in *TEAM-MODE-ACTIVE*bug_fix_s_2026-10-30*"1. If the full text of the team skill is not in your context"*"2. Continue the existing run"*"</TEAM-MODE-ACTIVE>"*) ;; *) fail noskills-open "open block incomplete: $OUT" ;; esac
case "$OUT" in *"begins with a summary"*|*"SKILL.md"*|*"The steps of this workflow"*|*"skills/team/references/bug_fix.md"*|*"agent-calls.md"*) fail noskills-open "a file missing from the team root is named: $OUT" ;; esac
p="$(project noskills-closed)"; closed_marker "$p" bug_fix_t_2026-10-30 BUILT 2026-10-30 0
status "$p" bug_fix_t_2026-10-30 "[DONE] 2026-10-30 — BUILT: done"
OUT="$(printf '{"prompt":"hello"}' | CLAUDE_PLUGIN_ROOT="$bare" CLAUDE_PROJECT_DIR="$p" bash "$HOOK")"
case "$OUT" in *TEAM-MODE-CLOSED*bug_fix_t_2026-10-30*"1. If the full text of the team skill is not in your context"*"2. Read .dream-team-tracking/"*"</TEAM-MODE-CLOSED>"*) ;; *) fail noskills-closed "closed block incomplete: $OUT" ;; esac
case "$OUT" in *"begins with a summary"*|*"SKILL.md"*|*"The steps of this workflow"*|*"agent-calls.md"*) fail noskills-closed "a file missing from the team root is named: $OUT" ;; esac

# 7. legacy directory present: notice on every prompt, slash included, even when empty
p="$(project legacy)"; mkdir -p "$p/.claude-tracking"
run legacy "$p" '"hello"'
case "$OUT" in *TEAM-LEGACY-STATE*'.claude-tracking/'*'/team-setup'*) ;; *) fail legacy "no legacy block: $OUT" ;; esac
case "$OUT" in *'<TEAM-MODE-ACTIVE>'*) fail legacy "active block without a marker: $OUT" ;; esac
run legacy-slash "$p" '"/team fix the thing"'
case "$OUT" in *TEAM-LEGACY-STATE*) ;; *) fail legacy-slash "legacy block must survive a slash prompt: $OUT" ;; esac
marker "$p" bug_fix_w_2026-10-08 "2 Research"; status "$p" bug_fix_w_2026-10-08 "# Status: w"
run legacy-open "$p" '"hello"'
case "$OUT" in *TEAM-LEGACY-STATE*'<TEAM-MODE-ACTIVE>'*) ;; *) fail legacy-open "expected legacy then active: $OUT" ;; esac

# 8. JSON escaping of phase text
p="$(project escape)"; marker "$p" bug_fix_q_2026-10-08 '4.1 Batch "A" done \ next'; status "$p" bug_fix_q_2026-10-08 "# Status: q"
run escape "$p" '"hello"'
case "$OUT" in *'Batch \"A\" done \\ next'*) ;; *) fail escape "phase not escaped for JSON: $OUT" ;; esac
n="$(printf '%s' "$OUT" | tr -cd '"' | wc -c)"
[ $((n % 2)) -eq 0 ] || fail escape "odd number of double quotes in output"

# 9. the launcher reaches the same script
p="$(project launcher)"; marker "$p" bug_fix_l_2026-10-08 "3 Design"; status "$p" bug_fix_l_2026-10-08 "# Status: l"
OUT="$(printf '{"prompt":"hello"}' | CLAUDE_PROJECT_DIR="$p" bash "$LAUNCHER" team-mode-prompt)"
case "$OUT" in *TEAM-MODE-ACTIVE*bug_fix_l_2026-10-08*) ;; *) fail launcher "launcher output: $OUT" ;; esac

# 9b. the command hooks/hooks.json registers, as the harness runs it: under
#     bash, with CLAUDE_PLUGIN_ROOT naming the plugin directory and
#     CLAUDE_PROJECT_DIR the project. The directory name carries a space on
#     purpose: a plugin cache under a user name with a space must still run.
HOOKS_CMD="$(sed -n 's/^[[:space:]]*"command": "\(.*\)",$/\1/p' "$ROOT/hooks/hooks.json" 2>/dev/null | head -1 | sed 's/\\"/"/g')"
[ -n "$HOOKS_CMD" ] || fail hooks-cmd "no command line found in hooks/hooks.json"
team="$TMP/team root"; mkdir -p "$team/hooks"; cp "$ROOT/hooks/run-hook.cmd" "$ROOT/hooks/team-mode-prompt" "$team/hooks/"
OUT="$(cd "$p" && printf '{"prompt":"hello"}' | CLAUDE_PLUGIN_ROOT="$team" CLAUDE_PROJECT_DIR="$p" bash -c "$HOOKS_CMD" 2>&1)"
case "$OUT" in *TEAM-MODE-ACTIVE*bug_fix_l_2026-10-08*) ;; *) fail hooks-cmd-bash "hooks.json command under bash: $OUT" ;; esac

# 9b-1. the prompt hook under GitHub Copilot's variables prints its context
#       twice, top-level for the CLI and nested; under Claude Code's, the
#       nested form alone.
hook_cmd() { # script -> the registered "command" form, JSON-unescaped
  tr -d '\r' < "$CONFIG" | sed -n "s/^[[:space:]]*\"command\": \"\\(.*run-hook\\.cmd.* $1\\)\",\$/\\1/p" | head -1 | sed 's/\\"/"/g'
}
hook_powershell_cmd() { # script -> the registered "powershell" form, JSON-unescaped
  tr -d '\r' < "$CONFIG" | sed -n "s/^[[:space:]]*\"powershell\": \"\\(.*run-hook\\.cmd.* $1\\)\",\$/\\1/p" | head -1 | sed 's/\\"/"/g'
}
PROMPT_CMD="$(hook_cmd team-mode-prompt)"
copilot_prompt() { # PROMPT-JSON -> OUT, RC: the registered prompt command in project $p, as Copilot runs it
  OUT="$(cd "$p" && printf '{"prompt":%s}' "$1" | env -u CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT="$ROOT" COPILOT_PLUGIN_ROOT="$ROOT" COPILOT_PROJECT_DIR="$p" bash -c "$PROMPT_CMD" 2>&1)"; RC=$?
}
copilot_prompt '"hello"'
case "$OUT" in '{"additionalContext":"'*TEAM-MODE-ACTIVE*bug_fix_l_2026-10-08*'"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"'*TEAM-MODE-ACTIVE*) ;; *) fail prompt-copilot "Copilot needs the context top-level and nested: exit $RC: $OUT" ;; esac
OUT="$(cd "$p" && printf '{"prompt":"hello"}' | CLAUDE_PLUGIN_ROOT="$ROOT" CLAUDE_PROJECT_DIR="$p" bash -c "$PROMPT_CMD" 2>&1)"
case "$OUT" in '{"additionalContext"'*) fail prompt-claude "Claude Code must get the nested form alone: $OUT" ;; esac
case "$OUT" in *'"hookEventName": "UserPromptSubmit"'*TEAM-MODE-ACTIVE*bug_fix_l_2026-10-08*) ;; *) fail prompt-claude "no nested context: $OUT" ;; esac
copilot_prompt '"/team status"'
case "$OUT" in *TEAM-MODE-ACTIVE*) fail prompt-copilot-slash "a slash command must not be overridden in Copilot: $OUT" ;; esac
OUT="$(cd "$p" && printf '{"prompt":"hello"}' | CLAUDE_PLUGIN_ROOT="$ROOT" COPILOT_PLUGIN_ROOT="$ROOT" CLAUDE_PROJECT_DIR="$p" bash -c "$PROMPT_CMD" 2>&1)"
case "$OUT" in '{"additionalContext":"'*TEAM-MODE-ACTIVE*bug_fix_l_2026-10-08*'"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"'*) ;; *) fail prompt-copilot-plugin-root "COPILOT_PLUGIN_ROOT alone must raise both forms: $OUT" ;; esac

# 9b-2. hooks/hooks.json registers each event with its script through the
#       launcher, in the "command" form; the guard only for Bash.
for pair in UserPromptSubmit:team-mode-prompt SessionStart:session-start PreToolUse:guard-command; do
  ev="${pair%%:*}" sc="${pair#*:}"
  tr -d '\r' < "$CONFIG" | sed -n "/\"$ev\"/,/\]/p" | grep '"command":' | grep -q "run-hook\.cmd.* $sc\"" || fail config "$ev does not run $sc"
  [ -n "$(hook_cmd "$sc")" ] || fail config "no command for $sc"
  [ -n "$(hook_powershell_cmd "$sc")" ] || fail config "no PowerShell command for $sc"
done
tr -d '\r' < "$CONFIG" | sed -n '/"PreToolUse"/,/\]/p' | grep -q '"matcher": "Bash"' || fail config "PreToolUse matcher is not Bash"

# 9b-3. every entry carries a "powershell" form beside its "command" (GitHub
#       Copilot runs it on Windows): it names the entry's own script, and it is
#       not the entry's last key, so it ends with a comma as the "command" line
#       does. Read statically, so it speaks where no PowerShell exists.
powershell_rule() { # hooks.json path -> one line per problem; nothing when every entry is right
  local text pair ev sc range ps n_cmd n_ps
  text="$(tr -d '\r' < "$1")"
  for pair in UserPromptSubmit:team-mode-prompt SessionStart:session-start PreToolUse:guard-command; do
    ev="${pair%%:*}" sc="${pair#*:}"
    range="$(printf '%s\n' "$text" | sed -n "/\"$ev\"/,/\]/p")"
    ps="$(printf '%s\n' "$range" | grep '^[[:space:]]*"powershell":')"
    if [ -z "$ps" ]; then echo "$ev has no powershell form"; continue; fi
    printf '%s\n' "$ps" | grep -q "run-hook\.cmd.* $sc\"" || echo "$ev: the powershell form does not run $sc"
    printf '%s\n' "$ps" | grep -q '",$' || echo "$ev: the powershell form is the entry's last key"
  done
  n_cmd="$(printf '%s\n' "$text" | grep -c '^[[:space:]]*"command":')"
  n_ps="$(printf '%s\n' "$text" | grep -c '^[[:space:]]*"powershell":')"
  [ "$n_cmd" = "$n_ps" ] || echo "$n_cmd command forms, $n_ps powershell forms"
}
problems="$(powershell_rule "$CONFIG")"
[ -z "$problems" ] || fail config-powershell "hooks/hooks.json: $problems"
tr -d '\r' < "$CONFIG" | sed '/"powershell":.*session-start/d' > "$TMP/hooks-ps-missing.json"
case "$(powershell_rule "$TMP/hooks-ps-missing.json")" in *"SessionStart has no powershell form"*) ;; *) fail config-powershell-missing "an entry without a powershell form passes the rule" ;; esac
tr -d '\r' < "$CONFIG" | sed '/"powershell":/s/ guard-command",$/ team-mode-prompt",/' > "$TMP/hooks-ps-other.json"
case "$(powershell_rule "$TMP/hooks-ps-other.json")" in *"PreToolUse: the powershell form does not run guard-command"*) ;; *) fail config-powershell-other "a powershell form naming another script passes the rule" ;; esac
tr -d '\r' < "$CONFIG" | awk '/"powershell":.*guard-command/ { ps = $0; sub(/,$/, "", ps); next }
  /"statusMessage": "Dream Team guard"/ { print $0 ","; print ps; next } { print }' > "$TMP/hooks-ps-last.json"
case "$(powershell_rule "$TMP/hooks-ps-last.json")" in *"PreToolUse: the powershell form is the entry's last key"*) ;; *) fail config-powershell-last "a powershell form that is the entry's last key passes the rule" ;; esac

# 9b-4. the "powershell" forms, run by a PowerShell from a plugin directory
#       whose name has a space: the host is DREAM_TEAM_TEST_POWERSHELL, else
#       pwsh, else powershell.exe; without one the cases are skipped.
ps="${DREAM_TEAM_TEST_POWERSHELL:-}"
if [ -z "$ps" ]; then
  ps="$(command -v pwsh || command -v powershell.exe || true)"
fi
if [ -n "$ps" ] && "$ps" -NoProfile -NonInteractive -Command '$null' >/dev/null 2>&1; then
  ps_root="$TMP/plugin with spaces"
  mkdir -p "$ps_root/hooks"
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) cp "$LAUNCHER" "$ps_root/hooks/run-hook.cmd" ;;
    *) { printf '#!/usr/bin/env bash\n'; cat "$LAUNCHER"; } > "$ps_root/hooks/run-hook.cmd" ;;
  esac
  chmod +x "$ps_root/hooks/run-hook.cmd"
  cp "$HOOK" "$GUARD" "$SESSION" "$ps_root/hooks/"
  ps_env_root="$ps_root"
  if command -v cygpath >/dev/null 2>&1; then ps_env_root="$(cygpath -w "$ps_root")"; fi
  OUT="$(printf '{"prompt":"hello"}' | CLAUDE_PLUGIN_ROOT="$ps_env_root" CLAUDE_PROJECT_DIR="$p" "$ps" -NoProfile -NonInteractive -Command "$(hook_powershell_cmd team-mode-prompt)" 2>&1)"; RC=$?
  case "$RC:$OUT" in 0:*TEAM-MODE-ACTIVE*bug_fix_l_2026-10-08*) ;; *) fail powershell-prompt "exit $RC: $OUT" ;; esac
  OUT="$(printf '{}' | env -u CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT="$ps_env_root" COPILOT_PLUGIN_ROOT="$ps_env_root" COPILOT_PROJECT_DIR="$p" "$ps" -NoProfile -NonInteractive -Command "$(hook_powershell_cmd session-start)" 2>&1)"; RC=$?
  case "$RC:$OUT" in 0:*TEAM-MODE-ACTIVE*bug_fix_l_2026-10-08*) ;; *) fail powershell-session "exit $RC: $OUT" ;; esac
  OUT="$(printf '{"tool_name":"Bash","tool_input":{"command":"git push --force origin x"}}' | env -u CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT="$ps_env_root" COPILOT_PLUGIN_ROOT="$ps_env_root" COPILOT_PROJECT_DIR="$p" "$ps" -NoProfile -NonInteractive -Command "$(hook_powershell_cmd guard-command)" 2>&1)"; RC=$?
  [ "$RC" = 0 ] && two_form_deny "$OUT" 'force push' || fail powershell-guard "exit $RC: $OUT"
elif [ -n "${DREAM_TEAM_TEST_POWERSHELL:-}" ]; then
  fail powershell "DREAM_TEAM_TEST_POWERSHELL names a PowerShell that does not run: $ps"
else
  echo "hook: PowerShell tests skipped (PowerShell unavailable)"
fi

# 9b-5. a non-ASCII path in the payload reaches the guard intact through the
#       "powershell" form: re-encoded as "?" it reads as a glob and an allowed
#       rm is denied. Windows PowerShell only, called by name; the name is
#       built from octal escapes. The force push first shows the guard runs
#       on this path at all, since the launcher is silent when it does not.
if command -v powershell.exe >/dev/null 2>&1; then
  utf8_root="$ROOT"
  if command -v cygpath >/dev/null 2>&1; then utf8_root="$(cygpath -w "$ROOT")"; fi
  name="$(printf 'caf\303\251-d\303\274n')"
  OUT="$(cd "$p" && printf '{"tool_name":"Bash","tool_input":{"command":"git push --force"}}' \
    | env -u CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT="$utf8_root" COPILOT_PLUGIN_ROOT="$utf8_root" COPILOT_PROJECT_DIR="$p" powershell.exe -NoProfile -NonInteractive -Command "$(hook_powershell_cmd guard-command)" 2>&1)"; RC=$?
  [ "$RC" = 0 ] && two_form_deny "$OUT" 'force push' || fail powershell-guard-non-ascii "the guard did not run through the powershell form: exit $RC: $OUT"
  OUT="$(cd "$p" && printf '{"tool_name":"Bash","tool_input":{"command":"rm -r ./%s"}}' "$name" \
    | env -u CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT="$utf8_root" COPILOT_PLUGIN_ROOT="$utf8_root" COPILOT_PROJECT_DIR="$p" powershell.exe -NoProfile -NonInteractive -Command "$(hook_powershell_cmd guard-command)" 2>&1)"; RC=$?
  [ "$RC" = 0 ] && [ -z "$OUT" ] || fail powershell-guard-non-ascii "non-ASCII path in an allowed rm: expected silence, got exit $RC: $OUT"
else
  echo "skip [powershell-guard-non-ascii] powershell.exe not found"
fi

# 9c. the hook files are committed executable: hooks/hooks.json runs the
#     launcher directly, and outside Windows a launcher without the bit does
#     not run. The helper itself is checked against a scratch index first.
r="$TMP/exec-index"; mkdir -p "$r"
printf '#!/usr/bin/env bash\n' > "$r/plain"; printf '#!/usr/bin/env bash\n' > "$r/marked"
if git -C "$r" init -q 2>/dev/null && git -C "$r" add plain marked 2>/dev/null \
  && git -C "$r" update-index --chmod=-x plain && git -C "$r" update-index --chmod=+x marked; then
  is_exec "$r" plain && fail exec-bit-index "a file indexed 100644 read as executable"
  is_exec "$r" marked || fail exec-bit-index "a file indexed 100755 read as not executable"
  is_exec "$r" absent && fail exec-bit-index "a missing file read as executable"
else
  fail exec-bit-index "could not build a scratch git index"
fi
for s in team-mode-prompt session-start guard-command run-hook.cmd; do
  is_exec "$ROOT" "hooks/$s" || fail exec-bit "hooks/$s is not executable"
done

# 9d. session-start carries the run into a new session, in every client: one
#     line with the context top-level and nested; its closed-run test mirrors
#     the prompt hook's cases 5 to 7.
copilot_session() { # PROJECT -> OUT, RC: the registered command, as Copilot runs it
  OUT="$(cd "$1" && printf '{}' | env -u CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT="$ROOT" COPILOT_PLUGIN_ROOT="$ROOT" COPILOT_PROJECT_DIR="$1" bash -c "$(hook_cmd session-start)" 2>&1)"; RC=$?
}
p="$(project launcher)" # the open run of case 9
OUT="$(printf '{}' | CLAUDE_PROJECT_DIR="$p" bash "$SESSION" 2>&1)"
case "$OUT" in *'"hookSpecificOutput":{"hookEventName":"SessionStart"'*TEAM-MODE-ACTIVE*) ;; *) fail session-claude "no Claude Code session context: $OUT" ;; esac
copilot_session "$p"
case "$OUT" in '{"additionalContext":"'*TEAM-MODE-ACTIVE*bug_fix_l_2026-10-08*"$ROOT/skills/team/SKILL.md"*'"hookSpecificOutput":{"hookEventName":"SessionStart"'*) ;; *) fail session-open "exit $RC: $OUT" ;; esac
OUT="$(cd "$p" && printf '{"hook_event_name":"SessionStart","cwd":"%s","source":"startup"}' "$p" \
  | env -u CLAUDE_PROJECT_DIR -u COPILOT_PROJECT_DIR -u COPILOT_PLUGIN_ROOT CLAUDE_PLUGIN_ROOT="$ROOT" bash -c "$(hook_cmd session-start)" 2>&1)"; RC=$?
case "$RC:$OUT" in '0:{"additionalContext":"'*TEAM-MODE-ACTIVE*bug_fix_l_2026-10-08*) ;; *) fail session-without-copilot-env "no context from the project directory: exit $RC: $OUT" ;; esac
n="$(printf '%s' "$OUT" | tr -cd '"' | wc -c)"
[ $((n % 2)) -eq 0 ] || fail session-open "odd number of double quotes in output"
p="$(project session-closed)"; closed_marker "$p" bug_fix_s_2026-10-30 BUILT 2026-10-30 2
status "$p" bug_fix_s_2026-10-30 "[DONE] 2026-10-30 — BUILT: fixed"
copilot_session "$p"
case "$OUT" in *TEAM-MODE-CLOSED*'Run bug_fix_s_2026-10-30 closed 2026-10-30 with result BUILT; 2 Verify by hand lines open.'*'references/follow-up.md'*'references/closing.md'*) ;; *) fail session-closed "exit $RC: $OUT" ;; esac
p="$(project session-done)"; marker "$p" bug_fix_y_2026-10-08 "9 Close"; status "$p" bug_fix_y_2026-10-08 "# [DONE] 2026-10-08 — shipped"
copilot_session "$p"
case "$OUT" in *TEAM-MODE-ACTIVE*|*TEAM-MODE-STALE*) fail session-done "closed run without state=closed reported active or stale: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-CLOSED*bug_fix_y_2026-10-08*'result unknown'*) ;; *) fail session-done "no closed block: $OUT" ;; esac
p="$(project session-legacy-done)"; marker "$p" bugfix_a_2026-08-14 "9 Close"; status "$p" bugfix_a_2026-08-14 "**[DONE — 2026-08-14]** shipped"
copilot_session "$p"
case "$OUT" in *TEAM-MODE-CLOSED*) ;; *) fail session-legacy-done "expected closed: $OUT" ;; esac
p="$(project session-legacy-complete)"; marker "$p" analyze_b_2026-08-11 "4 Close"; status "$p" analyze_b_2026-08-11 "# [Analyze] Complete — report written"
copilot_session "$p"
case "$OUT" in *TEAM-MODE-CLOSED*) ;; *) fail session-legacy-complete "expected closed: $OUT" ;; esac
p="$(project session-open-done-list)"; marker "$p" bug_fix_d_2026-10-30 "5 Implement"; status "$p" bug_fix_d_2026-10-30 "# Status: in progress; see [DONE-list]"
copilot_session "$p"
case "$OUT" in *TEAM-MODE-ACTIVE*) ;; *) fail session-open-done-list "'[DONE' inside a word must stay open: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-CLOSED*) fail session-open-done-list "'[DONE' inside a word read as closed: $OUT" ;; esac
p="$(project session-open-complete-word)"; marker "$p" bug_fix_o_2026-10-30 "5 Implement"; status "$p" bug_fix_o_2026-10-30 "# Status: Complete the import flow"
copilot_session "$p"
case "$OUT" in *TEAM-MODE-ACTIVE*) ;; *) fail session-open-complete-word "'Complete' without the dash must stay open: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-CLOSED*) fail session-open-complete-word "'Complete' without the dash read as closed: $OUT" ;; esac
p="$(project session-nostatus)"; marker "$p" bug_fix_z_2026-10-08 "1 Clarify"
copilot_session "$p"
case "$OUT" in *TEAM-MODE-ACTIVE*|*TEAM-MODE-CLOSED*) fail session-nostatus "run without status.md reported active or closed: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-STALE*bug_fix_z_2026-10-08*missing*) ;; *) fail session-nostatus "no stale block: $OUT" ;; esac
p="$(project session-closed-nostatus)"; closed_marker "$p" bug_fix_m_2026-10-30 BUILT 2026-10-30 0
copilot_session "$p"
case "$OUT" in *TEAM-MODE-STALE*bug_fix_m_2026-10-30*missing*) ;; *) fail session-closed-nostatus "no stale block: $OUT" ;; esac
p="$(project session-empty)"
copilot_session "$p"
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail session-empty "expected silence, got exit $RC: $OUT"
legacy_dir="$p/.claude-tracking"; mkdir -p "$legacy_dir"
copilot_session "$p"
case "$OUT" in *TEAM-LEGACY-STATE*'/team-setup'*) ;; *) fail session-legacy "no legacy block: $OUT" ;; esac
# an old in-project install keeps its own hooks: run from the plugin, the
# session hook is silent beside it, an open run and the legacy directory
# included; run as that install's own copy, it still speaks
p="$(project session-old-install)"; marker "$p" bug_fix_v_2026-11-20 "5 Implement"; status "$p" bug_fix_v_2026-11-20 "# Status: v"
mkdir -p "$p/.claude"; cp "$ROOT/team-manifest.json" "$p/.claude/team-manifest.json"
OUT="$(cd "$p" && printf '{}' | CLAUDE_PLUGIN_ROOT="$ROOT" CLAUDE_PROJECT_DIR="$p" bash -c "$(hook_cmd session-start)" 2>&1)"; RC=$?
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail session-old-install "expected silence beside an old install, got exit $RC: $OUT"
copilot_session "$p"
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail session-old-install "expected silence under Copilot's variables, got exit $RC: $OUT"
legacy_dir="$p/.claude-tracking"; mkdir -p "$legacy_dir"
copilot_session "$p"
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail session-old-install-legacy "expected silence beside an old install with a legacy directory, got exit $RC: $OUT"
mkdir -p "$p/.claude/hooks"; cp "$SESSION" "$p/.claude/hooks/"
OUT="$(printf '{}' | CLAUDE_PROJECT_DIR="$p" bash "$p/.claude/hooks/session-start" 2>&1)"
case "$OUT" in *TEAM-MODE-ACTIVE*bug_fix_v_2026-11-20*) ;; *) fail session-in-project "the in-project copy lost its session context: $OUT" ;; esac

# 10. inbox due: only on a /team <task> prompt, only when the check says so
# The team root (hooks, checks, manifest) is a directory of its own, "<project>.team",
# as a plugin's is; the project holds only its knowledge and its run state.
inbox_project() { # name LEARNINGS-body -> project path with a knowledge dir; its team root is "<path>.team"
  local p; p="$(project "$1")"
  mkdir -p "$p/.claude/knowledge/learnings" "$p.team/checks" "$p.team/hooks"
  cp "$ROOT/team-manifest.json" "$p.team/team-manifest.json"
  cp "$ROOT/checks/verify-learnings-inbox.sh" "$p.team/checks/"
  cp "$ROOT/hooks/team-mode-prompt" "$ROOT/hooks/guard-command" "$p.team/hooks/"
  printf '%s\n' "$2" > "$p/.claude/knowledge/LEARNINGS.md"
  printf '%s' "$p"
}
run_deployed() { # CASE PROJECT PROMPT: runs the hook from the team root, as the harness does
  OUT="$(printf '{"prompt":%s}' "$3" | CLAUDE_PLUGIN_ROOT="$2.team" CLAUDE_PROJECT_DIR="$2" bash "$2.team/hooks/team-mode-prompt")"; RC=$?
}
due_body='# Inbox

## Index

| Date | Title | Tags |
|------|-------|------|
| 2026-10-01 | A trap | tag |
'
p="$(inbox_project inbox-due "$due_body")"
printf '## [2026-10-01] A trap\n- **Tags:** tag\n[PROMOTE] PROJECT-RULES.md — do the thing\n' > "$p/.claude/knowledge/learnings/2026-10-01-a-trap.md"
run_deployed inbox-due "$p" '"/team fix the crash"'
case "$OUT" in *TEAM-INBOX-DUE*'1 pending marks'*'references/knowledge-refresh.md'*'refresh now / continue'*) ;; *) fail inbox-due "expected the inbox block: $OUT" ;; esac
# the reference is named under the team root, never under the project's .claude/
case "$OUT" in *"${p##*/}.team/skills/team/references/knowledge-refresh.md"*) ;; *) fail inbox-due-root "reference not named under the team root: $OUT" ;; esac
case "$OUT" in *'.claude/skills/'*) fail inbox-due-root "reference still named under .claude/: $OUT" ;; esac
run_deployed inbox-due-plain "$p" '"hello"'
case "$OUT" in *TEAM-INBOX-DUE*) fail inbox-due-plain "inbox block on a plain prompt: $OUT" ;; esac
run_deployed inbox-due-status "$p" '"/team status"'
case "$OUT" in *TEAM-INBOX-DUE*) fail inbox-due-status "inbox block on /team status: $OUT" ;; esac
# the qualified command name starts a run too, and its status form does not
run_deployed full-name "$p" '"/dream-team:team fix the crash"'
case "$OUT" in *TEAM-INBOX-DUE*'1 pending marks'*) ;; *) fail full-name "no inbox block on /dream-team:team <task>: $OUT" ;; esac
run_deployed full-name-status "$p" '"/dream-team:team status"'
case "$OUT" in *TEAM-INBOX-DUE*) fail full-name-status "inbox block on /dream-team:team status: $OUT" ;; esac
# without CLAUDE_PLUGIN_ROOT the hook finds the team root from its own place and prints no rootless path
OUT="$(printf '{"prompt":"/team fix the crash"}' | env -u CLAUDE_PLUGIN_ROOT CLAUDE_PROJECT_DIR="$p" bash "$p.team/hooks/team-mode-prompt")"
case "$OUT" in *TEAM-INBOX-DUE*"${p##*/}.team/skills/team/references/knowledge-refresh.md"*) ;; *) fail no-env "no inbox block, or no team root in it, without CLAUDE_PLUGIN_ROOT: $OUT" ;; esac
case "$OUT" in *' /skills/'*|*' /checks/'*) fail no-env "a path with an empty team root: $OUT" ;; esac

# 10b. an old in-project install is still in charge of its project: the plugin's
#      hooks stay out of its way. The prompt hook says so once the developer
#      reaches for the team, and is silent otherwise, an open run included; the
#      guard denies nothing, because the old install's own guard still does.
p="$(inbox_project old-install "$due_body")"; marker "$p" bug_fix_o_2026-11-20 "5 Implement"; status "$p" bug_fix_o_2026-11-20 "# Status: o"
cp "$ROOT/team-manifest.json" "$p/.claude/team-manifest.json"
run_deployed old-install-plain "$p" '"hello"'
[ -z "$OUT" ] || fail old-install-plain "expected silence beside an old install: $OUT"
run_deployed old-install-team "$p" '"/team fix the crash"'
case "$OUT" in *TEAM-OLD-INSTALL*'/dream-team:team-setup'*) ;; *) fail old-install-team "no old-install block on /team: $OUT" ;; esac
case "$OUT" in *TEAM-MODE-ACTIVE*|*TEAM-INBOX-DUE*) fail old-install-team "another block beside the old-install block: $OUT" ;; esac
run_deployed old-install-full "$p" '"/dream-team:team fix the crash"'
case "$OUT" in *TEAM-OLD-INSTALL*) ;; *) fail old-install-full "no old-install block on /dream-team:team: $OUT" ;; esac
OUT="$(printf '{"tool_name":"Bash","tool_input":{"command":"git push --force"}}' | CLAUDE_PLUGIN_ROOT="$p.team" CLAUDE_PROJECT_DIR="$p" bash "$p.team/hooks/guard-command" 2>&1)"
[ -z "$OUT" ] || fail old-install-guard "the plugin's guard spoke beside an old install: $OUT"
# the command that removes the old install must not be told to remove nothing
run_deployed old-install-setup "$p" '"/dream-team:team-setup"'
[ -z "$OUT" ] || fail old-install-setup "a block on the prompt that removes the old install: $OUT"
case "$(run_deployed x "$p" '"/dream-team:team fix the crash"'; printf '%s' "$OUT")" in *'no run'*) ;; *) fail old-install-no-run "the block does not say to start no run through the plugin" ;; esac

# 10c. the in-project copy itself, updated in place to a version that is a
#      plugin (a pull inside .claude/): its hooks are the project's only ones,
#      so they must keep working, the guard above all, and the prompt hook says
#      what to do when the developer reaches for the team.
p="$(project in-project)"; marker "$p" bug_fix_i_2026-11-20 "5 Implement"; status "$p" bug_fix_i_2026-11-20 "# Status: i"
mkdir -p "$p/.claude/hooks" "$p/.claude/knowledge"
cp "$ROOT/team-manifest.json" "$p/.claude/team-manifest.json"
cp "$ROOT/hooks/team-mode-prompt" "$ROOT/hooks/guard-command" "$ROOT/hooks/run-hook.cmd" "$p/.claude/hooks/"
OUT="$(printf '{"prompt":"hello"}' | env -u CLAUDE_PLUGIN_ROOT CLAUDE_PROJECT_DIR="$p" bash "$p/.claude/hooks/team-mode-prompt")"
case "$OUT" in *TEAM-MODE-ACTIVE*bug_fix_i_2026-11-20*) ;; *) fail in-project-sticky "the in-project copy lost sticky mode: $OUT" ;; esac
OUT="$(printf '{"tool_name":"Bash","tool_input":{"command":"git push --force"}}' | env -u CLAUDE_PLUGIN_ROOT CLAUDE_PROJECT_DIR="$p" bash "$p/.claude/hooks/guard-command" 2>&1)"
two_form_deny "$OUT" || fail in-project-guard "the in-project copy lost its guard: $OUT"
OUT="$(printf '{"prompt":"/team fix the crash"}' | env -u CLAUDE_PLUGIN_ROOT CLAUDE_PROJECT_DIR="$p" bash "$p/.claude/hooks/team-mode-prompt")"
case "$OUT" in *TEAM-OLD-INSTALL*'plugin'*'/dream-team:team-setup'*) ;; *) fail in-project-team "no instruction to move to the plugin on /team: $OUT" ;; esac

# 11. inbox clean: silence
p="$(inbox_project inbox-clean "$due_body")"
run_deployed inbox-clean "$p" '"/team fix the crash"'
[ -z "$OUT" ] || fail inbox-clean "expected silence: $OUT"

# 12. inbox check cannot read its limits (old manifest): silence, never a false "due"
p="$(inbox_project inbox-old "$due_body")"
sed -i 's/"learningsIndexMaxRows": [0-9]*,/"learningsIndexMaxRowsX": 30,/' "$p.team/team-manifest.json"
printf '## [2026-10-01] A trap\n- **Tags:** tag\n[PROMOTE] PROJECT-RULES.md — do the thing\n' > "$p/.claude/knowledge/learnings/2026-10-01-a-trap.md"
run_deployed inbox-old "$p" '"/team fix the crash"'
[ -z "$OUT" ] || fail inbox-old "expected silence on exit 2: $OUT"

# 12b. scaffold knowledge on a project that has content: only on a /team <task> prompt, only on exit 1
scaffold_project() { # name -> deployed project with a clean inbox and a scaffold PROJECT-OVERVIEW.md
  local p; p="$(inbox_project "$1" "$due_body")"
  cp "$ROOT/checks/verify-knowledge-scaffold.sh" "$p.team/checks/"
  printf '%s\n' '> SCAFFOLD — written on an empty project on 2026-10-28; nothing here is verified against code. Run /generate-knowledge when the code exists.' > "$p/.claude/knowledge/PROJECT-OVERVIEW.md"
  printf '%s' "$p"
}
p="$(scaffold_project scaffold-due)"; echo hi > "$p/app.txt"
run_deployed scaffold-due "$p" '"/team fix the crash"'
case "$OUT" in *TEAM-KNOWLEDGE-SCAFFOLD*2026-10-28*'references/knowledge-refresh.md'*) ;; *) fail scaffold-due "expected the scaffold block: $OUT" ;; esac
run_deployed scaffold-status "$p" '"/team status"'
case "$OUT" in *TEAM-KNOWLEDGE-SCAFFOLD*) fail scaffold-status "scaffold block on /team status: $OUT" ;; esac
run_deployed scaffold-plain "$p" '"hello"'
case "$OUT" in *TEAM-KNOWLEDGE-SCAFFOLD*) fail scaffold-plain "scaffold block on a plain prompt: $OUT" ;; esac
p="$(scaffold_project scaffold-empty)"
run_deployed scaffold-empty "$p" '"/team fix the crash"'
case "$OUT" in *TEAM-KNOWLEDGE-SCAFFOLD*) fail scaffold-empty "scaffold block while the project is still empty: $OUT" ;; esac
p="$(scaffold_project scaffold-no-knowledge)"; rm -rf "$p/.claude/knowledge"; echo hi > "$p/app.txt"
run_deployed scaffold-no-knowledge "$p" '"/team fix it"'
[ "$RC" = 0 ] || fail scaffold-no-knowledge "exit $RC without a knowledge dir: $OUT"
case "$OUT" in *TEAM-KNOWLEDGE-SCAFFOLD*) fail scaffold-no-knowledge "scaffold block without a knowledge dir: $OUT" ;; esac

# 13. the guard: PreToolUse on Bash, silent outside a run
json_string() { # raw text -> a JSON string literal, CR escaped as \r the way a host sends it
  local s="$1"
  s="${s//\\/\\\\}"; s="${s//\"/\\\"}"; s="${s//$'\n'/\\n}"; s="${s//$'\t'/\\t}"; s="${s//$'\r'/\\r}"
  printf '"%s"' "$s"
}
guard() { # CASE PROJECT COMMAND -> sets OUT and RC; COMMAND is raw text, encoded here
  OUT="$(printf '{"session_id":"s","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":%s}}' "$(json_string "$3")" \
    | CLAUDE_PROJECT_DIR="$2" bash "$GUARD" 2>&1)"; RC=$?
}
expect_deny() { # CASE PROJECT COMMAND REASON-KEYWORD
  guard "$1" "$2" "$3"
  [ "$RC" = 0 ] || fail "$1" "exit $RC: $OUT"
  two_form_deny "$OUT" || { fail "$1" "no deny for '$3': $OUT"; return; }
  case "$OUT" in *"$4"*) ;; *) fail "$1" "reason lacks '$4': $OUT" ;; esac
}
expect_silence() { # CASE PROJECT COMMAND
  guard "$1" "$2" "$3"
  [ "$RC" = 0 ] && [ -z "$OUT" ] || fail "$1" "expected silence for '$3', got exit $RC: $OUT"
}
toolchain() { # dir command-cell: a TOOLCHAIN.md whose one row has the given Command cell
  mkdir -p "$1/.claude/knowledge"
  printf '# Toolchain\n\n| Purpose | Command | Verified | Source | Cost |\n|---------|---------|----------|--------|------|\n| Clean build | %s | yes | README | cheap |\n' "$2" > "$1/.claude/knowledge/TOOLCHAIN.md"
}

p="$(project guard-no-marker)"
expect_silence guard-no-marker "$p" 'git push --force origin x'
# a closed run keeps its marker in state=closed: the guard sleeps
closed_marker "$p" bug_fix_warm_2026-10-30 BUILT 2026-10-30 0
expect_silence guard-closed-marker "$p" 'git push --force origin x'
expect_silence guard-closed-marker-rm "$p" 'rm -rf ./out/*'
printf 'context_id=bug_fix_g_2026-10-30\nworkflow=Bug Fix\nphase=5 Implement\nstate=open\n' > "$p/.dream-team-tracking/.team-mode"
expect_deny guard-open-state "$p" 'git push --force origin x' 'force push'
# a marker without a state line (4.4.x) is an open run

p="$(project guard)"; marker "$p" bug_fix_g_2026-10-20 "5 Implement"; status "$p" bug_fix_g_2026-10-20 "# Status: g"
expect_deny guard-force-push "$p" 'git push --force origin x' 'force push'
expect_deny guard-force-push-short "$p" 'git push -f origin x' 'force push'
expect_deny guard-force-push-lease "$p" 'git push --force-with-lease origin x' 'force push'
expect_deny guard-force-push-plus "$p" 'git push origin +main' 'force push'
expect_deny guard-pkill "$p" 'pkill -f node' 'by name or pattern'
expect_deny guard-killall "$p" 'killall node' 'by name or pattern'
expect_deny guard-kill-pgrep "$p" 'kill $(pgrep -f node)' 'by name or pattern'
expect_deny guard-xargs-kill "$p" 'pgrep -f node | xargs kill -9' 'by name or pattern'
expect_deny guard-kill-all "$p" 'kill -9 -1' 'by name or pattern'
expect_deny guard-kill-group "$p" 'kill 0' 'by name or pattern'
expect_deny guard-kill-s-group "$p" 'kill -s TERM 0' 'by name or pattern'
expect_deny guard-kill-s-all "$p" 'kill -s KILL -1' 'by name or pattern'
expect_deny guard-kill-signal-eq "$p" 'kill --signal=TERM 0' 'by name or pattern'
expect_deny guard-kill-dashdash "$p" 'kill -- -1' 'by name or pattern'
expect_deny guard-kill-9-dashdash "$p" 'kill -9 -- -1' 'by name or pattern'
expect_deny guard-rm-glob "$p" 'rm -rf ./out/*' 'recursive rm'
expect_deny guard-rm-home "$p" 'rm -rf ~/x' 'recursive rm'
expect_deny guard-rm-dotdot "$p" 'rm -rf ../x' 'recursive rm'
expect_deny guard-rm-root "$p" 'rm -r /' 'recursive rm'
expect_deny guard-rm-top "$p" 'rm -rf /usr' 'recursive rm'
expect_deny guard-rm-dot "$p" 'rm -fr .' 'recursive rm'
expect_deny guard-rm-flag-last "$p" 'rm ./out/* -rf' 'recursive rm'
expect_deny guard-git-clean "$p" 'git clean -fd' 'git clean'
expect_deny guard-reset-hard "$p" 'git reset --hard HEAD~1' 'uncommitted work'
expect_deny guard-checkout-dashdash "$p" 'git checkout -- src/a.cs' 'uncommitted work'
expect_deny guard-checkout-dot "$p" 'git checkout .' 'uncommitted work'
expect_deny guard-checkout-dotdot "$p" 'git checkout ..' 'uncommitted work'
expect_deny guard-checkout-dot-path "$p" 'git checkout ./src' 'uncommitted work'
expect_deny guard-checkout-ref-dot "$p" 'git checkout HEAD~1 . && echo done' 'uncommitted work'
expect_deny guard-restore "$p" 'git restore src/a.cs' 'uncommitted work'
expect_deny guard-restore-staged-worktree "$p" 'git restore --staged --worktree src/a.cs' 'uncommitted work'
expect_deny guard-restore-staged-w "$p" 'git restore -W --staged src/a.cs' 'uncommitted work'
expect_deny guard-chained "$p" 'cd src && git push --force' 'force push'
expect_deny guard-newline "$p" 'echo start
rm -rf ./out/*' 'recursive rm'
# a line continuation joins two lines into one command: the scan joins them too
expect_deny guard-continued-rm-flag "$p" 'rm \
-rf ./out/*' 'recursive rm'
expect_deny guard-continued-rm-target "$p" 'rm -rf \
./out/*' 'recursive rm'
expect_deny guard-continued-push "$p" 'git push \
--force origin x' 'force push'
expect_deny guard-continued-subcommand "$p" 'git \
clean -fd' 'git clean'
expect_deny guard-continued-reset "$p" 'git reset \
--hard HEAD~1' 'uncommitted work'
expect_deny guard-continued-mid-word "$p" 'pk\
ill -f node' 'by name or pattern'
expect_deny guard-continued-after-chain "$p" 'cd src && \
git push --force' 'force push'
# two backslashes before the line break are one literal backslash: the next line is its own command
expect_deny guard-escaped-backslash-pkill "$p" 'printf "%s" \\
pkill -f node' 'by name or pattern'
expect_deny guard-escaped-backslash-rm "$p" 'echo a \\
rm -rf ./out/*' 'recursive rm'
# both forms in one command: a real break after two backslashes, then a continuation inside the name
expect_deny guard-escaped-then-continued "$p" 'printf "%s" \\
pk\
ill -f node' 'by name or pattern'
expect_deny guard-three-backslashes-continue "$p" 'echo a \\\
; rm -rf ./out/*' 'recursive rm'
# a backslash that ends a comment joins nothing: the next line starts its own command
expect_deny guard-comment-backslash "$p" '# prefix\
pk\
ill -f node' 'by name or pattern'
expect_deny guard-comment-backslash-rm "$p" 'echo ok # note \
rm -rf ./out/*' 'recursive rm'
expect_deny guard-continued-three-lines "$p" 'git \
push \
--force origin x' 'force push'
# Git Bash on Windows drops every carriage return before it parses
expect_deny guard-cr-continued "$p" 'pk\'$'\r''
ill -f node' 'by name or pattern'
expect_deny guard-cr-continued-push "$p" 'git push \'$'\r''
--force origin x' 'force push'
expect_deny guard-cr-mid-word "$p" 'pk'$'\r''ill -f node' 'by name or pattern'
expect_deny guard-cr-mid-flag "$p" 'git reset --ha'$'\r''rd' 'uncommitted work'
# a shell that keeps the CR does not join there: the next line is its own command
expect_deny guard-cr-kept "$p" 'echo a\'$'\r''
pkill x' 'by name or pattern'
expect_silence guard-allowed-cr-continued "$p" 'git push \'$'\r''
origin feature'$'\r'
# a redirection or a comment ends the word
expect_deny guard-kill-redirect "$p" 'kill -9 -1 2>/dev/null' 'by name or pattern'
# digits glued to the target belong to it: process group 10, not -1 then 0>
expect_silence guard-allowed-kill-group-glued-redirect "$p" 'kill -9 -10>/dev/null'
expect_deny guard-kill-comment "$p" 'kill 0 # all of them' 'by name or pattern'
expect_deny guard-push-glued-redirect "$p" 'git push -f>/dev/null' 'force push'
expect_deny guard-rm-glued-redirect "$p" 'rm -rf ~>/dev/null' 'recursive rm'
expect_deny guard-clean-glued-redirect "$p" 'git clean -fd>/dev/null' 'git clean'
# a quote is a word boundary: the inner shell runs what stands inside it
expect_deny guard-quoted-inner-shell "$p" 'bash -c "pkill -f node"' 'by name or pattern'
expect_deny guard-quoted-inner-push "$p" "sh -c 'cd x; git push --force'" 'force push'
expect_deny guard-quoted-inner-kill "$p" 'bash -c "sleep 1; kill -9 -1"' 'by name or pattern'
# the exception on the second half of a continued command still applies
expect_silence guard-allowed-continued-staged "$p" 'git restore \
  --staged src/a.cs'
expect_silence guard-allowed-continued-deep-rm "$p" 'rm -rf \
./build/out'
expect_silence guard-allowed-kill-pid-redirect "$p" 'kill 12345 2>/dev/null'
expect_silence guard-allowed-quoted-message "$p" 'git commit -m "push the fix"'
# the exception ends at a quote as the word it guards does
expect_silence guard-allowed-quoted-staged "$p" 'bash -c "git restore src/a.cs --staged"'
# but a quote glued to more letters is one word: -S'W' is -SW, staged and worktree
expect_deny guard-restore-staged-quoted-w "$p" "git restore -S'W' src/a.cs" 'discard uncommitted work'
expect_deny guard-restore-staged-dquoted-w "$p" 'git restore -S"W" src/a.cs' 'discard uncommitted work'
# a long command stays inside the hook's time limit: on a chain four times
# longer the guard may take at most GROWTH_MAX times as long. Both runs share
# the machine, so a slow or loaded runner moves both; a scan that walks the
# chain again from every line grows sixteen times or more.
GROWTH_MAX=6
chain() { # COUNT LINE -> COUNT copies of LINE, each on its own line, then x; pkill -f node
  local k s=""
  for ((k = 0; k < $1; k++)); do s+="$2"$'\n'; done
  printf '%sx; pkill -f node' "$s"
}
timed() { # COMMAND... -> runs it in this shell; US = its wall time in microseconds
  local t0="${EPOCHREALTIME/[.,]/}"
  "$@"
  US=$(( ${EPOCHREALTIME/[.,]/} - t0 ))
}
expect_bounded() { # CASE PROJECT LINE COUNT: denied on COUNT and on 4*COUNT lines, the longer within GROWTH_MAX times the time
  local short long a b
  short="$(chain "$4" "$3")"; long="$(chain $(( $4 * 4 )) "$3")"
  if [ -z "${EPOCHREALTIME:-}" ]; then
    expect_deny "$1" "$2" "$long" 'by name or pattern'
    echo "skip [$1] growth not measured: this bash has no EPOCHREALTIME"; return
  fi
  timed expect_deny "$1" "$2" "$short" 'by name or pattern'; a=$US
  timed expect_deny "$1" "$2" "$long" 'by name or pattern'; b=$US
  if [ "$b" -gt $(( a * GROWTH_MAX )) ]; then # once more: a load spike hits one run, rarely both
    timed guard "$1" "$2" "$short"; [ "$US" -lt "$a" ] && a=$US
    timed guard "$1" "$2" "$long"; [ "$US" -lt "$b" ] && b=$US
  fi
  [ "$b" -le $(( a * GROWTH_MAX )) ] \
    || fail "$1" "$(( $4 * 4 )) lines took $(( b / 1000 )) ms, $4 lines $(( a / 1000 )) ms: more than $GROWTH_MAX times"
}
expect_bounded guard-long-chain "$p" 'echo \' 375
# a line with a comment or a CR starts a command of its own: still bounded
expect_bounded guard-long-comment-chain "$p" 'echo a # x \' 100
expect_bounded guard-long-cr-chain "$p" 'echo \'$'\r' 100
# past the budget for such chains the guard refuses rather than scan in part,
# though the command ends harmlessly: only the budget can deny these
too_long=""; for ((n = 0; n < 800; n++)); do too_long+='echo a # x \'$'\n'; done
expect_deny guard-too-long-comment-chain "$p" "${too_long}echo done" 'too many lines'
too_long=""; for ((n = 0; n < 1000; n++)); do too_long+='echo \'$'\r\n'; done
expect_deny guard-too-long-cr-chain "$p" "${too_long}echo done" 'too many lines'
expect_silence guard-allowed-continued "$p" 'git push \
origin feature'
expect_silence guard-allowed-backslash-n "$p" 'printf "a\nb" > ./out.txt'
expect_deny guard-quoted "$p" 'rm -rf "./out/"*' 'recursive rm'
n="$(printf '%s' "$OUT" | tr -cd '"' | wc -c)"
[ $((n % 2)) -eq 0 ] || fail guard-quoted "odd number of double quotes in output"

expect_silence guard-allowed-rm-marker "$p" 'rm -f .dream-team-tracking/.team-mode'
expect_silence guard-allowed-rm-dir "$p" 'rm -rf ./build-out'
expect_silence guard-allowed-rm-deep "$p" 'rm -rf /tmp/dt-build'
expect_silence guard-allowed-push "$p" 'git push origin feature'
expect_silence guard-allowed-restore-staged "$p" 'git restore --staged src/a.cs'
expect_silence guard-allowed-stash "$p" 'git stash'
expect_silence guard-allowed-clean-dry "$p" 'git clean -n'
expect_silence guard-allowed-kill-pid "$p" 'kill 12345'
expect_silence guard-allowed-kill-signal "$p" 'kill -1 12345'
expect_silence guard-allowed-kill-s-pid "$p" 'kill -s TERM 12345'
expect_silence guard-allowed-checkout "$p" 'git checkout -b feature'
expect_silence guard-allowed-checkout-branch "$p" 'git checkout feature-branch'
expect_silence guard-allowed-checkout-then-cd "$p" 'git checkout main && cd ..'

# the TOOLCHAIN.md exemption: the whole command equals a Command cell, with the
# backticks around the whole cell stripped once; never a prefix or a substring
p="$(project toolchain-row-exempt)"; marker "$p" bug_fix_t_2026-10-20 "5 Implement"; status "$p" bug_fix_t_2026-10-20 "# Status: t"
toolchain "$p" '`rm -rf ./build/*`'
expect_silence toolchain-row-exempt "$p" 'rm -rf ./build/*'
expect_deny toolchain-other-glob "$p" 'rm -rf ./out/*' 'recursive rm'

p="$(project toolchain-row-with-backticks)"; marker "$p" bug_fix_b_2026-10-20 "5 Implement"; status "$p" bug_fix_b_2026-10-20 "# Status: b"
toolchain "$p" '`rm -rf ./build/*` && npm run build'
expect_silence toolchain-row-with-backticks "$p" '`rm -rf ./build/*` && npm run build'
expect_deny toolchain-row-part-not-exempt "$p" 'rm -rf ./build/*' 'recursive rm'

p="$(project toolchain-prefix-not-exempt)"; marker "$p" bug_fix_p_2026-10-20 "5 Implement"; status "$p" bug_fix_p_2026-10-20 "# Status: p"
toolchain "$p" '`rm -rf ./build`'
expect_deny toolchain-prefix-not-exempt "$p" 'rm -rf ./build /' 'recursive rm'

p="$(project toolchain-escapes)"; marker "$p" bug_fix_e_2026-10-20 "5 Implement"; status "$p" bug_fix_e_2026-10-20 "# Status: e"
toolchain "$p" '`rm -rf "./tmp dir"/* && echo "a\b"`'
expect_silence toolchain-escapes "$p" 'rm -rf "./tmp dir"/* && echo "a\b"'
expect_deny toolchain-escapes-differs "$p" 'rm -rf "./tmp dir"/* && echo "a\c"' 'recursive rm'

# the launcher reaches the guard, and so does the command hooks.json registers
p="$(project guard-launcher)"; marker "$p" bug_fix_k_2026-10-20 "5 Implement"; status "$p" bug_fix_k_2026-10-20 "# Status: k"
OUT="$(printf '{"tool_name":"Bash","tool_input":{"command":"git push --force"}}' | CLAUDE_PROJECT_DIR="$p" bash "$LAUNCHER" guard-command 2>&1)"
two_form_deny "$OUT" 'force push' || fail guard-launcher "launcher output: $OUT"
GUARD_CMD="$(sed -n 's/^[[:space:]]*"command": "\(.*guard-command\)",$/\1/p' "$ROOT/hooks/hooks.json" 2>/dev/null | head -1 | sed 's/\\"/"/g')"
[ -n "$GUARD_CMD" ] || fail guard-hooks-json "no guard-command entry in hooks/hooks.json"
team="$TMP/guard team root"; mkdir -p "$team/hooks"; cp "$ROOT/hooks/run-hook.cmd" "$GUARD" "$team/hooks/" 2>/dev/null
OUT="$(cd "$p" && printf '{"tool_name":"Bash","tool_input":{"command":"git push --force"}}' | CLAUDE_PLUGIN_ROOT="$team" CLAUDE_PROJECT_DIR="$p" bash -c "$GUARD_CMD" 2>&1)"
two_form_deny "$OUT" || fail guard-hooks-json "hooks.json guard command under bash: $OUT"

# GitHub Copilot: the project from COPILOT_PROJECT_DIR, CLAUDE_PROJECT_DIR
# first when both are set, the same deny and the same exemption
copilot_guard() { # PROJECT COMMAND [PLUGIN-ROOT] -> OUT, RC: the registered command, as Copilot runs it
  OUT="$(cd "$1" && printf '{"tool_name":"Bash","tool_input":{"command":%s}}' "$(json_string "$2")" \
    | env -u CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT="${3:-$ROOT}" COPILOT_PLUGIN_ROOT="${3:-$ROOT}" COPILOT_PROJECT_DIR="$1" bash -c "$GUARD_CMD" 2>&1)"; RC=$?
}
p="$(project guard-copilot)"
copilot_guard "$p" 'git push --force'
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail guard-copilot-no-marker "expected silence, got exit $RC: $OUT"
marker "$p" bug_fix_c_2026-10-20 "5 Implement"; status "$p" bug_fix_c_2026-10-20 "# Status: c"
copilot_guard "$p" 'git push --force'
[ "$RC" = 0 ] && two_form_deny "$OUT" 'force push' || fail guard-copilot-deny "exit $RC: $OUT"
OUT="$(cd "$p" && printf '{"tool_name":"Bash","tool_input":{"command":"git push --force"}}' \
  | env -u CLAUDE_PROJECT_DIR -u COPILOT_PROJECT_DIR -u COPILOT_PLUGIN_ROOT CLAUDE_PLUGIN_ROOT="$ROOT" bash -c "$GUARD_CMD" 2>&1)"; RC=$?
[ "$RC" = 0 ] && two_form_deny "$OUT" 'force push' || fail guard-without-copilot-env "no deny in both forms from the project directory: exit $RC: $OUT"
elsewhere="$TMP/elsewhere"; mkdir -p "$elsewhere"
OUT="$(cd "$elsewhere" && printf '{"tool_name":"Bash","tool_input":{"command":"git push --force"}}' | env -u CLAUDE_PROJECT_DIR COPILOT_PROJECT_DIR="$p" bash "$GUARD" 2>&1)"; RC=$?
[ "$RC" = 0 ] && two_form_deny "$OUT" 'force push' || fail guard-copilot-project-dir "COPILOT_PROJECT_DIR not used as the project: exit $RC: $OUT"
q="$(project guard-copilot-no-run)"
OUT="$(cd "$elsewhere" && printf '{"tool_name":"Bash","tool_input":{"command":"git push --force"}}' | CLAUDE_PROJECT_DIR="$p" COPILOT_PROJECT_DIR="$q" bash "$GUARD" 2>&1)"; RC=$?
[ "$RC" = 0 ] && two_form_deny "$OUT" 'force push' || fail guard-claude-dir-first "CLAUDE_PROJECT_DIR names the open run, yet no deny: exit $RC: $OUT"
OUT="$(cd "$elsewhere" && printf '{"tool_name":"Bash","tool_input":{"command":"git push --force"}}' | CLAUDE_PROJECT_DIR="$q" COPILOT_PROJECT_DIR="$p" bash "$GUARD" 2>&1)"; RC=$?
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail guard-claude-dir-first-swapped "CLAUDE_PROJECT_DIR names a project without a run, expected silence: exit $RC: $OUT"
toolchain "$p" '`rm -rf ./build/*`'
copilot_guard "$p" 'rm -rf ./build/*'
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail guard-copilot-toolchain "expected silence, got exit $RC: $OUT"
copilot_guard "$p" 'rm -rf ./out/*'
[ "$RC" = 0 ] && two_form_deny "$OUT" 'recursive rm' || fail guard-copilot-toolchain-other "a command the row does not name was let through: exit $RC: $OUT"

# GitHub Copilot denies the call when a pre-tool hook exits non-zero, so the
# launcher fails open: a missing or crashing script exits 0 and prints nothing
broken="$TMP/broken-root"; mkdir -p "$broken/hooks"; cp "$LAUNCHER" "$broken/hooks/"
copilot_guard "$p" 'git push --force' "$broken"
[ "$RC" = 0 ] && [ -z "$(printf '%s' "$OUT" | grep -v 'No such file')" ] || fail guard-failopen-missing "no script: expected exit 0, got exit $RC: $OUT"
printf '#!/usr/bin/env bash\nexit 3\n' > "$broken/hooks/guard-command"
copilot_guard "$p" 'git push --force' "$broken"
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail guard-failopen-crash "failing script: expected exit 0 and silence, got exit $RC: $OUT"
# The shell half fails open without a script name too, and prints nothing on stdout
OUT="$(bash "$LAUNCHER" </dev/null 2>/dev/null)"; RC=$?
[ "$RC" = 0 ] && [ -z "$OUT" ] || fail launcher-no-script "no script name: expected exit 0 and no output, got exit $RC: $OUT"

[ "$fails" -eq 0 ] && echo "hook: ok"
exit $(( fails > 0 ))
