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

for name in pull-always pull-ifnotpresent; do
  kubectl run "$name" -n images-lab --image=busybox:1.36 --overrides='{"spec":{"nodeSelector":{"lab":"missing"}}}'
done
printf Always > "$HOME/pull-policy.txt"
printf 'nginx Always\n' > "$HOME/pull-defaults.txt"
# The seeded broken-app already has the right name and the wrong image.
reject_all name-only
kubectl delete pod pull-always pull-ifnotpresent -n images-lab
