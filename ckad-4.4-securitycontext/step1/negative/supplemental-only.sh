#!/bin/bash
set -euo pipefail
# supplementaryGroups preserves the process groups, but cannot set the volume group.
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: ids
spec:
  terminationGracePeriodSeconds: 5
  securityContext:
    runAsUser: 1000
    runAsGroup: 3000
    supplementalGroups: [2000]
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    emptyDir: {}
YAML
kd-sc -n sc-lab wait --for=condition=Ready pod/ids --timeout=90s
kd-sc -n sc-lab exec ids -- timeout 20 touch /data/probe
