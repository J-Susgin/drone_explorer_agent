# Features

Planned and ongoing work. Each feature has a branch. One page per feature will describe its goal, scope and design (template in [CLAUDE.md](../../CLAUDE.md#feature-page-docsfeaturesfeaturemd)).

Moved from `TODO.md`. Each feature page is written in that feature's own thread.

## Current direction

Keep Webots as the simulator. Communicate over Zenoh.

## Features

| Feature | Goal | Branch | State |
|---------|------|--------|-------|
| Agent | Split the agent into separate, modular parts | `feature/agent` | idea |
| Architecture | Rebuild the system as modular parts: Reality, Memory, Agent, UI, Fleet, Communications | `feature/architecture` | idea |
| Fleet | A controller for several drones (multi-agent) | `feature/fleet` | idea |
| HMI | A simple UI to talk to the drone and see its progress | `feature/hmi` | in progress |
| Infrastructure | Move from docker compose to Kubernetes, to scale | `feature/kube_infra` | idea |
| Memory | A database for time, spatial, semantic and vision data, scaled to a continuous space | `feature/memory` | idea |
| SLAM | A SLAM part inside the agent | `feature/slam` | idea |
| [Security](security.md) | Make security part of the strategy. Audit and fix risks. Defined over time. | `feature/cybersecurity` | idea |

## Follow-ups from the Zenoh switch

These fix the gaps listed in the [README](../../README.md#known-gaps).

- Agent: move `hardware_operator.py` from MQTT to Zenoh. Send `{"pose", "rot"}` move commands.
- Agent: read memory paths from environment variables.
- Agent: fix the `SpatialAPI` width check (6 vs 7 values).
- CI: restore unit tests. Replace the docker compose steps in `.github/workflows/ci.yml` and `scripts/`.
