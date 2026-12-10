# HMI option 3: the browser speaks Zenoh (zenoh-ts)

- State: written 2026-12-04, for comparison. Not decided. Nothing of this option is built.
- Compared with: [option 1](1-server-gateway.md), [option 2](2-laptop-zenoh-client.md). Summary in [README.md](README.md).
- Out of scope here: the mission log feature. It comes later.

## 1. Overview

There is no HMI backend. The page itself is a Zenoh application, written with zenoh-ts, the TypeScript binding of Zenoh.

A browser cannot open a Zenoh TCP link. So zenoh-ts talks to a Zenoh router (`zenohd`) through a WebSocket. The router needs the remote-api plugin to accept it ([zenoh-ts](https://eclipse-zenoh.github.io/zenoh-ts)).

The zenoh-ts authors say: "Not production ready" ([zenoh-ts](https://eclipse-zenoh.github.io/zenoh-ts)).

```
 LAPTOP                                 SERVER (sil_net)
 ┌──────────────────────────┐           ┌─────────────────────────────────┐
 │ UI container             │           │  Zenoh router (zenohd)          │
 │   serves the page        │           │   + remote-api plugin (:10000)  │
 │   127.0.0.1:8080         │           │     ▲            ▲              │
 │                          │ WebSocket │     │ Zenoh      │ Zenoh        │
 │ Browser + zenoh-ts ──────┼──────────►│     │ (peer)     │ (peer)       │
 │   page = Zenoh app       │ Tailscale │  Simulator    Agent (planned)   │
 │                          │ all frames│                                 │
 └──────────────────────────┘           └─────────────────────────────────┘
```

## 2. Where things run

| Part | Machine | Runs as | Listens on |
|------|---------|---------|-----------|
| Page (built JavaScript) | Laptop | Static file server container, as `ui/` today | `127.0.0.1:8080` |
| Zenoh router + remote-api plugin | Server | Podman container on `sil_net`, image to build | `<TS_IP>:10000` (published) |
| Simulator | Server | Podman container on `sil_net` | Zenoh peer, random port |
| Agent | Server | Podman container on `sil_net` (still on MQTT today) | Zenoh peer (planned) |

The plugin is a separate library (`libzenoh_plugin_remote_api.so`) that `zenohd` loads. It ships as apt and Homebrew packages; its README does not mention a Docker image ([remote-api README](https://docs.rs/crate/zenoh-plugin-remote-api/1.7.1/source/README.md)). So this option likely needs our own router image.

## 3. Data flow

| Data | Path | Rate over Tailscale |
|------|------|---------------------|
| Camera | Sim → router → remote-api WebSocket → zenoh-ts → page decodes base64 and shows the JPEG | Every frame, about 60 per second, unless the router downsamples |
| Pose | Sim → router → WebSocket → page | Every step, about 60 per second |
| Agent state | Agent → router → WebSocket → page | Planned |
| Mission | Page → Zenoh query (zenoh-ts `get`) → router → agent → reply | Planned |
| Health | The page checks data age and agent answers itself | Planned |

There is no place to drop frames between the router and the browser. The page must keep only the newest frame itself, or the router must use `downsampling` rules ([DEFAULT_CONFIG.json5, 1.9.0](https://github.com/eclipse-zenoh/zenoh/blob/1.9.0/DEFAULT_CONFIG.json5)).

Link load is the same order as option 2 (all frames, base64). Not measured.

## 4. What connects to what

| From | To | Protocol | Port | Network |
|------|----|----------|------|---------|
| Browser | UI container | HTTP | 8080 | Laptop loopback |
| Browser (zenoh-ts) | remote-api plugin in `zenohd` | WebSocket | 10000 (the value in the docs' examples) | Tailscale (WireGuard) |
| Router | Simulator, agent | Zenoh | random, found by multicast scouting | `sil_net` |

The plugin is turned on in the router config ([remote-api README](https://docs.rs/crate/zenoh-plugin-remote-api/1.7.1/source/README.md)):

```json5
plugins_loading: { enabled: true, search_dirs: ["/usr/lib"] },
plugins: { remote_api: { websocket_port: "10000" } },
```

## 5. IO

### 5.1 Zenoh side (the page)

Same keys as options 1 and 2. They are read and written by JavaScript in the browser.

| Key | Dir | Primitive | zenoh-ts support |
|-----|-----|-----------|------------------|
| `drone/pose` | in | subscriber | Yes (example `z_sub`) |
| `drone/camera/image` | in | subscriber | Yes |
| `drone/agent/state` | in | subscriber | Yes |
| `drone/agent/alive` | in | liveliness subscriber | Not in the documented examples. To check. |
| `drone/agent/health` | out → in | query | Yes (example `z_get`) |
| `drone/mission/start` | out → in | query | Yes |
| `drone/mission/cancel` | out → in | query | Yes |
| `drone/hmi/alive` | out | liveliness token | Not in the documented examples. To check. |

Source for support: the examples on the [zenoh-ts page](https://eclipse-zenoh.github.io/zenoh-ts) (pub, sub, queryable, get).

### 5.2 Browser side

No WebSocket message format of our own. The page uses Zenoh keys directly. There is no backend API.

### 5.3 Config

| Variable | Where | Default | Meaning |
|----------|-------|---------|---------|
| Router WebSocket URL | Page (URL parameter or build setting) | none | `ws://<TS_IP>:10000` |
| `TS_IP` | Server | none, required | Address the plugin port is published on |

## 6. Security exposure

This lists what is reachable. It is not an audit. Audits belong to `feature/cybersecurity` (`docs/features/security.md`).

| What is open | To whom | What they can do |
|--------------|---------|------------------|
| remote-api WebSocket port 10000 on the Tailscale address | Every device in the tailnet that the tailnet policy allows | Any Zenoh action the plugin allows, on any key: read video and pose, send `drone/cmd/move`, call agent queries, publish fake data |
| Page on `127.0.0.1:8080` | The laptop only | Load the page |

Notes:

- Same scale as option 2: the Zenoh bus is open on the tailnet, with no auth.
- Router access control can limit keys and actions ([access control](https://zenoh.io/docs/manual/access-control/)). Whether it applies to sessions made through the remote-api plugin is not documented on the pages read. To check.
- The plugin README says its SSL settings are in its own config file. Not read yet.
- The Tailscale access policy can limit who reaches port 10000 ([Tailscale grants](https://tailscale.com/docs/features/access-control/grants)).

## 7. Effort

| Item | Size |
|------|------|
| Router image with the remote-api plugin | New. The plugin must be built with the same Rust and Zenoh version as `zenohd`, or it can crash (SIGSEGV) ([remote-api README](https://docs.rs/crate/zenoh-plugin-remote-api/1.7.1/source/README.md)) |
| Version pinning: router, plugin, zenoh-ts, sim, agent | Harder than option 2: two more parts to match |
| Rewrite the page as a zenoh-ts app | New: TypeScript, npm and a bundler. The project has no JavaScript toolchain today. |
| Health, mission, agent state in the page | All logic moves into the browser |
| Gateway (`app/gateway/`) | No longer used |
| New ports | 10000 on Tailscale. Port 8000 on Tailscale is no longer needed. |
| Docs | A new decision record. It updates part of 0008. |

## 8. Pros and cons

Pros:

- No backend to write or run. One less Python service.
- The page uses the same Zenoh keys as the rest of the system. No translation layer.
- Good for learning how Zenoh works end to end.

Cons:

- The authors say "Not production ready". The API can change.
- The router image, the plugin and zenoh-ts must all match. A mismatch can crash the router.
- All frames cross Tailscale and reach the browser, unless downsampled.
- The whole Zenoh bus is open on the tailnet, with no auth.
- Liveliness, used for the agent health check, is not shown in the zenoh-ts docs.
- A new language and toolchain (TypeScript, npm) in a Python project.
- Later features that need a disk or a long-running process (mission logs) cannot live in the browser alone. They need a backend again, or a download from the page.

## 9. Open questions

- Does zenoh-ts support liveliness tokens and liveliness subscribers? Check the API reference.
- Which zenoh-ts version matches Zenoh 1.6.2 (the version the gateway pins)?
- Does router access control apply to remote-api sessions?
- Is there an official router image that already contains the plugin?
- Can the browser keep up with about 60 base64 frames per second?

## 10. Sources

- zenoh-ts: <https://eclipse-zenoh.github.io/zenoh-ts>
- zenoh-plugin-remote-api README 1.7.1: <https://docs.rs/crate/zenoh-plugin-remote-api/1.7.1/source/README.md>
- Zenoh default config 1.9.0 (listen ports, plugins, downsampling): <https://github.com/eclipse-zenoh/zenoh/blob/1.9.0/DEFAULT_CONFIG.json5>
- Zenoh deployment (peer, client, router): <https://zenoh.io/docs/getting-started/deployment/>
- Zenoh access control: <https://zenoh.io/docs/manual/access-control/>
- Tailscale grants: <https://tailscale.com/docs/features/access-control/grants>
- HMI design draft: `hmi-design.md` (HMI design draft, not in the repo yet)
- Code: `ui/index.html`, `ui/Containerfile` (`feature/hmi`)
