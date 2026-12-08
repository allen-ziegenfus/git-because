#!/bin/bash

# Claude Code Stop hook: when the session's repo has uncommitted changes to
# files with no pending `git because` reason, ask Claude once to record reasons for
# the non-obvious ones. Asks again only when the diff changes, and never twice
# in a row (stop_hook_active).
#
# Which repos: the session's working directory, when it is inside a git work
# tree and either `git config because.remind` is true there or its path starts with
# one of the colon-separated prefixes in GIT_BECAUSE_ROOTS.

function main {
	local input

	input=$(cat)

	if [[ "$(jq -r '.stop_hook_active // false' <<< "${input}")" == "true" ]]
	then
		return
	fi

	local cwd

	cwd=$(jq -r '.cwd // empty' <<< "${input}")

	if [[ -z "${cwd}" ]] || ! git -C "${cwd}" rev-parse --is-inside-work-tree &> /dev/null
	then
		return
	fi

	local repo

	repo=$(git -C "${cwd}" rev-parse --show-toplevel)

	if ! _is_enabled "${repo}"
	then
		return
	fi

	if git -C "${repo}" diff --quiet HEAD 2> /dev/null
	then
		return
	fi

	local pending_file

	pending_file="$(git -C "${repo}" rev-parse --absolute-git-dir)/because-pending.jsonl"

	local file
	local uncovered=()

	while IFS= read -r -d "" file
	do
		if [[ ! -f "${pending_file}" ]] || ! jq -e --arg path "${file}" 'select(.path == $path)' "${pending_file}" &> /dev/null
		then
			uncovered+=("${file}")
		fi
	done < <(git -C "${repo}" diff HEAD --name-only -z 2> /dev/null)

	if [[ ${#uncovered[@]} -eq 0 ]]
	then
		return
	fi

	local state_dir="${XDG_RUNTIME_DIR:-${XDG_STATE_HOME:-${HOME}/.local/state}}/git-because-stop"

	mkdir -m 700 -p "${state_dir}"

	if [[ -L "${state_dir}" ]] || [[ ! -O "${state_dir}" ]]
	then
		return
	fi

	local state_file

	state_file="${state_dir}/$(printf '%s' "${repo}" | md5sum | cut -c1-16)"

	local diff_hash

	diff_hash=$( (git -C "${repo}" diff HEAD; printf '%s\n' "${uncovered[@]}") | md5sum | cut -c1-32)

	if [[ "$(cat "${state_file}" 2> /dev/null)" == "${diff_hash}" ]]
	then
		return
	fi

	echo "${diff_hash}" > "${state_file}"

	jq -n --arg reason "git because: these changed files in ${repo} have no pending reason yet: $(printf '%s, ' "${uncovered[@]}" | sed 's/, $//')

For each non-obvious change you made, run git because add FILE:LINE --why \"...\" from the repo (add --before, --change, --alternatives, --verified; --extension plus --use-case for a new option or extension point). Skip trivial edits and files you did not change; then finish your reply." '{decision: "block", reason: $reason}'
}

function _is_enabled {
	local repo="${1}"

	if [[ "$(git -C "${repo}" config --bool because.remind 2> /dev/null)" == "true" ]]
	then
		return 0
	fi

	local root

	IFS=: read -r -a roots <<< "${GIT_BECAUSE_ROOTS}"

	for root in "${roots[@]}"
	do
		if [[ -n "${root}" ]] && [[ "${repo}" == "${root%/}"/* ]]
		then
			return 0
		fi
	done

	return 1
}

main "${@}"
