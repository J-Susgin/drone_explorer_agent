# Architecture

## High-level view

The project is a software-in-the-loop setup. Every part runs in its own container on one Podman network, `sil_net`, and exchanges data over Zenoh. There is no central broker: Zenoh peers find each other on the network.

| Component | Code | Runtime | Talks over |
|-----------|------|---------|------------|
| Simulator | `app/sim/` | Podman, image `localhost/drone-explorer/sim` (Webots base image) | Zenoh |
| Agent | `app/agent/src/` | Docker/Podman, image from `app/agent/Dockerfile` (CUDA base image) | MQTT today, Zenoh planned |
| Memory | `database/` | Plain files read by the agent | File system |
| Gateway (HMI) | `app/gateway/` on `feature/hmi` | Podman, image `localhost/drone-explorer/gateway` | Zenoh in, WebSocket out |
| UI (HMI) | `ui/` on `feature/hmi` | Podman, static file server | WebSocket |

Data flow in one loop:

1. The simulator publishes the drone pose and a JPEG camera frame on every step.
2. The agent records new poses in memory, with the image and its BLIP-2 captions.
3. The user gives a goal. The agent scores memory against the goal and picks a target pose.
4. The agent publishes move commands. The simulator teleports the drone to each pose.
5. The gateway forwards the same pose and camera stream to a browser.

Topic names and payloads are in [zenoh-topics.md](zenoh-topics.md).

## Simulator

- **World**: `app/sim/worlds/my_complete_apartment.wbt`, with the drone model in `app/sim/protos/FlyingCamera.proto`.
- **Controller**: `app/sim/controllers/simple_controller/`.
  - `simple_controller.py` runs as a Webots `Supervisor`. It opens a Zenoh session in a background thread (so Webots does not freeze during start-up), publishes pose and camera, and applies the latest move command.
  - `flying_camera_webots_io.py` reads and writes the drone's `translation` and `rotation` fields and encodes the 640x480 camera image as base64 JPEG.
- **Movement**: the drone does not fly with physics. A move command sets its position and rotation directly.
- **Display modes**: `headless`, `gui` (host X server) and `stream` (Xvfb + x11vnc + noVNC on port 6080). Chosen with `WEBOTS_MODE` in `app/sim/entrypoint.sh`.
- **Test tools**: `app/sim/dummy_io_testers/` holds small Zenoh publishers and subscribers that run in their own container.

## Agent

### Models

Loaded at import time in `app/agent/src/agent.py`:

| Model | Use |
|-------|-----|
| BLIP-2 | Image captions. Run offline; the captions are stored in `database/json_data_blip2/`. |
| `all-MiniLM-L6-v2` (sentence-transformers) | Text similarity between the goal and each caption: the **prior** score. |
| `openai/clip-vit-base-patch32` | Image-text similarity between the goal and the best candidate images: the **posterior** score. |

### Workflow

The agent is a LangGraph `StateGraph` built in `Agent._build()`:

```
load_memory ──(memory empty)──► END
     │
     ▼
process_memory ──(decision)──► explore_unknown ──┐
                    │                            ├──► move_to_target ──► END
                    └─────────► exploit_known ───┘
```

| Node | What it does |
|------|--------------|
| `load_memory` | Reads every JSON record in the memory folder and lists the known poses. |
| `process_memory` | Scores each record against the goal with MiniLM (prior), keeps the 5 best, scores their images with CLIP (posterior), and computes the share of the map already explored. |
| decision | Explore if nothing is explored, exploit if everything is. Otherwise exploit with probability `exploration × confidence`, where `confidence = (prior + 3 × posterior) / 4` for the best candidate. |
| `explore_unknown` | Picks a random unknown pose next to the current one. |
| `exploit_known` | Picks the candidate with the highest confidence and plans the shortest path to it. |
| `move_to_target` | Sends each pose of the path to the drone, one per second. |

### Supporting modules

- `hardware_operator.py` (`HWOperator`): receives pose and camera, saves new places to memory, sends move commands. Still on MQTT.
- `spatial_api.py` (`SpatialAPI`): a fixed graph of 11 poses and their links, built with networkx. Gives nearest unknown points, shortest paths and the share explored. The poses are hard-coded; SLAM is planned on `feature/slam`.

## Memory

One JSON file per visited place, named `data_img_<yymmddHHMMSS>.json`:

```json
{
  "pose7d": [x, y, z, rx, ry, rz, angle],
  "local_image_path": "/.../database/images/camera_img_<timestamp>.jpg",
  "blip": ["a caption", "Question: ... Answer: ..."]
}
```

- `database/json_data_blip2/`: the 11 sample records used by the agent.
- `database/backups/`: a copy of the records plus the matching images.

A real database for time, spatial, semantic and vision data is planned on `feature/memory`.

## HMI (feature/hmi)

Not merged into `main` yet.

- `app/gateway/gateway.py`: FastAPI app. It subscribes to `drone/camera/image` and `drone/pose`, keeps only the newest value of each, and pushes them on `ws://<host>:8000/ws` at `SEND_HZ` (default 10). Binary messages are raw JPEG, text messages are `{"pose7d": [...]}`.
- `ui/index.html`: a single page that shows the camera frame and the pose. The gateway URL is passed as `?gw=ws://...`.
- The gateway is published on a private (Tailscale) address set by `TS_IP` in `run_gateway.sh`. The UI runs on the laptop.

Setting the goal from the UI is not built yet.

## Planned work

See [TODO.md](../TODO.md). Each item has a branch: `feature/agent`, `feature/architecture`, `feature/fleet`, `feature/hmi`, `feature/kube_infra`, `feature/memory`, `feature/slam`.
