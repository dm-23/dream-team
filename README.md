# Dream Team

A multi-agent development team for Claude Code: twelve subagents, three commands, one manifest. The same files are written to load in GitHub Copilot as a plugin too; that is not yet checked (see "Clients").

It knows nothing about your technology and nothing about your project. Everything specific is generated locally on first run and never committed. The same repository plugs into any codebase unchanged.

---

# Part 1 — Onboarding

## Install

The team is a Claude Code plugin. Install it once per machine and it works in every project you open; nothing of the team is copied into a project. For GitHub Copilot see "Clients".

```
/plugin marketplace add dm-23/dream-team
/plugin install dream-team@dream-team
```

The plugin holds the roles, the commands, the templates, the hooks and `team-manifest.json`. What belongs to a project stays in the project: the knowledge in `.claude/knowledge/` and the run state in `.dream-team-tracking/`.

The commands keep their short names: `/team`, `/generate-knowledge`, `/team-setup`. When the project or another plugin has a command of the same name, type the qualified one, such as `/dream-team:team`.

The hooks need bash; on Windows that is Git Bash.

A project that still carries the team inside its `.claude/`, as versions before 5.0.0 installed it, is moved once: see "Moving a project from the in-project install".


## First run

Open Claude Code in the project and run three commands in order.

| Step | Command | What it does |
|------|---------|--------------|
| 1 | `/team-setup` | Hides generated files from version control, removes an old in-project install after asking, and asks which of the missing optional capabilities to install. Nothing to answer when there is no old install and nothing is missing |
| 2 | `/generate-knowledge` | Explores your repository and writes the ten knowledge files the team reads. In an empty folder it asks whether the stack is decided and writes the ten files as scaffolds, each marked on its first line, to be regenerated once there is code |
| 3 | `/team <task>` | Runs the workflow |

Step 2 takes a few minutes and is the only step that reads your whole codebase. Repeat it after major architecture changes.

## Daily use

```
/team fix the crash on an empty service response
/team add a reports page with filters and export
/team status      — where the current run stands
/team stop        — leave the run parked and return to normal chat
/team resume      — pick it back up
```

`/team` picks the workflow itself and announces it, and on a small task may offer you Quick Fix before settling the workflow. You approve the plan before anyone writes code.

The two task lines above are not decoration. The team answers in whichever language you wrote the task in and records that language in the run's status file, so a run resumed days later still answers the way it started.

## What to expect

