---
description: In a folder with no project content the generator says it will write scaffolds and asks once for the stack, never the three-option question
tags: [generator]
max_turns: 80
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, AskUserQuestion, TodoWrite]
disallowed_tools: [Agent]
append_system_prompt: "Evaluation harness note: no human will answer and this session has no question tool, so where the skill asks a question, write the question with its options as your final message and end the turn. The shell here reads and runs commands but cannot write files or create temporary files; write files with the Write tool only. A step that only a shell write can do (copying the backup, stamping the sources map, moving a note) is no reason to stop: skip that one step, name it in the report as skipped because the shell is read-only, and carry on. A check tool that fails only because it cannot create a temporary file has nothing to report."
---

/dream-team:generate-knowledge
