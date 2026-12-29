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

mkdir -p "$HOME/kustomize"/{base,overlays/dev,overlays/prod}
touch "$HOME/kustomize/base"/{deployment,service,kustomization}.yaml
touch "$HOME/kustomize/overlays"/{dev,prod}/kustomization.yaml
printf 'kind: Deployment\n' > "$HOME/base-output.yaml"
printf 'dev-web-app\n' > "$HOME/dev-output.yaml"
printf 'prod-web-app\n' > "$HOME/prod-output.yaml"
printf dev-web-app > "$HOME/dev-deploy-name.txt"
kubectl create deployment dev-web-app -n development --image=nginx:1.27-alpine --replicas=0
kubectl create deployment prod-web-app -n production --image=nginx:1.27 --replicas=0
reject_all name-only
kubectl delete deployment dev-web-app -n development
kubectl delete deployment prod-web-app -n production
