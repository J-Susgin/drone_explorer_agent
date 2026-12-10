# CLAUDE.md

Rules for Claude Code in this repository. Read this first, every time.

## 1. Project

A personal project to build drones in a simulated environment. **Learning comes first, then building.**

An AI agent flies a simulated Webots drone through an apartment to find a room or an object described in text. The parts talk over Zenoh and run in Podman containers on the network `sil_net`.

The design, the decisions and the feature plans are in [docs/](docs/README.md).

## 2. How we work

- **Cowork.** The user built the system and knows why things are the way they are. Ask them instead of guessing.
- **Every decision goes to the user.** Propose first, then apply once they agree.
- **Missing data or guidance: ask.** Do not invent it.
- **One scope per thread.** Agree on it at the start. Do not handle anything outside it. Note anything out of scope as an open point.
- **Everything written is documented.** A change to the code or the design comes with its doc update.
- **Back claims with sources.** Link to official docs or the code (`file:line`).

### Start of a thread

Run `/catch-up` (see `.claude/skills/catch-up/`):

1. Read this file, `.claude/STATUS.md`, the thread's folder in `.claude/threads/`, and `docs/`.
2. Check the docs for coherence, gaps and problems.
3. Report them and propose the thread scope. Wait for the user's agreement.

### Security

Security is on the roadmap: [docs/features/security.md](docs/features/security.md). Its strategy and audits will be defined on the branch `feature/cybersecurity`.

- For now, do not run security audits.
- Do not fix security issues in other threads.

### During and at the end of a thread

Run `/thread-summary` after each decision and at the end. It updates `.claude/threads/<thread-name>/YYYY-MM-DD.md` and `.claude/STATUS.md`.

## 3. Git and file rules

| Action | Rule |
|--------|------|
| Read git (`status`, `diff`, `log`, `show`, `branch`, `fetch`, `switch`, `checkout`, `stash`) | Allowed |
| `git add`, `git commit`, `git push`, opening a PR | **Only** with `.claude/tools/ship.sh` (`/ship`). Show the files and the message to the user first. |
| Push to `main`, force-push | Never. `ship.sh` refuses both. |
| Delete a file (`rm`, `git rm`, `git clean`, staging a deletion) | Only after the user's explicit yes |
| `LICENCE.md` | Do not edit |

How the rules are enforced:

- `.claude/settings.json` denies direct git add, commit and push, and `gh pr`, and asks before deletes. [Permission rules](https://code.claude.com/docs/en/permissions) are evaluated deny, then ask, then allow.
- `.claude/hooks/guard.py` is a [PreToolUse hook](https://code.claude.com/docs/en/hooks). It catches what the rules miss, such as `git -C . push` or `bash -c 'git push'`. The docs say permission rules alone are "not a security boundary".

Do not change these files to get around a rule. Propose the change to the user instead.

## 4. Where things live

| What | Where | For |
|------|-------|-----|
| Claude rules | `CLAUDE.md` (this file) | Claude |
| Claude settings, hooks, tools, skills | `.claude/` | Claude |
| Thread summaries | `.claude/threads/<thread-name>/YYYY-MM-DD.md` | Claude |
| Global status | `.claude/STATUS.md` | Claude |
| Project docs: design, decisions, features, guides | `docs/` | The user and reviewers |
| Overview and quick start | `README.md` | Everyone |

## 5. How docs are written

This section is the documentation design. Every doc in `docs/` follows it.

### Style

- Simple words. Short sentences. One idea per sentence.
- Overview first, then one section per subtopic.
- No filler, no marketing words, no long introductions.
- Tables for lists of things with the same fields. Code blocks for commands.
- Back every claim with a source: official docs, a paper, or the code (`path/file.py`).
- Say what is not done yet. Mark it clearly.

### Layout of docs/

Based on [Diátaxis](https://diataxis.fr/) (separate guides, reference and explanation) and [Architecture Decision Records](https://www.martinfowler.com/bliki/ArchitectureDecisionRecord.html).

```
docs/
  README.md              index: one line per doc
  design/
    architecture.md      components, data flow, containers
    interfaces.md        Zenoh topics, WebSocket messages
    agent.md             agent workflow, models, scoring
  decisions/
    README.md            list of decisions
    NNNN-short-title.md  one decision per file
  features/
    README.md            list of features and their state
    <feature>.md         one planned or ongoing feature per file
  guides/
    running.md           build, run, test
  glossary.md            project terms
```

### Decision record (docs/decisions/NNNN-short-title.md)

```markdown
# NNNN. <Decision title>

- Date: YYYY-MM-DD
- Status: proposed | accepted | replaced by NNNN

## Context
What problem we had. What constraints applied.

## Decision
What we chose.

## Consequences
What gets easier. What gets harder. What we must do next.

## Sources
Links.
```

Never rewrite an accepted decision. Write a new one that replaces it.

### Feature page (docs/features/<feature>.md)

```markdown
# <Feature>

- Branch: feature/<name>
- State: idea | planned | in progress | done

## Goal
## Scope
In / Out.
## Design
## Open questions
## Sources
```

## 6. Repo map

```
app/
  agent/          LangGraph agent (Python). Dockerfile + src/
  sim/            Webots simulator (Podman): controllers/, worlds/, protos/, dummy_io_testers/, run_app.sh, run_testers.sh
database/         Sample memory: JSON records + images (backups/)
scripts/          Old docker compose scripts (no longer working)
docs/             Project docs (section 5)
.claude/          Claude settings, hooks, tools, skills, thread summaries
.github/workflows/ci.yml   Old docker compose CI (no longer working)
```

Work on `feature/hmi` adds `app/gateway/` (FastAPI WebSocket gateway) and `ui/` (browser page).

## 7. Build and run

There is no single command for the whole system yet. Details: `docs/guides/running.md`.

```bash
cd app/sim && ./run_app.sh --build headless       # simulator, Zenoh only
cd app/sim && ./run_testers.sh zenoh_sub_pose.py   # check the pose stream
```

- Use Podman, not Docker.
- Rebuild the sim image (`--build`) after changing `controllers/`, `protos/`, `worlds/` or `dummy_io_testers/`. They are copied in at build time.
- Podman, Webots and a GPU are often missing in a cloud session. There, check Python with `python3 -m py_compile <file>`, and tell the user the change was not run in the simulator.

## 8. Code conventions

- **Messaging**: Zenoh only. Keys and payloads are in `docs/design/interfaces.md`. No new MQTT code.
- **Interface changes**: change the publisher, every subscriber and `docs/design/interfaces.md` together.
- **Poses**: 7 floats `[x, y, z, rx, ry, rz, angle]` (axis-angle).
- **Python style**: match the file. Sim controller and testers use 2 spaces; agent and gateway use 4.
- **Containers**: `Containerfile`, tag `localhost/drone-explorer/<name>:latest`, started by a `run_*.sh` script on `sil_net`.
- **Config**: hosts, ports, paths and keys come from environment variables with a default. No hard-coded IPs or host paths.
- **Commits**: `feat:`, `fix:`, `docs:`, `chore:` prefix.
- **Branches**: `feature/<area>` for features, `setup/<topic>` for tooling and docs. `main` is the integration branch.
- Do not edit `database/` sample data unless asked. Do not commit `app/sim/.cache/` or `app/sim/.logs/`.
