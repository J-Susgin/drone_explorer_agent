# Drone Explorer Agent

An AI agent that flies a simulated drone through an apartment to find a room or an object described in plain text, such as *"find the kitchen"*.

A personal project: learning to build drones in a simulated environment first, then building.

> Demo project. See [LICENCE.md](LICENCE.md) before reusing any part of it.

## Overview

The system has four parts that talk to each other over [Zenoh](https://zenoh.io/):

| Part | Folder | What it does | State |
|------|--------|--------------|-------|
| Simulator | `app/sim/` | Webots apartment world with a flying camera. Publishes the camera image and pose, accepts move commands. Runs in Podman. | Works, on Zenoh |
| Agent | `app/agent/` | LangGraph workflow that decides where to fly next (explore or exploit) using BLIP-2 captions, MiniLM text similarity and CLIP image scoring. | Logic present, still wired to MQTT (see [Known gaps](#known-gaps)) |
| Memory | `database/` | JSON records (pose, image path, BLIP-2 captions) of places already seen. | Static sample data |
| HMI | `app/gateway/`, `ui/` | FastAPI gateway that streams camera and pose to a browser page over WebSocket. | In progress on `feature/hmi`, not on `main` |

```
   goal (text)
       │
       ▼
   ┌────────┐      drone/cmd/move       ┌─────────────┐
   │ Agent  │ ────────────────────────► │  Simulator  │
   │        │ ◄──────────────────────── │  (Webots)   │
   └────────┘  drone/pose               └─────────────┘
       │       drone/camera/image              │ drone/pose
       ▼                                       ▼ drone/camera/image
   Memory (database/)                  Gateway ──WebSocket──► Browser UI
```

More detail in [docs/](docs/README.md):

- [Architecture](docs/design/architecture.md): parts, data flow, containers.
- [Interfaces](docs/design/interfaces.md): Zenoh topics and WebSocket messages.
- [Agent](docs/design/agent.md): workflow, models, scoring, memory.
- [Decisions](docs/decisions/README.md): why things are built this way.
- [Features](docs/features/README.md): planned work and feature branches.
- [Running](docs/guides/running.md): build and run each part.
- [Simulator readme](app/sim/readme.md): simulator details and troubleshooting.

## Quick start

Requirements: Linux and Podman. A GPU is optional for the simulator.

```bash
cd app/sim
./run_app.sh --build stream        # start Webots, viewable in a browser
```

Open <http://localhost:6080/vnc.html> and click **Connect**. Then, in a second terminal:

```bash
cd app/sim
./run_testers.sh zenoh_sub_pose.py      # prints the drone pose
./run_testers.sh zenoh_pub_move_cmd.py  # moves the drone
```

The agent cannot drive the simulator yet. See [docs/guides/running.md](docs/guides/running.md#agent) for what works today.

## Use case

1. The drone starts anywhere in the apartment. It may already have memory of some places, or none.
2. The simulator streams the drone's camera and pose. The agent stores new places in memory.
3. The user sends a goal as text. The agent compares the goal with its memory and decides to:
   - **exploit**: fly to the best known match, or
   - **explore**: fly to the nearest unknown place to find a better one.
4. The loop repeats until the agent picks a known place it is confident about.

## Known gaps

These are differences between the code and the intended design on `main` (December 2026). They are documented here, not fixed.

| Area | Gap |
|------|-----|
| Agent messaging | `app/agent/src/hardware_operator.py` still uses `paho-mqtt`, MQTT topics `hardware_*` and a broker host `mqtt-broker` that no longer exists. |
| Command format | The agent sends a bare 7-value list. The simulator expects `{"pose": [x, y, z], "rot": [x, y, z, angle]}`. |
| Agent paths | Memory paths are hard-coded to `/home/hostuser/workspace/colcon_ws/src/Indoor_drone_explorer/database/...`. |
| Spatial graph | `SpatialAPI()` checks for 6-value points but the graph holds 7-value poses, so it raises `ValueError` when created. |
| Build | `app/agent/Dockerfile` copies a `tests/` folder that was removed. |
| Tests and CI | Unit tests were removed with the MQTT code. `scripts/app_build_unit_test.sh` and `.github/workflows/ci.yml` still call `app/docker-compose.yml`, which was removed, so CI fails. |
| Stale config | `app/.env` sets `COMPOSE_PROFILES` for the removed compose file. `scripts/app_push_images.sh` pushes an `mqtt_broker` image. |
