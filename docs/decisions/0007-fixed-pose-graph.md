# 0007. A fixed graph of 11 poses

- Date: 2025-10-24 (first commit `c6a5c0a` already has `spatial_api.py`)
- Status: accepted (2026-12-04)

## Context

- With teleport (ADR [0006](0006-teleport-instead-of-flight-control.md)), the drone could go anywhere. That raises three problems.
- **Storage.** Every new pose adds an image and a record to memory. Free movement would need a strategy to store and search many images.
- **Near duplicates.** Memory skips a pose only if it is almost exactly a known one: the sum of the differences must be below `1e-4` (`pose_is_similar` in `app/agent/src/hardware_operator.py`). A pose moved by 1 mm, or rotated very slightly, is a new place, with a new, almost identical image. The check is on the pose, not on the image.
- **Caption logistics.** BLIP-2 captions are computed outside the agent, on Google Colab (ADR [0005](0005-captions-and-similarity-models.md)). Each new pose needs a manual round trip to Colab.

## Decision

Limit the world to a fixed set of 11 poses, linked by 19 edges (`points` and `edges` in `app/agent/src/spatial_api.py`). The agent can only move along these edges.

## Consequences

Easier:

- Memory stays small: at most 11 records and 11 images.
- BLIP-2 captions are computed once for the 11 poses.
- Exploration is a graph problem: nearest unknown node, shortest path ([networkx](https://networkx.org/)).

Harder, or still to do:

- The agent cannot reach any other place.
- Before moving to a continuous space (`feature/memory`, `feature/slam`):
  - near-duplicate poses and images must be detected, not only exact matches;
  - captions must be computed for new places, in or near the agent;
  - memory needs a storage and search strategy.

## Sources

- Code: `app/agent/src/spatial_api.py`, `app/agent/src/hardware_operator.py`
- networkx: <https://networkx.org/>
