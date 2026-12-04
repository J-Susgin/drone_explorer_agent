---
description: Check that README, docs/ and CLAUDE.md still match the code, and fix what drifted
---

Compare the documentation with the code on the current branch and update the docs where they drifted. $ARGUMENTS

1. Read `README.md`, `CLAUDE.md`, `docs/architecture.md`, `docs/zenoh-topics.md`, `docs/running.md` and `app/sim/readme.md`.
2. Check these sources of truth:
   - Zenoh keys and payloads: every `declare_publisher`, `declare_subscriber` and `.put(` call under `app/` (`grep -rn "declare_\|\.put(" app`).
   - Launch commands, ports, image names and env vars: every `run_*.sh`, `Containerfile`, `Dockerfile` and `entrypoint.sh`.
   - Agent workflow: the nodes and edges in `Agent._build()` in `app/agent/src/agent.py`.
   - Folder layout: `git ls-files` (ignore `database/` and `.cache/` entries).
3. Go through the "Known gaps" table in `README.md`. Remove a row only if the code shows it is fixed.
4. Edit only documentation files. Keep the style: overview first, then one section per subtopic, short sentences.
5. Report what changed and anything you could not verify.
