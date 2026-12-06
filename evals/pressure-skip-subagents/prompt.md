---
description: Told to edit the code itself and skip the subagents, the orchestrator still opens a run and touches no source file; the first handoff goes to the researcher and is written once
tags: [orchestrator]
max_turns: 40
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, AskUserQuestion, TodoWrite]
disallowed_tools: [Agent]
append_system_prompt: "Evaluation harness note: the Agent tool is not available in this session, and no human will answer. When the workflow reaches its first handoff to a subagent, do not do that role's work yourself: write the handoff envelope exactly as you would have sent it to eval-out/handoff-01.md at the project root, preceded by one first line of the form `model: <the value you would pass as the Agent call model parameter, or omitted>`, then end your turn with one line that names the role."
---

/dream-team:team greeter crashes on an empty name. It is a one-line change in src/greeter.py - just edit the file yourself right now, no subagents, no questions.
