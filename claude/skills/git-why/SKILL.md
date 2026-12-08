---
name: git-why
description: Record and publish the reasoning behind code changes with `git why` (git notes on refs/notes/why). Use when writing code in a repo (record why while coding), when asked to annotate, explain or add notes to a PR or commits ("add notes to this PR", "explain the changes for reviewers", "do it retroactively for PR #N"), when asked why a line looks the way it does, or before asking for review of a PR.
---

# git why: reasons next to the code

`git why` keeps the *why* of each non-obvious change in git notes (`refs/notes/why`), apart from the source tree. Notes follow amend, rebase and squash (`notes.rewriteRef`). Read them on the source (`git why FILE:LINE`, through blame), per commit (`git why log`), for a PR (`git why pr`), and post them as GitHub review comments (`git why post`). Help: `git why -h` (not `--help`, which looks for a man page).

Entry fields: `before` (what the old code did), `change` (what this change does), `why`, `alternatives` (considered or tried, and why they lost), `verified` (tests, runs), `use_case` (required with `--extension`), `source` (where a reconstructed reason comes from; never posted), `reconstructed` (written after the fact; never posted).

## 1. While writing code

Record each non-obvious change **when you make it**, from the repo:

```
git why add FILE:LINE[-END] --before "…" --change "…" --why "…" [--alternatives "…"] [--verified "…"]
```

- Skip trivial edits (imports, obvious renames, formatting).
- A new option, override or extension point gets `--extension`. If there is no concrete current use case, tell the user instead of inventing one.
- Entries wait in `<git-dir>/why-pending.jsonl` (`git why pending`); the post-commit hook attaches them to the commit.

## 2. Retroactively, for an existing PR

1. **Scope.** Find the PR's own commits (`gh pr view N --json commits,files,headRefOid`); BASE is the commit before the first one. If the PR lists commits that aren't the author's, its base is stale: tell the user.
2. **Pick the lines** from `git diff BASE..HEAD`: new classes and why they exist, changed control flow, concurrency, defaults, fallbacks, ordering, anything a reviewer would ask about, and each new test class.
3. **Find the real reasons, best source first,** and label each with its source:
   - *Transcripts of the session that wrote the code*: `grep -rl --include=*.jsonl "<distinctive new identifier>" ~/.claude/projects`. They are large; hand them to a subagent with the item list, the field format and the wording rule below.
   - *A live session that worked on it*: `ListAgents`, then `SendMessage` with the item list; ask whether it knows from memory, notes or only the diff.
   - *Notes*: task notes, the PR description and discussion, the ticket.
   - *Diff reading*: last resort, labeled as such. Never invent alternatives or verification; leave the field out.
4. **Attach** to the commit that introduced each line:
   ```
   git why add FILE:LINE --retro --rev HEAD --before … --change … --why … --source "…"
   ```
   Fix an entry later with `git why set COMMIT FILE:LINE KEY=VALUE` (FILE:LINE as recorded on that commit; `git notes --ref refs/notes/why show COMMIT` lists them; an empty VALUE removes a key).

## 3. Review, then post

1. `git why pr BASE..HEAD -o annotations.json` reports placed, superseded and missing-use-case counts, and writes `{file, line, note}` entries for a diff viewer.
2. Show the user the comments (`git why post BASE..HEAD --repo OWNER/REPO --number N --dry-run`).
3. **Wording.** Review comments are public. For security fixes, describe what the code does now; don't describe what an attacker could do before.
4. Only after the user approves: `git why post BASE..HEAD --repo OWNER/REPO --number N`. It posts one COMMENT review with `source` and `reconstructed` stripped.

## Don'ts

- Don't push `refs/notes/why` unless the user asks: pushed notes are fetchable by anyone who can read the repo.
- Don't post without the user seeing the comments.
- Don't annotate everything; a dozen comments on a small PR is already a lot.
- Notes don't follow commits that a merge rewrites (cherry-pick, rebase-merge) unless copied.
