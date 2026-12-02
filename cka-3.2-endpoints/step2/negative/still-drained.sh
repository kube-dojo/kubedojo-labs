#!/bin/bash
# Leaves only readiness-restored unmet: publishNotReadyAddresses is back to
# false, but one Pod keeps /tmp/drain and stays not ready.
set -euo pipefail
pod=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
[ -n "$pod" ]
kubectl -n endpoints-lab exec "$pod" -- touch /tmp/drain
kd-wait false kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=web \
  -o jsonpath="{.items[*].endpoints[?(@.targetRef.name==\"$pod\")].conditions.ready}"
