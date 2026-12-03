#!/bin/bash
set -euo pipefail
# API_KEY is correct, but envFrom imports the keys without the APP_ prefix.
kd-sec apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-env
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    env:
    - name: API_KEY
      valueFrom:
        secretKeyRef:
          name: app-secret
          key: api-key
    envFrom:
    - secretRef:
        name: app-secret
EOF
kd-sec wait --for=condition=Ready pod/secret-env --timeout=90s
