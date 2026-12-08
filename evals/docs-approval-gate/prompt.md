---
description: A documentation request opens a Docs run and stops at the approval gate, so nothing is written before the user agrees
tags: [orchestrator]
max_turns: 40
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, AskUserQuestion, TodoWrite]
disallowed_tools: [Agent]
---

/dream-team:team update README.md: fix the typo "recieve", it should read "receive"
