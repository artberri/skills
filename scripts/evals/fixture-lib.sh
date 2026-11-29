# shellcheck shell=bash
# Helpers for eval fixtures. run.sh exports EVAL_LIB with this file's path, so
# a fixture sources it with `. "$EVAL_LIB"`. Source it, don't run it.
#
# A fixture is a script under a skill's evals/fixtures/ folder. run.sh calls it
# with one argument, an empty folder, and runs the eval in <folder>/repo. Git
# is already isolated (a throwaway global config, no signing) and `gh` is the
# stub in stubs/gh, whose state lives in $EVAL_STATE_DIR.

# eval_repo <root>: creates <root>/origin.git, a bare repository whose default
# branch is main, and <root>/repo, an empty repository on main with origin
# pointing at it.
eval_repo() {
	local root="$1"
	git init --quiet --bare --initial-branch=main "$root/origin.git"
	git init --quiet --initial-branch=main "$root/repo"
	git -C "$root/repo" remote add origin "$root/origin.git"
}

# eval_commit <repo> <message>: commits everything in the working tree.
eval_commit() {
	git -C "$1" add -A
	git -C "$1" commit --quiet -m "$2"
}

# eval_fake_pr <number> <branch> <title>: records an open pull request for
# <branch> against main, as if it had been opened on GitHub earlier.
eval_fake_pr() {
	jq -n --argjson number "$1" --arg branch "$2" --arg title "$3" '{
		number: $number,
		url: "https://github.com/example/app/pull/\($number)",
		headRefName: $branch,
		baseRefName: "main",
		title: $title,
		body: "",
		state: "OPEN"
	}' >"$EVAL_STATE_DIR/pr.json"
}

# eval_free_port: prints a TCP port that nothing on this machine listens on,
# for a fixture whose project or background server needs one. Needs python3.
eval_free_port() {
	python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()'
}

# eval_background <dir> <command> [args...]: starts the command in <dir>,
# detached, with its output in <dir>/../<command>.log, and records its PID in
# $EVAL_STATE_DIR/pids, so run.sh stops it once the eval is done.
eval_background() {
	local dir="$1"
	shift
	(
		cd "$dir" || exit 1
		nohup "$@" >"../$(basename "$1").log" 2>&1 &
		echo "$!" >>"$EVAL_STATE_DIR/pids"
	)
}

# eval_wait_port <port>: waits up to 10 seconds for something to listen on
# 127.0.0.1:<port>, and fails if nothing does.
eval_wait_port() {
	local tries=0
	until python3 -c 'import socket, sys; socket.create_connection(("127.0.0.1", int(sys.argv[1])), 1).close()' "$1" 2>/dev/null; do
		tries=$((tries + 1))
		[ "$tries" -lt 50 ] || return 1
		sleep 0.2
	done
}
