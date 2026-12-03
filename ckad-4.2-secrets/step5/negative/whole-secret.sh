#!/bin/bash
set -euo pipefail
# Mode 0400 as asked, but without items both keys reach /config.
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
      defaultMode: 0400
EOF
kd-sec wait --for=condition=Ready pod/secret-projected --timeout=90s
