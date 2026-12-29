#!/bin/bash
set -euo pipefail
kubectl rollout history deployment/webapp -n ckad-deployments
kubectl rollout undo deployment/webapp -n ckad-deployments
kubectl rollout status deployment/webapp -n ckad-deployments --timeout=90s
kubectl get deployment webapp -n ckad-deployments -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}' > "$HOME/rollback-image.txt"
kubectl rollout history deployment/webapp -n ckad-deployments
kubectl rollout undo deployment/webapp -n ckad-deployments --to-revision=1
kubectl rollout status deployment/webapp -n ckad-deployments --timeout=90s
kubectl get deployment webapp -n ckad-deployments -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}' >> "$HOME/rollback-image.txt"
kubectl rollout history deployment/webapp -n ckad-deployments
