# Status: {title}

**Workflow:** {Analyze | Docs | Bug Fix | Small Change | Quick Fix | Change Set | Full Feature | Review Changes} (provisional: the class announced at Step 0, or — when it is the same)
**Context:** `.dream-team-tracking/{context_id}/`
**Parent:** {context_id of the run this one follows | —}
**Started:** {YYYY-MM-DD}
**Closed:** —
**Baseline:** commit `{git rev-parse --short HEAD}` on `{git rev-parse --abbrev-ref HEAD}`; pre-existing uncommitted files: {none | list from `git status --porcelain`}
**Range:** {— | `<base-sha>..<head-sha>` (<base-ref> ← <head-ref>), N files, +a/−d}
**Language:** {language the user wrote the task in}

## Task (user's words)

{verbatim or faithful paraphrase}

## Phase checklist

- [ ] 0 Preflight (knowledge present, LEARNINGS checked: {matched entry titles or "none"})
- [ ] 1 Clarification ({N} questions asked / not needed)
- [ ] 2 Research ({targeted | wide})
- [ ] 3 Design / diagnosis (quorum: {3/3 | 2/3 | escalated} | advisor: {N consults, M evidence routes}; audit: {build as is | fix first — N fixed, M disputed | rethink | n/a}; design: {brief — N decisions | ux-audit — B/S/C | not user-facing | n/a})
- [ ] 4 Approval gate (AskUserQuestion: {approved | approved with changes | rejected | minimum approved, add-ons: T taken / L later / D dropped})
- [ ] 5 Implementation
- [ ] 6 Tests (Tester: {run — before fix: fail | compile error | pass | n/a} | skipped — reason)
- [ ] 7 Review (Reviewer verdict: {approved | fixed | needs rework}; criteria: {N green / M red / K waived / U unverified | n/a}; unverified: {N | none}; final pass: {C/H/M/L/N → r rework, d decisions, k kept | skipped — reason | n/a})
- [ ] 8 Docs sync (PROJECT-RULES.md obligations: {done | n/a})
- [ ] 9 Learning (Reviewer: {entry | promote | stale-check | none — reason | not required}; team issues: {none | copied to Process notes}; amendments: {N confirmed, K adopted | none})

## Batches / tasks (Change Set and Full Feature only)

| Batch | Tasks | Files (disjoint?) | Dev | Tester | Reviewer | Status |
|-------|-------|-------------------|-----|--------|----------|--------|

## Decisions log

- {date} — Models: ceiling={haiku | sonnet | opus | fable | unknown}, hard={yes | no} — {one-line reason}
- {date} — {decision, who/what decided it}
- {date} — Workflow fixed: {workflow} (provisional {class}) — Scope Count {N}; Wiring/surface {…}   (only when the research pass changed the class)
- {date} — Workflow fixed: Quick Fix (provisional {class}, chosen at the gate) — Scope Count {N}; Wiring/surface {…}   (Quick Fix only, when chosen at the scope gate)
- {date} — Quick Fix declined at the gate   (written by the scope gate)
- {date} — Small Change named — opened from {parent context_id} closing question   (a Small Change opened from a Quick Fix close)
- {date} — advisor: {mode} #{n}   (Quick Fix only, one per counted Advisor call)
- {date} — evidence route #{m}   (Quick Fix only, one per evidence route)
- {date} — resolution: Resolved   (Quick Fix only, the one decision-mark resolution by the Advisor)
- {date} — risks: {…} | none   (Quick Fix only, at the gate)
- {date} — add-on: {title} — taken | later | dropped   (Quick Fix only, at the gate)
- {date} — add-on: {title} — opened as {context_id} | kept | dropped   (Quick Fix only, at the closing question)
- {date} — standing: read-only operations — "{the user's words, verbatim}"   (only from an explicit answer or message; see references/operations.md)

## Verify by hand

Checks the team may not run — from the tasks' `Verify by hand` lines and the Reviewer's `Unverified` line. Shown to the user at every batch gate and in the final report.

- {none | task or batch — what to run or look at — what to expect}

## Review report

