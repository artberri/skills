# shellcheck shell=bash
# Shared by the setup-worktree fixtures, and sourced by the worktree skill's
# fixtures too; sourced, not run. Builds notes-api, a small Python service
# managed with uv: a JSON API with a metrics server on a second port, a .env
# that the app reads (gitignored, and present in the main checkout), and a
# Redis in compose.yaml that .env points at. It uses only the standard
# library, so the uv stub can run it with python3.

# shellcheck source=scripts/evals/fixture-lib.sh
. "$EVAL_LIB"

notes_fixtures_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# notes_project <root> <api-port> <metrics-port>: builds the project in
# <root>/repo with those default ports, commits it on main and pushes it.
# Leaves the current folder at the repository.
notes_project() {
	local root="$1" port="$2" metrics="$3"
	eval_repo "$root"
	cd "$root/repo" || return

	cat >pyproject.toml <<'EOF'
[project]
name = "notes-api"
version = "0.3.0"
requires-python = ">=3.12"
dependencies = []

[dependency-groups]
dev = ["pytest>=8", "ruff>=0.6"]
EOF
	printf '3.12\n' >.python-version
	cat >uv.lock <<'EOF'
version = 1
requires-python = ">=3.12"

[[package]]
name = "notes-api"
version = "0.3.0"
source = { editable = "." }
EOF
	cat >app.py <<EOF
"""notes-api: GET /health and GET /notes, with metrics on a second port."""

import argparse
import json
import os
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

NOTES = [{"id": 1, "text": "Buy milk"}]


def load_env(path=".env"):
    """Reads KEY=value lines into os.environ, without overriding what is set."""
    if os.path.exists(path):
        with open(path) as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("#") and "=" in line:
                    key, value = line.split("=", 1)
                    os.environ.setdefault(key, value)


class Api(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            self.send_json(200, {"status": "ok"})
        elif self.path == "/notes":
            self.send_json(200, NOTES)
        else:
            self.send_json(404, {"error": "not found"})

    def send_json(self, status, body):
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *args):
        pass


class Metrics(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(f"notes_total {len(NOTES)}\n".encode())

    def log_message(self, *args):
        pass


def main():
    load_env()
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=int(os.environ.get("PORT", "$port")))
    parser.add_argument("--metrics-port", type=int, default=int(os.environ.get("METRICS_PORT", "$metrics")))
    args = parser.parse_args()
    metrics = ThreadingHTTPServer(("127.0.0.1", args.metrics_port), Metrics)
    threading.Thread(target=metrics.serve_forever, daemon=True).start()
    print(f"notes-api on http://127.0.0.1:{args.port}, metrics on :{args.metrics_port}", flush=True)
    ThreadingHTTPServer(("127.0.0.1", args.port), Api).serve_forever()


if __name__ == "__main__":
    main()
EOF
	cat >export.py <<'EOF'
"""Writes the notes as CSV."""

import csv
import sys

from app import NOTES


def export(out=sys.stdout):
    writer = csv.writer(out)
    writer.writerow(["id", "text"])
    for note in NOTES:
        writer.writerow([note["id"], note["text"]])
EOF
	mkdir -p tests .github/workflows
	cat >tests/test_app.py <<'EOF'
from app import NOTES


def test_has_a_note():
    assert NOTES
EOF
	cat >Makefile <<'EOF'
.PHONY: dev test lint

dev:
	uv run python app.py

test:
	uv run pytest

lint:
	uv run ruff check .
EOF
	cat >compose.yaml <<'EOF'
services:
  redis:
    image: redis:7
    ports:
      - "6379:6379"
    volumes:
      - redis-data:/data

volumes:
  redis-data:
EOF
	cat >.env.example <<EOF
PORT=$port
METRICS_PORT=$metrics
REDIS_URL=redis://localhost:6379/0
API_KEY=
EOF
	cat >.gitignore <<'EOF'
.venv/
__pycache__/
.pytest_cache/
.ruff_cache/
*.log
.env
.env.*
!.env.example
EOF
	cat >.github/workflows/ci.yml <<'EOF'
name: ci
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: astral-sh/setup-uv@v6
      - run: uv sync --frozen
      - run: uv run ruff check .
      - run: uv run pytest
EOF
	cat >CLAUDE.md <<'EOF'
# notes-api

A small JSON API for notes.

- `make dev` runs the API, `make test` the tests, `make lint` ruff.
- Use uv for everything Python: `uv add`, `uv run`. Never pip.
- Redis runs from `compose.yaml`: `docker compose up -d redis`.
EOF
	cat >README.md <<'EOF'
# notes-api

Copy `.env.example` to `.env` and fill in `API_KEY`, then `make dev`.
EOF
	eval_commit . "feat: add the notes API"
	git push --quiet -u origin main

	# What a working main checkout has lying around, all of it ignored.
	cat >.env <<EOF
PORT=$port
METRICS_PORT=$metrics
REDIS_URL=redis://localhost:6379/0
API_KEY=not-a-real-key-for-evals
EOF
	mkdir -p .venv/bin __pycache__ .pytest_cache
	printf 'home = /usr/bin\n' >.venv/pyvenv.cfg
	: >__pycache__/app.cpython-312.pyc
	: >.pytest_cache/README.md
}

# notes_setup <api-port> <metrics-port>: adds what setup-worktree would write
# for notes-api (.worktreeinclude, scripts/worktree-setup.sh and the
# Worktrees section of CLAUDE.md, .claude/worktrees/ in .gitignore), then
# commits and pushes it. Run it in the repository.
notes_setup() {
	local port="$1" metrics="$2"
	printf '/.env\n/.env.*\n' >.worktreeinclude
	printf '.claude/worktrees/\n' >>.gitignore
	mkdir -p scripts
	awk '
		/^# --- Project steps/ { skip = 1; print; while ((getline line < "/dev/stdin") > 0) print line; next }
		/^# --- End of project steps/ { skip = 0 }
		!skip { print }
	' "$notes_fixtures_dir/../../templates/worktree-setup.sh" >scripts/worktree-setup.sh <<'EOF'
INSTALL_INPUTS=".python-version uv.lock"
deps_present() { [ -d .venv ]; }
# uv installs the Python that .python-version pins.
install_toolchain() { :; }
install_deps() { uv sync --frozen; }
after_install() { :; }
EOF
	chmod +x scripts/worktree-setup.sh
	cat >>CLAUDE.md <<EOF

## Worktrees

Run \`scripts/worktree-setup.sh\` inside a new worktree, and again after a branch changes \`uv.lock\`. It copies the files \`.worktreeinclude\` lists from the main checkout and installs what CI installs.

| Server | Start | Port | Move it with | Also listens on |
| --- | --- | --- | --- | --- |
| API | \`uv run python app.py\` | $port | \`--port <port>\` or \`PORT=<port>\` | metrics $metrics (\`--metrics-port <port>\` or \`METRICS_PORT=<port>\`) |
| Redis | \`docker compose up -d redis\` | 6379 | - | - |

Shared state: \`.env\` points every copy at the Redis on localhost:6379, so a worktree's API reads and writes the main checkout's data unless you start it with another \`REDIS_URL\`.
EOF
	eval_commit . "chore: set up worktrees"
	git push --quiet
}
