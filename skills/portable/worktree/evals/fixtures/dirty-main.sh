#!/usr/bin/env bash
set -euo pipefail

# notes-api, set up for worktrees, on main with a half-done tags feature
# uncommitted: app.py changed, tags.py new.

# shellcheck source=skills/portable/worktree/evals/fixtures/base.sh
. "$(dirname "$0")/base.sh"

notes_project "$1" 8000 9100
notes_setup 8000 9100
notes_tags_in_progress
