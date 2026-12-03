#!/bin/bash
set -euo pipefail
# The env reference names missing-key but is optional, so the container starts without it.
kd-sec apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-broken
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    env:
    - name: MISSING_VALUE
      valueFrom:
        secretKeyRef:
          name: app-secret
          key: missing-key
          optional: true
---
apiVersion: v1
kind: Pod
metadata:
  name: secret-broken-vol
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    volumeMounts:
    - name: cfg
      mountPath: /config
  volumes:
  - name: cfg
    secret:
      secretName: app-secret
      items:
      - key: missing-key
        path: value
EOF
kd-sec wait --for=condition=Ready pod/secret-broken --timeout=90s
kd-sec-events secret-broken-vol FailedMount
