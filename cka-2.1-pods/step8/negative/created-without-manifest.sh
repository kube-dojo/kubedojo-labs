#!/bin/bash
set -euo pipefail
# The same Pod, created directly by kubectl run, without a reviewed manifest file.
kd-pod delete pod broken --timeout=60s
kd-pod run quick --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 --labels=app=web,env=test --port=80 --env=MODE=drill
kd-pod wait pod/quick --for=condition=Ready --timeout=90s
