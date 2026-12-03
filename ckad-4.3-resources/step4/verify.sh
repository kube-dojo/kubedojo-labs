#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# Behaviour first: what the kubelet applied and what the API server refuses.
# The kubelet reports what the running container has; spec alone is only the request.
applied=$(kd-res wait --namespace res-lab pod/burstable --timeout=30s \
  --for=jsonpath='{.status.containerStatuses[0].resources.limits.cpu}'=200m 2>&1) ||
  fail "the running container of burstable does not report the 200m CPU limit: $applied"
running=$(kd-res get pod burstable --namespace res-lab -o 'jsonpath={.status.containerStatuses[0].restartCount}|{.status.qosClass}' 2>&1) ||
  fail "cannot read the restart count and QoS class of burstable: $running"
[[ $running == '0|Burstable' ]] ||
  fail "expected the resize to keep the container running (0 restarts) and the Pod Burstable, got $running"

# Repeat both refused resizes as server-side dry runs, so nothing changes if one is accepted.
kd-must-fail 'Pod QOS Class may not change as a result of resizing' \
  kd-res patch pod burstable --namespace res-lab --subresource resize --dry-run=server --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"200m","memory":"64Mi"}}}]}}' >/dev/null ||
  fail 'the resize to equal requests and limits was not refused for changing the QoS class'
kd-must-fail "node didn't have enough allocatable resources: cpu, requested: 1000000, allocatable:" \
  kd-res patch pod burstable --namespace res-lab --subresource resize --dry-run=server --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"1000"},"limits":{"cpu":"1000"}}}]}}' >/dev/null ||
  fail 'the 1000-core resize was not refused for exceeding the node'

resized='{"limits":{"cpu":"200m","memory":"64Mi"},"requests":{"cpu":"80m","memory":"32Mi"}}'
stored=$(kd-res get pod burstable --namespace res-lab -o 'jsonpath={.spec.containers[0].resources}' 2>&1) ||
  fail "cannot read the resources of Pod burstable: $stored"
[[ $stored == "$resized" ]] || fail "expected burstable resized to $resized, got $stored"
echo 'PASS: burstable runs with the resized CPU, unrestarted, and both bad resizes are refused.'
