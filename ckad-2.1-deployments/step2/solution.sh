#!/bin/bash
set -euo pipefail
kubectl set image deployment/webapp nginx=nginx:1.31.11-alpine -n ckad-deployments
kubectl rollout status deployment/webapp -n ckad-deployments --timeout=90s
kubectl set image deployment/webapp nginx=nginx:1.31.11 -n ckad-deployments
kubectl rollout status deployment/webapp -n ckad-deployments --timeout=90s
for revision in 1 2 3; do
  kubectl rollout history deployment/webapp -n ckad-deployments --revision="$revision"
done
kubectl rollout status deployment/webapp -n ckad-deployments > "$HOME/rollout-status.txt"
