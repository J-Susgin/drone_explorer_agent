# 0002. Podman instead of docker compose

- Date: 2026-10-28 (commit `14b9aeb`, with the switch to Zenoh)
- Status: accepted (2026-12-04)

## Context

- The parts run in containers: simulator, testers, agent and, on `feature/hmi`, gateway and UI.
- The first version used Docker and one `app/docker-compose.yml` for all parts. It was removed in `14b9aeb`.
- The author wanted containers that run without root, and a built-in way to group containers.

## Decision

Use [Podman](https://docs.podman.io/en/stable/markdown/podman.1.html) to build and run all containers. Each part has its own `run_*.sh` launcher. All containers join the network `sil_net`.

Why:

- **Rootless.** Podman runs containers as a normal user, with no daemon running as root. The Podman docs call it "a simple daemonless tool" ([podman(1)](https://docs.podman.io/en/stable/markdown/podman.1.html)). Docker can also run rootless, but it is an extra setup mode ([Docker rootless mode](https://docs.docker.com/engine/security/rootless/)).
- **Pods built in.** A Podman [pod](https://docs.podman.io/en/stable/markdown/podman-pod.1.html) groups containers that share a network, like a Kubernetes pod.
- **A path to Kubernetes.** Podman can export containers and pods as Kubernetes YAML ([podman kube generate](https://docs.podman.io/en/stable/markdown/podman-kube-generate.1.html)) and run Kubernetes YAML locally ([podman kube play](https://docs.podman.io/en/stable/markdown/podman-kube-play.1.html)). This fits the planned `feature/kube_infra`.

## Consequences

Easier:

- No root daemon on the server.
- Moving to Kubernetes later can reuse the same container setup.

Harder, or still to do:

- There is no single command to start the whole system. Each part has its own script.
- Pods are not used yet. The scripts start plain containers on `sil_net`.
- The agent still has a `Dockerfile` and no launcher script.
- CI (`.github/workflows/ci.yml`) and `scripts/` still use docker compose. They no longer work.

## Sources

- podman(1): <https://docs.podman.io/en/stable/markdown/podman.1.html>
- podman pod: <https://docs.podman.io/en/stable/markdown/podman-pod.1.html>
- podman kube: <https://docs.podman.io/en/stable/markdown/podman-kube-play.1.html>, <https://docs.podman.io/en/stable/markdown/podman-kube-generate.1.html>
- Docker rootless mode: <https://docs.docker.com/engine/security/rootless/>
- Code: `app/sim/run_app.sh`, `app/sim/run_testers.sh`
