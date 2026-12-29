#!/bin/bash
set -euo pipefail
dir="$HOME/kustomize/overlays"
mkdir -p "$dir/dev" "$dir/prod"
cat > "$dir/dev/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources: [../../base]
namePrefix: dev-
namespace: development
images:
- {name: nginx, newTag: "1.27-alpine"}
configMapGenerator:
- name: app-config
  literals: [ENV=development, DEBUG=true]
YAML
cat > "$dir/prod/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources: [../../base]
namePrefix: prod-
namespace: production
patches:
- patch: |-
    apiVersion: apps/v1
    kind: Deployment
    metadata: {name: web-app}
    spec: {replicas: 3}
images:
- {name: nginx, newTag: "1.27"}
configMapGenerator:
- name: app-config
  literals: [ENV=production, DEBUG=false]
YAML
kubectl kustomize "$dir/dev" > "$HOME/dev-output.yaml"
kubectl kustomize "$dir/prod" > "$HOME/prod-output.yaml"
