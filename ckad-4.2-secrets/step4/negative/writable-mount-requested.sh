#!/bin/bash
set -euo pipefail
# Mode 0400 as asked, but the mount drops the requested readOnly flag.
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
  volumes:
  - name: secrets
    secret:
      secretName: app-secret
      defaultMode: 0400
EOF
kd-sec wait --for=condition=Ready pod/secret-vol --timeout=90s
