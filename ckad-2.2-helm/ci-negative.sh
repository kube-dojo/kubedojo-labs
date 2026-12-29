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

mkdir -p "$HOME/chart/templates"
printf 'apiVersion: v2\nname: unrelated\nversion: 1.0.0\n' > "$HOME/chart/Chart.yaml"
printf 'apiVersion: v1\nkind: ConfigMap\nmetadata: {name: web}\n' > "$HOME/chart/templates/config.yaml"
helm install web "$HOME/chart" -n helm-lab
helm upgrade web "$HOME/chart" -n helm-lab
helm rollback web 1 -n helm-lab
reject_all name-only
helm uninstall web -n helm-lab
