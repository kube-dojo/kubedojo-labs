#!/bin/bash
set -euo pipefail
# The undo succeeds, but the shortened 25-second deadline is left in place.
kd-deploy rollout undo deployment/webapp
kd-deploy rollout status deployment/webapp --timeout=90s
