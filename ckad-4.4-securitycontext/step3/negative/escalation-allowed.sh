#!/bin/bash
set -euo pipefail
# Keep the requested masks. Let the non-root process acquire privileges.
kd-sc -n sc-lab apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: caps
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: root-default
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
  - name: root-drop-all
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      capabilities:
        drop: ['ALL']
  - name: root-net-bind
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      capabilities:
        drop: ['ALL']
        add: ['NET_BIND_SERVICE']
  - name: nonroot-net-bind
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    securityContext:
      runAsUser: 1000
      allowPrivilegeEscalation: true
      capabilities:
        drop: ['ALL']
        add: ['NET_BIND_SERVICE']
YAML
kd-sc -n sc-lab wait --for=condition=Ready pod/caps --timeout=90s
