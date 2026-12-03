#!/bin/bash
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

found=$(kd-pod get pod failing --ignore-not-found -o name 2>&1) || fail "cannot read Pod failing: $found"
[[ $found == pod/failing ]] || fail 'Pod failing does not exist in pod-lab'

# The exit code comes from the container status, never from the log line.
last=$(kd-pod get pod failing -o 'jsonpath={.status.containerStatuses[0].lastState.terminated.exitCode}|{.status.containerStatuses[0].restartCount}|{.spec.restartPolicy}' 2>&1) ||
  fail "cannot read the container status of failing: $last"
IFS='|' read -r code restarts policy <<<"$last"
[[ $code == 1 && $restarts =~ ^[1-9][0-9]*$ && $policy == Always ]] ||
  fail "expected restartPolicy Always, a previous instance that exited 1 and at least one restart (exit|restarts|policy), got $last"
echo "PASS: failing exited 1 and the kubelet restarted it $restarts times."
