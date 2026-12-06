#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_fixture/base.sh"
fixture_project
fixture_knowledge
fixture_commit
