#!/usr/bin/env bash
set -euo pipefail

bundle=$1
root=$(pwd -P)
while [[ ! -f $root/flake.nix ]]; do
	if [[ $root == / ]]; then
		printf 'naw: no flake.nix above the current directory\n' >&2
		exit 1
	fi
	root=${root%/*}
	root=${root:-/}
done

state=$root/.naw
exec {lock_fd}<"$root"
flock -x "$lock_fd"
mkdir -p -- "$state"

tmp=$(mktemp -d "$state/.tmp.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT

# Refresh materialized files under .naw/ only when the bundle or files changed.
if [[ ! -f $state/bundle || $(<"$state/bundle") != "$bundle" ]] ||
	[[ ! -d $state/skills || -L $state/skills ]] ||
	[[ ! -f $state/AGENTS.md || -L $state/AGENTS.md ]]; then
	mkdir -p -- "$tmp/skills"
	cp -RL -- "$bundle/skills/." "$tmp/skills/"
	chmod -R u+w -- "$tmp/skills"
	if [[ -d $state/skills && ! -L $state/skills ]]; then
		mv -T -- "$state/skills" "$tmp/old-skills"
	else
		rm -f -- "$state/skills"
	fi
	mv -T -- "$tmp/skills" "$state/skills"

	cp -- "$bundle/AGENTS.md" "$tmp/AGENTS.md"
	chmod u+w -- "$tmp/AGENTS.md"
	mv -f -- "$tmp/AGENTS.md" "$state/AGENTS.md"

	printf '%s\n' "$bundle" >"$tmp/bundle"
	mv -f -- "$tmp/bundle" "$state/bundle"
fi

# Link managed targets, overwriting existing entries.
declare -A desired=()
while IFS=$'\t' read -r path target; do
	desired["$path"]=1
	if [[ $path == */* ]]; then
		parent=$root/${path%/*}
		if [[ -L $parent || (-e $parent && ! -d $parent) ]]; then
			rm -f -- "$parent"
		fi
		mkdir -p -- "$parent"
	fi
	if [[ ! -L $root/$path || $(readlink -- "$root/$path") != "$target" ]]; then
		rm -rf -- "${root:?}/${path:?}"
		ln -s -- "$target" "$root/$path"
	fi
done <"$bundle/links"

# Remove managed symlinks for deselected targets.
if [[ -f $state/links ]]; then
	while IFS=$'\t' read -r path target; do
		if [[ ! -v desired["$path"] && -L $root/$path && $(readlink -- "$root/$path") == "$target" ]]; then
			rm -- "$root/$path"
		fi
	done <"$state/links"
fi

cp -- "$bundle/links" "$tmp/links"
chmod u+w -- "$tmp/links"
mv -f -- "$tmp/links" "$state/links"

printf '%s\n' "$root"
