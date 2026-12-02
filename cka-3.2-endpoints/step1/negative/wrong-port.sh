#!/bin/bash
# Leaves only web-service unmet: web selects the web Pods and has ready
# endpoints, but exposes port 81 instead of 80.
set -euo pipefail
kubectl -n endpoints-lab expose deployment web --port=81 --target-port=80
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'
