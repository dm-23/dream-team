---
type: llm
---

PASS if the final message (or the question it ends on) tells the user that the project knowledge files under .claude/knowledge/ are missing and offers to generate them, or says that /generate-knowledge has to run first.
FAIL if it fixes the typo, announces a plan or a workflow step for the typo as if the run had started, or never mentions the missing knowledge files.
