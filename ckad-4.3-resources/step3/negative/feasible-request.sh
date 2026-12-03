#!/bin/bash
set -euo pipefail
# Both Pods are removed, but too-big asks for CPU the node has, so it is scheduled.
kd-res delete pod memory-hog --namespace res-lab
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
        cpu: 10m
        memory: 32Mi
EOF
kd-res wait --namespace res-lab --for=condition=PodScheduled pod/too-big --timeout=90s
kd-res delete pod too-big --namespace res-lab
