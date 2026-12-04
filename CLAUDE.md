# CLAUDE.md

Guidance for Claude Code when working in this repository.

## What this is

An AI agent that flies a simulated Webots drone through an apartment to find a room or object described in text. Components talk over Zenoh and run in Podman containers on the network `sil_net`.

Read first: [README.md](README.md) (overview and known gaps), [docs/architecture.md](docs/architecture.md), [docs/zenoh-topics.md](docs/zenoh-topics.md), [docs/running.md](docs/running.md).

## Repo map

```
app/
  agent/          LangGraph agent (Python). Dockerfile + src/
    src/agent.py              workflow graph, models (MiniLM, CLIP), explore/exploit logic
    src/hardware_operator.py  I/O with the drone and memory writes. STILL ON MQTT
    src/spatial_api.py        fixed 11-pose graph (networkx)
  sim/            Webots simulator (Podman)
    controllers/simple_controller/  Supervisor controller + Zenoh bridge
    worlds/, protos/                apartment world and drone model
    dummy_io_testers/               small Zenoh pub/sub scripts
    run_app.sh, run_testers.sh      launchers
  gateway/        FastAPI WebSocket gateway (only on feature/hmi)
ui/               Static browser page (only on feature/hmi)
database/         Sample memory: JSON records + images (backups/)
scripts/          Old docker compose scripts. Broken, see README known gaps
docs/             Architecture, topics, run instructions
.github/workflows/ci.yml  Old compose-based CI. Broken
TODO.md           Roadmap; each item maps to a feature/* branch
```

## Build and run

There is no single command for the whole system. See [docs/running.md](docs/running.md).

```bash
cd app/sim && ./run_app.sh --build headless       # simulator, Zenoh only
cd app/sim && ./run_testers.sh zenoh_sub_pose.py   # check the pose stream
```

- Podman, not Docker, for anything under `app/sim/`, `app/gateway/` and `ui/`.
- Rebuild the sim image (`--build`) after changing `controllers/`, `protos/`, `worlds/` or `dummy_io_testers/`: they are copied in at build time.
- Podman, Webots and a GPU are usually not available in a cloud session. There, check Python with `python3 -m py_compile <file>` and say that the change was not run in the simulator.
- There are no tests on `main` yet. If you add some, put them in `app/agent/tests/` (the Dockerfile already expects that folder) and run them with `pytest`.

## Conventions

- **Messaging**: Zenoh only. Use the key expressions in `docs/zenoh-topics.md`. Do not add new MQTT code.
- **Topic changes**: when you change a key or payload in `simple_controller.py`, update `docs/zenoh-topics.md` and every subscriber (agent, gateway, testers) in the same change.
- **Poses**: a pose is 7 floats `[x, y, z, rx, ry, rz, angle]` (axis-angle). Move commands split it into `{"pose": [x, y, z], "rot": [rx, ry, rz, angle]}`.
- **Python style**: match the file you edit. Sim controller and testers use 2-space indents; agent and gateway use 4-space indents.
- **Containers**: new images are `Containerfile`s, tagged `localhost/drone-explorer/<name>:latest`, launched by a `run_*.sh` script that joins `sil_net`.
- **Config**: read hosts, ports, paths and keys from environment variables with a default (see `gateway.py`). Do not hard-code IP addresses or absolute host paths.
- **Commits**: short prefix style used in the history: `feat: ...`, `fix: ...`, `docs: ...`.
- **Branches**: feature work lives on `feature/<area>` (see TODO.md). `main` is the integration branch.

## Do

- Read the relevant doc and the code before changing behaviour. The docs list known gaps; check whether your change closes one and update the README table if it does.
- Keep changes scoped to one component when you can.
- Keep docs short: overview first, then one section per subtopic.

## Don't

- Don't edit or delete files in `database/` (sample data used by the agent) unless asked.
- Don't commit anything under `app/sim/.cache/` or `app/sim/.logs/`.
- Don't expose the noVNC port (6080) or the gateway beyond localhost or a private network.
- Don't modify `LICENCE.md`.
- Don't push to `main` or force-push shared branches.
