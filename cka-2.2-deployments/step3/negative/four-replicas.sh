#!/bin/bash
set -euo pipefail
# The Deployment is scaled, but to four replicas.
kd-deploy scale deployment webapp --replicas=4
kd-deploy rollout status deployment/webapp --timeout=90s
