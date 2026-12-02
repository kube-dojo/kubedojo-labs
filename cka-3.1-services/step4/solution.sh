#!/bin/bash
set -euo pipefail
kubectl -n services-lab get service web-headless >/dev/null 2>&1 ||
  kubectl -n services-lab expose deployment web --name=web-headless --cluster-ip=None --port=80 --target-port=http
kd-wait-ready web-headless 2
