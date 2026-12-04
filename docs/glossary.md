# Glossary

| Term | Meaning |
|------|---------|
| Pose (`pose7d`) | Where the drone is and where it looks: `[x, y, z, rx, ry, rz, angle]`. Position in metres, then rotation as an axis and an angle in radians ([Webots rotation](https://cyberbotics.com/doc/reference/transform)). |
| Prior score | How well the captions of a place match the goal (MiniLM text similarity). |
| Posterior score | How well the image of a place matches the goal (CLIP). |
| Confidence | `(prior + 3 × posterior) / 4`. |
| Explore | Fly to a nearby place not seen yet. |
| Exploit | Fly to the best known place. |
| Memory | The JSON records of places already seen, in `database/`. |
| SIL | Software in the loop: the real software runs against a simulator instead of a real drone. |
| Supervisor | A Webots controller that can read and change any object in the world ([docs](https://cyberbotics.com/doc/reference/supervisor)). |
| Key expression | The name of a Zenoh topic, such as `drone/pose` ([docs](https://zenoh.io/docs/manual/abstractions/)). |
| `sil_net` | The Podman network all containers join. |
