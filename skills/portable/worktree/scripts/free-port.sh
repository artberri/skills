#!/usr/bin/env bash
# Prints one free TCP port for each port given, in order, one per line: the
# first port above it that nothing listens on (IPv4 or IPv6) and that this
# run neither printed nor was given. So a worktree never takes a default
# port, which the main checkout may start on at any time.
#
# Usage: free-port.sh <port>...
set -euo pipefail

in_use() {
	if command -v lsof >/dev/null 2>&1 &&
		lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1; then
		return 0
	fi
	(exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null && return 0
	(exec 3<>"/dev/tcp/::1/$1") 2>/dev/null && return 0
	return 1
}

[ $# -gt 0 ] || {
	echo "usage: $(basename "$0") <port>..." >&2
	exit 2
}
taken=" "
for want in "$@"; do
	case "$want" in
	'' | *[!0-9]*)
		echo "not a port: $want" >&2
		exit 2
		;;
	esac
	taken="$taken$want "
done
for want in "$@"; do
	port=$((want + 1))
	while in_use "$port" || case "$taken" in *" $port "*) true ;; *) false ;; esac do
		port=$((port + 1))
		if [ "$port" -gt 65535 ]; then
			echo "no free port above $want" >&2
			exit 1
		fi
	done
	taken="$taken$port "
	echo "$port"
done
