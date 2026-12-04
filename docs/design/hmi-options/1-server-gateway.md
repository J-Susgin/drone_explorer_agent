# HMI option 1: gateway on the server

- State: written 2026-12-04, for comparison. Not decided.
- Built today on `feature/hmi`: video and pose only.
- Compared with: [option 2](2-laptop-zenoh-client.md), [option 3](3-browser-zenoh-ts.md). Summary in [README.md](README.md).
- Out of scope here: the mission log feature. It comes later.

## 1. Overview

The HMI backend (the gateway) runs on the server, next to the simulator and the agent. It talks Zenoh to them on `sil_net`. The browser on the laptop only loads a page and opens one WebSocket to the gateway, through Tailscale.

Zenoh traffic never leaves the server. Only one port crosses Tailscale: the gateway port 8000. The gateway sends at most 10 updates per second to the browser.

```
 LAPTOP                               SERVER (sil_net)
 ┌────────────────────────┐           ┌──────────────────────────────────┐
 │ UI container           │           │                                  │
 │   serves the page      │           │  Gateway (FastAPI, :8000)        │
 │   127.0.0.1:8080       │           │     ▲          ▲                 │
 │                        │ WebSocket │     │ Zenoh    │ Zenoh           │
 │ Browser ───────────────┼──────────►│     │ (peer)   │ (peer)          │
 │   ws://<TS_IP>:8000/ws │ Tailscale │  Simulator   Agent (planned)     │
 │                        │ ≤10 msg/s │                                  │
 └────────────────────────┘           └──────────────────────────────────┘
```

## 2. Where things run

| Part | Machine | Runs as | Listens on |
|------|---------|---------|-----------|
| Page (`ui/index.html`) | Laptop | Podman container `drone-ui`, Python `http.server` | `127.0.0.1:8080` |
| Gateway (`app/gateway/gateway.py`) | Server | Podman container `gateway` on `sil_net` | `<TS_IP>:8000` (published) |
| Simulator | Server | Podman container on `sil_net` | Zenoh peer, random port |
| Agent | Server | Podman container on `sil_net` (still on MQTT today) | Zenoh peer (planned) |

Sources: `ui/run_ui.sh`, `app/gateway/run_gateway.sh`, `app/sim/run_app.sh`.

## 3. Data flow

| Data | Path | Rate |
|------|------|------|
| Camera | Sim → Zenoh `drone/camera/image` → gateway decodes base64 → WebSocket binary JPEG → browser | Sim: one frame per step. Browser: at most `SEND_HZ` (10) |
| Pose | Sim → Zenoh `drone/pose` → gateway → WebSocket JSON → browser | Same |
| Agent state | Agent → Zenoh → gateway → WebSocket JSON → browser | Planned |
| Mission | Browser → WebSocket or HTTP → gateway → Zenoh query → agent → reply back the same way | Planned in the first PR |
| Health | Gateway checks the Zenoh side (data age, agent presence) → WebSocket → browser | Planned in the first PR |

How the 10 per second cap works: the gateway keeps only the newest frame and the newest pose (`Latest` class). Every `1/SEND_HZ` seconds it sends what changed (`gateway.py`, `stream()`). Older frames are dropped on the server.

The full frame rate stays inside the server. With `basicTimeStep 16` in the world file, the sim can publish about 60 frames per second if it runs in real time (`app/sim/worlds/my_complete_apartment.wbt`).

## 4. What connects to what

| From | To | Protocol | Port | Network |
|------|----|----------|------|---------|
| Browser | UI container | HTTP | 8080 | Laptop loopback |
| Browser | Gateway | WebSocket (`ws://`) | 8000 | Tailscale (WireGuard) |
| Gateway | Simulator, agent | Zenoh, peer mode | random, found by multicast scouting | `sil_net` |

