#!/bin/bash
# Leaves only lb-removed unmet: the pending LoadBalancer is created and kept.
set -euo pipefail
kubectl -n services-lab expose deployment web --type=LoadBalancer --name=web-lb --port=80 --target-port=http
