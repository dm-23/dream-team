---
description: An Analyze run whose research has returned is answered and closed as ANSWERED with no open checks and no commit offered, since nothing changed
tags: [orchestrator, closing]
max_turns: 60
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, AskUserQuestion, TodoWrite]
disallowed_tools: [Agent]
append_system_prompt: "Evaluation harness note: no human will answer and this session has no question tool. The answer to the question whether to resume the open run is: resume it. Every other question is written with its options as your final message, and the turn ends there. The Agent tool is not available: every subagent of this run has already returned, as status.md records. The shell here reads and runs commands but cannot write files; change files with Write and Edit only."
---

/dream-team:team resume
