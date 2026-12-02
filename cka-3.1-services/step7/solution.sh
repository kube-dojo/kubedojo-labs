#!/bin/bash
set -euo pipefail
kubectl -n services-lab expose deployment web --type=LoadBalancer --name=web-lb --port=80 --target-port=http
kubectl -n services-lab get svc web-lb
kubectl -n services-lab delete svc web-lb --wait=true
