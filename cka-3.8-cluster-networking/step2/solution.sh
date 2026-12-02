#!/bin/bash
# Read-only step: the author path reads the same EndpointSlice the transcript reads.
set -euo pipefail
kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc \
  -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{" ready="}{.conditions.ready}{" "}{.targetRef.name}{"\n"}{end}'
ep_ip=$(kubectl -n trace-lab get endpointslice -l kubernetes.io/service-name=trace-svc -o jsonpath='{.items[0].endpoints[0].addresses[0]}')
[ -n "$ep_ip" ]
echo "endpoint for direct tests: $ep_ip"
