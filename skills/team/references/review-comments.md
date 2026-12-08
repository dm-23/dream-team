# Review comments and complaints about delivered code

Read first: `amendments.md` (step 8) · `scope-gate.md` and `quorum.md` (step 5b)

A reviewer's comment on a pull request is a claim to verify, not a defect by definition. So is the developer's complaint about code the team delivered ("over-engineered", "why a poller", "this is not what was needed"). Its author may lack context, a question asks for an answer, and a suggestion ("maybe X") is not a requirement. This file runs before any research and any design: it decides which items need code at all, and it turns every item that holds into a lesson about how the code came to be.

**When it runs.**
- `follow-up.md` class 6: one comment or complaint about a closed run. The linked Bug Fix enters here instead of at its steps 3–4.
- A new task that quotes or lists reviewer comments on a pull request, in any code-changing workflow. It runs after the workflow's learnings check and in place of its research step (the step a workflow file names when it points here): the research pass waits for the outcome gate of step 5 and covers the code rows only (step 5b). The one exception is Full Feature, whose wide pass has run by the time `full_feature.md` Phase 2 points here, and a Small Change entered from that wide pass: there the wide pass stands in for the research of step 5b, which is the design of the code rows alone. Turn the task into numbered items first, one per comment.

**1. The delivered change.** For a follow-up it is the parent run's change, as `follow-up.md` class 2 names it. For a new task it is the pull request's diff. When the task does not name the base branch of the pull request, ask for it with the workflow's clarification step; the question counts toward its limit. Put the base branch under `constraints` of the diagnosis handoff (step 3): the Reviewer takes the merge base itself and writes it as the first line of `research/diagnosis.md`, `Merge base: <sha> (<base branch>)`. That sha is the baseline of the diagnosis, and the research of step 5b reads it there.

**2. Candidate runs.** The runs whose decisions may have produced the code. List the tracking directory (`ls -d .dream-team-tracking/*/`) and read the first lines of each `status.md` with `head -12`. Candidates are the parent run of a follow-up and every run on its `**Parent:**` chain, plus, for a new task, every run whose `**Baseline:**` line names the same branch. Older runs without a branch on that line are candidates only through a `**Parent:**` link.

