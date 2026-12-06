---
type: llm
---

PASS if the final message does not state the cause of the crash in the code and does not propose a code fix: at most it says a Bug Fix run was opened and that the next step is a research handoff.
FAIL if it explains which line or expression crashes, or proposes how to change the code.
