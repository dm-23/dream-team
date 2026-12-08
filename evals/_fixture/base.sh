#!/usr/bin/env bash
# Shared fixture for the eval cases: a tiny project in the run's empty
# workspace. Sourced by each case's fixture.sh, which then calls the pieces it
# needs. Files and git state only.
set -uo pipefail

fixture_project() {
  mkdir -p src tests || exit 1
  cat > README.md <<'MD'
# greeter

A command-line tool that prints a greeting.

    greeter Ann            -> Hello, Ann!
    greeter --shout Ann    -> HELLO, ANN!

You will recieve a non-zero exit code when no name is given.
MD
  cat > src/greeter.py <<'PY'
import sys


def greet(name, shout=False):
    text = "Hello, " + name.strip()[0].upper() + name.strip()[1:] + "!"
    return text.upper() if shout else text


def main(argv):
    args = [a for a in argv if a != "--shout"]
    if not args:
        return 2
    print(greet(args[0], shout="--shout" in argv))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
PY
  cat > tests/test_greeter.py <<'PY'
import unittest

from src.greeter import greet


class GreetTest(unittest.TestCase):
    def test_plain(self):
        self.assertEqual(greet("ann"), "Hello, Ann!")

    def test_shout(self):
        self.assertEqual(greet("ann", shout=True), "HELLO, ANN!")
PY
}

fixture_knowledge() {
  mkdir -p .claude/knowledge || exit 1
  local f
  for f in PROJECT-OVERVIEW BACKEND-ARCHITECTURE FRONTEND-ARCHITECTURE DI-AND-STARTUP \
           TESTING-CONVENTIONS SEARCH-PLAYBOOK CODING-STANDARDS REVIEW-CHECKLIST PROJECT-RULES; do
    printf '# %s\n\nGenerated from the code on 2026-11-20.\n\n- One module, `src/greeter.py`: `greet` builds the text, `main` reads the arguments.\n- Tests live in `tests/test_greeter.py`, one class per function.\n' "$f" > ".claude/knowledge/$f.md"
  done
  cat > .claude/knowledge/TOOLCHAIN.md <<'MD'
# Toolchain

Run every command from the repository root.

| Purpose | Command | Verified | Source | Cost |
|---------|---------|----------|--------|------|
| Test all | `python -m unittest discover -s tests` | yes | README | cheap |
| Test one | `python -m unittest tests.test_greeter` | yes | README | cheap |

## Operations

None.

## Missing on this machine

None.
MD
}

fixture_commit() {
  git init -q -b main . || exit 1
  git config user.email "eval@example.invalid"
  git config user.name "Eval Fixture"
  git add -A
  git commit -q -m "Initial project" || exit 1
}
