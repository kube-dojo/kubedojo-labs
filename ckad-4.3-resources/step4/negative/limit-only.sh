#!/bin/bash
set -euo pipefail
# The CPU limit is raised in place, but the CPU request stays at 50m.
kd-res patch pod burstable --namespace res-lab --subresource resize --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"limits":{"cpu":"200m"}}}]}}'
kd-res wait --namespace res-lab pod/burstable --timeout=90s \
  --for=jsonpath='{.status.containerStatuses[0].resources.limits.cpu}'=200m