The lines of the Reviewer's review report — the block that carries `Verdict:` — that the final pass and the close need, copied verbatim when that call returns (not the change-reviewer's: its findings live in `reports/review-findings*.md`).

- Starts as `no review yet`.
- Only a Reviewer report that carries `Verdict:` writes here. A `mode: diagnose` return and a verification of review comments leave the section unchanged and do not count as a Reviewer call for the fallback below; their `Critical zone: <paths> | none` line means something else.
- Each Reviewer review report replaces `Verdict`, `Fail-before`, `Critical zone`, `Critical zones`, `Change set`, `Toolchain` and `Latest advisory`: the newest report's line, or no line when that report carries none. A Reviewer pass inside the final pass (after its vote rework or a gate fix) leaves `Latest advisory` as it is; its advisory items still join `advisory`.
- `pre-existing`, `advisory` and `After commit` accumulate, each item once, in the order the reports gave.
- A verdict the Verifier rewrites (`rework.md`) replaces `Verdict`, and the findings it downgrades join `advisory` and `Latest advisory`.
- An `advisory` item the final-pass gate sent for a fix leaves `advisory` when the next Reviewer pass approves.
- A line the report does not carry is not written; no value is invented.
- The final pass's critical-zone test and the final report's critical-zone paths read only the `Critical zone:` field.
- The final pass and the close read these lines here, in the turn they act, never from memory. The final pass takes its `advisory` items only from `Latest advisory`, the approving report's own, repeated ones included.
- When the section is missing, or still reads `no review yet` while `## Call log` logs a Reviewer review call or the phase checklist shows Review checked: copy the lines from a Reviewer review report whose full text is in context and say so in Process notes; otherwise the final report says the Reviewer lines are unavailable.
- Analyze, Docs and Review Changes make no Reviewer review call and leave the section as it is.

- Verdict: {the report's line | no review yet}
- Fail-before: {the report's line}   (only when the report carries it)
- pre-existing: {items | none}
- advisory: {items, each with its location | none}   (every report's items, each once; the run's report names them all)
- Latest advisory: {the items the newest report before the final pass gave, each with its location | none}
- After commit: {items | none}
- Critical zone: {the matched paths} — reviewer fixed nothing   (only when the report carries a `Critical zone:` line)
- Critical zones: section missing in PROJECT-RULES.md   (only when the report carries that line; it is not a critical zone)
- Change set: {the report's line}   (only when the report carries it)
- Toolchain: {the report's line}   (only when the report carries it)

## Review findings kept

- {none | F-n · path:line · issue | A<n> · path:line · issue | F-n · path:line · issue — decision kept}

## Operations log

Commands from `TOOLCHAIN.md → Operations` run during this run, and the ResearcherExplorer's `## Commands run` lines, one line each: who ran it, the command verbatim, the exit code, one line of output or the capture file under `run/`.

- {none}

## Call log

One line per Agent call, in the order the calls returned, written when the call returns. The duration, the tokens and the tool uses are copied from the usage figures the call's result carries; a figure the result does not carry is written `n/a`, never estimated. Calls launched in parallel get one line each. A status.md without this section gains it at the next call; earlier calls are not reconstructed.

- {none | {role[:mode or lens]} — {phase or task} — model {the tier passed | inherit} — {duration} — {N} tokens — {M} tool uses}

## Process notes (deviations from SKILL.md)

- {none}

## Team amendment candidates

Lessons about the team itself found in this run, in the entry format of `{team}/templates/team-amendments.md` without `Added`, or `seen again: <id> — <context_id>` for one an active amendment already covers. Verified and offered to the developer after the closing question (`{team}/skills/team/references/amendments.md`).

- {none}

## Result

<!-- Status word first: BUILT | COMMITTED <sha> | DEPLOYED <environment> | VERIFIED | ANSWERED (Analyze, a Review Changes run, or a run that only answered review comments) — see the team skill's Global rules. -->
{final summary for the user, filled at close}

<!--
Closing rule: when the run completes, replace the FIRST line of this file with
`[DONE] YYYY-MM-DD — {one-line result}`, fill the `Closed:` field, and close the
marker (state=closed) as the team skill's `references/closing.md` says.
-->
