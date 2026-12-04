---
name: thread-summary
description: Write or update this thread's summary in .claude/threads/<thread-name>/ and merge it into .claude/STATUS.md. Use after each decision and at the end of a thread.
---

# Thread summary

These files are for Claude: they let a new thread pick up the work without asking the user again.

## Where

- Thread folder: `.claude/threads/<thread-name>/`. `<thread-name>` is the thread title as a lowercase slug, for example `setup-docs-and-claude-workflow`.
- One file per working day: `YYYY-MM-DD.md`. Update today's file during the day. On a new day, start a new file.
- Never edit or delete an older file.

## Summary template

```markdown
# <Thread title>: YYYY-MM-DD

## Scope
In: ...
Out: ...

## Decisions
- YYYY-MM-DD: <decision>. Why: <reason>. Who: <user / Claude proposal accepted>.

## Important points
- ...

## Done
- <what was written or changed, with file paths, commits and PR links>

## Open points
- ...

## Next steps
- ...
```

## Merge into STATUS.md

`.claude/STATUS.md` has one section per thread, newest first. For this thread, replace its section with:

- Scope, in one line.
- State: in progress, waiting on the user, or done.
- Key decisions, one line each.
- Open points.
- A link to the thread folder.

Keep the "Project-wide open points" section at the top up to date.
