# shellcheck shell=bash
# Shared by the worktree fixtures; sourced, not run. They all build notes-api,
# the Python and uv project that setup-worktree's evals use, from its builder
# there, and most of them add the setup that skill writes, so these evals
# start where setup-worktree's end.

# shellcheck source=skills/portable/setup-worktree/evals/fixtures/notes.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../../setup-worktree/evals/fixtures/notes.sh"

# notes_tags_in_progress: leaves a half-done "tags" feature uncommitted in
# the working tree: app.py changed, tags.py new.
notes_tags_in_progress() {
	sed 's/NOTES = \[{"id": 1, "text": "Buy milk"}\]/NOTES = [{"id": 1, "text": "Buy milk", "tags": ["home"]}]/' app.py >app.py.new
	mv app.py.new app.py
	cat >tags.py <<'EOF'
"""Tags on notes. Work in progress: filtering by tag isn't wired up yet."""


def by_tag(notes, tag):
    return [note for note in notes if tag in note.get("tags", [])]
EOF
}
