#!/bin/bash
set -euo pipefail
kubectl -n endpoints-lab get service web >/dev/null 2>&1 || kubectl -n endpoints-lab expose deployment web --port=80
kd-wait 'true true true' kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath='{.items[*].endpoints[*].conditions.ready}'
