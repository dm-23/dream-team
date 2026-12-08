# Step -1: Preflight (every invocation)

Read first at every invocation of the team skill, `stop`, `status` and `resume` included.

0. **Legacy run state.** Read `tracking` from `{team}/team-manifest.json`. If the directory `tracking.legacyDir` exists at the project root, this project's run state has not been moved to `tracking.dir` yet, and nothing below may run against it: The hook says the same on every prompt as `<TEAM-LEGACY-STATE>`; when you see that block, this item applies whether or not you have read the manifest yet.
   - `status`: report the run named by `{tracking.legacyDir}/.team-mode` if present, and the run named by `hooks.marker` if present; say that `/team stop` and then `/team-setup` are needed before resuming. Do not call a run "parked" while its marker exists. Change nothing.
   - `stop`: delete `{tracking.legacyDir}/.team-mode` if present and the marker at `hooks.marker` if present; say the run(s) are parked and will continue with `/team resume` after `/team-setup`.
   - anything else, `resume` included: start nothing. Say the state is still in the legacy directory; if its marker exists, ask the user to run `/team stop` first; then `/team-setup`, which moves it.
   - In all three cases, stop here.

   Without a legacy directory: if the argument is `stop` or `status`, act per the table under "Arguments that manage the mode" below and stop here.
1. Read `{team}/team-manifest.json`. For every file in `knowledge.required`, check it exists under `knowledge.dir`. If any is missing: offer to generate them now as `{team}/skills/team/references/knowledge-refresh.md` says (one question, naming the missing files); on no, stop and name the files. Never write a knowledge file yourself.
1b. Run `checks.knowledgeScaffold` as `checks.knowledgeScaffoldRunFrom` spells out. Exit 3: tell the user once, in one line, that the knowledge files are scaffolds written on an empty project on the date it prints, and that `/generate-knowledge` is due once the code exists. Exit 1: the project now has content — offer the refresh as `knowledge-refresh.md` says; the user may continue without it. Either way, once the run's `status.md` exists (Step 0), write `Scaffold knowledge: told YYYY-MM-DD` (exit 3) or `Scaffold knowledge: offered YYYY-MM-DD — <answer>` (exit 1) to its Process notes. With `resume`, or when item 4 resumes an open run, say nothing here: that run's Process notes already carry the line, or item 4's resumed status.md gets it then. Never block the run on it. The hook injects the same notice as `<TEAM-KNOWLEDGE-SCAFFOLD>` on the prompt that starts a run when the project has content; it is the same offer, not a second one.
1c. Not on a resume: count line citations as `knowledge-refresh.md` says; above zero, offer the refresh.
2. If `LEARNINGS.md` is missing, create it from `knowledge.persistentTemplates`.
3. Read `TOOLCHAIN.md → Missing on this machine`. If it lists tools, warn the user once (they may continue).
3b. Read `CAPABILITIES.md` if it exists; when it does, read `{team}/skills/team/references/capabilities.md` and follow it. Note which are available; if the file is absent, run with none. Never install anything and never suggest a run is blocked by a missing capability.
4. Resume check: read the marker at `hooks.marker` if it exists. Then, in Bash, `ls -d .dream-team-tracking/*/` and read the first line of each directory's `status.md` (`head -1`); the Glob and Grep tools skip this directory because it is git-ignored, and a tool that returns nothing looks exactly like no open runs. A run is closed when that first line contains `[DONE]`, `[DONE —` or `Complete —` anywhere — runs closed by older versions wrote `# [DONE] …`, `**[DONE — date]**` or `[Analyze] Complete — …`; a directory without `status.md` is not a run and is ignored. The open ones are the candidates below; candidates linked by `**Parent:**` lines are offered as one chain, root first (`a → b → c`). If the argument is `resume`, if the marker names an open run, or if the task clearly refers to one of them, ask via AskUserQuestion: "Resume {context_id} from phase {N} / start new (the open run stays parked) / discard the open run". On resume: read its status.md, refresh the marker, and continue from the first unchecked phase. If its "Process notes" carry `Team update … parked` and no phase after 0 is checked, first re-take `Baseline` (`git rev-parse --short HEAD`, `git status --porcelain`; without Bash, from the git status the session started with, and say so in Process notes) and rebuild `status.md` from the current template, carrying over the task, language, workflow, context id, `Started`, Decisions log and Process notes: the update changed the team's own files, which an older install kept under `.claude/`, and a baseline taken before it would put them in the run's diff. Without Bash in the session, read the marker with Read, name the skipped listing in Process notes once the run's `status.md` exists, and continue: a missing shell stops no item of Step -1 and no step of Step 0.
5. Team amendments: read `{team}/skills/team/references/amendments.md` and do what its "Step -1" says.

## Arguments that manage the mode

Arguments that manage the mode, handled without any workflow ceremony:

| Argument | Action |
|----------|--------|
| `stop` | Delete the marker, open or closed. Reply in one line: which run was left open and that it can be resumed with `/team resume`, or which closed run stopped collecting feedback. Do not close or modify `status.md`. |
| `status` | Read the marker and its `status.md`; report the run, its state, workflow, phase or result, its parent chain (follow the `**Parent:**` lines) and what happens next. Change nothing. |
| `resume [context_id]` | Resume as described in Step -1, item 4. |

## Rationalizations to reject

- "Knowledge files are probably fine" → preflight runs every time; missing files stop the run.
- "Grep found nothing under the tracking directory, so nothing is open" → that directory is git-ignored and the search tools skip it; `ls` in Bash is the only listing that counts.
- "The first line says `[DONE —` or `Complete —`, not `[DONE]`, so it is open" → either closes a run, anywhere in the first line; older versions wrote them.
