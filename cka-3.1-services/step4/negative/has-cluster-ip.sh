#!/bin/bash
# Leaves only headless-service unmet: web-headless selects the web Pods on the
# right ports but receives a ClusterIP, so DNS would return one virtual IP.
set -euo pipefail
kubectl -n services-lab expose deployment web --name=web-headless --port=80 --target-port=http
kd-wait-ready web-headless 2
