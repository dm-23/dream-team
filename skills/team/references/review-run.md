# Review runs: handoff lines and the fix run

Named from `review_changes.md` (steps 3 and 7) and `final-pass.md` (Handoff).

## Lines added to a change-reviewer handoff

Each is written into `inputs` on a line of its own.

**`minor findings: brief`**, in `mode: review` and `mode: final-pass`. Written when the developer asked in this run's task, in any words, for the minor findings without detail. Otherwise the line is absent and every finding is written in full. Log `Minor findings: brief — <"the developer's words">` in the Decisions log. The change-reviewer then writes each Low and Nit finding as its heading, `- Issue:` and `- Required change:`, plus `- Thread:` when it is not `none` and `- Decision:` in `mode: final-pass`; counts, severities and the recommendation do not change.

**`ci:`**, in `mode: review` only. When step 1 of `review_changes.md` read the pull request's checks: `ci: <head commit the checks ran on> — <check name>: <state>; …`. Otherwise `ci: unknown — <no pull request named | gh unavailable | checks not reported>`. The change-reviewer decides from it whether `Build` and `Test all` need a local run; you never decide that for it.

## A fix run

After the Review Changes run's marker is closed: Step 0 of a new run, `parent=` that run in the marker and `**Parent:**` in its `status.md`, `## Task` = the chosen findings verbatim, each with its number, provisional class Change Set. It enters `change_set.md` at step 2, the findings as its numbered items, the findings files' paths in the ResearcherExplorer's `inputs` as the starting point; the scope gate fixes the workflow from the evidence as usual. The findings are not review comments: `review-comments.md` does not run in the fix run, and `change_set.md` step 3 designs every item.
