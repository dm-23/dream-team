# Closing

Read when a workflow reaches its last step, before its final report is written. That step keeps this order: the final report's content is settled, `status.md` becomes `[DONE]`, the marker is closed, and only then is the closing question asked; the report's warm-state line comes last.

## The final report

- Every `advisory` item of a Reviewer report is named in the final report to the user with its location, when it has one; an item with a code path also enters the final-pass gate list when the pass runs (`references/final-pass.md`).
- The final report also names the `Fail-before:` result of a Bug Fix, or of a Quick Fix that reports a bug, and, when the Reviewer reported any, the critical-zone paths from its `Critical zone:` line.

## Closing the marker

The marker is `.dream-team-tracking/.team-mode`, in the shape SKILL.md → "Sticky team mode" shows.

- **Close** it when the run closes (`[DONE]`): rewrite it whole with Write — `state=closed`, `closed=`, `result=` (the status word of `## Result`; `ANSWERED` for Analyze), `verify_open=` (the count of bullet lines, `- `, under `## Verify by hand` that are not `none` and carry no `— confirmed` suffix). The marker stays: the hook then reports every later message as `<TEAM-MODE-CLOSED>` and `follow-up.md` decides what it is. The final report ends with one line in the task's language: "Your next message here is taken as feedback on this run until a new run starts or you say it is verified."

## The closing question

When a run closes — after `status.md` is `[DONE]` and the marker is `state=closed`, never before — one AskUserQuestion carries everything the developer may want next, each option present only when it applies: **commit now** with the message you propose / **I'll commit myself** (a run that changed files; the question names every item from the Reviewer's `After commit:` line, or says there are none); **refresh knowledge now — N files, M marks** (`{team}/skills/team/references/knowledge-refresh.md` says when); **run `<deploy row>`** (`operations.md`; never before the commit). The commit is offered, never performed by you. When the run has confirmed team-amendment candidates, the consent question of `references/amendments.md` follows it as a separate AskUserQuestion. Then the final report ends with the warm-state line from "Closing the marker" above.

## Rationalizations to reject

- "The run is finished, the marker will sort itself out" → closing rewrites the marker to `state=closed`; a marker left `state=open` hijacks the next unrelated request, a deleted one loses the developer's feedback.
- "It works on dev, so it is done" → DEPLOYED is not VERIFIED; say which word the evidence supports.
