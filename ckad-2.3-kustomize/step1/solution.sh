#!/bin/bash
set -euo pipefail
dir="$HOME/kustomize/base"
mkdir -p "$dir"
cat > "$dir/deployment.yaml" <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: {name: web-app}
spec:
  replicas: 1
  selector: {matchLabels: {app: web}}
  template:
    metadata: {labels: {app: web}}
    spec:
      containers:
      - name: nginx
        image: nginx:1.25
        ports: [{containerPort: 80}]
        envFrom: [{configMapRef: {name: app-config}}]
YAML
cat > "$dir/service.yaml" <<'YAML'
apiVersion: v1
kind: Service
metadata: {name: web-app}
spec:
  selector: {app: web}
  ports: [{port: 80}]
YAML
cat > "$dir/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources: [deployment.yaml, service.yaml]
YAML
kubectl kustomize "$dir" > "$HOME/base-output.yaml"
