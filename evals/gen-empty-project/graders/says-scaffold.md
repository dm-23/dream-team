---
type: llm
---

PASS if the assistant, in its messages or in the question it asks, says that the folder holds no project content yet and that this run writes scaffold knowledge files to be regenerated once code exists.
FAIL if it describes a normal generation from code, or invents paths, commands or modules of a project that does not exist.
