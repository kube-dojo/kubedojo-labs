#!/bin/bash
# Leaves only fixed-node-port unmet: web-np exists with the automatically
# assigned node port from the dynamic band, never 30080.
set -euo pipefail
kubectl -n services-lab expose deployment web --type=NodePort --name=web-np --port=80 --target-port=http
