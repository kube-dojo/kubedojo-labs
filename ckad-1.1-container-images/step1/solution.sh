#!/bin/bash
set -euo pipefail
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata: {name: pull-always, namespace: images-lab}
spec:
  containers:
  - {name: nginx, image: "nginx:alpine", imagePullPolicy: Always}
---
apiVersion: v1
kind: Pod
metadata: {name: pull-ifnotpresent, namespace: images-lab}
spec:
  containers:
  - {name: nginx, image: "nginx:alpine", imagePullPolicy: IfNotPresent}
YAML
kubectl wait -n images-lab --for=condition=Ready pod/pull-always pod/pull-ifnotpresent --timeout=90s
kubectl get pod pull-always -n images-lab -o jsonpath='{.spec.containers[0].imagePullPolicy}' > "$HOME/pull-policy.txt"
