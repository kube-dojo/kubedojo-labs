#!/bin/bash
set -euo pipefail
# Only db-password is projected, but the file keeps the default mode 0644.
kd-sec apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-projected
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    volumeMounts:
    - name: db
      mountPath: /config
      readOnly: true
  volumes:
  - name: db
    secret:
      secretName: app-secret
      items:
      - key: db-password
        path: db-password
EOF
kd-sec wait --for=condition=Ready pod/secret-projected --timeout=90s
