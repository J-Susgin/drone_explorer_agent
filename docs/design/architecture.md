# Architecture

## Overview

The project is a software-in-the-loop setup. Each part runs in its own container. All containers share one Podman network, `sil_net`. They exchange data over [Zenoh](https://zenoh.io/docs/overview/what-is-zenoh/). There is no central broker: Zenoh peers find each other on the network.

| Part | Code | Runs in | Talks over | State |
|------|------|---------|------------|-------|
| Simulator | `app/sim/` | Podman, Webots base image | Zenoh | Works |
| Agent | `app/agent/src/` | Container from `app/agent/Dockerfile` (CUDA base image) | MQTT today, Zenoh planned | Not connected to the simulator |
| Memory | `database/` | Files read by the agent | File system | Sample data only |
| Gateway | `app/gateway/` | Podman | Zenoh in, WebSocket out | On `feature/hmi` |
| UI | `ui/` | Podman, static file server | WebSocket | On `feature/hmi` |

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

## Data flow

One loop works like this:

1. The simulator publishes the drone pose and a camera frame at every step.
2. The agent saves new places in memory: pose, image and BLIP-2 captions.
3. The user gives a goal as text.
4. The agent scores memory against the goal and picks a target pose.
5. The agent publishes move commands. The simulator moves the drone to each pose.
6. The gateway forwards the pose and the camera to a browser.

Topics and payloads: [interfaces.md](interfaces.md). Agent logic: [agent.md](agent.md).

## Simulator

- **World**: `app/sim/worlds/my_complete_apartment.wbt`. Drone model: `app/sim/protos/FlyingCamera.proto`.
- **Controller**: `app/sim/controllers/simple_controller/simple_controller.py`. It runs as a Webots [Supervisor](https://cyberbotics.com/doc/reference/supervisor). A Supervisor can read and set any node field, so it can place the drone directly.
- **Zenoh start-up**: the Zenoh session opens in a background thread, so Webots does not freeze while it starts.
- **Camera**: `flying_camera_webots_io.py` encodes each 640x480 frame as base64 JPEG.
- **Movement**: a move command sets the drone's `translation` and `rotation` fields. There is no flight physics.
- **Display modes** (`WEBOTS_MODE` in `app/sim/entrypoint.sh`):

| Mode | What you get |
|------|--------------|
| `headless` | No display. Zenoh only. |
| `gui` | Webots window on the host's X server |
| `stream` | Xvfb + x11vnc + noVNC. View in a browser on port 6080. |

- **Test scripts**: `app/sim/dummy_io_testers/` has small Zenoh publishers and subscribers. They run in their own container.

## Memory

One JSON file per visited place. See [agent.md](agent.md#memory) for the format.

- `database/json_data_blip2/`: 11 sample records.
- `database/backups/`: a copy of the records, plus their images.

## HMI (feature/hmi)

Not merged into `main` yet.

- **Gateway** (`app/gateway/gateway.py`): a [FastAPI](https://fastapi.tiangolo.com/advanced/websockets/) app. It subscribes to the camera and the pose, keeps only the newest value of each, and pushes them to `ws://<host>:8000/ws`.
- **UI** (`ui/index.html`): one page that shows the camera frame and the pose.
- The gateway listens on a private address (`TS_IP` in `run_gateway.sh`). The UI runs on the laptop.
- Setting the goal from the UI is not built yet.

## Not done yet

- The agent does not talk to the simulator (it is still on MQTT).
- No tests, and CI does not work. See [guides/running.md](../guides/running.md#tests-and-ci).
- Planned work: [features/](../features/README.md).
