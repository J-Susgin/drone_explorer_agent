# 0006. Teleport the drone instead of flight control

- Date: 2025-10-24 (first commit `c6a5c0a` already has the Supervisor controller)
- Status: accepted (2026-12-04)

## Context

- The first goals of the project are data pipelines, communication and agentic AI. Drone control is not one of them.
- Flying a drone with physics needs a flight controller: motors, stabilisation, path following. This is a project in itself.

## Decision

Move the drone by setting its pose directly. The Webots controller runs as a [Supervisor](https://cyberbotics.com/doc/reference/supervisor) and writes the drone's `translation` and `rotation` fields on each move command (`app/sim/controllers/simple_controller/flying_camera_webots_io.py`, `WebotsIO.move`).

The drone acts as a flying camera that jumps from pose to pose. The poses it can reach are fixed (ADR [0007](0007-fixed-pose-graph.md)).

## Consequences

Easier:

- No flight control to build or tune.
- A move is instant and exact. The camera frame always matches the commanded pose.

Harder, or still to do:

- No collisions, no flight time, no drift. Results will not carry over to a real drone as they are.
- The agent waits a fixed 1 second per step (`move_to_target` in `agent.py`). It does not wait for the drone to arrive.
- Real flight control would be a new decision, and would change the move interface (`drone/cmd/move`).

## Sources

- Webots Supervisor: <https://cyberbotics.com/doc/reference/supervisor>
- Code: `app/sim/controllers/simple_controller/`, `app/agent/src/agent.py`
