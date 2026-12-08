# Model and handoff of every Agent call

Read at Step 0, before the `Models:` line, and again before an Agent call whenever its full text is not in your context.

## Model routing

`team-manifest.json → modelRouting` sets the model of every Agent call. Three inputs, set in Step 0:

- **Ceiling** — your own session model, read from your system prompt ("You are powered by the model named …", or the model the client names) and mapped by family: Haiku → `haiku`, Sonnet → `sonnet`, Opus → `opus`, Fable or Mythos → `fable`. No subagent ever runs above it. If the family is none of these, or the client does not name it, the ceiling is `unknown`: pass no `model` on any call, so every subagent inherits the session model, and say so in "Process notes". Never guess a tier.
- **Hard** — your judgement, yes or no, of whether this run is hard. Yes when any of these holds: the root cause or the right approach is unknown and the request gives no strong lead; concurrency, ordering or timing; security, authentication or permissions; a data migration or a change to a persisted or wire format; an invariant that spans several modules; an earlier attempt at the same problem failed (a matched LEARNINGS entry, or the user says so); the user says it is hard; the ResearcherExplorer's pointer block says `Critical zone:` with a path. Size alone is not hardness. You may revise it once, in either direction: after the research pass in Bug Fix, Small Change, Quick Fix and Change Set; in Full Feature after the learnings check in Phase 2 or after Phase 3, whichever first gives you a reason. Calls already made are not rerun.
- **Complexity** — from the task file, where one exists. Developer and the per-task ResearcherExplorer take their task's. Tester and the per-batch Reviewer take the highest among the tasks the call covers; in Change Set the one Tester call covers every item. The Verifier takes the Complexity of the Reviewer call whose findings it judges.

For each call:

1. Look up `workflows.{workflow}.{call}`. The workflow key is the workflow's name lowercased with spaces as underscores (`bug_fix`, `full_feature`). The call is the role's name, except `researcher-explorer:wide` for the wide research pass and `reviewer:final` for the Full Feature final review. Where the cell is `low / medium / high`, take the entry for the Complexity.
2. If the run is hard, move one tier up in `tiers`; a `researcher-explorer` call stays on its cell. The top tier and `ceiling` stay where they are.
3. Raise the result to `floors.{role}`, where the role is the call without its suffix.
4. Cap it at the ceiling. The ceiling wins over the floor.
5. If the result equals the ceiling, omit `model`: the subagent then inherits the session model exactly, version and context variant included, which an alias would not. Otherwise pass `modelRouting.clients.{client}.{tier}` as the Agent call's `model`: `{client}` is the key that `references/clients.md` → Client selects, `claude-code` when that file was not read.

| Session | Call | Cell | Hard | Floor | Result |
|---------|------|------|------|-------|--------|
| opus | Bug Fix developer | sonnet | no | sonnet | `model: sonnet` |
| opus | Bug Fix developer | sonnet | yes | sonnet | opus = ceiling → omit `model` |
| sonnet | Small Change brainstorm | opus | no | opus | capped to sonnet = ceiling → omit `model` |
| fable | Full Feature developer, Complexity high | opus | yes | sonnet | fable = ceiling → omit `model` |

A rework call (findings back to the Developer, a reconcile round of Brainstorm, a second Reviewer pass) uses the cell of the call it repeats. Never choose a model outside this procedure and never adjust its result on your own estimate; `hard` is the only judgement in it.

The user may switch models in the middle of a run, and the marker carries the run across the switch without `/team resume`. So before each Agent call, read the ceiling from your system prompt again; when it differs from the last one logged, log the new one and use it. On resume, read `hard` back from the Decisions log.

Record it in status.md → "Decisions log": once in Step 0, once more if you revise `hard`, and whenever the ceiling changes:

- `{YYYY-MM-DD} — Models: ceiling={haiku | sonnet | opus | fable | unknown}, hard={yes | no} — {one-line reason}`
- `{YYYY-MM-DD} — Models revised: hard={yes | no} — {one-line reason}`
- `{YYYY-MM-DD} — Models revised: ceiling={haiku | sonnet | opus | fable | unknown} — session model switched`

## Minimal Handoff Rules (Context Isolation)

To keep subagent token usage minimal and context lean:
- **Strictly Isolated Context:** Never pass chat history, prior subagent conversations, or raw research logs in the handoff envelope.
- **Full Paths:** Every path in a handoff is written from the repository root — `.dream-team-tracking/{context_id}/plans/draft-plan.md`, never `plans/draft-plan.md`. The shorthand in this skill is for you; the subagent starts at the repository root and does not know the tracking directory.
- **File Reference Over Text:** Pass file paths instead of file contents (e.g., tell Developer "Read `.dream-team-tracking/{context_id}/tasks/task-001.md`" rather than embedding the entire task text into the prompt).
- **Single-Task Scope:** Pass ONLY the immediate task or file required for the subagent's role.
- **No batch-wide asks:** never ask a Developer or a Tester for a check outside its own self-check list — no whole-tree lint, no full test run, no "make sure the batch is green"; a lint scoped to the role's own files is its self-check, not a batch ask. Its report covers its own files at the moment it ran; two parallel Developers each reporting green can still leave a batch red. The batch is judged once, by the Reviewer's toolchain run, after the last Developer and Tester of the batch have returned.
- **For Developers:** Include ONLY:
  1. The path to the assigned `task-{N}-*.md`.
  2. The path to the exploration report for that task, when one was written. When the research pass was skipped, put `plans/draft-plan.md → ## Repository Analysis & Batch Suggestions` here instead — that one section, named as a section, is the substitute the task file's `Insertion Points` lean on.
  3. The `prior learnings` lines (if matches exist).
  Do NOT include the rest of the draft plan, brainstorm outputs, or previous batch reviews.
- **For the Reviewer (Full Feature):** `inputs` also names `plans/detailed-plan.md → ## Public API Surface`, so a deviation the plan states can be told from one it does not. In Full Feature and Change Set it also names `design/brief.md` when the run wrote one.
- **For the change-reviewer:** `inputs` per `final-pass.md` → Handoff, or `review_changes.md` step 3; never the plan, a task file, the brief, the exploration or a Reviewer report.
- **For Brainstorm:** Include ONLY:
  1. The task text or the user's answers.
  2. The path to the exploration report.
  3. The `prior learnings` lines (if matches exist).
  4. Never a request to read a source file; a lens that lists `### Missing Evidence` gets it through the evidence route (`references/quorum.md`), in every workflow.

  Never the exploration text itself. Three instances run in parallel on opus or above, so pasted research is paid for three times over; the path costs one line.

## Rationalizations to reject

- "A lens asked for a snippet, I'll paste it from memory" → the evidence route is a ResearcherExplorer pass; you have not read the code.
