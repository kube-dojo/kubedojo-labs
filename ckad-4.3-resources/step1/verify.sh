#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

check() {
  local pod=$1 want=$2 stored
  stored=$(kd-res get pod "$pod" --namespace res-lab -o 'jsonpath={.status.qosClass} {.spec.containers[0].resources}' 2>&1) ||
    fail "cannot read Pod $pod in res-lab: $stored"
  [[ $stored == "$want" ]] || fail "expected $pod to store: $want. Stored: $stored"
}

check burstable 'Burstable {"limits":{"cpu":"100m","memory":"64Mi"},"requests":{"cpu":"50m","memory":"32Mi"}}'
check guaranteed 'Guaranteed {"limits":{"cpu":"100m","memory":"64Mi"},"requests":{"cpu":"100m","memory":"64Mi"}}'
check besteffort 'BestEffort {}'
echo 'PASS: the three Pods store the expected resources and QoS classes.'
