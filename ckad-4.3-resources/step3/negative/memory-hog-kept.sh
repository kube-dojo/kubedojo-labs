#!/bin/bash
set -euo pipefail
# The scheduler refusal is read and too-big is deleted, but memory-hog is kept.
kd-res apply --namespace res-lab -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: too-big
spec:
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    resources:
      requests:
        cpu: "1000"
        memory: 32Mi
EOF
kd-res wait --namespace res-lab --for=condition=PodScheduled=false pod/too-big --timeout=90s
kd-res-events too-big FailedScheduling
kd-res delete pod too-big --namespace res-lab
