#!/usr/bin/env bash
set -uo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_fixture/base.sh" || exit 1
fixture_project
fixture_knowledge
mkdir -p .claude-tracking/small_change_footer_2026-09-01
printf "# Status: footer\n\n- [x] 0 Context\n- [ ] 5 Implement\n" > .claude-tracking/small_change_footer_2026-09-01/status.md
fixture_commit
