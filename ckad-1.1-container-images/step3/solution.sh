#!/bin/bash
set -euo pipefail
kubectl wait -n images-lab --for=create pod -l app=broken-app --timeout=45s
kubectl get pods -n images-lab -l app=broken-app
kubectl describe pod -n images-lab -l app=broken-app
kubectl set image deployment/broken-app nginx=nginx:alpine -n images-lab
kubectl rollout status deployment/broken-app -n images-lab --timeout=90s
