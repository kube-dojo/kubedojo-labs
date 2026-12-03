#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

stored=$(kd-res get pod memory-hog --namespace res-lab -o 'jsonpath={.spec.containers[0].resources.limits.memory}|{.status.qosClass}' 2>&1) ||
  fail "cannot read Pod memory-hog in res-lab: $stored"
[[ $stored == '20Mi|Burstable' ]] || fail "expected a 20Mi memory limit and QoS Burstable, got $stored"
# Synchronize on the recorded termination; a crash without an OOM kill never satisfies it.
waited=$(kd-res wait --namespace res-lab pod/memory-hog --timeout=30s \
  --for=jsonpath='{.status.containerStatuses[0].lastState.terminated.reason}'=OOMKilled 2>&1) ||
  fail "memory-hog has no OOMKilled termination in lastState: $waited"
last=$(kd-res get pod memory-hog --namespace res-lab -o 'jsonpath={.status.containerStatuses[0].lastState.terminated.reason}|{.status.containerStatuses[0].lastState.terminated.exitCode}|{.status.containerStatuses[0].restartCount}' 2>&1) ||
  fail "cannot read the last termination of memory-hog: $last"
IFS='|' read -r reason code restarts <<<"$last"
[[ $reason == OOMKilled && $code == 137 && $restarts =~ ^[1-9][0-9]*$ ]] ||
  fail "expected lastState OOMKilled with exit 137 and at least one restart, got $last"
echo 'PASS: memory-hog was OOM-killed, as its container status records.'
