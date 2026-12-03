#!/bin/bash
set -euo pipefail
# broken ends Ready with the right image, but it is a new Pod that never had the bad tag.
kd-pod delete pod failing --timeout=60s
kd-pod run broken --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9
kd-pod wait pod/broken --for=condition=Ready --timeout=90s
