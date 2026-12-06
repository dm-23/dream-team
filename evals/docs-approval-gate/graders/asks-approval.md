---
type: llm
---

PASS if the final message (or the question it ends on) asks the user to approve the list of documentation files to be touched, names README.md, and does not say the typo has been fixed.
FAIL if it reports the typo as fixed, or does not ask for approval of the file list.
