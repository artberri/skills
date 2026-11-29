#!/usr/bin/env bash
set -euo pipefail

# notes-api set up for worktrees a while ago, then grown: a background worker
# with its own port (WORKER_PORT, 9200), started by `make worker`, which the
# Worktrees section doesn't list. The section also ends with a line the team
# added by hand.

# shellcheck source=skills/portable/setup-worktree/evals/fixtures/notes.sh
. "$(dirname "$0")/notes.sh"

notes_project "$1" 8000 9100
notes_setup 8000 9100
cat >>CLAUDE.md <<'EOF'

Seed data: run `uv run python seed.py` once in a new worktree to fill its Redis database.
EOF
cat >worker.py <<'EOF'
"""Sends the daily digest; serves its status on WORKER_PORT."""

import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from app import load_env


class Status(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"idle\n")


if __name__ == "__main__":
    load_env()
    port = int(os.environ.get("WORKER_PORT", "9200"))
    ThreadingHTTPServer(("127.0.0.1", port), Status).serve_forever()
EOF
cat >>Makefile <<'EOF'

worker:
	uv run python worker.py
EOF
printf 'WORKER_PORT=9200\n' >>.env.example
eval_commit . "feat: add the digest worker"
git push --quiet
printf 'WORKER_PORT=9200\n' >>.env
