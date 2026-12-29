#!/bin/bash
set -euo pipefail
cat <<'YAML' | kubectl create -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: drill2
  namespace: strategies
spec:
  replicas: 3
  strategy: {type: Recreate}
  selector:
    matchLabels: {app: drill2}
  template:
    metadata:
      labels: {app: drill2}
    spec:
      containers:
      - name: nginx
        image: nginx:1.25
YAML
kubectl rollout status deployment/drill2 -n strategies --timeout=90s
kubectl expose deployment drill2 -n strategies --port=80
kubectl set image deployment/drill2 -n strategies nginx=nginx:1.26
kubectl rollout status deployment/drill2 -n strategies --timeout=90s
kubectl describe deployment drill2 -n strategies
kubectl get deployment drill2 -n strategies -o jsonpath='{.spec.strategy.type}' > "$HOME/recreate-strategy.txt"
