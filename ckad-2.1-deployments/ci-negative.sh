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

kubectl create deployment webapp -n ckad-deployments --replicas=0 --image=nginx:1.30.9-alpine
printf '2\n5\n' > "$HOME/ready-replicas.txt"
printf 'deployment "webapp" successfully rolled out\n' > "$HOME/rollout-status.txt"
printf 'nginx:1.31.11-alpine\nnginx:1.30.9-alpine\n' > "$HOME/rollback-image.txt"
printf 3 > "$HOME/fixed-replicas.txt"
# The seeded broken-deploy already has the right name and the wrong image.
reject_all name-only
kubectl delete deployment webapp -n ckad-deployments
