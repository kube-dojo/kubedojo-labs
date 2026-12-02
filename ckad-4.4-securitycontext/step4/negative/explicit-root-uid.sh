#!/bin/bash
set -euo pipefail
# An explicit 0 produces the same waiting reason for a different cause.
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: root-refused
spec:
  terminationGracePeriodSeconds: 5
  securityContext:
    runAsNonRoot: true
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      runAsUser: 0
YAML
kd-sc -n sc-lab wait pod/root-refused --timeout=90s \
  --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CreateContainerConfigError
