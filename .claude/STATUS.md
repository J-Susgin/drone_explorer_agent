# Project status

Global summary of all threads, for Claude. Updated by `/thread-summary`. Newest thread first.

## Project-wide open points

- Only the simulator is on Zenoh. The agent still uses MQTT (`app/agent/src/hardware_operator.py`).
- CI (`.github/workflows/ci.yml`) and `scripts/` still call the removed `app/docker-compose.yml`. They fail.
- `SpatialAPI()` raises `ValueError` on creation: it checks for 6-value points, the graph has 7.
- `app/agent/Dockerfile` copies a `tests/` folder that no longer exists.
- `feature/hmi` (gateway + UI) is not merged into `main`.
- Security: on the roadmap (`docs/features/security.md`). Strategy and audits on `feature/cybersecurity`. No audits until then.

## Threads

### setup-docs-and-claude-workflow

- Scope: Claude Code setup (`CLAUDE.md`, `.claude/`) and project docs (`docs/`), on branch `setup/docs`. No code fixes.
- State: suspended after the final docs commit (2026-12-04).
- Key decisions:
  - git add, commit, push and PR only through `.claude/tools/ship.sh`, which pushes the branch itself.
  - No deletes without the user's yes.
  - Enforced by `settings.json` rules plus the `guard.py` hook.
  - Thread summaries in `.claude/threads/`, merged here.
  - `docs/` follows Diátaxis + ADRs. `TODO.md` moved to `docs/features/` and removed.
  - ADRs 0001 to 0008 written and accepted (Zenoh, Podman, Webots, LangGraph, models, teleport, fixed pose graph, Tailscale).
- Open points: none for docs. Feature pages are written in each feature's own thread (HMI first).
- PR: [#2](https://github.com/J-Susgin/drone_explorer_agent/pull/2) (setup/docs). PR #1 closed.
- Folder: [threads/setup-docs-and-claude-workflow](threads/setup-docs-and-claude-workflow/)
