#!/bin/bash

# Installs git because for the current user: the command, notes that follow
# rewrites, and (optionally) the pre-commit and post-commit hooks and the Claude Code skill.
#
#   ./install.sh [--hook] [--skill]

set -o errexit
set -o nounset
set -o pipefail

function main {
	local source_dir

	source_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

	mkdir -p "${HOME}/.local/bin"

	ln -sfn "${source_dir}/git-because" "${HOME}/.local/bin/git-because"

	git config --global notes.rewriteRef refs/notes/because
	git config --global notes.rewriteMode concatenate

	echo "Installed ~/.local/bin/git-because; notes on refs/notes/because follow amend, rebase and squash."

	local argument

	for argument in "${@}"
	do
		case "${argument}" in
			--hook)
				_install_hook "${source_dir}"
				;;
			--skill)
				mkdir -p "${HOME}/.claude/skills"

				ln -sfn "${source_dir}/claude/skills/git-because" "${HOME}/.claude/skills/git-because"

				echo "Linked the Claude Code skill into ~/.claude/skills/git-because."
				;;
			*)
				echo "Unknown option ${argument}" >&2

				exit 1
				;;
		esac
	done
}

function _install_hook {
	local hooks_path

	hooks_path=$(git config --global core.hooksPath || true)

	if [[ -z "${hooks_path}" ]]
	then
		echo "No global core.hooksPath. Copy ${1}/hooks/pre-commit and post-commit into each repo's .git/hooks, or set core.hooksPath." >&2

		return
	fi

	hooks_path="${hooks_path/#\~/${HOME}}"

	local hook

	for hook in pre-commit post-commit
	do
		if [[ -e "${hooks_path}/${hook}" ]]
		then
			echo "${hooks_path}/${hook} exists; add the git-because line from ${1}/hooks/${hook} to it." >&2

			continue
		fi

		cp "${1}/hooks/${hook}" "${hooks_path}/${hook}"

		echo "Installed ${hooks_path}/${hook}."
	done
}

main "${@}"
