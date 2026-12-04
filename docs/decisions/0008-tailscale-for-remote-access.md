# 0008. Tailscale for remote access to the gateway

- Date: 2026-11-04 (commit `972546d` on `feature/hmi`, not merged into `main` yet)
- Status: accepted (2026-12-04)

## Context

- The simulator, the agent and the gateway run on a server. The author works from a laptop.
- The laptop sends commands and shows the UI. The server does the work.
- The author wants to reach the server from anywhere, not only from the home network.
- The noVNC stream of the simulator uses an SSH tunnel (`app/sim/readme.md`). That works only where SSH to the server works.

## Decision

Reach the server through [Tailscale](https://tailscale.com/blog/how-tailscale-works). The gateway listens only on the server's Tailscale address (`TS_IP` in `app/gateway/run_gateway.sh`). The UI runs on the laptop and connects to `ws://<TS_IP>:8000/ws`.

Why:

- Easy to set up. Devices join a private network and reach each other from anywhere.
- The gateway is not exposed on the public internet.
- Simpler than SSH for the UI. With SSH, each port needs its own tunnel. In the author's experience, a good video stream over SSH needed custom installs.
- The laptop reaches the server by its private IP, so the browser connects to the gateway directly. Tailscale sends traffic over WireGuard, which uses UDP, and connects the devices directly when it can ([connection types](https://tailscale.com/docs/reference/connection-types)).

## Consequences

Easier:

- One private address for the server, from any place.

Harder, or still to do:

- Tailscale accounts and sign-in add friction.
- Video speed over Tailscale versus SSH was not measured. When a direct connection is not possible, Tailscale relays traffic through its DERP servers, which can be slower ([DERP servers](https://tailscale.com/docs/reference/derp-servers)).
- Tailscale's coordination server is run by Tailscale. The data itself goes over [WireGuard](https://www.wireguard.com/) tunnels between the devices ([How Tailscale works](https://tailscale.com/blog/how-tailscale-works)).
- Possible next step: plain WireGuard, fully self-owned but with more configuration ([WireGuard vs. Tailscale](https://tailscale.com/compare/wireguard)). A middle way is [Headscale](https://github.com/juanfont/headscale), an open-source, self-hosted coordination server that works with the Tailscale clients. Either would be a new decision.
- `run_gateway.sh` and `ui/index.html` have a fixed Tailscale IP as default. CLAUDE.md asks for addresses from environment variables, with no fixed IP.

## Sources

- How Tailscale works: <https://tailscale.com/blog/how-tailscale-works>
- WireGuard vs. Tailscale: <https://tailscale.com/compare/wireguard>
- Tailscale connection types: <https://tailscale.com/docs/reference/connection-types>
- Tailscale DERP servers: <https://tailscale.com/docs/reference/derp-servers>
- WireGuard: <https://www.wireguard.com/>
- Headscale: <https://github.com/juanfont/headscale>
- Code (`feature/hmi`): `app/gateway/run_gateway.sh`, `app/gateway/gateway.py`, `ui/index.html`
