#!/bin/bash
set -euo pipefail
# The /tmp volume remains writable. The root mount is writable too.
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: rofs
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      readOnlyRootFilesystem: false
    volumeMounts:
    - name: tmp
      mountPath: /tmp
  volumes:
  - name: tmp
    emptyDir: {}
YAML
kd-sc -n sc-lab wait --for=condition=Ready pod/rofs --timeout=90s
kd-sc -n sc-lab exec rofs -- timeout 20 touch /tmp/probe
