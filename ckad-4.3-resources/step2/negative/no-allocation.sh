#!/bin/bash
set -euo pipefail
# The same limit and QoS class, but the container never allocates past it.
kd-res apply --namespace res-lab -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: memory-hog
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    resources:
      limits:
        memory: 20Mi
EOF
kd-res wait --namespace res-lab --for=condition=Ready pod/memory-hog --timeout=90s
