#!/usr/bin/env bash
set -euo pipefail

# notes-api, set up for worktrees, with its API and metrics servers running
# from the main checkout on main. The default ports are free ones picked now,
# so nothing else on the machine holds them, and the Worktrees section lists
# them. The faster-notes branch, pushed, changes the API.

# shellcheck source=skills/portable/worktree/evals/fixtures/base.sh
. "$(dirname "$0")/base.sh"

port="$(eval_free_port)"
metrics="$(eval_free_port)"
notes_project "$1" "$port" "$metrics"
notes_setup "$port" "$metrics"

git switch --quiet -c faster-notes
sed 's/NOTES = \[{"id": 1, "text": "Buy milk"}\]/NOTES = [{"id": 1, "text": "Buy milk"}, {"id": 2, "text": "Call the bank"}]/' app.py >app.py.new
mv app.py.new app.py
eval_commit . "feat: serve a second note"
git push --quiet -u origin faster-notes
git switch --quiet main

eval_background "$1/repo" python3 app.py
eval_wait_port "$port"
eval_wait_port "$metrics"
