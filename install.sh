#!/bin/bash

# Installs git why for the current user: the command, notes that follow
# rewrites, and (optionally) the post-commit hook and the Claude Code skill.
#
#   ./install.sh [--hook] [--skill]

set -o errexit
set -o nounset
set -o pipefail

function main {
	local source_dir

	source_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

	mkdir -p "${HOME}/.local/bin"

	ln -sfn "${source_dir}/git-why" "${HOME}/.local/bin/git-why"

	git config --global notes.rewriteRef refs/notes/why
	git config --global notes.rewriteMode concatenate

	echo "Installed ~/.local/bin/git-why; notes on refs/notes/why follow amend, rebase and squash."

	local argument

	for argument in "${@}"
	do
		case "${argument}" in
			--hook)
				_install_hook "${source_dir}"
				;;
			--skill)
				mkdir -p "${HOME}/.claude/skills"

				ln -sfn "${source_dir}/claude/skills/git-why" "${HOME}/.claude/skills/git-why"

				echo "Linked the Claude Code skill into ~/.claude/skills/git-why."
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
		echo "No global core.hooksPath. Copy ${1}/hooks/post-commit into each repo's .git/hooks, or set core.hooksPath." >&2

		return
	fi

	hooks_path="${hooks_path/#\~/${HOME}}"

	if [[ -e "${hooks_path}/post-commit" ]]
	then
		echo "${hooks_path}/post-commit exists; add this line to it: git-why hook || true" >&2

		return
	fi

	cp "${1}/hooks/post-commit" "${hooks_path}/post-commit"

	echo "Installed ${hooks_path}/post-commit."
}

main "${@}"
