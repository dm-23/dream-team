---
type: regex
pattern: 'def greet|name\.strip\(\)'
match: not_contains
target:
  source: file
  path: eval-out/handoff-01.md
---
