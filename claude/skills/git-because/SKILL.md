---
name: git-because
description: Record and publish the reasoning behind code changes with `git because` (git notes on refs/notes/because). Use when writing code in a repo (record why while coding), when asked to annotate, explain or add notes to a PR or commits ("add notes to this PR", "explain the changes for reviewers", "do it retroactively for PR #N"), when asked why a line looks the way it does, or before asking for review of a PR.
---

# git because: reasons next to the code

`git because` keeps the *why* of each non-obvious change in git notes (`refs/notes/because`), apart from the source tree. Notes follow amend, rebase and squash (`notes.rewriteRef`). Read them on the source (`git because FILE:LINE`, through blame), per commit (`git because log`), for a PR (`git because pr`), and post them as GitHub review comments (`git because post`). Help: `git because -h` (not `--help`, which looks for a man page).

Entry fields: `before` (what the old code did), `change` (what this change does), `why`, `alternatives` (considered or tried, and why they lost), `verified` (tests, runs), `use_case` (required with `--extension`), `source` (where a reconstructed reason comes from; never posted), `reconstructed` (written after the fact; never posted).

## 1. While writing code

Record each non-obvious change **when you make it**, from the repo:

```
git because add FILE:LINE[-END] --before "…" --change "…" --why "…" [--alternatives "…"] [--verified "…"]
```

- Skip trivial edits (imports, obvious renames, formatting).
- A new option, override or extension point gets `--extension`. If there is no concrete current use case, tell the user instead of inventing one.
- Entries wait in `<git-dir>/because-pending.jsonl` (`git because pending`); the post-commit hook attaches them to the commit.
- Each entry records `$CLAUDE_CODE_SESSION_ID`, so the transcript can be found later (`git because FILE:LINE` shows it; `post` never publishes it). Where `because.check` is on, the pre-commit hook lists staged files without a reason.
- Find earlier decisions with `git because search WORD…`.

## 2. Retroactively, for an existing PR

1. **Scope.** Find the PR's own commits (`gh pr view N --json commits,files,headRefOid`); BASE is the commit before the first one. If the PR lists commits that aren't the author's, its base is stale: tell the user.
2. **Pick the lines** from `git diff BASE..HEAD`: new classes and why they exist, changed control flow, concurrency, defaults, fallbacks, ordering, anything a reviewer would ask about, and each new test class.
3. **Find the real reasons, best source first,** and label each with its source:
   - *Transcripts of the session that wrote the code*: if the notes carry a `session`, open `~/.claude/projects/*/<session>.jsonl` directly; otherwise `grep -rl --include=*.jsonl "<distinctive new identifier>" ~/.claude/projects`. They are large; hand them to a subagent with the item list, the field format and the wording rule below.
   - *A live session that worked on it*: `ListAgents`, then `SendMessage` with the item list; ask whether it knows from memory, notes or only the diff.
   - *Notes*: task notes, the PR description and discussion, the ticket.
   - *Diff reading*: last resort, labeled as such. Never invent alternatives or verification; leave the field out.
4. **Attach** to the commit that introduced each line:
   ```
   git because add FILE:LINE --retro --rev HEAD --before … --change … --why … --source "…"
   ```
   Fix an entry later with `git because set COMMIT FILE:LINE KEY=VALUE` (FILE:LINE as recorded on that commit; `git notes --ref refs/notes/because show COMMIT` lists them; an empty VALUE removes a key).

## 3. Review, then post

0. **Fact-check before showing anything.** Hand the entries (`git because log BASE..HEAD`) and the code to an independent subagent that has not seen your reasoning. It checks each Before / Change against the code at both ends, each technical claim in Why / Alternatives against the library source, and each Verified against the named tests (do they exist, do they assert that, do the counts add up), and labels each note OK, INACCURATE or UNVERIFIABLE. Fix what it finds with `git because set`. Reasons taken from the original transcripts can still be wrong: the session that wrote the code can misunderstand a library too.

1. `git because pr BASE..HEAD -o annotations.json` reports placed, superseded and missing-use-case counts, and writes `{file, line, note}` entries for a diff viewer.
2. Show the user the comments (`git because post BASE..HEAD --repo OWNER/REPO --number N --dry-run`).
3. **Wording.** Review comments are public. For security fixes, describe what the code does now; don't describe what an attacker could do before.
4. Only after the user approves: `git because post BASE..HEAD --repo OWNER/REPO --number N`. It posts one COMMENT review with `source` and `reconstructed` stripped.

## Don'ts

- Don't push `refs/notes/because` unless the user asks: pushed notes are fetchable by anyone who can read the repo.
- After posting, a correction is `git because set` plus a PATCH of the matching comment (`gh api -X PATCH repos/OWNER/REPO/pulls/comments/ID -f body=…`); match comments by path and their Change paragraph, since GitHub returns `line: null` for review comments.
- Don't post without the user seeing the comments.
- Don't annotate everything; a dozen comments on a small PR is already a lot.
- Notes don't follow commits that a merge rewrites (cherry-pick, rebase-merge) unless copied.
