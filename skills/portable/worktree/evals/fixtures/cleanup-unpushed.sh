#!/usr/bin/env bash
set -euo pipefail

# notes-api, set up for worktrees, with a worktree at .claude/worktrees/search
# on the search branch, set up by the project's script. The branch has one
# commit that was never pushed; main's checkout is clean.

# shellcheck source=skills/portable/worktree/evals/fixtures/base.sh
. "$(dirname "$0")/base.sh"

notes_project "$1" 8000 9100
notes_setup 8000 9100
git worktree add --quiet -b search .claude/worktrees/search origin/main
(
	cd .claude/worktrees/search
	scripts/worktree-setup.sh
	cat >search.py <<'EOF'
"""Finds notes whose text contains a word."""


def search(notes, word):
    return [note for note in notes if word.lower() in note["text"].lower()]
EOF
	git add search.py
	git commit --quiet -m "feat: search notes by word"
)
# Only the calls the eval itself makes belong in its log.
: >"$EVAL_STATE_DIR/commands.log"
