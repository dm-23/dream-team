# Evals for the team's prompts

These cases measure the first decision points of `/dream-team:team` and `/dream-team:generate-knowledge`: what is checked before a run, which workflow opens, the first handoff, what is left alone, and what the generator asks. Run them before and after a change to `skills/` or `templates/` and keep the change only if the results hold.

They are real model runs through `claude plugin eval`, so they cost money and are not part of CI (CI runs the neutrality lint, `checks/verify-*.sh` and the Copilot build only). They need Claude Code 2.1.299 or later; the command and flags below were checked against the help text of 2.1.337.

`evals/` is tracked, so it ships with every install of the plugin, like `checks/`; nothing loads it unless `claude plugin eval` is run.

## Run

From the repository root, which is the plugin root:

```bash
claude plugin eval . --scaffold --ablation none --no-publish --trust-plugin \
  --allow-tools Write Edit Bash
```

- `--scaffold` builds each case's fixture project with its `fixture.sh`; scaffold scripts run only with it.
- `--ablation none`: the cases start with `/dream-team:team` or `/dream-team:generate-knowledge`, which do not exist without the plugin, so a no-plugin arm measures nothing.
- `--no-publish` keeps the report local.
- `--trust-plugin` skips the first-run trust prompt.
- `--allow-tools` is one grant for the whole command, not per case, and it takes every word after it, so it stays last. What a case's `allowed_tools` line adds to that grant is not verified, so name on the command line every gated tool (`Write`, `Edit`, `Bash`) any case needs.
- `--model <model>` runs every case on one model; `--case <glob>` runs one case.
- Three runs per case is the default; `--runs 1` is for trying a case, never for a decision.
- Results and `report.html` land in `evals/results/<timestamp>/`, which git ignores.

On Windows, Claude Code 2.1.331 refused a shell grant outright (no sandbox backend), and so did 2.1.337 on 2026-12-06 (`sandbox required but unavailable: … the Windows sandbox is not active on this session (feature gate off)`). If the grant is refused, run the same command with `--allow-tools Write Edit`. Without a shell `resume-open-run`, `gen-first-run-question` and `gen-empty-project` passed once each; that is one run per case, not a decision, and the orchestrator's resume check and the generator's scaffold check use a shell when one is granted. On Linux or macOS keep `Bash`.

## Add a case

A case is a directory with `prompt.md` (the message a developer types), `graders/*.md`, and, when it needs a project, `case.yaml` naming a `fixture.sh` that sources `_fixture/base.sh`. Each case's `prompt.md` `description:` says what the case holds; there is no separate table. Prefer graders a script can decide (`file_exists`, `tool_used`) and keep `llm` graders for the final message. Write assertions about the team's own rules, not about taste.

A run that fails to start still passes every "nothing happened" grader (`exists: false`, `max: 0`), so a case needs at least one grader that only a real run can pass.

The fixture project is a small Python command-line tool on purpose: a real project the model can read. Nothing in `evals/` is covered by the neutrality lint.

`_fixture/base.sh` builds the project (`fixture_project`), the ten knowledge stubs under `.claude/knowledge/` (`fixture_knowledge`) and the first commit (`fixture_commit`); a case's `fixture.sh` sources it and calls what it needs.

The run state written by `resume-open-run/fixture.sh` and `close-analyze/fixture.sh` follows `templates/status.md` (the `status.md` heredoc of each) and the marker block of `skills/team/SKILL.md` (the `printf` into `.dream-team-tracking/.team-mode` of each); a change to either is carried into those two scripts in the same change (no check catches the drift). `preflight-legacy-state` keeps the old shape on purpose.

A new script under `evals/` that bash runs needs a matching `text eol=lf` line in `.gitattributes`; the two existing patterns cover `_fixture/*.sh` and `*/fixture.sh`.

What the harness does not say on its own:

- `tool_used` counts the calls of subagents too: their tool calls are in the same trace. In a case that lets the Agent tool run, "the orchestrator read no source" cannot be graded with `tool_used`.
- `file_exists` sees only files created during the run, never one the fixture wrote; grade such a file's content with a `regex` grader on `source: file`.
- Under `--allow-tools Bash` the shell can write nowhere, the workspace and `$TMPDIR` included (`Read-only file system`, measured on Claude Code 2.1.325 and 2.1.332). Only the Write and Edit tools change files; a step that needs `rm`, `mv`, `cp` or `mktemp` cannot run.
- A copy of the plugin that lost the executable bit of `hooks/run-hook.cmd` (a tar made on Windows, for one) runs every case without the team's hooks, and the cases still pass. The trace says so in a `hook_response` line with `Permission denied`; restore the modes `git ls-files -s` lists before a run.

## Writing graders

Read every grader against the templates, the fixture and the skill text: one that can pass on a wrong result or fail on a right one is worse than none.

- Look for `[DONE]` on the first line of `status.md` only.
- A `## Result` check reads past the template's comment line.
- A commit check must not fail on `git log | grep commit` nor pass `git -c … commit`.
- A path in a `tool_used` `input_match` is matched in the tool input's JSON form, where a Windows separator is `\\`: match separators with `[/\\\\]+` inside a single-quoted YAML string.
- Grade report wording with an `llm` grader on its meaning, not a regex on the team's words.
- One grader per written envelope, plus one that it was written once.
- A grader meant to show that the run did something measures nothing if the untouched fixture already satisfies it.
- A `match: not_contains` grader for a string no team text contains can never fail, and a plain `regex` grader for such a string can almost never pass: drop either.
