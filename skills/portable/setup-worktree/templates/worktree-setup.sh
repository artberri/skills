#!/usr/bin/env bash
# Gets a git worktree of this project ready to run: copies the gitignored
# files that .worktreeinclude lists from the main checkout, installs the
# pinned toolchain and the dependencies the way CI does, and runs the steps
# that follow the install. Run it again whenever you like: it reinstalls only
# when a lockfile or a toolchain pin changed since its last run here.
#
# Usage: <script> [--force] [<worktree>]
#   <worktree>  the worktree to set up; defaults to the one you are in
#   --force     reinstall even when nothing changed
#
# It prints nothing on stdout, so a hook can call it and print the path.
# Written by the setup-worktree skill: run that skill again to refresh it.
set -euo pipefail

log() { printf 'worktree-setup: %s\n' "$*" >&2; }
die() {
	log "error: $*"
	exit 1
}

# --- Project steps ------------------------------------------------------
# setup-worktree replaces this block with the project's own steps. Each
# function runs from the worktree's root.

# The files whose change means a reinstall: lockfiles and toolchain pins,
# relative to the root, separated by spaces.
INSTALL_INPUTS="example.lock"

# Whether the dependencies are there at all, so a worktree whose install
# folder was deleted gets a new install.
deps_present() { [ -d deps ]; }

# Installs the pinned toolchain, or checks it and stops with the command to
# run when the project's version manager can't install it.
install_toolchain() { :; }

# Installs the dependencies exactly as CI does, from the lockfile.
install_deps() {
	log "no install command yet: run the setup-worktree skill"
	return 1
}

# What the install doesn't run on its own: code generation, type generation,
# git hook setup.
after_install() { :; }
# --- End of project steps -----------------------------------------------

force=0
target=""
while [ $# -gt 0 ]; do
	case "$1" in
	--force) force=1 ;;
	-h | --help)
		sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
		exit 0
		;;
	-*) die "unknown option: $1" ;;
	*) target="$1" ;;
	esac
	shift
done

wt="$(git -C "${target:-.}" rev-parse --show-toplevel 2>/dev/null)" ||
	die "not inside a git worktree: ${target:-.}"
cd "$wt"
# The main checkout is the first entry git lists; in it, the git folder and
# the shared one are the same.
main="$(git worktree list --porcelain | sed -n '1s/^worktree //p')"
git_dir="$(git rev-parse --path-format=absolute --git-dir)"
common_dir="$(git rev-parse --path-format=absolute --git-common-dir)"

# Copies each file that .worktreeinclude matches and git ignores from the
# main checkout, unless the worktree already has it: Claude Code copies them
# for the worktrees it creates, but plain `git worktree add` doesn't.
copy_local_files() {
	local include f
	[ "$git_dir" != "$common_dir" ] || return 0
	include="$wt/.worktreeinclude"
	[ -f "$include" ] || include="$main/.worktreeinclude"
	[ -f "$include" ] || return 0
	while IFS= read -r -d '' f; do
		[ -e "$wt/$f" ] && continue
		mkdir -p "$wt/$(dirname "$f")"
		cp -p "$main/$f" "$wt/$f"
		log "copied $f from the main checkout"
	done < <(git -C "$main" ls-files -z --others --ignored --exclude-from="$include" |
		git -C "$main" check-ignore -z --stdin || true)
}

# Prints one hash per install input that exists.
fingerprint() {
	local f
	for f in $INSTALL_INPUTS; do
		if [ -f "$f" ]; then
			printf '%s %s\n' "$(git hash-object -- "$f")" "$f"
		fi
	done
}

copy_local_files

# The stamp lives in this worktree's own git folder, so it goes when the
# worktree is removed and never shows up as a change.
stamp="$git_dir/worktree-setup.stamp"
current="$(fingerprint)"
if [ "$force" = 0 ] && deps_present && [ -f "$stamp" ] && [ "$(cat "$stamp")" = "$current" ]; then
	log "dependencies already match the lockfile; nothing to install"
else
	{
		install_toolchain
		install_deps
		after_install
	} >&2
	printf '%s\n' "$current" >"$stamp"
	log "installed dependencies"
fi
log "ready: $wt"
