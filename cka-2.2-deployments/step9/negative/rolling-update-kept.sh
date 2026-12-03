#!/bin/bash
set -euo pipefail
# The drill without the strategy patch: the image change rolls out with RollingUpdate.
kd-deploy delete deployment webapp --wait=true --timeout=60s
manifest=$(kd-deploy create deployment recreate-demo --image=nginx:1.30.8@sha256:755983e0e0e568e4c86297cc91485d7a6f9fb73e42d8a19cdba3eac9e8b8cfc9 --replicas=2 --dry-run=client -o yaml)
kd-deploy apply -f - <<<"$manifest"
kd-deploy rollout status deployment/recreate-demo --timeout=90s
kd-deploy set image deployment/recreate-demo "nginx=nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e"
kd-deploy rollout status deployment/recreate-demo --timeout=90s
