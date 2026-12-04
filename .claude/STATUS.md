# Project status

Global summary of all threads, for Claude. Updated by `/thread-summary`. Newest thread first.

## Project-wide open points

- Only the simulator is on Zenoh. The agent still uses MQTT (`app/agent/src/hardware_operator.py`).
- CI (`.github/workflows/ci.yml`) and `scripts/` still call the removed `app/docker-compose.yml`. They fail.
- `SpatialAPI()` raises `ValueError` on creation: it checks for 6-value points, the graph has 7.
- `app/agent/Dockerfile` copies a `tests/` folder that no longer exists.
- `feature/hmi` (gateway + UI) is not merged into `main`.

## Threads

### setup-docs-and-claude-workflow

- Scope: Claude Code setup (`CLAUDE.md`, `.claude/`) and project docs (`docs/`), on branch `setup/docs`. No code fixes.
- State: in progress.
- Key decisions:
  - git add, commit, push and PR only through `.claude/tools/ship.sh`, which pushes the branch itself.
  - No deletes without the user's yes.
  - Enforced by `settings.json` rules plus the `guard.py` hook.
  - Thread summaries in `.claude/threads/`, merged here.
  - `docs/` follows Diátaxis + ADRs. `TODO.md` moves to `docs/features/`.
- Open points: confirm the ADR list, and write the decisions and feature pages with the user.
- Folder: [threads/setup-docs-and-claude-workflow](threads/setup-docs-and-claude-workflow/)
