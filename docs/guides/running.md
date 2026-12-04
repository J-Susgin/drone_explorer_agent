# Building and running

## Overview

Everything runs with **Podman** on Linux. Each part has its own launcher script, and all containers join the network `sil_net` (created on first run).

| Part | Command (from the folder shown) | Status |
|------|--------------------------------|--------|
| Simulator | `app/sim/`: `./run_app.sh [--build] headless\|gui\|stream` | Works |
| Zenoh testers | `app/sim/`: `./run_testers.sh [--build] <script>.py` | Works |
| Gateway | `app/gateway/`: `./run_gateway.sh` | `feature/hmi` only |
| UI | `ui/`: `./run_ui.sh` | `feature/hmi` only |
| Agent | no launcher yet | Not runnable end to end |

The old `docker compose` flow (`app/docker-compose.yml`, `scripts/app_build_unit_test.sh`) was removed with MQTT and no longer works.

## Simulator

```bash
cd app/sim
./run_app.sh --build stream
```

- `--build` rebuilds the image. Use it after any change in `controllers/`, `protos/`, `worlds/` or `dummy_io_testers/`, because these are copied into the image.
- Modes: `stream` (browser view on <http://localhost:6080/vnc.html>), `gui` (needs `DISPLAY` on the host), `headless` (Zenoh only).
- Ready when the log shows `Zenoh session fully initialized and active.`
- Logs: `app/sim/.logs/<mode>.log`, or `podman logs drone-sim`.
- Stop: `Ctrl-C` or `podman rm -f drone-sim`.

Over SSH, forward the port: `ssh -L 6080:localhost:6080 <server>`. The stream has no password and is bound to localhost only. Do not expose it.

Full details and troubleshooting: [app/sim/readme.md](../../app/sim/readme.md).

## Zenoh testers

With the simulator running, in a second terminal:

```bash
cd app/sim
./run_testers.sh zenoh_sub_pose.py       # print poses
./run_testers.sh zenoh_pub_move_cmd.py   # send a move command every 2 s
./run_testers.sh zenoh_sub_camera.py     # show frames in an OpenCV window
```

`zenoh_sub_camera.py` opens a window with `cv2.imshow`, so it needs an X display on the host. Over SSH without X forwarding, use the gateway and UI instead.

## Gateway and UI (feature/hmi)

On the server that runs the simulator:

```bash
cd app/gateway
TS_IP=<server address> ./run_gateway.sh   # WebSocket on ws://<TS_IP>:8000/ws
```

On the laptop:

```bash
cd ui
./run_ui.sh
# open http://localhost:8080/index.html?gw=ws://<server address>:8000/ws
```

`TS_IP` defaults to a fixed Tailscale address in the script. Set it for your own machine.

## Agent

The agent cannot drive the Zenoh simulator yet (see [Known gaps](../../README.md#known-gaps)). What exists:

- `app/agent/Dockerfile` builds a CUDA image with PyTorch, transformers, sentence-transformers and LangGraph. The build fails until the `COPY tests ./tests` line is removed or a `tests/` folder is added.
- `python -m src.agent` from `app/agent/` starts an interactive loop that asks for a goal. It needs the MQTT broker and the hard-coded memory paths, so it does not run as is.
- The first run downloads MiniLM and CLIP from Hugging Face.

## Tests and CI

There are no tests on `main` right now. The previous ones (`app/agent_component/tests/`, `app/simulator_component/tests/`) were removed in commit `14b9aeb`. `.github/workflows/ci.yml` still runs them through `docker compose`, so the CI job fails on every push to `main`.
