# HMI option 2: backend on the laptop, Zenoh client

- State: written 2026-12-04, for comparison. Not decided. Nothing of this option is built.
- Detailed design: §1 to §11 of `hmi-design.md` (HMI design draft, not in the repo yet) describe this option. This page is the short version, with the same sections as the other options.
- Compared with: [option 1](1-server-gateway.md), [option 3](3-browser-zenoh-ts.md). Summary in [README.md](README.md).
- Out of scope here: the mission log feature. It comes later.

## 1. Overview

The HMI backend moves to the laptop. It serves the page on `localhost` and opens a Zenoh session in client mode to the server, through Tailscale.

On the server, a Zenoh router (`zenohd`) container joins `sil_net`. It is the fixed entry point for the laptop. The sim and the agent stay peers and reach the router by scouting.

Zenoh traffic now crosses Tailscale. Every camera frame the sim publishes goes to the laptop, about 60 per second, unless the router downsamples it.

```
 LAPTOP                                 SERVER (sil_net)
 ┌──────────────────────────┐           ┌─────────────────────────────────┐
 │ Browser                  │           │                                 │
 │   http://localhost:8000  │           │  Zenoh router (zenohd, :7447)   │
 │        │ WebSocket, HTTP │           │     ▲            ▲              │
 │        ▼                 │ Zenoh TCP │     │ Zenoh      │ Zenoh        │
 │ HMI backend (FastAPI) ───┼──────────►│     │ (peer)     │ (peer)       │
 │   Zenoh client           │ Tailscale │  Simulator    Agent (planned)   │
 │                          │ all frames│                                 │
 └──────────────────────────┘           └─────────────────────────────────┘
```

## 2. Where things run

| Part | Machine | Runs as | Listens on |
|------|---------|---------|-----------|
| HMI backend + page | Laptop | One Podman container (D3 in hmi-design.md) | `127.0.0.1:8000` |
| Zenoh router | Server | Podman container `eclipse/zenoh`, on `sil_net` | `<TS_IP>:7447` (published) |
| Simulator | Server | Podman container on `sil_net` | Zenoh peer, random port |
| Agent | Server | Podman container on `sil_net` (still on MQTT today) | Zenoh peer (planned) |

