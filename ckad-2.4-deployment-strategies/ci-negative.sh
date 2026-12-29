#!/bin/bash
set -euo pipefail

# Reject false passes with untouched state or names alone, and reject crashes.
# The residual runner executes solutions after setup. Exercise the negative
# cases first, in its disposable cluster and a separate home for fixture files.
reject_all() {
  local scenario=$1 check status
  for check in /scenario/step*/verify.sh; do
    status=0
    bash -e "$check" || status=$?
    if [[ $status != 1 ]]; then
      echo "$scenario: $check returned $status, expected 1" >&2
      exit 1
    fi
    echo "$scenario: $check rejected (exit 1)"
  done
}

HOME=$(mktemp -d)
export HOME
reject_all untouched

for name in rolling-demo drill2 blue green; do
  kubectl create deployment "$name" -n strategies --image=nginx:1.26 --replicas=0
done
kubectl create service clusterip demo-svc -n strategies --tcp=80
kubectl set selector service/demo-svc -n strategies app=missing,version=green
printf RollingUpdate > "$HOME/strategy-type.txt"
printf Recreate > "$HOME/recreate-strategy.txt"
printf green > "$HOME/active-version.txt"
reject_all name-only
kubectl delete service demo-svc -n strategies
kubectl delete deployment rolling-demo drill2 blue green -n strategies
