#!/bin/bash
set -euo pipefail
# Both changes reach the same template, but without the pause each starts its own rollout.
kd-deploy set env deployment/webapp WORKLOAD_MODE=practice
kd-deploy rollout status deployment/webapp --timeout=90s
kd-deploy set image deployment/webapp "nginx=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9"
kd-deploy rollout status deployment/webapp --timeout=90s