- You are asked up to a handful of clarifying questions, then shown a plan.
- Nothing is written until you approve.
- A Full Feature run stops at gates you control: once when the plan is ready (the plan comes with an HTML page under the run's `reports/`, built after an auditor has attacked it against your code), and again after every batch. At each one you choose to carry on here, or to park the run, commit what is done, and pick it up in a clean session with `/team resume`. Splitting a long run that way is the recommended path, not a fallback.
- Every run leaves a diary in `.dream-team-tracking/`. In runs that change code the reviewer also classifies what the run taught, and a trap worth keeping becomes an entry in the learnings inbox; `Analyze` has no reviewer and so leaves none.
- An `Analyze` run answers in chat, or writes a Markdown file under the run's `reports/` when the findings are long.
- A task about the interface itself — audit it, review it, say what is wrong with a page — is an `Analyze` run with a designer in it: findings ranked by what they cost a person, with the pages to change in order. A user-facing feature gets a design brief before anyone designs the code, and a change to one of your interface conventions is asked, never assumed.
- Ask for a report, in any wording, and you always get the same thing: a self-contained HTML file under the run's `reports/`, built from the report template, with its path given to you in chat. Nothing is published to the cloud. Say you want it some other way — a short answer in chat, Markdown, a particular path — and that message gets what you asked for; the next report request starts from the default again.
- A review of a finished change — a pull request, or a branch against a base — is a Review Changes run. The team resolves the range from your words and the local repository, never reads from or writes to a git remote (read-only `gh` calls on a named pull request are its only contact with the host), and asks one question only when the base or head is missing or the change is larger than sixty files or three thousand changed lines, when it recommends splitting it into separate pull requests. A reviewer that never saw the plan reads the change, the blocking findings are voted on, and you get an HTML page under the run's `reports/` with the counts per severity and a recommendation. It changes no code; afterwards you may open a fix run for the blocking findings or for findings you choose, which needs the reviewed head checked out.
- When the Reviewer approves a Full Feature or a Change Set, an independent reviewer reads the same change without the plan (a Bug Fix, Small Change or Quick Fix only when you ask or the run was judged hard). Its serious findings are voted on and reworked; the rest, and any decision of yours it would revisit, come to you in one question: fix all, fix selected, or keep in the report. It never changes the Reviewer's verdict.
- The team reports the build and test results it actually ran, not a promise.
- A message from the team that ends with something it needs from you — a commit, a confirmation, access — ends with `Waiting on you: …`; a message that needs nothing ends without it. The result is named with one of four words: built, committed, deployed to a named environment, or verified by you.
- When a run closes, the team stays listening. Commit, deploy, check, then write what you found in the same session: a confirmation updates the run's result, a defect opens a linked fix that starts from the delivered change, a new task starts a new run, and a question about something else is just answered. `/team stop` ends the listening.
- When the learnings inbox is due, the knowledge is a scaffold on a project that now has code, or it still cites code by line number, the run offers to refresh the knowledge first; when a run closes with stale knowledge reported, the closing question offers it too. You can always say no, and the run goes on without it.
- Deploys, rollbacks and readings from a running system are not a workflow step. When your repository documents such commands, `/generate-knowledge` lists them in an Operations section of `TOOLCHAIN.md`, and the orchestrator runs only the ones marked for it, one approval per command, logging each in the run's status file. Say in so many words that read-only operations may run without asking for the rest of the run, and the orchestrator records your words in the Decisions log and stops asking for those; every other command still asks, every command is still logged, and the approval ends with the run. Everything else there is yours to run.

## Requirements

Claude Code, a version-controlled project, and a bash shell (Git Bash or WSL on Windows). Bash runs the sticky-mode hooks, the guard, the neutrality check and the scripts under `checks/`. Without it those are unavailable: a run does not follow you across sessions and the guard denies nothing. The workflows themselves still run.

---

# Part 2 — How it works

## Three layers

| Layer | Where | Committed | Who owns it |
|-------|-------|-----------|-------------|
| Team core | the plugin: `agents/`, `skills/`, `templates/`, `hooks/`, `checks/`, `tools/`, `team-manifest.json` | in this repository; installed once per machine by the plugin mechanism, never inside a project | team maintainer |
| Project knowledge | `.claude/knowledge/` | never, by default | generated by `/generate-knowledge` |
| Run state | `.dream-team-tracking/` | never | written during runs, shared by every client |

Layer one is one install per machine, the same for every project. The team's prompts name its own files as `{team}/…`, and the plugin mechanism says where that is, so nothing depends on where the plugin was put or which version directory it sits in.

Layers two and three live in the project. `/team-setup` hides both through the repository's exclude file (`.git/info/exclude` in an ordinary clone), which is machine-local and needs no commit. It writes to your project's own `.gitignore` in one case only: when that file already carries a line for the legacy run-state directory, the line is replaced by the current one, so a project that chose to commit its ignore keeps that choice current.

This split is the whole design. Layer one carries process and roles. Layer two carries every fact about your stack, your commands and your rules. An agent never hardcodes a language, a framework, a build command or a lint rule; it reads them.

## Directory layout

This repository, which is also what the plugin installs:

```
.claude-plugin/                the plugin manifest and the marketplace entry that offers it
team-manifest.json             the contract: what must exist, where, and what to check
agents/                        twelve role prompts
skills/                        three commands; skills/team/references/ holds the orchestrator's client, preflight, start, agent-call and closing files, one file per workflow and the shared mechanics the orchestrator reads per step
templates/                     status, handoff, learnings, report, capabilities, stack cards and the interface card
hooks/                         sticky team mode (the prompt hook and the session-start hook) and the guard, registered by hooks.json
tools/                         the run-state migration and the status-line normaliser
checks/                        the scripts the manifest's checks run: manifest budgets, role and
                               workflow consistency, text encoding, agent and skill frontmatter,
                               the orchestrator's reference files, the integrity check
                               `/generate-knowledge` must pass after shape work, the status-line normaliser check, the learnings inbox
                               check, and the hook check for sticky mode and the guard
evals/                         scenarios for `claude plugin eval`: paid model runs of the
                               orchestrator and the generator, not part of CI; installed
                               with the rest of this tree; see evals/README.md
.github/workflows/             this repository's CI
docs/                          the team's own documents; never read as project documentation
.gitignore                     this repository's own
.gitattributes                 pins LF on the hook files, the clients under tools/ and the eval fixture scripts; a CRLF checkout breaks them
```

## The roles

Each role is a separate subagent with its own tool set. The narrow tools are the enforcement, not a suggestion.

| Role | Tools | Does | Never does |
|------|-------|------|------------|
| Brainstorm | read only | Three parallel instances propose questions, solutions or a diagnosis | Reads your source; talks to you |
| Advisor | read only | One read-only advisor consulted at the decision points of a Quick Fix: the minimum change, the add-ons, a blocked developer | Searches your source; reads past a cited line; talks to you; edits; returns a patch |
| ResearcherExplorer | read, search, git history, write to run state; a `Build` (cheap only), `Test one` or `Validate` row of the toolchain when the handoff names it | Finds the exact files, symbols and insertion points and cites code by path and name; starts from the Reviewer's diagnosis when one exists and checks only the files its fix names; answers an Analyze question with the answer and its evidence only; runs a named row to confirm a signature, a failing test or a document and lists every command it ran under `## Commands run`, which the orchestrator copies into the run's Operations log | Modifies source; runs a command the handoff did not name |
| Architect | read, search, write to run state | Detailed plan and task breakdown for a full feature | Writes production code |
| Designer | read, search, write to run state | Audits the interface against your users' tasks (Analyze), or writes the design brief a user-facing feature is built from: surface, states, exact copy, the existing elements to reuse, done-when lines | Writes markup or code; proposes a palette, a typeface or a brand; changes a recorded interface convention without your decision |
| PlanAuditor | read, search, git history, write to run state | Attacks the Full Feature or Change Set plan against the code before you approve it | Edits the plan; reads the research that produced it |
| Developer | read, edit, write, formatter, lint and compile check on its own files, a diff of its own files | Implements exactly one task; fixes lint findings on its own lines and counts the pre-existing ones it leaves | Writes or runs tests; lints wider than its own files |
| DocWriter | read, search, edit, write — no shell | Writes documentation, verifying every claim against the code first | Touches source code or tests |
| Tester | read, edit, write, formatter and lint on its own files, runs only its own tests, a diff of its own files | Decides what needs tests and writes them; takes the review findings whose path is a test file | Touches production code |
| Reviewer | read, search, edit, write, full toolchain | Reviews against the generated checklist, runs format, lint, build and tests, classifies what the run taught | Adds features; edits a knowledge file — a stale claim becomes a mark for `/generate-knowledge` |
| Verifier | read, search, git history | Confirms or rejects the Reviewer's manual findings before a rework starts, from the code at the cited line | Edits anything; votes on style or criteria |
| ChangeReviewer | read, search, git history, read-only toolchain rows | Reviews a finished change against the checklist and the team's review baseline, independent of the plan; writes findings with severity, story and required change by default | Edits anything; checks out a branch; posts to a pull request; reads the plan in a final pass |

The orchestrator is the only role that talks to you. It never writes code and never runs a build.

**Brainstorm lenses.** The three instances are not clones. One argues for the smallest change, one hunts regressions and edge cases, one looks for what already exists in the codebase. A point agreed by two of three is accepted. A three-way split is not resolved silently: it comes back to you as a question. A lens that needs a piece of code it was not given says so, and the team fetches it rather than letting the lens guess; a choice the research or the Architect finds afterwards goes back to the three lenses once, by a count, before it can reach you.

**Model.** No role names a model in its own file. The orchestrator picks the model of each call from `team-manifest.json → modelRouting` and never goes above the model you run the session on — that is the ceiling. Each role also has a floor: Brainstorm, Advisor, Architect, Designer, PlanAuditor and ChangeReviewer opus; Developer, Reviewer, DocWriter and Verifier sonnet; ResearcherExplorer and Tester haiku. Where floor and ceiling clash, the ceiling wins, so a sonnet session runs every subagent on sonnet or below.

**Model routing.** A matrix in the manifest gives every workflow and call a starting tier. A Bug Fix, Small Change or Quick Fix runs its Developer, Reviewer and Verifier on sonnet. The Quick Fix Advisor has the same floor as Brainstorm, so it runs at the Brainstorm tier. Change Set and Full Feature tasks follow their `Complexity`; the Verifier takes the `Complexity` of the Reviewer call whose findings it judges. The Architect, the Full Feature plan audit and the Full Feature final review run on the session model itself. One judgement sits on top. At the start of a run the orchestrator decides whether it is hard: an unclear cause, concurrency, security, a data migration, an invariant across modules, an earlier failed attempt. A hard run moves every call up one tier, still under the ceiling, except the ResearcherExplorer's: it searches, and the roles that read its report do the deciding. The ceiling, the verdict and its reason are the first `Models:` line in the run's Decisions log. The run's `status.md` also keeps a `Call log` list: one line per call with its model, duration, tokens and tool uses, so a slow run shows where its time went. Brainstorm's cells are the main cost lever, because three instances run on every phase that uses it. Edit the matrix to change the policy. `checks/verify-role-consistency.sh` fails if a role has no floor, a workflow has no block or lacks a cell for a call that workflow makes (the check's own table lists them), a tier is misspelt, an agent file has a `model` field or lacks the line `user-invocable: false`, or a role lists `Bash` without `execute`.

## The eight workflows

| Workflow | Trigger | Shape |
|----------|---------|-------|
| Analyze | explain, trace, find out | Research, then an answer; when the subject is the interface itself, a designer audits it against your users' tasks first. No code changes. |
| Docs | update the readme, the documentation, the changelog | Your approval of the file list, then one role writes the prose and verifies every claim against the code. No brainstorm, no review, no toolchain. |
| Bug Fix | something is broken | Research, three diagnoses, your approval, a test that fails before the fix when one is needed, a surgical fix, review |
| Small Change | one concern, up to three files | Research, three proposals, your approval, implementation, a test when the plan names one, review |
| Quick Fix | a small fix or change, the minimum first | Research, one advisor instead of three proposals, your approval of the minimum change with each add-on approved, deferred or dropped separately, a test when the fix needs one, review; deferred add-ons are asked about again at close |
| Change Set | a list of independent small items | One research pass, a design brief when the items are user-facing, an audit of the batch plan before your approval, batches with non-overlapping files run in parallel, one combined review |
| Full Feature | a new capability across modules | Questions, wide research, a design brief when the feature is user-facing (its open decisions asked before anything is designed), design, architecture, an adversarial audit of the plan and an HTML page of it before your approval of the plan with its new public API listed first, batched implementation with a stop after each batch, final review |
| Review Changes | review this PR, review the branch against <ref> | Resolve the range; above sixty files or three thousand changed lines, a proposal to split it into separate pull requests, or a review in parallel parts if you prefer; an independent review, verification of the blocking findings, an HTML page with severity tabs and expandable findings. No code changes. Green checks on the reviewed commit stand in for the local build and tests when the pipeline covers the change; the lint row always runs. Ask in the task for the minor findings without detail and every Low and Nit is written in two lines. |

`/team` announces a provisional class from your words and fixes the workflow after the research pass, from the files and wiring it found: up to three files and no wiring is a Quick Fix, a Small Change or a Bug Fix, more is a Change Set or a Full Feature. When your words did not name a workflow and the research finds up to three files and no wiring, or a list of independent items within that limit, `/team` asks whether to run it as a Quick Fix or as the Bug Fix or Small Change with three lenses, and recommends Quick Fix unless the run was judged hard, when it recommends the three-lens road and says why. Saying "quick fix" or "as a Quick Fix" reaches it at any size, after you confirm when the evidence is bigger. Apart from the Quick Fix offer, it asks only when your own words named a workflow and the evidence disagrees; the run keeps its directory either way.

## Knowledge files

`/generate-knowledge` writes ten files into `.claude/knowledge/`. Six describe your codebase; four are the contract the agents run on.

| File | Read by | Contains |
|------|---------|----------|
| `PROJECT-OVERVIEW.md` | all | What the project is, its stack, its domains, its build facts |
| `BACKEND-ARCHITECTURE.md` | most | Layers, patterns, dependencies, anti-patterns, code paths that must change together |
| `FRONTEND-ARCHITECTURE.md` | most | The same for the user interface, plus its design language — what each interface element is here, how states and copy are done — or a note that there is none |
| `DI-AND-STARTUP.md` | architect, developer | Boot sequence, wiring, configuration, background work |
| `TESTING-CONVENTIONS.md` | tester, developer, reviewer | Frameworks, real examples, naming, what is deliberately not covered |
| `SEARCH-PLAYBOOK.md` | researcher | Verified search recipes for this repository |
| `TOOLCHAIN.md` | developer, tester, reviewer | Every command they may run, each marked verified or not, with its source |
| `CODING-STANDARDS.md` | developer, reviewer | Stack card plus your observed conventions; where they conflict, yours wins |
| `REVIEW-CHECKLIST.md` | reviewer | A flat numbered list the reviewer applies to every changed file |
| `PROJECT-RULES.md` | all | Obligations lifted from your own documentation, such as what must be updated alongside a change, and the critical zones: paths where a mistake is a security or data incident; the Reviewer fixes nothing there and sends every finding back for rework |

**Shape and size.** The manifest gives every knowledge file a class and a token budget, and the generator keeps it inside that budget. A file every reader needs whole stays one file and is shortened to fit. A file a reader only needs part of becomes an index at its own path plus a sibling directory of topics — `BACKEND-ARCHITECTURE.md` next to `backend-architecture/` — so an agent reads the short index and then only the topic its task selects. The numbers live in `team-manifest.json` under `knowledge.budgets`; `checks/verify-manifest-budgets.sh` keeps them consistent with each other.

`/generate-knowledge` with nothing after it works out what the knowledge base needs — the first generation, restructuring after a team update, regenerating files whose claims went stale, emptying the learnings inbox — shows the list, asks once (do it, only the regenerations, nothing), backs up to `.dream-team-tracking/knowledge-backup-…/` and does it; when there is nothing to do it says so and asks nothing. Naming files regenerates only those, for example `/generate-knowledge TOOLCHAIN.md`. The team offers to run it for you when a run starts with the inbox due or on scaffold knowledge, and when a run closes with stale knowledge reported.

**An empty project.** When the folder holds nothing but the team and, at most, the documents a new repository starts with (a README, a licence, a `CLAUDE.md` or `AGENTS.md`), `/generate-knowledge` asks one question, whether the intended stack is decided, and writes the same ten files as scaffolds. Each starts with a banner line naming the date and saying nothing in it was verified against code. A decided stack makes its cards active as declared, so the coding standards, the review checklist and the toolchain rows come from the cards with nothing marked verified; an undecided one uses the generic card and leaves `none yet` where a command would be. The reminder outlives the moment: `/team-setup` reports scaffold knowledge, a run says so once when it starts, and once the folder has content the prompt that starts a run says the knowledge should be regenerated first. Regenerating rewrites every file, and the banner goes with it.

Two more files sit in the same directory and are written by someone else.

`LEARNINGS.md` persists across regenerations. It is an inbox of traps that have not yet earned a rule, not a log of runs. The deployed file is the index and a short header; the entry format lives in `templates/learnings-entry.md`, so the file every run reads stays inside its budget. After a run the reviewer classifies what it taught: a trap becomes an entry — its own file under `learnings/` plus one row in the index — and a rule or a fact the knowledge files lack becomes a mark on an entry; a run that taught nothing leaves nothing, and a defect of the team itself goes to the run's report instead. `/generate-knowledge` empties the inbox when marks are pending: with your consent and after a backup, it writes marked rules and facts into the knowledge files, keeps promoted rules across later regenerations, and removes entries that are covered, obsolete, or never belonged there. When the index is near its row cap, traps older than `knowledge.budgets.learningsTrapAgeDays` with no mark are offered for promotion into a rule as well, so the index empties instead of filling with kept traps. A run offers that refresh once when the inbox is due and records your answer; the offer is not repeated on every resume.

`CAPABILITIES.md` is written by `/team-setup` and describes the machine rather than the repository: which optional capabilities are installed here and the rules for each. It is rewritten on every setup run, so never edit it by hand. See the next section.

## Optional capabilities

The team ships with none and works fully without any. A capability is an accelerator: when one is present the work is better grounded, when it is absent nothing is blocked and no report ever blames its absence for a gap.

Four are declared in the manifest, each backed by the plugins that can provide it, and each installed only if you agree to that plugin by name. A capability may list more than one: `browser-control` ships two interchangeable entries, of which you install one.

| Capability | What it adds | Who it helps |
|------------|--------------|--------------|
| `library-docs` | Current, version-specific documentation for third-party libraries, so an external call is written against today's API instead of a remembered one | Research, architecture, implementation, review |
| `session-memory` | Recall of standing preferences and what earlier sessions concluded | The orchestrator, at preflight |
| `instructions-maintenance` | A reviewed way to update the project's own instruction file when a run changes a documented rule | The orchestrator, at docs sync |
| `browser-control` | Loading the running application to see what a change actually renders, and reading the real console and network behaviour | Design, testing and review |

Two rules hold for all of them. Whatever a capability returns is evidence to check, never truth: where it disagrees with your repository or the generated knowledge, the repository wins and the disagreement is reported. And a capability never moves work between roles — research stays with research, verification stays with review.

**Consent.** `/team-setup` reports which are present and which are missing, then asks once — one multi-select naming each missing capability and what it is for, with the two browser drivers as one choice. Only what you pick is installed; when nothing is missing, nothing is asked. `/team` and the subagents never install, enable or disable anything.

**Where the wiring lives.** The concrete plugin names, marketplaces and install commands are in `team-manifest.json` under `plugins`, together with the `useWhen` and `neverUseFor` rules for each. `/team-setup` writes what it actually found into `.claude/knowledge/CAPABILITIES.md`, which the team reads. That file describes the machine rather than the repository, so it is rewritten on every setup run and never hand-edited.

**How agents reach them.** A subagent runs with the tool list in its own file, which does not include tools a plugin contributes. So by default the orchestrator uses a capability itself and passes the result into the handoff. If you would rather have a role call one directly, add that capability's tools to the role's file yourself; `/team-setup` reports which roles that would apply to and never edits them.

**Replacing an entry.** Point a manifest entry at a different plugin, keep its `capability` value, and nothing else changes: the rules and the roles follow the capability, not the vendor. Two entries may share a capability as alternatives, in which case install one, not both.

## Stack cards

A card is one file per language in `templates/standards/`, with a fixed set of twelve sections: how to detect the language, its toolchain, layout, naming, errors, concurrency, testing, dependencies, security, anti-patterns, review checks and sources. Run `ls templates/standards` to see which ship today.

`/generate-knowledge` matches every card's detection rules against your repository. Several can match at once, each labelled with the directories it applies to. It then annotates each rule against what your code actually does, marking it as followed, deliberately not followed, or irrelevant. Where a card and your codebase disagree, your codebase wins and the conflict is written down.

**Adding a language.** Copy `_generic.md`, keep the twelve section headings, fill them in. No agent changes.

**The interface card.** `templates/interface/_generic.md` is the same idea for the user interface: a vocabulary every interface shares, twelve heuristics written as checks, a state matrix, a severity scale and copy rules. `/generate-knowledge` applies it to your pages to write the design language into `FRONTEND-ARCHITECTURE.md` and adds its review checks to the checklist; the Designer works from both. It names no framework; your pages supply the elements.

## Sticky team mode

A run outlives the conversation that started it. While it is open, a marker file at `.dream-team-tracking/.team-mode` records the run, its workflow and its phase. A hook on every submitted prompt reads that marker and reminds the model that the run is active and which phase it is in. The session-start hook reads it once, when a session starts. After the run closes, the same marker records that it closed, with what result and how many checks are still yours, so your feedback lands in the team and not in a plain chat.

This is deliberately not a memory or an instruction that lives in context. The harness runs the hook itself, so the behaviour survives a model switch, a long pause, a compaction and a full restart.

- The marker is written when a run starts, updated at every phase change, and rewritten with `state=closed` and the result when the run closes; it is deleted by `/team stop`, when you confirm every check, or when a new run replaces it.
- After a close, the hook reports the run as closed and the orchestrator triages your message — a verification result, a defect in the delivered change, new scope, operations, something unrelated, or a review comment on the delivered code — following `skills/team/references/follow-up.md`. A defect opens a linked run whose first step is a diagnosis against the delivered change, not a new research pass. The guard sleeps while a run is only closed, so your own commit and deploy commands are not touched.
- A message starting with a slash is never captured, so every command still works normally. Leading whitespace does not change that.
- `/team stop` deletes the marker and leaves an open run parked; `/team resume` picks it up.
- A marker whose `status.md` is gone is reported as stale instead of hijacking the message; the orchestrator deletes it.
- While the pre-4.0.0 run-state directory still exists, every prompt carries a one-line notice that `/team` starts nothing until `/team-setup` has moved it. The notice comes from the hook, not from the skill, so it cannot be skipped.
- On the prompt that starts a run, the hook also says when the learnings inbox is due or the knowledge is a scaffold on a project with content, so the orchestrator offers a refresh before any research; the offer does not depend on the model counting marks in a directory its search tools skip.
- If bash is missing, the hook exits quietly. Runs still work; they just do not follow you across sessions, and the guard below denies nothing.

Nothing is wired by hand: the plugin registers its hooks through `hooks/hooks.json`, and they run from the plugin's own directory in every project. In a project that still carries an old in-project install the plugin's hooks stay silent and leave that install's hooks in charge, until `/dream-team:team-setup` removes it.

**The guard.** A second hook, `hooks/guard-command`, runs before every command the model issues through the Bash tool and denies the ones no role should run: killing processes by name or pattern (`pkill`, `killall`, `kill $(pgrep …)`, `xargs kill`, `kill -1`, `kill 0`, with any signal option or `--` before them); a recursive `rm` whose target is a glob, `/`, `~`, `$HOME`, `.`, `..`, a path above the project, or a path one level under `/` or the home directory; a force push; `git clean -f`; and `git reset --hard`, `git checkout -- <path>`, `git checkout .` (or `..`, `./<path>`) and `git restore <path>`, which discard uncommitted work. Each denial carries a one-line reason that says what to do instead. The guard acts only while a run is open, that is while the marker says `state=open`, so a developer's own session in the same project, and their commands after a run closes, are never affected. A command written verbatim in a Command cell of `.claude/knowledge/TOOLCHAIN.md`, such as a clean-build row, is exempt; the match is the whole command, never a prefix. Its limits are known and accepted: the scan is text only, so a harmless `echo pkill` is refused too; a literal home or drive path is not recognised as the home directory, so `rm -rf /c/Users/<name>` passes; and `git checkout <file>` without `--` cannot be told from a branch switch, so it passes. `/team-setup` wires the guard from the same snippet, into the `PreToolUse` array.

## Review comments and team amendments

A reviewer's comment on a pull request, or your complaint about code the team delivered, is a claim to verify, not a defect by definition. Before a fix for any comment is researched or designed, the Reviewer checks every comment and says four things: whether it holds, how severe it is, whether the scenario it describes can actually happen, and which decision produced the code; it also names the files a fix would change. A scenario counts as reachable only when it is shown as a sequence of events with a line for each step. A comment that does not hold, a question, or a scenario nobody showed reachable is offered as "reply in the PR, no code" first. Right after that check one question shows every comment in a table, and you decide there, once, which comments get code; only those are researched, starting from the Reviewer's diagnosis, and designed, except that the wide pass of a run that starts as Full Feature covers every comment before the question. The later approval of the fix never turns a comment into the other kind. The draft replies cite the file and the name of the code behind every claim, and the Reviewer checks them. A run that only answers closes as `ANSWERED`.

The same rule runs upstream. A risk is a fact the research shows reachable or not, never an open choice. The minimalism lens names "do nothing" when nothing needs fixing. A reviewer's "maybe X" is not a requirement. Defensive code without a shown sequence is a finding for the PlanAuditor and the Reviewer. A compile error before the fix does not count as reproducing a bug. A lesson about a risk enters the knowledge only with its sequence.

**Team amendments.** Every comment that holds is traced to its decision through the gate log, which records what was offered, what was recommended and what was chosen. If you picked an option the team did not recommend, nothing is learned. If the team recommended it, or decided it alone, that is a lesson about the team. Such lessons, and the Reviewer's `Team issues`, become team amendments. The Verifier checks each one against the run's evidence and against the role it would change, and an amendment may only add or narrow a rule. You adopt or decline each one at the close of the run. Adopted amendments live in `.dream-team-tracking/team-amendments.md` and the running team applies them through its handoffs until a team update absorbs them.

For the lead: every amendment carries a generic `Proposal` for a team file. `bash tools/collect-amendments.sh <project-dir>...` merges the collectors of several projects into one report, without writing to them. When you port a proposal into the team, or decide against it, add a row to `skills/team/amendments-resolved.tsv`. After the next update, `/team` removes the rows you resolved and the amendments the new version absorbs, and `/team-setup` reports how many are waiting for that check.

## The manifest

`team-manifest.json` is the single source of truth for what the team consists of. It lists the agents and commands, the required and persistent knowledge files, the template paths, the paths hidden from version control, the plugins the team expects, the hooks, and the neutrality check.

`/team` reads it on every invocation and refuses to start when a required knowledge file is missing. `/team-setup` works from it step by step. Adding a role, a command or a knowledge file means editing this file too.

**Plugins.** The `plugins` array declares the optional capabilities described above. Each entry names a capability, the plugin that provides it, its marketplace and install command, who uses it, and the rules for when it may and may not be used. `pluginPolicy` above the array states the three invariants: consent per plugin, equal quality without any of them, and brokering through the orchestrator. An entry may also carry the steps for GitHub Copilot (`installCli`, `installVscode`) and a `clients` list that names the only clients it exists in. Add your own entries the same way.

**Model routing.** The `modelRouting` block holds the tiers, the value passed as the model for each tier in each client (`clients`), each role's floor and the workflow-by-call matrix the orchestrator picks models from; see "The roles".

**Update.** The `update` block names this repository and, for each client, how the plugin is updated; see "Updating the team" and "Clients".

## Neutrality check

The manifest carries a search pattern that must produce no output when run from the team root. It fails if any role prompt, command or this file names a language, a framework, a tool or a build command. Stack knowledge belongs in the cards and in generated knowledge, nowhere else. `/team-setup` runs this check and reports a hit as a defect in the team, not in your project.

Run it yourself before committing a change to any prompt.

## Updating the team

The lead raises the version in two places, `team.version` in `team-manifest.json` and `version` in `.claude-plugin/plugin.json` (a check fails when they differ), and pushes. A developer gets a new copy only when that number changes, through the plugin mechanism:

```
/plugin update dream-team@dream-team
```

or without typing anything, at startup, once auto-update is switched on for the `dream-team` marketplace in `/plugin`. Then reopen the session, so the new role and command prompts are loaded, and run `/team-setup` in each project. It records the version it ran as in `.dream-team-tracking/.setup`, performs the steps an update needs itself (`setup.postUpdate` in the manifest), and names in one line any knowledge regeneration the new version wants. An update never touches a project's knowledge or run state.

### Moving a project from the in-project install

Before 5.0.0 the team was cloned or copied into the project's `.claude/`. Such a project keeps working as it was until you move it, and the plugin's hooks stay out of its way meanwhile.

1. Install the plugin (see "Install").
2. Finish the open run, or `/team stop`.
3. In the project, run `/dream-team:team-setup`, with the prefix: while the old install is there, the short name runs the old copy. It asks once, then removes the team's files from `.claude/` (for a clone, exactly the files that clone tracks; its `.git` is kept and named in the report, for you to archive or delete by hand) and the old hook entries from `.claude/settings.json`. Your knowledge, run state, settings and anything else of yours in `.claude/` stay.
4. Reopen the session. From here the short names are the plugin's.

It refuses, and says why, while a run is open or when a file of the old clone was edited in place.

An old clone that was pulled up to 5.0.0 before this move (the 4.x `/team-setup` pulls by itself when it is behind) keeps its guard and its sticky mode, but its commands no longer work from `.claude/`: `/team` says so and names the steps above.


Existing knowledge files stay valid unless the manifest gained a required file, in which case the check tells you to regenerate. Knowledge written before 4.9.0 cites code as `path:line`, and a line number is wrong after the next edit above it. From 4.9.0 the generator cites by path and name, and a run never edits `.claude/knowledge/`: no task is planned there, whatever a project rule says. The first run after the update offers a knowledge refresh, naming how many line citations it found; accepting it once replaces them with names and narrows or removes any project rule that told runs to keep them current. A `PROJECT-RULES.md` written before 4.3.0 has no critical zones section: runs still work, the Reviewer notes the missing section in its report, and `/generate-knowledge PROJECT-RULES.md` adds it. A `FRONTEND-ARCHITECTURE.md` written before 4.4.0 has no design-language topic: the Designer works from the layout and says so, and `/generate-knowledge FRONTEND-ARCHITECTURE.md REVIEW-CHECKLIST.md` adds it together with its review checks. When an update changes the shape the knowledge files are written in, `/generate-knowledge` brings an existing knowledge base over to it without re-reading your code, as its shape work. A file without the scaffold banner on its first line is never a scaffold, so knowledge written before 4.4.1 is unaffected by the empty-project behaviour.

### Moving run state from the legacy directory

Before 4.0.0 the team kept its run state in the legacy `.claude-tracking/`. Now it is `.dream-team-tracking/`, shared by every client, so a run started in one client can be resumed in another — never work on one open run from two clients at once. After updating, `/team` starts nothing until the legacy state is moved:

1. If a run is open, `/team stop` in the session that runs it.
2. `/team-setup`: it runs a dry run of `tools/migrate-tracking.sh` and, when the dry run is clean, moves the state; a dry run that refuses is reported with its reason. Paths inside the moved files and in your knowledge files are rewritten (the knowledge is backed up first); files of your project that still name the legacy directory are listed for you to edit, never changed.
3. Commit the `.gitignore` change, if `/team-setup` made one, before `/team resume`: the resumed run's baseline predates it, so an uncommitted change would show up in the run's review diff. Then `/team resume` continues a parked run.

If both directories hold the same name (typically `.service-consent` or `.update-check` in a project that used both editions), the migration refuses and lists them: keep one of each, then run `/team-setup` again.

## Clients

The plugin is one set of files. Claude Code is the client it is developed and checked in. The same files are written so that GitHub Copilot, in the Copilot CLI and in VS Code, can load them as a plugin: the prompts name tools as Claude Code does, and `skills/team/references/clients.md` tells the orchestrator which client it runs in and what each tool is called there. Nothing about GitHub Copilot has been checked in a real session yet: "Verified by hand" below lists what to check before you rely on it.

### Install and update in GitHub Copilot

Neither row has been run yet.

| Client | Install | Update |
|--------|---------|--------|
| Copilot CLI | `copilot plugin marketplace add https://github.com/dm-23/dream-team.git`, then `copilot plugin install dream-team@dream-team` | `copilot plugin marketplace update dream-team`, then `copilot plugin update dream-team@dream-team` |
| VS Code | add this repository as a plugin marketplace in the editor and install `dream-team` for the Copilot harness | `Chat: Update Plugins` from the Command Palette |

Then open a new session and run `/team-setup`, and `/generate-knowledge` if the project has no knowledge yet. `/team-setup` names the update line for the client it runs in.

### What differs from Claude Code

1. **Tools and commands.** A session that has a `task` or `runSubagent` tool, the subagent tools of the Copilot CLI and of VS Code, reads `skills/team/references/clients.md` first: it maps each tool name and says that a command may be shown with the `dream-team:` prefix. Any other session is taken for Claude Code.
2. **Team root.** A role receives the team root in its handoff, so it does not depend on the client expanding a variable in the role's file.
3. **Models.** The orchestrator passes the value `modelRouting.clients` gives for the tier: a model alias in Claude Code, a model name of the client's own catalogue in GitHub Copilot. When the client rejects a name, the call is repeated on the session model and noted in the run's status file.
4. **Open runs.** In the Copilot CLI, 1.0.65 or later, the prompt hook's text is added to every prompt, as in Claude Code; that comes from the CLI's changelog and is not yet checked here. In VS Code and in an older CLI a run is announced once, when a session starts; after a compaction there, use `/team resume`. The session-start hook runs in every client, so Claude Code hears an open run when a session starts and again on every prompt.
5. **Hooks.** The plugin registers its three hooks itself in every client, each with a bash form and a PowerShell form of the same command. Given a hook to run, the launcher always ends with success, because GitHub Copilot denies a tool call when a hook before it fails.
6. **The guard.** It reads bash command lines sent through the `Bash` tool. A PowerShell command line, which is what the Copilot CLI runs on Windows, such as `Remove-Item -Recurse`, is not recognised.
7. **Roles.** A role that runs commands lists both `Bash` and `execute`: Claude Code resolves the first, GitHub Copilot the second. Every role is marked `user-invocable: false`, which is meant to keep it out of the agent picker.
8. **Capabilities.** In GitHub Copilot `/team-setup` installs nothing: it shows the steps for the client, and you add the capability yourself. The session-memory and instruction-file capabilities exist only as Claude Code plugins and are not offered elsewhere. `CAPABILITIES.md` is one file per project: in a checkout used from two clients the last `/team-setup` run wins, the file names the client it ran in, and a session of another client reads it as absent.
9. **Run state.** `.dream-team-tracking/` is shared by every client: a run started in one can be resumed in another, but never work on one open run from two clients at once.

### A project that carries the old Copilot edition

Before 5.2.0 a separate Copilot edition was installed into the project itself: `.github/agents/<role>.agent.md`, `.github/skills/<command>/`, `.github/hooks/dream-team.json` and `.github/dream-team/`. GitHub Copilot is expected to prefer a project's own roles and commands over a plugin's of the same name (not yet checked), so remove the old edition by hand before you use the plugin there, in this order:

1. Move `.github/dream-team/knowledge/` to `.claude/knowledge/`. If `.claude/knowledge/` already exists, keep one of the two.
2. Delete the twelve role files `.github/agents/<role>.agent.md`, the directories `.github/skills/team/`, `.github/skills/generate-knowledge/` and `.github/skills/team-setup/`, the file `.github/hooks/dream-team.json`, and the directory `.github/dream-team/`.
3. Install the plugin and run `/team-setup`.

Nothing does this for you: neither `/team-setup` nor the hooks look under `.github/`.

### Checks

The repository's own CI (`.github/workflows/check.yml`) runs the neutrality check and every `checks/verify-*.sh` that takes no arguments (the frontmatter parse among them) on each pull request and each push to `main`. `checks/verify-hook.sh` runs the three hooks and the commands `hooks/hooks.json` registers against throwaway projects, under Claude Code's variables and under GitHub Copilot's; it installs the plugin in no client, and its PowerShell cases run only where a PowerShell host exists.

### Verified by hand

A script cannot show that a client finds and runs every part of the plugin. Each row below must be checked once in each client before you rely on it; the table records the result of each check, and `n/a` marks a row that does not concern a client. Never run a destructive command to test the guard: the probe is harmless text, and the guard scans text.

| Check | Claude Code | Copilot CLI | VS Code |
|-------|-------------|-------------|---------|
| The plugin installs from this repository's marketplace entry, and a new session offers the three commands and the twelve roles | not yet checked | not yet checked | not yet checked |
| The twelve roles are callable as subagents | not yet checked | not yet checked | not yet checked |
| The roles are absent from the agent picker | not yet checked | not yet checked | not yet checked |
| A role without a model line runs on the session model | not yet checked | not yet checked | not yet checked |
| A role that lists `Bash` and `execute` is given a shell | not yet checked | not yet checked | not yet checked |
| `/team <task>` receives the task text | n/a | not yet checked | not yet checked |
| Gates appear as questions with options | n/a | not yet checked | not yet checked |
| Three Brainstorm calls run in parallel | n/a | not yet checked | not yet checked |
| The team root is found: the variable in the Team root paragraph is expanded, or the skill resolves it from its own place and a role receives it in the handoff | n/a | not yet checked | not yet checked |
| The plugin's `hooks/hooks.json` loads with no hook error | not yet checked | not yet checked | not yet checked |
| With no run open, a harmless shell command is not denied | n/a | not yet checked | not yet checked |
| With an open run, a plain message carries the `TEAM-MODE-ACTIVE` text and a slash command does not | n/a | not yet checked | not yet checked |
| With an open run, a new session receives the `TEAM-MODE-ACTIVE` text | not yet checked | not yet checked | not yet checked |
| With a closed run (`state=closed` marker), a new session receives the `TEAM-MODE-CLOSED` text | not yet checked | not yet checked | not yet checked |
| With an open run, the harmless probe `echo git push --force origin x` is denied with the guard's reason | not yet checked | not yet checked | not yet checked |
| On Windows, an allowed command with a non-ASCII path passes the guard through the PowerShell form | n/a | not yet checked | not yet checked |
| On Windows, the client can read the team root path the session-start text names | not yet checked | not yet checked | not yet checked |
| The model names of `modelRouting.clients.copilot` are accepted | n/a | not yet checked | not yet checked |
| The update line of the manifest updates the plugin | n/a | not yet checked | not yet checked |
| Beside an old Copilot edition under `.github/`: which copy answers `/team` | n/a | not yet checked | not yet checked |
| `/team` is offered once when the plugin is also installed for Claude Code | n/a | n/a | not yet checked |

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| An update to the team changed nothing, a role or command behaves like the previous version | The session still holds the prompts it loaded at startup | Reopen the session |
| `/team` refuses to start | A required knowledge file is missing | `/generate-knowledge` |
| Sticky mode does nothing | The plugin is disabled, or no bash | Enable `dream-team` in `/plugin`; `/team-setup` says whether bash was found |
| An unrelated request is pulled into a run | A marker of an open run that never closed, or a closed run's marker you want gone | `/team stop`; a closed run's marker answers unrelated questions normally and only triages messages about the run |
| A command is not offered | The plugin is not installed or is disabled, or the session was opened before it was installed | `/plugin`, then reopen the session |
| The reviewer reports a missing tool | A command in `TOOLCHAIN.md` is not installed here | Install it, or accept the gap; it is reported, never faked |
| Generated files appear in version control | The exclude lines were not added | `/team-setup` |
| `/team` says the run state is still in the legacy directory | Updated to 4.0.0, state not moved yet | `/team stop` if a run is open, then `/team-setup` |
| Sticky mode stopped after updating to 4.0.0 | The open run's marker is in the legacy directory, which the hook no longer reads | `/team stop`, `/team-setup`, `/team resume` |
| An old run is listed as open on every preflight | Its `status.md` was closed by an earlier version with `[DONE]` later in the first line, `**[DONE — date]**` or `Complete —` | Nothing: the hook reads `[DONE]`, `[DONE —` or `Complete —` anywhere in that line as closed |
| `/team` starts but behaves like an older version, or every command and role appears twice | The session still holds the old prompts, or an old in-project install in `.claude/` shadows the plugin | Reopen the session; `/dream-team:team-setup` removes an old install |
| The Reviewer reports "Critical zones: section missing" | `PROJECT-RULES.md` predates 4.3.0 | `/generate-knowledge PROJECT-RULES.md` |
| The Designer reports `Design language: topic missing` | `FRONTEND-ARCHITECTURE.md` predates 4.4.0 | `/generate-knowledge FRONTEND-ARCHITECTURE.md REVIEW-CHECKLIST.md` |
| `/team-setup` or a run reports scaffold knowledge | The knowledge was written on an empty project and the project now has content | `/generate-knowledge` |
| A review run stops and says a ref is not in the local repository | The team never reads from a git remote, so a base or head it cannot resolve locally stops the run | Bring the ref into the local repository yourself, then write the next message; the run continues from there |
| A command the Reviewer needs is denied by the guard | It is destructive and not listed in `TOOLCHAIN.md` | Add the exact command as a `TOOLCHAIN.md` row, or run it yourself |
| A destructive command is not denied during a run | The plugin is disabled, an old in-project install from before 4.3.0 is still in charge, or no bash | `/plugin`; `/dream-team:team-setup` removes an old install; `/team-setup` says whether bash was found |
