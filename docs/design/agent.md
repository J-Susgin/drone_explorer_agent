# Agent

## Overview

The agent decides where the drone flies next. It compares the user's goal with what it already saw. Then it chooses:

- **exploit**: fly to the best known place, or
- **explore**: fly to a nearby place it has not seen yet.

The code is in `app/agent/src/`. The workflow is a [LangGraph](https://github.com/langchain-ai/langgraph) state graph.

| File | Role |
|------|------|
| `agent.py` | Models, scoring and the workflow graph |
| `hardware_operator.py` | Receives pose and camera, saves memory, sends move commands. **Still on MQTT.** |
| `spatial_api.py` | A fixed graph of 11 poses and their links, built with [networkx](https://networkx.org/) |

## Models

| Model | Used for | Source |
|-------|----------|--------|
| BLIP-2 | Captions of each image. Run offline. Stored in the memory records. | [Li et al., 2023](https://arxiv.org/abs/2301.12597) |
| `all-MiniLM-L6-v2` | Text similarity between the goal and each caption. Gives the **prior** score. | [Model card](https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2) |
| `openai/clip-vit-base-patch32` | Similarity between the goal and an image. Gives the **posterior** score. | [Radford et al., 2021](https://arxiv.org/abs/2103.00020) |

MiniLM and CLIP load when `agent.py` is imported. The first run downloads them from Hugging Face.

## Workflow

Built in `Agent._build()` in `agent.py`:

```
load_memory ──(memory empty)──► END
     │
     ▼
process_memory ──(decision)──► explore_unknown ──┐
                    │                            ├──► move_to_target ──► END
                    └─────────► exploit_known ───┘
```

| Step | What it does |
|------|--------------|
| `load_memory` | Reads every memory record and lists the known poses. |
| `process_memory` | Scores each record with MiniLM (prior). Keeps the 5 best. Scores their images with CLIP (posterior). Computes the share of the map already explored. |
| decision | See [Scoring](#scoring). |
| `explore_unknown` | Picks a random unknown pose next to the current one. |
| `exploit_known` | Picks the best candidate and plans the shortest path to it. |
| `move_to_target` | Sends each pose of the path, one per second. |

## Scoring

- **Prior**: mean MiniLM cosine similarity between the goal and the captions of one place.
- **Posterior**: CLIP score between the goal and the image, scaled to 0–1 (`logit / 50`, clipped).
- **Confidence**: `(prior + 3 × posterior) / 4`. The image counts three times more than the captions.
- **Decision**:
  - nothing explored: explore.
  - everything explored: exploit.
  - otherwise: exploit with probability `explored share × best confidence`.

## Spatial graph

`spatial_api.py` holds 11 hard-coded poses and 19 links between them. It gives:

- the nearest unknown poses,
- the shortest path between two poses,
- the share of poses already explored.

Known problem: `SpatialAPI()` checks for 6-value points, but the poses have 7 values. So it raises `ValueError` when created.

## Memory

One JSON file per place, named `data_img_<yymmddHHMMSS>.json`:

```json
{
  "pose7d": [x, y, z, rx, ry, rz, angle],
  "local_image_path": "/.../database/images/camera_img_<timestamp>.jpg",
  "blip": ["a caption", "Question: ... Answer: ..."]
}
```

The memory paths are hard-coded in `hardware_operator.py`. They point to an old folder layout (`.../colcon_ws/src/Indoor_drone_explorer/...`).

## Not done yet

- Move `hardware_operator.py` from MQTT to Zenoh. See [interfaces.md](interfaces.md#mqtt-topics-still-used-by-the-agent).
- Read memory paths from environment variables.
- Fix the `SpatialAPI` width check.
