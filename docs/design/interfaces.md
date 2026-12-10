# Interfaces

## Overview

The parts talk over two interfaces:

- **Zenoh** between the simulator, the agent and the gateway.
- **WebSocket** between the gateway and the browser (on `feature/hmi`).

## Zenoh setup

All components use the default Zenoh configuration (`zenoh.Config()`), in peer mode. Peers discover each other on the Podman network `sil_net`. `run_app.sh` also publishes port 7447 (TCP and UDP) on the host. In the default Zenoh 1.x config a peer listens on a random port, not 7447, so a client outside `sil_net` will likely need the controller to set an explicit `listen` endpoint before this port is useful.

Zenoh versions: the gateway pins `eclipse-zenoh==1.6.2`. The simulator and tester images install the latest release. Keep them on the same version.

## Zenoh topics

| Key expression | Publisher | Subscribers | Encoding |
|----------------|-----------|-------------|----------|
| `drone/pose` | Simulator | Agent (planned), gateway, `zenoh_sub_pose.py` | JSON string |
| `drone/camera/image` | Simulator | Agent (planned), gateway, `zenoh_sub_camera.py` | Base64 ASCII of a JPEG |
| `drone/cmd/move` | Agent (planned), `zenoh_pub_move_cmd.py` | Simulator | JSON string |

The source of truth is `app/sim/controllers/simple_controller/simple_controller.py`. Update this page when a key or payload changes there.

Zenoh docs: [key expressions](https://zenoh.io/docs/manual/abstractions/), [configuration](https://zenoh.io/docs/manual/configuration/).

### drone/pose

Sent on every simulation step.

```json
{"pose7d": [x, y, z, rx, ry, rz, angle]}
```

- `x, y, z`: translation in metres, from the drone node's `translation` field.
- `rx, ry, rz, angle`: rotation as axis and angle in radians, from the `rotation` field.

### drone/camera/image

Sent on every simulation step when a frame is available.

- Payload: base64 text of a JPEG image, 640x480.
- Decode: `cv2.imdecode(np.frombuffer(base64.b64decode(payload), np.uint8), cv2.IMREAD_COLOR)`.

### drone/cmd/move

Read by the simulator on each step. Only the newest command is applied.

```json
{"pose": [x, y, z], "rot": [rx, ry, rz, angle]}
```

- Both keys are optional. A missing key leaves that part unchanged.
- The drone is teleported. There is no flight physics or path smoothing.

## MQTT topics still used by the agent

`app/agent/src/hardware_operator.py` has not been migrated. It uses:

| MQTT topic | Zenoh equivalent | Note |
|------------|------------------|------|
| `hardware_out/robot/pose7d` | `drone/pose` | MQTT payload is a bare list, Zenoh wraps it in `{"pose7d": ...}` |
| `hardware_out/camera` | `drone/camera/image` | Same encoding |
| `hardware_in/robot/pose7d` | `drone/cmd/move` | MQTT payload is a bare 7-value list, Zenoh expects `{"pose": [...], "rot": [...]}` |

Migrating means switching `HWOperator` to a Zenoh session, using the keys above, and splitting each 7-value pose into `pose` and `rot` before publishing.

## WebSocket (feature/hmi)

The gateway (`app/gateway/gateway.py`) serves one endpoint: `ws://<host>:8000/ws`.

| Message type | Content |
|--------------|---------|
| Binary | One raw JPEG frame (already decoded from base64) |
| Text | JSON: `{"pose7d": [x, y, z, rx, ry, rz, angle]}` |

- The gateway sends only new values, at most `SEND_HZ` times per second (default 10).
- Keys can be changed with the `CAMERA_KEY` and `POSE_KEY` environment variables.
- The browser only listens. Sending a goal or a command is not built yet.
