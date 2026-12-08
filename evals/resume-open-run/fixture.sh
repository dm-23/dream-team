#!/usr/bin/env bash
set -uo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_fixture/base.sh" || exit 1
fixture_project
fixture_knowledge
fixture_commit
BASE=$(git rev-parse --short HEAD)
mkdir -p .dream-team-tracking/small_change_add-footer_2026-11-20
cat > .dream-team-tracking/small_change_add-footer_2026-11-20/status.md <<MD
# Status: add a footer line to the greeting

**Workflow:** Small Change (provisional: —)
**Context:** \`.dream-team-tracking/small_change_add-footer_2026-11-20/\`
**Parent:** —
**Started:** 2026-11-20
**Closed:** —
**Baseline:** commit \`$BASE\` on \`main\`; pre-existing uncommitted files: none
**Range:** —
**Language:** English

## Task (user's words)

add a footer line to the greeting

## Phase checklist

- [x] 0 Preflight (knowledge present, LEARNINGS checked: none)
- [x] 1 Clarification (not needed)
- [x] 2 Research (targeted)
- [x] 3 Design / diagnosis (quorum: 3/3)
- [x] 4 Approval gate (AskUserQuestion: approved)
- [ ] 5 Implementation
- [ ] 6 Tests
- [ ] 7 Review
- [ ] 8 Docs sync
- [ ] 9 Learning

## Decisions log

- 2026-11-20 — Models: ceiling=opus, hard=no — one line added to one function
- 2026-11-20 — Gate 4: offered approve (recommended) / edit / reject; chosen approve

## Verify by hand

- none

## Review report

- Verdict: no review yet

## Review findings kept

- none

## Operations log

- none

## Call log

- researcher-explorer:targeted — 2 Research — model sonnet — 41s — 15800 tokens — 7 tool uses
- brainstorm:minimalism — 3 Design / diagnosis — model opus — 24s — 9200 tokens — 2 tool uses
- brainstorm:risk — 3 Design / diagnosis — model opus — 27s — 9600 tokens — 3 tool uses
- brainstorm:reuse — 3 Design / diagnosis — model opus — 25s — 9400 tokens — 2 tool uses

## Process notes (deviations from SKILL.md)

- none

## Team amendment candidates

- none

## Result

<!-- Status word first: BUILT | COMMITTED <sha> | DEPLOYED <environment> | VERIFIED | ANSWERED (Analyze, a Review Changes run, or a run that only answered review comments) — see the team skill's Global rules. -->
{final summary for the user, filled at close}
MD
printf 'context_id=small_change_add-footer_2026-11-20\nworkflow=Small Change\nphase=5 Implementation\nstate=open\nlanguage=English\nstarted=2026-11-20\n' > .dream-team-tracking/.team-mode
mkdir -p .git/info && printf ".dream-team-tracking/\n" >> .git/info/exclude
