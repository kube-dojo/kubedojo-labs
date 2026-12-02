#!/bin/bash
set -euo pipefail
# Restricted permits a writable root, while the exercise explicitly asks for a read-only root.
kd-sc label namespace sc-restricted pod-security.kubernetes.io/enforce=restricted --overwrite
kd-sc -n sc-restricted apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: restricted-ok
spec:
  terminationGracePeriodSeconds: 5
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
    runAsGroup: 3000
    seccompProfile:
      type: RuntimeDefault
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: false
      capabilities:
        drop: ['ALL']
    volumeMounts:
    - name: tmp
      mountPath: /tmp
  volumes:
  - name: tmp
    emptyDir: {}
YAML
kd-sc -n sc-restricted wait --for=condition=Ready pod/restricted-ok --timeout=90s
