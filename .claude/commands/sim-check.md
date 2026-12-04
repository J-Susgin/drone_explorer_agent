---
description: Start the simulator headless and confirm the Zenoh pose stream works (needs Podman on this machine)
---

Smoke-test the simulator over Zenoh. $ARGUMENTS

1. Check `podman --version`. If Podman is missing (for example in a cloud session), stop and say so.
2. From `app/sim/`, start the simulator as a background process (it stays in the foreground otherwise): `./run_app.sh --build headless` (drop `--build` if the user says the image is current).
3. Wait until `podman logs drone-sim` or `app/sim/.logs/headless.log` shows `Zenoh session fully initialized and active.` Give up after 2 minutes and show the last 40 log lines.
4. Build the tester image if it is missing: `podman image exists localhost/drone-explorer/tester:latest || podman build -t localhost/drone-explorer/tester:latest -f ./dummy_io_testers/Containerfile.tester .`
5. Listen for poses for 15 seconds. `run_testers.sh` needs a TTY, so call Podman directly. The `sleep` pipe keeps `input()` waiting:
   `sleep 15 | podman run --rm -i --network sil_net -v "$(pwd)/dummy_io_testers:/workspace/dummy_io_testers" -w /workspace/dummy_io_testers localhost/drone-explorer/tester:latest python3 -u zenoh_sub_pose.py`
   Confirm at least one `Received Pose (7D)` line.
   Optionally, run `zenoh_pub_move_cmd.py` the same way with `timeout 10` in front, while listening, and check that the poses change.
6. Stop the simulator with `podman rm -f drone-sim` unless the user asked to keep it running.
7. Report: build result, time to ready, whether poses arrived, and any errors from the logs.
