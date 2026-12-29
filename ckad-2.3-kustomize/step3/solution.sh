#!/bin/bash
set -euo pipefail
kubectl apply -k "$HOME/kustomize/overlays/dev"
kubectl apply -k "$HOME/kustomize/overlays/prod"
kubectl rollout status deployment/dev-web-app -n development --timeout=90s
kubectl rollout status deployment/prod-web-app -n production --timeout=90s
kubectl exec -n development deployment/dev-web-app -- printenv ENV DEBUG
kubectl exec -n production deployment/prod-web-app -- printenv ENV DEBUG
kubectl get deployment dev-web-app -n development -o jsonpath='{.metadata.name}' > "$HOME/dev-deploy-name.txt"
