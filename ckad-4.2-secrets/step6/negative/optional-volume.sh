#!/bin/bash
set -euo pipefail
# The volume lists missing-key but is optional, so the kubelet skips the key and starts the Pod.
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
      optional: true
      items:
      - key: missing-key
        path: value
EOF
kd-sec wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CreateContainerConfigError \
  pod/secret-broken --timeout=90s
kd-sec wait --for=condition=Ready pod/secret-broken-vol --timeout=90s
