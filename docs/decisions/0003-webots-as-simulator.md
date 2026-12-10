# 0003. Webots as the simulator

- Date: 2025-10-24 (first commit `c6a5c0a`, branch `archive/v0`, already uses Webots)
- Status: accepted (2026-12-04)

## Context

- The project needs an indoor world (a house or an apartment) for the drone to explore.
- The author first wanted the [AWS RoboMaker small house world](https://github.com/aws-robotics/aws-robomaker-small-house-world). It is an old world description that runs on old Gazebo versions or Webots. Amazon publishes few such worlds, and AWS ended support for RoboMaker on September 10, 2025 ([AWS notice](https://docs.aws.amazon.com/robomaker/latest/dg/chapter-endpoints-quotas.html)).
- The simulator is a playground. Its job is to give camera frames and poses, and to accept moves. It does not need to be realistic.
- The author tried several simulators:

| Simulator | Result |
|-----------|--------|
| Gazebo (new) | The latest version changed how assets are handled. Porting the house world was too much work. Gazebo Classic, the old version, reached end of life in January 2025 ([announcement](https://discourse.openrobotics.org/t/gazebo-classic-11-has-reached-end-of-life/48458)). |
| Genesis, MuJoCo, PyBullet | Hard to put in a container. Controllers did not work well. |
| Webots | Works. It ships a free sample apartment with furniture and kitchen objects. |

- No similar free indoor world was found for the other simulators.

## Decision

Use [Webots](https://cyberbotics.com/doc/guide/index) for the simulation, running in a Podman container (ADR [0002](0002-podman-instead-of-docker-compose.md)).

The world is not the AWS house. It is based on the Webots sample apartment (`app/sim/worlds/my_complete_apartment.wbt`, title *"sponsored by Kamal Othman & Prof. Ahmad Rad from AISL-SFU"*). All its objects are Webots PROTOs.

## Consequences

Easier:

- A ready indoor world with furniture and kitchen objects.
- A [Supervisor](https://cyberbotics.com/doc/reference/supervisor) controller can place the drone directly. No flight control is needed.
- The simulator is behind Zenoh (ADR [0001](0001-zenoh-instead-of-mqtt.md)) and in its own container. It can be replaced (for example by Isaac Sim, Unreal, Unity or Omniverse) without changing the other parts, as long as the topics stay the same.

Harder, or still to do:

- Rendering runs on the CPU in the container. The simulation is slow.
- The world file says `R2022a`, its objects come from Webots `R2023b`, and the image uses `cyberbotics/webots:latest`. A new Webots release could break the world. Pinning one version would avoid that.
- A move to a GPU simulator is possible later. It is not a priority.

## Sources

- Webots user guide: <https://cyberbotics.com/doc/guide/index>
- Webots Supervisor: <https://cyberbotics.com/doc/reference/supervisor>
- Gazebo Classic end of life: <https://discourse.openrobotics.org/t/gazebo-classic-11-has-reached-end-of-life/48458>
- AWS RoboMaker small house world (Gazebo): <https://github.com/aws-robotics/aws-robomaker-small-house-world>
- AWS RoboMaker end of support: <https://docs.aws.amazon.com/robomaker/latest/dg/chapter-endpoints-quotas.html>
- Code: `app/sim/worlds/my_complete_apartment.wbt`, `app/sim/Containerfile`
