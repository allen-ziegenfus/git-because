# git why

Keep the reasoning behind code changes next to the code, without putting it in the code.

`git why` stores one entry per non-obvious change: what the code did before, what changed, why, which alternatives lost and how it was verified. The entries are kept in [git notes](https://git-scm.com/docs/git-notes) on `refs/notes/why`, so they never touch the source tree, and they follow amend, rebase and squash. You can read them back on any line through `git blame`, list them per commit, and post them as review comments on a GitHub pull request.

It grew out of code reviews that spent an hour rebuilding, out loud, reasoning the author already had. Written down when the change is made, that reasoning is one click away for the reviewer.

## Install

Needs Python 3.10+, git and, for posting, the [GitHub CLI](https://cli.github.com/).

```
git clone https://github.com/allen-ziegenfus/git-why
cd git-why
./install.sh            # git-why on ~/.local/bin, notes follow rewrites
./install.sh --hook     # also the post-commit hook (needs a global core.hooksPath)
./install.sh --skill    # also the Claude Code skill
```

Without a global hooks path, copy `hooks/post-commit` into a repo's `.git/hooks/`.

## Use

```
# While coding: record a reason; it waits in the git dir until you commit
git why add src/Cache.java:42 \
	--before "Looked up every key on each miss" \
	--change "Stops at the first match" \
	--why "Only the key the token names is needed" \
	--alternatives "Caching misses: lookups that failed must be retried"
git commit -am "…"        # the post-commit hook attaches it as a note

# Later: why does this line look like this?
git why src/Cache.java:42
git why log main..HEAD

# For a pull request
git why pr main..HEAD -o annotations.json                 # {file, line, note} on the final diff
git why post main..HEAD --repo OWNER/REPO --number 12 --dry-run
git why post main..HEAD --repo OWNER/REPO --number 12     # one COMMENT review, a comment per note

# After the fact, for code that is already committed
git why add src/Cache.java:42 --retro --why "…" --source "PR discussion"
git why set <commit> src/Cache.java:42 why="…"           # edit an existing entry
```

Mark a new option, override or extension point with `--extension`; `git why pr` warns when it has no `--use-case`.

## How it works

- `add` saves the entry, with an anchor (the line's text and its neighbours), to `<git-dir>/why-pending.jsonl`.
- The post-commit hook (`git why hook`) moves the entries for the committed files into a note on the new commit, one JSON object per line. One per line keeps concatenated notes valid after a squash.
- `notes.rewriteRef=refs/notes/why` makes git copy notes to rewritten commits.
- `show` blames the line to find the commit and the line's position there, then finds the entry by its anchor, so it still works after rebases moved the line.
- `pr` maps each entry to the final diff with `git blame BASE..HEAD`. Entries whose line a later commit rewrote are reported as superseded.

Notes are not pushed by default. Pushing `refs/notes/why` makes them readable by anyone who can read the repo. GitHub doesn't display notes, which is why `post` turns them into review comments.

## Claude Code

`claude/skills/git-why` is a [Claude Code](https://claude.com/claude-code) skill that records reasons while Claude writes code, and adds them to existing pull requests from the transcripts of the sessions that wrote the code. `claude/why-stop-hook.sh` is a Stop hook that reminds Claude once per new diff when changed files have no reason yet. It is enabled per repo with `git config why.remind true`, or for paths in `GIT_WHY_ROOTS`.

## License

MIT
