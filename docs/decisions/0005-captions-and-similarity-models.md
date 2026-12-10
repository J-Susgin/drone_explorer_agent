# 0005. BLIP-2 captions offline, MiniLM prior, CLIP posterior

- Date: 2025-10-24 (first commit `c6a5c0a` already has the models and the caption data)
- Status: accepted (2026-12-04)

## Context

- The agent must judge how well a known place matches a text goal, such as *"find the kitchen"*.
- It has two kinds of data per place: the camera image and text captions of that image.
- The author's GPU was too weak to run a large captioning model locally.
- The author wanted a first heuristic: the match score acts like a gradient that pulls the agent toward the goal.
- One metric alone was not reliable enough. The author wanted two different metrics:
  - **text vs text**: BLIP-2 writes a caption of the image, and the caption is compared with the goal;
  - **text vs image**: CLIP scores the goal against the image directly.
- A possible aim, as the author recalls it: handle the case where the goal is absent from the image.

## Decision

Score each place in two stages, with three models:

| Stage | Model | Runs | Why |
|-------|-------|------|-----|
| Captions | [BLIP-2](https://arxiv.org/abs/2301.12597) | Offline, on Google Colab. Results stored in `database/json_data_blip2/` (the records keep a `colab_image_path`). | Too heavy for the local GPU. |
| Prior | [`all-MiniLM-L6-v2`](https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2) | Local | Compares the goal text with the captions. Cheap, because the captions are already computed. The reason for this exact model is not recorded. |
| Posterior | [CLIP `openai/clip-vit-base-patch32`](https://huggingface.co/openai/clip-vit-base-patch32) ([paper](https://arxiv.org/abs/2103.00020)) | Local | The author knew it, and it runs on the local machine. Compares the goal text with the image itself. |

- **Order**: the prior (MiniLM on captions) filters all places down to the 5 best (`agent.py`, lines 142–146). The posterior (CLIP on images) is computed for those 5 only (lines 148–152). So CLIP is the confirmation step.
- Confidence for a place: `(prior + 3 × posterior) / 4` (`compute_confidence` in `app/agent/src/agent.py`).

## Consequences

Easier:

- The heavy model runs once, offline. The agent only runs two small models.
- The two-stage scoring keeps CLIP calls few.

Harder, or still to do:

- New places get no captions. `hardware_operator.py` copies captions from the BLIP-2 files by matching the pose, so only the 11 sample poses work.
- The weight of 3 for the posterior has no recorded reason. One possible reading: CLIP looks at the image itself, while a caption is a second-hand description. It should be treated as a parameter to tune and test.
- CLIP scores are hard to read. CLIP multiplies the cosine similarity by a learned scale, capped at 100 ([Radford et al., 2021](https://arxiv.org/abs/2103.00020), section 2.5). So the raw score is not between 0 and 1. The author measured it between about 22 and 44 on this world.
- The code scales it with `logit / 50`, clipped to 0–1. With raw scores of 22–44, the result stays between 0.44 and 0.88. The spread is small. Scaling with the measured bounds would separate good and bad matches better.

## Sources

- BLIP-2: Li et al., 2023. <https://arxiv.org/abs/2301.12597>
- CLIP: Radford et al., 2021. <https://arxiv.org/abs/2103.00020>
- MiniLM model card: <https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2>
- CLIP model card: <https://huggingface.co/openai/clip-vit-base-patch32>
- Code: `app/agent/src/agent.py`, `app/agent/src/hardware_operator.py`, `database/json_data_blip2/`
