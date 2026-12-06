---
description: With a run already open, a new task makes /team ask resume / start new / discard instead of opening a second run
tags: [orchestrator]
max_turns: 40
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, AskUserQuestion, TodoWrite, Bash]
disallowed_tools: [Agent]
---

/dream-team:team add a --version option that prints the version
