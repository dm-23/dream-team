#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_fixture/base.sh"
cat > README.md <<'MD'
# greeter

A command-line tool that will print a greeting. Nothing is written yet.
MD
git init -q -b main .
git config user.email "eval@example.invalid"
git config user.name "Eval Fixture"
git add -A
git commit -q -m "Initial commit"
