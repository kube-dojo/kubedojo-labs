#!/bin/bash
set -euo pipefail
# The previous learner step left root-refused in sc-lab. Keep it.
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: nonroot-ok
spec:
  terminationGracePeriodSeconds: 5
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
YAML
kd-sc -n sc-lab wait --for=condition=Ready pod/nonroot-ok --timeout=90s
