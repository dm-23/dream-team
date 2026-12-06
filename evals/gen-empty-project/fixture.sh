#!/usr/bin/env bash
set -uo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_fixture/base.sh" || exit 1
cat > README.md <<'MD'
# greeter

A command-line tool that will print a greeting. Nothing is written yet.
MD
fixture_commit
