---
name: catch-up
description: Start or resume a thread. Read the Claude docs and the human docs, check them for coherence, gaps and problems, and agree on the thread scope.
---

# Catch up

Run this first in every new thread, and when you resume one.

## 1. Read, in this order

1. `CLAUDE.md`
2. `.claude/STATUS.md`
3. `.claude/threads/<thread-name>/`: every summary, newest last. Skip it if the thread is new.
4. `docs/README.md`, then every file it lists.
5. `README.md` and `TODO.md` if it still exists.

## 2. Check

- **Coherence**: do the docs agree with each other and with the code? Spot-check the code they describe.
- **Gaps**: decisions without an ADR, features without a page, code areas with no doc.
- **Problems**: broken links, outdated commands, open points that were never closed.

## 3. Report to the user

Keep it short:

- What the project state is, in 3 to 5 lines.
- The coherence problems and gaps found, as a list, each with the file it is in.
- The proposed scope for this thread: what is in, what is out.

Wait for the user to agree on the scope. Then write the first summary with `/thread-summary`.
