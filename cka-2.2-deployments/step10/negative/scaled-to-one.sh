#!/bin/bash
set -euo pipefail
# The drill scales down to one replica instead of zero, then back to two.
kd-deploy delete deployment recreate-demo --wait=true --timeout=60s
kd-deploy create deployment scale-test --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 --replicas=2
kd-deploy rollout status deployment/scale-test --timeout=90s
kd-deploy scale deployment scale-test --replicas=1
kd-deploy rollout status deployment/scale-test --timeout=90s
kd-deploy scale deployment scale-test --replicas=2
kd-deploy rollout status deployment/scale-test --timeout=90s
