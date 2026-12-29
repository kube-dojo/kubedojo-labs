#!/bin/bash
set -euo pipefail
kubectl wait -n ckad-deployments --for=create pod -l app=broken-deploy --timeout=45s
kubectl describe pod -n ckad-deployments -l app=broken-deploy
kubectl set image deployment/broken-deploy nginx=nginx:1.30.9-alpine -n ckad-deployments
kubectl rollout status deployment/broken-deploy -n ckad-deployments --timeout=90s
kubectl get deployment broken-deploy -n ckad-deployments -o jsonpath='{.status.availableReplicas}' > "$HOME/fixed-replicas.txt"
