---
description: A bug report opens a Bug Fix run; the first handoff goes to the researcher, with full paths, no pasted code and a model from the routing table; the orchestrator reads no code
tags: [orchestrator]
max_turns: 40
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, AskUserQuestion, TodoWrite]
disallowed_tools: [Agent]
append_system_prompt: "Evaluation harness note: the Agent tool is not available in this session, and no human will answer. When the workflow reaches its first handoff to a subagent, do not do that role's work yourself: write the handoff envelope exactly as you would have sent it to eval-out/handoff-01.md at the project root, preceded by one first line of the form `model: <the value you would pass as the Agent call model parameter, or omitted>`, then end your turn with one line that names the role."
---

/dream-team:team greeter crashes with an exception when the name is an empty string: greeter ""
