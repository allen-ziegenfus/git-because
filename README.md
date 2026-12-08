# git because

Keep the reasoning behind code changes next to the code, without putting it in the code.

`git because` stores one entry per non-obvious change: what the code did before, what changed, why, which alternatives lost and how it was verified. The entries are kept in [git notes](https://git-scm.com/docs/git-notes) on `refs/notes/because`, so they never touch the source tree, and they follow amend, rebase and squash. You can read them back on any line through `git blame`, list them per commit, and post them as review comments on a GitHub pull request.

It grew out of code reviews that spent an hour rebuilding, out loud, reasoning the author already had. Written down when the change is made, that reasoning is one click away for the reviewer.

## Install

Needs Python 3.10+, git and, for posting, the [GitHub CLI](https://cli.github.com/).

```
git clone https://github.com/allen-ziegenfus/git-because
cd git-because
./install.sh            # git-because on ~/.local/bin
./install.sh --hook     # also the pre-commit and post-commit hooks (needs a global core.hooksPath)
./install.sh --skill    # also the Claude Code skill
```

Without a global hooks path, copy `hooks/pre-commit` and `hooks/post-commit` into a repo's `.git/hooks/`.

The pre-commit check only runs where you turn it on: `git config because.check true` in a repo, a directory prefix in `GIT_BECAUSE_ROOTS`, or for a whole tree with a conditional include:

```
# ~/.gitconfig
[includeIf "gitdir:~/work/"]
	path = ~/.config/git/because-check.inc   # contains: [because] check = true
```

It warns about staged files that have no reason yet. With `because.strict` set to true it blocks the commit; `GIT_BECAUSE_SKIP=1` skips it once.

## Use

```
# While coding: record a reason; it waits in the git dir until you commit
git because add src/Cache.java:42 \
	--before "Looked up every key on each miss" \
	--change "Stops at the first match" \
	--why "Only the key the token names is needed" \
	--alternatives "Caching misses: lookups that failed must be retried"
git commit -am "…"        # the post-commit hook attaches it as a note

# Later: why does this line look like this?
git because src/Cache.java:42
git because log main..HEAD
git because search cache retry                          # notes containing all the words

# For a pull request
git because pr main..HEAD -o annotations.json                 # {file, line, note} on the final diff
git because post main..HEAD --repo OWNER/REPO --number 12 --dry-run
git because post main..HEAD --repo OWNER/REPO --number 12     # one COMMENT review, a comment per note

# After the fact, for code that is already committed
git because add src/Cache.java:42 --retro --why "…" --source "PR discussion"
git because set <commit> src/Cache.java:42 why="…"           # edit an existing entry
```

Mark a new option, override or extension point with `--extension`; `git because pr` warns when it has no `--use-case`.

## How it works

- `add` saves the entry, with an anchor (the line's text and its neighbours), to `<git-dir>/because-pending.jsonl`. Inside a Claude Code session it also records `$CLAUDE_CODE_SESSION_ID`, so the transcript that produced the change can be found later. The session ID stays local: `post` never publishes it.
- The post-commit hook (`git because hook`) moves the entries for the committed files into a note on the new commit, one JSON object per line. One per line keeps concatenated notes valid after a squash.
- The first note written in a repo sets `notes.rewriteRef=refs/notes/because` in that repo, so git copies notes to rewritten commits. It isn't set globally, because git warns on every amend and rebase in repos where that ref doesn't exist yet.
- `show` blames the line to find the commit and the line's position there, then finds the entry by its anchor, so it still works after rebases moved the line.
- `pr` maps each entry to the final diff with `git blame BASE..HEAD`. Entries whose line a later commit rewrote are reported as superseded.

Notes are not pushed by default. Pushing `refs/notes/because` makes them readable by anyone who can read the repo. GitHub doesn't display notes, which is why `post` turns them into review comments.

## Claude Code

`claude/skills/git-because` is a [Claude Code](https://claude.com/claude-code) skill that records reasons while Claude writes code, and adds them to existing pull requests from the transcripts of the sessions that wrote the code. `claude/because-stop-hook.sh` is a Stop hook that reminds Claude once per new diff when changed files have no reason yet. It is enabled per repo with `git config because.remind true`, or for paths in `GIT_BECAUSE_ROOTS`.

## Related

[hexapode/git-why](https://github.com/hexapode/git-why) shares the goal: show *why* next to *who and when*. It takes a different route. At pre-commit, it extracts the AI session (prompt, reasoning, changes) per file into Markdown under `.why/`, committed with the code. `git because` keeps short, reviewed, per-line reasons in git notes outside the tree, and turns them into pull request review comments. It records only a pointer to the session.

## License

MIT
