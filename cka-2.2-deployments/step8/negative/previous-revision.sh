#!/bin/bash
set -euo pipefail
# A plain undo restores the previous revision (the nginx 1.31.10 template), not revision 1.
kd-deploy rollout undo deployment/webapp
kd-deploy rollout status deployment/webapp --timeout=90s