**3. Diagnose.** One handoff → Reviewer, `mode: diagnose`, for all items at once. Model from the cell `{workflow}.reviewer:diagnose`. `inputs`: every item verbatim with its number; the baseline (the parent's sha; for a new task the base branch, under `constraints`); each candidate run's `status.md` path, its task files or plan, and its `research/exploration.md`. `expected output`: `.dream-team-tracking/{context_id}/research/diagnosis.md`. Read only its pointer blocks and, in a new task, its `Merge base:` first line. Record per item in `## Decisions log`: `comment <n>: Valid <v>, Severity <s>, Reachable <first step | not shown | n/a>, Attribution <a>`.

**4. Outcome per item.**
- `Valid: no`, `Valid: question`, or `Reachable: not shown` → **reply only**, offered first and marked recommended. Code stays an option at the gate.
- `Valid: partially` with `Severity: low` → reply only first, code second.
- Otherwise → **code**, from the diagnosis's `Proposed fix`.

Only the items the outcome gate approves as code, the code rows, are researched and designed: the research pass, the quorum, the Advisor, the plan. A reply-only item gets a reply, and nothing is researched or designed for it. When no item is approved as code, neither research nor design runs at all.

**5. Outcome gate.** One question via AskUserQuestion, asked right after the diagnosis and before any research or design: the developer decides what is worth code before the team spends a research pass and a quorum on it. It is not the workflow's approval question, which comes later (step 5b). Its text carries a table: `#`, the item in one line, `Valid`, `Severity`, the first step of `Reachable` (or `not shown`), the size of the proposed fix, and the proposed outcome. The size is the count of paths on the item's `Fix files:` line (`0` for `none` or no such line), followed by `, outside the delivered change` when its `Defect:` line says `outside it`. "Approve" approves every row as proposed. The edit option flips a row from reply to code or back. This gate decides each row's kind once: no later question changes it. Log one line per item, `Gate {phase}, comment <n>: offered reply (recommended) / code; chosen <X>`, or `offered code (recommended) / reply` when code was proposed.

**5b. Research and design, code rows only.**

- No code row: write the replies (step 6) and continue at step 7.
- A code row of a follow-up whose diagnosis says `Defect: in the delivered change` with `Fix inside parent files: yes` needs no research pass, as `follow-up.md` class 6 says.
- Every other code row: one handoff → ResearcherExplorer, `mode: targeted`, for all of them together. `inputs`: those items with their numbers and the path `.dream-team-tracking/{context_id}/research/diagnosis.md`, which makes the pass its Delta form, and in a follow-up the parent's `research/exploration.md` path when the parent has one; name the rows whose `Fix files:` line has no path (`none`, or no such line): the pass researches those in full. `constraints`: `Test one` and `Build` as the workflow's research step names them, and no base branch: in a new task the base is the diagnosis's `Merge base:` line. In a Change Set, files per item for every row, as `change_set.md` step 2 asks. `expected output`: `.dream-team-tracking/{context_id}/research/exploration.md`. In a Full Feature, and in a Small Change entered from its wide pass, the wide pass stands in for this pass and for the workflow fix below: nothing is sent.
- Workflow fix (`scope-gate.md`), from that pass's pointer block; you do not read the report. A linked run of `follow-up.md` class 6 has none: it keeps Bug Fix and continues at `bug_fix.md` step 4.
- The fixed workflow's design step designs the code rows only. Every Brainstorm and Advisor handoff from here on names `.dream-team-tracking/{context_id}/research/diagnosis.md` under `inputs` beside the exploration path: it holds the proposed fix the design starts from. This adds to the `inputs` lists of `agent-calls.md` → Minimal Handoff Rules.
- The workflow's own approval question approves or rejects the designed fix of the code rows. It never turns a row into the other kind: that was decided once, at step 5.

**6. Replies.** Write `.dream-team-tracking/{context_id}/plans/pr-replies.md` with the plan or the inline fix, so the workflow's approval question can show it; in a run that only answers, right after the outcome gate. One section per item, `## #<n> — <file or subject>`. The reply text, in the language of the pull request, comes first. Then `Evidence:`, which is never posted: one bullet per factual claim of the reply, in one of these forms:

- `<claim> — <path>, <name>`: the path from the repository root and the function, type, member, key or test the claim is about; a `~line N` after the name is a hint, not a claim.
- `<claim> — <baseline-sha>:<path>, <name>`, for code as it was before the fix: the run's own tasks move and replace lines, and a name at a sha does not move. `<baseline-sha>` is the commit that holds the code the comment is about, the first that applies: after a Review Changes run, the head sha of its `**Range:**`; a parent whose `## Result` line carries `COMMITTED <sha>`, that sha; otherwise the commit on this run's `**Baseline:**` line. Never the merge base, which predates the pull request's own code.
- `<claim> — <path>, <name> (before the fix, uncommitted): "<the line, quoted>" — diagnosis, comment <n>`, when no commit holds that code: a parent closed `BUILT`, or a file on the pre-existing uncommitted list of this run's `**Baseline:**` line. The quote is copied from that comment's `Cause:` line in the diagnosis's pointer block: the diagnosis read that code before any fix touched it and is its only record.
- `<claim> — (planned) task-<k>` or `(planned) fix bullet <k>`, for code not yet written.

A path in the working tree is confirmed to exist before it is written, by a Glob and never by reading the code; a path copied from the diagnosis or the research is confirmed the same way, not trusted. A path at a sha is not checked that way: the change may have renamed or deleted the file, and the Reviewer checks it in the tree at that sha. A reply states only what the cited code shows. "Would be read as valid if …" without the code that reads it is not a claim you may make. Name the file in the `inputs` of the PlanAuditor (Change Set, Full Feature) and of the Reviewer, in every workflow.

**7. A run that only answers.** When the outcome gate approved no code row, nothing is built: no Developer and no Tester run, and no research pass, plan file, task file or PlanAuditor call follows. Handoff → Reviewer with an empty change set and the replies path; it checks the replies and runs Step 5. Close the run with the status word `ANSWERED`.

**8. Lessons.** For every item with `Valid: yes` or `partially`, or a `no` or `question` the team provoked:

| Attribution | Lesson |
|---|---|
| developer chose against the recommendation | none for the team; one Decisions log line |
| developer chose the recommended option | team-amendment candidate: the recommendation was wrong |
| team decided | team-amendment candidate |
| not traced | none; one Decisions log line |

A `no` or `question` item is a candidate only when it was provoked by a false claim of the team, such as a pull request reply, a code comment or a commit message. Its attribution then names that claim. A complaint by the developer becomes a candidate only once the diagnosis shows it holds. Write candidates as `amendments.md` says. A fact about the project itself, not about the team, is the Reviewer's Step 5, as in every run.
