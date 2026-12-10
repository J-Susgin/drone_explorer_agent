# HMI deployment options

- State: written 2026-12-04. No option is chosen yet.
- Question: where does the HMI backend run, and how does the laptop reach the Zenoh data on the server?
- Out of scope: the mission log feature. It comes later.

## The three options

| # | Option | One line |
|---|--------|----------|
| 1 | [Gateway on the server](1-server-gateway.md) | Today's design. The gateway talks Zenoh on the server. The laptop page opens one WebSocket through Tailscale. |
| 2 | [Backend on the laptop, Zenoh client](2-laptop-zenoh-client.md) | The backend moves to the laptop. A Zenoh router on the server is its entry point through Tailscale. |
| 3 | [Browser speaks Zenoh](3-browser-zenoh-ts.md) | No backend. The page uses zenoh-ts, through a router with the remote-api plugin. |

## Comparison

| | 1. Server gateway | 2. Laptop Zenoh client | 3. Browser zenoh-ts |
|---|---|---|---|
| Backend runs on | Server | Laptop | None (in the browser) |
| Built today | Video and pose | No | No |
| New containers | None | Zenoh router on the server | Router + remote-api plugin, our own image |
| Port open on Tailscale | 8000 (gateway WebSocket) | 7447 (Zenoh router) | 10000 (remote-api WebSocket) |
| What the tailnet can reach | The HMI only | The whole Zenoh bus | The whole Zenoh bus |
| Frames over Tailscale | At most 10 per second | All, about 60 per second, unless downsampled | All, about 60 per second, unless downsampled |
| Versions to keep in line | Gateway, sim | Gateway, sim, router | Sim, router, plugin, zenoh-ts |
| New toolchain | No | No | TypeScript, npm |
| Maturity | Standard FastAPI + Zenoh peer | Standard Zenoh client/router setup | Authors say "Not production ready" |
| Later: mission logs live on | Server (needs a way to reach the laptop) | Laptop | Needs a backend again, or a download |
| Effort left (infra) | Lowest | Medium | Highest |

Sources for each line are in the option pages.

## What the comparison shows

- **Simplest: option 1.** It is built, needs no new container, and keeps Zenoh inside the server.
- **Option 2** is the one to pick if the HMI must run fully on the laptop (for example, logs on the laptop). It costs a router, open Zenoh keys on the tailnet, and more traffic.
- **Option 3** removes the backend but adds the most risk: a project not ready for production, strict version matching, and a new toolchain.

The first PR (HMI thread) adds `ZENOH_MODE` and `ZENOH_CONNECT` to the gateway. With them, the same code can run as option 1 or as option 2. So starting with option 1 does not close option 2.

## Still to measure or check

| Item | Options | Why |
|------|---------|-----|
| Real JPEG frame size and link load at 60 frames per second | 2, 3 | Decides if downsampling is needed |
| Peers on `sil_net` connect to a router by scouting | 2, 3 | Needed for the router to see the sim |
| Liveliness in zenoh-ts | 3 | Used by the agent health check |
| Access control on remote-api sessions | 3 | Only way to narrow the open bus without Tailscale rules |
| Is 10 updates per second enough for the operator? | 1, 2 | `SEND_HZ` setting |

## Next step

Choose an option in this thread. The choice becomes a decision record in the repo (`docs/decisions/0009-...`). It updates part of 0008 if option 2 or 3 is chosen.

