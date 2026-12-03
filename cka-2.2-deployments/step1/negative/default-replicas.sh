#!/bin/bash
set -euo pipefail
# The Deployment is created without --replicas, so it runs the default single replica.
kd-deploy create deployment webapp --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9
kd-deploy rollout status deployment/webapp --timeout=90s
