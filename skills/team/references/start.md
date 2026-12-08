# Step 0: Workflow selection and context

Read when a new run starts, after Step -1 (`preflight.md`) and before the workflow's file.

| Workflow | Use when | Ceremony |
|----------|----------|----------|
| Analyze | find/explain/trace, or audit the interface itself; no code change | minimal |
| Docs | the change touches only documentation files | minimal |
| Bug Fix | something is broken; a fix is needed | light (a Tester when the fix needs a test) |
| Small Change | one concern, expected ≤3 files, not a bug | medium (a Tester when the plan names a test) |
| Quick Fix | a small fix or change where you want the minimum first and the extras as separate decisions | light (one advisor instead of three lenses; a Tester when the fix needs a test) |
| Change Set | several independent small items (post-release polish, a list of tweaks), each small, files mostly disjoint | medium, parallel |
| Full Feature | new capability across modules (new entity + API + user interface, new page, new integration) | full |
| Review Changes | review a pull request, a branch against its base or a release, or the current branch; the code is not changed | minimal (independent reviewer, Verifier on blocking findings) |

Announce a **provisional** class from the task (any language): review words for a pull request, a branch or a range ("review the PR", "review the changes against <ref>") → Review Changes, even beside analysis verbs, while a task that quotes review comments stays with `review-comments.md`; analysis verbs, or the interface's usability or design as the subject → Analyze; "update the readme / the documentation / the changelog", or any request whose whole subject is a documentation file → Docs; "quick fix", "quickly", "as a Quick Fix" or the same in the task's language → Quick Fix (only the name, not "quickly", counts as the user naming it); "broken/error/exception/not working" → Bug Fix; a single small add or change → Small Change; an enumerated list of independent items → Change Set; multi-module scope → Full Feature. Analyze, Docs and Review Changes are final. For the five code-changing classes the workflow is fixed after the targeted research pass, from its `Scope Count` and `Wiring/surface` lines, as `{team}/skills/team/references/scope-gate.md` says; the user's own words naming a workflow ("switch to X", "as a Bug Fix") are kept unless the evidence disagrees, and then the user is asked.

Two boundaries on Docs, both narrow. Comments inside source files are not documentation for this purpose — they live in files only the Developer may edit, so a request about them is a code change. And a request for a **report** is never Docs: a report is the HTML file described in `{team}/skills/team/references/report-requests.md`, written into the tracking directory, and it stays that whatever else the message says.

`workflow_key` is the manifest's key for the workflow: lower case, spaces as underscores (`analyze`, `docs`, `bug_fix`, `small_change`, `quick_fix`, `change_set`, `full_feature`, `review_changes`). `slug` is the task in at most forty characters: lower case, every run of characters that are not letters or digits replaced by one hyphen, no leading or trailing hyphen. The same string names the run directory; older runs used other spellings of the workflow, which changes nothing about how they are read.

Create `.dream-team-tracking/{workflow_key}_{slug}_{YYYY-MM-DD}/` and `status.md` from `{team}/templates/status.md`, `**Parent:**` filled when this run follows another. Fill `Baseline` with `git rev-parse --short HEAD`, `git rev-parse --abbrev-ref HEAD` and the list from `git status --porcelain`; without Bash, from the git status the session started with, and say so in Process notes. A knowledge refresh accepted at Step -1 or here runs now, before the marker is written (`knowledge-refresh.md`). Then write the sticky-mode marker (`state=open`). Then fix the ceiling and judge `hard` as `{team}/skills/team/references/agent-calls.md` → "Model routing" describes, and write the `Models:` line.

## Files (relative to `.dream-team-tracking/{context_id}/`)

`status.md` (all) · `reports/` (Analyze) · `reports/ux-audit.md` (Analyze, interface audit) · `design/brief.md` (Full Feature, Change Set, when user-facing), `design/evidence/` (also Analyze) · `plans/draft-plan.md`, `plans/detailed-plan.md` (Full Feature) · `plans/change-set.md` (Change Set) · `plans/plan-audit.md` (Full Feature, Change Set) · `reports/plan-{slug}.html` (Full Feature) · `tasks/*.md` (Full Feature, Change Set) · `research/task-{N}-exploration.md` (Full Feature, Change Set) · `research/exploration.md` (Analyze, Bug Fix, Small Change, Quick Fix, and the one combined pass of a Change Set) · `research/exploration-<area>.md` (Analyze) · `research/diagnosis.md` (a linked Bug Fix opened by `follow-up.md`) · `reports/review-findings.md`, `reports/review-findings-{part}.md` (Review Changes, final pass) · `reports/review-{slug}.html` (Review Changes).