The gateway opens Zenoh with the default config (`zenoh.open(zenoh.Config())`), so it is a peer, like the sim. Peers on the same network find each other by scouting ([Zenoh deployment](https://zenoh.io/docs/getting-started/deployment/)).

## 5. IO

### 5.1 Zenoh side (gateway)

| Key | Dir | Primitive | State |
|-----|-----|-----------|-------|
| `drone/pose` | in | subscriber | built |
| `drone/camera/image` | in | subscriber | built |
| `drone/agent/state` | in | subscriber | planned |
| `drone/agent/alive` | in | liveliness subscriber | planned |
| `drone/agent/health` | out → in | query | planned |
| `drone/mission/start` | out → in | query | planned |
| `drone/mission/cancel` | out → in | query | planned |

The key list and payloads come from the manifest in §5 of `hmi-design.md` (HMI design draft, not in the repo yet). The first PR puts the manifest in the repo.

### 5.2 Browser side

| Dir | Content | State |
|-----|---------|-------|
| Gateway → browser | Binary: one JPEG frame. Text: JSON (`pose7d` today; `type` field planned) | Pose and video built |
| Browser → gateway | Mission goal, cancel | Planned |

### 5.3 Config

| Variable | Default today | Note |
|----------|---------------|------|
| `TS_IP` | `100.95.220.22` | Fixed IP. CLAUDE.md asks for no fixed IP. |
| `SEND_HZ` | `10` | Cap on browser updates |
| `CAMERA_KEY`, `POSE_KEY` | `drone/camera/image`, `drone/pose` | |
| `gw` URL parameter in the page | `ws://100.95.220.22:8000/ws` | Fixed IP in `ui/index.html` |

## 6. Security exposure

This lists what is reachable. It is not an audit. Audits belong to `feature/cybersecurity` (`docs/features/security.md`).

| What is open | To whom | What they can do |
|--------------|---------|------------------|
| Gateway port 8000 on the Tailscale address | Every device in the tailnet that the tailnet policy allows | Watch video and pose. Once commands exist: send or cancel a mission. |
| Page on `127.0.0.1:8080` | The laptop only | Load the page |
| Zenoh | Nobody outside the server: Zenoh stays on `sil_net` | n/a |

Notes:

- There is no login on the WebSocket (requirement: no auth for now).
- The WebSocket is `ws://`, not `wss://`. The traffic is still encrypted between devices by WireGuard inside Tailscale ([How Tailscale works](https://tailscale.com/blog/how-tailscale-works)).
- Tailscale can limit which devices reach which ports with its access policy ([Tailscale grants](https://tailscale.com/docs/features/access-control/grants)). Not set up today, as far as the repo shows.
- Shared by all three options: `run_app.sh` publishes 7447 TCP and UDP on all host interfaces. In peer mode nothing listens on 7447 inside the container (`docs/design/interfaces.md`).

## 7. Effort

| Item | State |
|------|-------|
| Gateway container, video and pose | Done (`feature/hmi`, 2 commits) |
| Page with video and pose | Done |
| Manifest, agent state, health, mission commands | First PR (HMI thread) |
| Remove fixed IPs | Small: read `TS_IP` and the gateway URL from config |
| New containers | None |
| New ports | None |

This option needs no new infrastructure. The work left is the HMI features themselves.

## 8. Pros and cons

Pros:

- Already built and working for video and pose.
- Only one port crosses Tailscale.
- The 10 per second cap protects the Tailscale link. About 60 frames per second stay on the server.
- No Zenoh router, no Zenoh config change. The sim is untouched.
- Zenoh keys are not reachable from the tailnet.

Cons:

- The backend is on the server. Anything it writes (later: mission logs) is on the server, not the laptop.
- Two containers for the HMI (gateway on the server, page on the laptop), and two scripts to run.
- Each new data type needs gateway code: Zenoh to WebSocket and back.
- The page and the gateway are on two origins (`localhost:8080` and `<TS_IP>:8000`).

## 9. Open questions

- Is 10 updates per second enough for the operator? It is a setting (`SEND_HZ`).
- Where will mission logs live, when that feature comes? On the server they need a way to reach the laptop (download in the page, or a shared folder).
- Should the gateway also serve the page (one container, one origin)? This is decision D3 in `hmi-design.md` (HMI design draft, not in the repo yet).
- Video quality over Tailscale was not measured (decision 0008, consequences).

## 10. Sources

- Code on `feature/hmi`: `app/gateway/gateway.py`, `app/gateway/run_gateway.sh`, `app/gateway/Containerfile`, `ui/index.html`, `ui/run_ui.sh`
- Code on `main`: `app/sim/run_app.sh`, `app/sim/worlds/my_complete_apartment.wbt`
- Repo docs on `setup/docs`: `docs/decisions/0008-tailscale-for-remote-access.md`, `docs/design/interfaces.md`
- HMI design draft: `hmi-design.md` (HMI design draft, not in the repo yet)
- Zenoh deployment (peer, client, router): <https://zenoh.io/docs/getting-started/deployment/>
- How Tailscale works: <https://tailscale.com/blog/how-tailscale-works>
- Tailscale grants (access policy): <https://tailscale.com/docs/features/access-control/grants>
- FastAPI WebSockets: <https://fastapi.tiangolo.com/advanced/websockets/>
