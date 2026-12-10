---
name: ship
description: Add, commit, push and open or update the PR, in one step, with .claude/tools/ship.sh. The only allowed way to commit or open a PR in this repo.
---

# Ship

`.claude/tools/ship.sh` is the only way to run git add, commit, push or open a PR. Direct calls are blocked by `.claude/settings.json` and `.claude/hooks/guard.py`.

## Before running

1. Show the user the list of files and the commit message. Run only after they agree.
2. Check the branch is not `main`. The tool refuses `main` anyway.
3. If a file was deleted, say so and get the user's explicit yes. Only then add `--allow-delete`.
4. For a new PR, write the body to a temporary file outside the repo (for example in `/tmp`).

## Run

Run it alone, not chained with `&&` or `;` (the guard blocks chains):

```bash
.claude/tools/ship.sh -m "docs: short message" -t "PR title" -B /tmp/pr-body.md -- path/one path/two
```

| Option | Meaning |
|--------|---------|
| `-m` | Commit message. Prefix style: `feat:`, `fix:`, `docs:`, `chore:` |
| `-t` | PR title. Defaults to the commit message |
| `-B` | File with the PR body (new PR only) |
| `-b` | Base branch. Default `main` |
| `--allow-delete` | Lets a listed missing file be staged as deleted |
| `--` | Everything after is a file to add |

## After running

- Give the user the PR link the tool prints.
- Note the commit in the thread summary (`/thread-summary`).
