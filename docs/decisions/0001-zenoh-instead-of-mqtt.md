# 0001. Zenoh instead of MQTT

- Date: 2026-10-28 (merged into `main` in commit `6219e1e`)
- Status: accepted (2026-12-04)

## Context

- The simulator and the agent must exchange the pose, the camera frames and the move commands.
- The first version used MQTT, because the author already knew it. It needed a Mosquitto broker container (`app/broker_component/`, removed in `14b9aeb`).
- MQTT always sends messages through a broker. The MQTT 5 spec defines the Server as "an intermediary between Clients" ([MQTT 5.0](https://docs.oasis-open.org/mqtt/mqtt/v5.0/mqtt-v5.0.html)).
- The project may move to ROS 2 later. Installing ROS 2 now is too heavy for the current goal.

## Decision

Use [Zenoh](https://zenoh.io/docs/overview/what-is-zenoh/) for all messages between the parts, with the Python package `eclipse-zenoh`.

Why:

- **Something better than MQTT, without a broker.** In the author's view, Zenoh is more recent, more capable and better suited to robotics.
- **One tool for streams and requests.** Zenoh has pub/sub for data in motion, and queryables for request/reply, close to ROS 2 services ([Zenoh overview](https://zenoh.io/docs/overview/what-is-zenoh/)).
- **No broker required.** Zenoh supports "peer-to-peer, brokered, or any hybrid" ([Zenoh overview](https://zenoh.io/docs/overview/what-is-zenoh/)). The parts on `sil_net` find each other without a broker container.
- **A path to ROS 2.** Zenoh is a ROS 2 middleware (`rmw_zenoh`). It was selected as the alternative ROS 2 middleware in 2023 ([Eclipse news](https://newsroom.eclipse.org/news/community-news/eclipse-zenoh-selected-alternate-ros-2-middleware), [ROS 2 middleware list](https://docs.ros.org/en/kilted/Concepts/Advanced/About-Middleware-Implementations.html)). The project can use Zenoh now without installing ROS.

More reasons came from an earlier talk on ROS 2 architecture. They are not written here yet. If they matter, a new decision will add them.

## Consequences

Easier:

- One container fewer (no broker).
- Request/reply is available when needed, for example to set a goal or ask for a state.

Harder, or still to do:

- The agent (`app/agent/src/hardware_operator.py`) still uses MQTT. It must be migrated.
- Images are still sent as base64 text (`flying_camera_webots_io.py`). Base64 adds about a third to the size. Raw JPEG bytes would be smaller.
- All parts must use the same Zenoh version. The gateway pins `1.6.2`; the sim and tester images do not pin it.
- Our messages are plain JSON and JPEG on our own keys. ROS 2 nodes on `rmw_zenoh` use their own key format and serialization. So talking to ROS 2 later will need a bridge or a change of format. It does not come for free.

## Sources

- Zenoh overview: <https://zenoh.io/docs/overview/what-is-zenoh/>
- MQTT 5.0 specification: <https://docs.oasis-open.org/mqtt/mqtt/v5.0/mqtt-v5.0.html>
- Zenoh selected as ROS 2 alternate middleware: <https://newsroom.eclipse.org/news/community-news/eclipse-zenoh-selected-alternate-ros-2-middleware>
- ROS 2 middleware implementations: <https://docs.ros.org/en/kilted/Concepts/Advanced/About-Middleware-Implementations.html>
- Code: `app/sim/controllers/simple_controller/simple_controller.py`, commit `14b9aeb` (MQTT to Zenoh)
