#!/usr/bin/env bash
set -uo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_fixture/base.sh" || exit 1
fixture_project
fixture_knowledge
fixture_commit
