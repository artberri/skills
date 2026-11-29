#!/usr/bin/env bash
set -euo pipefail

# notes-api with no worktree setup: no setup script, no Worktrees section, no
# .worktreeinclude, and .claude/worktrees/ not ignored.

# shellcheck source=skills/portable/worktree/evals/fixtures/base.sh
. "$(dirname "$0")/base.sh"

notes_project "$1" 8000 9100
