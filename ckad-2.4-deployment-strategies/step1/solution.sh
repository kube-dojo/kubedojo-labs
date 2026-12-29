#!/bin/bash
set -euo pipefail
cat <<'YAML' | kubectl create -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: rolling-demo
  namespace: strategies
spec:
  replicas: 4
  minReadySeconds: 5
  strategy:
    type: RollingUpdate
    rollingUpdate: {maxSurge: 1, maxUnavailable: 0}
  selector:
    matchLabels: {app: rolling}
  template:
    metadata:
      labels: {app: rolling}
    spec:
      containers:
      - name: nginx
        image: nginx:1.25
        readinessProbe:
          httpGet: {path: /, port: 80}
YAML
kubectl rollout status deployment/rolling-demo -n strategies --timeout=90s
kubectl set image deployment/rolling-demo -n strategies nginx=nginx:1.26
kubectl get replicasets -n strategies -l app=rolling
kubectl rollout status deployment/rolling-demo -n strategies --timeout=90s
kubectl get deployment rolling-demo -n strategies -o jsonpath='{.spec.strategy.type}' > "$HOME/strategy-type.txt"