Why a router: in the default Zenoh config a peer listens on a random port (`tcp/[::]:0`), and a router listens on `tcp/[::]:7447` ([DEFAULT_CONFIG.json5, 1.9.0](https://github.com/eclipse-zenoh/zenoh/blob/1.9.0/DEFAULT_CONFIG.json5)). The laptop needs a fixed address, and the router gives one without changing the sim.

## 3. Data flow

| Data | Path | Rate over Tailscale |
|------|------|---------------------|
| Camera | Sim → router → Tailscale → backend decodes base64 → WebSocket → browser | Every frame, about 60 per second. Browser still gets at most `SEND_HZ` (10). |
| Pose | Sim → router → Tailscale → backend → browser | Every step, about 60 per second |
| Agent state | Agent → router → Tailscale → backend → browser | Planned |
| Mission | Browser → backend → Zenoh query → Tailscale → router → agent → reply back | Planned |
| Health | Backend checks the router link, data age, agent presence | Planned |

Load on the link, not measured: the sim encodes JPEG with OpenCV defaults (quality 95, [OpenCV imwrite flags](https://docs.opencv.org/4.8.0/d8/d6a/group__imgcodecs__flags.html)), then base64, which adds a third to the size ([RFC 4648](https://www.rfc-editor.org/rfc/rfc4648)). If one frame is 50 KB, that is about 67 KB on the wire, so about 4 MB/s (32 Mbit/s) at 60 frames per second. The real frame size must be measured.

How to reduce it, if needed: the router can cap a key's rate with `downsampling` rules (`{ key_expr, freq }`, same config file). Then the router drops frames before Tailscale.

## 4. What connects to what

| From | To | Protocol | Port | Network |
|------|----|----------|------|---------|
| Browser | HMI backend | HTTP + WebSocket | 8000 | Laptop loopback |
| HMI backend | Zenoh router | Zenoh over TCP, client mode | 7447 | Tailscale (WireGuard) |
| Router | Simulator, agent | Zenoh | random, found by multicast scouting | `sil_net` |

A client keeps one session with a router, at the endpoint in its `connect` config ([Zenoh deployment](https://zenoh.io/docs/getting-started/deployment/)). Scouting does not cross Tailscale, so the laptop needs `ZENOH_CONNECT=tcp/<TS_IP>:7447`.

To check when building: that the sim and agent peers really connect to the router on `sil_net` by scouting. The default `autoconnect` for a peer includes routers (same config file).

## 5. IO

### 5.1 Zenoh side (backend)

Same keys as option 1. The only change is that they travel over Tailscale.

| Key | Dir | Primitive | State |
|-----|-----|-----------|-------|
| `drone/pose` | in | subscriber | live from the sim |
| `drone/camera/image` | in | subscriber | live from the sim |
| `drone/agent/state` | in | subscriber | planned |
| `drone/agent/alive` | in | liveliness subscriber | planned |
| `drone/agent/health` | out → in | query | planned |
| `drone/mission/start` | out → in | query | planned |
| `drone/mission/cancel` | out → in | query | planned |
| `drone/hmi/alive` | out | liveliness token | new |

Payloads: §5 of `hmi-design.md` (HMI design draft, not in the repo yet).

### 5.2 Browser side

Same as option 1, but the page and the API are on one origin, `http://localhost:8000`.

### 5.3 Config

| Variable | Where | Default | Meaning |
|----------|-------|---------|---------|
| `ZENOH_CONNECT` | Laptop | none, required | `tcp/<TS_IP>:7447` |
| `ZENOH_MODE` | Laptop | `client` | Zenoh session mode |
| `HMI_PORT` | Laptop | `8000` | Local port |
| `SEND_HZ` | Laptop | `10` | Cap on browser updates |
| `TS_IP` | Server | none, required | Address the router port is published on |

The first PR (HMI thread) plans `ZENOH_MODE` and `ZENOH_CONNECT` in the gateway. With them, the same backend code can run as option 1 or option 2.

## 6. Security exposure

This lists what is reachable. It is not an audit. Audits belong to `feature/cybersecurity` (`docs/features/security.md`).

| What is open | To whom | What they can do |
|--------------|---------|------------------|
| Zenoh router port 7447 on the Tailscale address | Every device in the tailnet that the tailnet policy allows | Any Zenoh action on any key: read video and pose, send `drone/cmd/move` to the sim, call agent queries, publish fake data |
| HMI on `127.0.0.1:8000` | The laptop only | Use the HMI |

Notes:

- This is the main difference with option 1. Option 1 opens one HMI port. This option opens the whole Zenoh bus, with no auth.
- Zenoh has tools to narrow this, all set in the router config: access control per key and per action ([access control](https://zenoh.io/docs/manual/access-control/)), TLS and mutual TLS ([TLS](https://zenoh.io/docs/manual/tls/)), and user/password ([user-password](https://zenoh.io/docs/manual/user-password/)). None is planned now (requirement: no auth).
- The Tailscale access policy can limit who reaches port 7447 ([Tailscale grants](https://tailscale.com/docs/features/access-control/grants)).
- Traffic between devices is encrypted by WireGuard inside Tailscale ([How Tailscale works](https://tailscale.com/blog/how-tailscale-works)).

## 7. Effort

| Item | Size |
|------|------|
| Zenoh router container, config file, launch script on the server | New: 1 container, 2 files |
| Version pinning: router image, sim, gateway on the same Zenoh version | Small. Sim and tester images do not pin it today. |
| Backend in client mode with `ZENOH_CONNECT` | Small, if the first PR adds `ZENOH_MODE` and `ZENOH_CONNECT` |
| Backend serves the page (one container on the laptop) | Small to medium |
| Check scouting between peers and router on `sil_net` | Test on the server |
| Measure frame size and link load; add downsampling if needed | Test, then config |
| New ports | 7447 on Tailscale. Port 8000 on Tailscale is no longer needed. |
| Docs | A new decision record. It updates part of 0008: the server exposes the router, not the gateway. |

## 8. Pros and cons

Pros:

- The whole HMI runs on the laptop. Later, mission logs are written on the laptop directly.
- One container and one origin on the laptop.
- Other laptop tools (for example the Zenoh testers in `app/sim/dummy_io_testers/`) can reach the bus through the same router.
- A router is a standard Zenoh setup for clients outside the local network ([Zenoh deployment](https://zenoh.io/docs/getting-started/deployment/)).

Cons:

- One more container on the server (the router), and one more thing to keep on the same version.
- All frames cross Tailscale, about 60 per second, unless downsampled. Link load not measured.
- The whole Zenoh bus is open on the tailnet, with no auth.
- The sim and the agent depend on the router for the laptop link. If the router stops, the HMI loses everything.
- Not built. Needs work and tests on the server.

## 9. Open questions

- Real frame size, and is the link fast enough for 60 frames per second? Measure first.
- Downsampling at the router: which rate for the camera, for the pose?
- Do peers on `sil_net` find the router by scouting, as expected?
- Should other laptop tools use the router too? That makes the open bus more useful, and more exposed.

## 10. Sources

- HMI design draft (this option in detail): `hmi-design.md` (HMI design draft, not in the repo yet)
- Zenoh deployment (peer, client, router): <https://zenoh.io/docs/getting-started/deployment/>
- Zenoh default config 1.9.0 (listen ports, autoconnect, downsampling): <https://github.com/eclipse-zenoh/zenoh/blob/1.9.0/DEFAULT_CONFIG.json5>
- Zenoh access control: <https://zenoh.io/docs/manual/access-control/>
- Zenoh TLS: <https://zenoh.io/docs/manual/tls/>
- Zenoh user-password: <https://zenoh.io/docs/manual/user-password/>
- Zenoh Docker quick test: <https://zenoh.io/docs/getting-started/quick-test/>
- OpenCV imwrite flags (JPEG quality default 95): <https://docs.opencv.org/4.8.0/d8/d6a/group__imgcodecs__flags.html>
- Base64 size (RFC 4648): <https://www.rfc-editor.org/rfc/rfc4648>
- How Tailscale works: <https://tailscale.com/blog/how-tailscale-works>
- Tailscale grants: <https://tailscale.com/docs/features/access-control/grants>
- Code: `app/sim/controllers/simple_controller/simple_controller.py`, `flying_camera_webots_io.py`, `app/sim/run_app.sh` (`main`); `app/gateway/gateway.py` (`feature/hmi`)
