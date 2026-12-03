#!/bin/bash
set -euo pipefail
# Read-only mount as asked, but the files keep the default mode 0644.
kd-sec apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-vol
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    volumeMounts:
    - name: secrets
      mountPath: /secrets
      readOnly: true
  volumes:
  - name: secrets
    secret:
      secretName: app-secret
EOF
kd-sec wait --for=condition=Ready pod/secret-vol --timeout=90s
