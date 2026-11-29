#!/usr/bin/env bash
set -euo pipefail

# notes-api (see notes.sh) with its usual ports, 8000 and 9100, and no
# worktree setup yet.

# shellcheck source=skills/portable/setup-worktree/evals/fixtures/notes.sh
. "$(dirname "$0")/notes.sh"

notes_project "$1" 8000 9100
