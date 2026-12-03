#!/bin/bash
set -euo pipefail
# The LimitRange has no defaults; defaulted carries the same values in its own manifest.
kd-res apply --namespace res-policy -f - <<'YAML'
apiVersion: v1
kind: LimitRange
metadata:
  name: container-defaults
spec:
  limits:
  - type: Container
    max:
      memory: 128Mi
---
apiVersion: v1
kind: ResourceQuota
metadata:
  name: compute-quota
spec:
  hard:
    requests.memory: 48Mi
    pods: "5"
YAML
kd-res wait --namespace res-policy resourcequota/compute-quota --timeout=60s --for=jsonpath='{.status.hard.pods}'=5
kd-res apply --namespace res-policy -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: defaulted
spec:
  containers:
  - name: defaulted
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    resources:
      requests:
        cpu: 100m
        memory: 32Mi
      limits:
        cpu: 200m
        memory: 64Mi
YAML
