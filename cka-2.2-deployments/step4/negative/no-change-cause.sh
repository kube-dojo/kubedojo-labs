#!/bin/bash
set -euo pipefail
# The image rolls out, but without the change-cause annotation.
kd-deploy set image deployment/webapp nginx=nginx:1.31.10@sha256:a786635fd3c7b9a57ea089ab1c0713e510f3b548b65fe699ce3d59e4a926b37e
kd-deploy rollout status deployment/webapp --timeout=90s
