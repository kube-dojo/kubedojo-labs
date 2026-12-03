#!/bin/bash
set -euo pipefail
# Same LimitRange, but the quota leaves room for a second defaulted Pod.
kd-res apply --namespace res-policy -f - <<'YAML'
apiVersion: v1
kind: LimitRange
metadata:
  name: container-defaults
spec:
  limits:
  - type: Container
    default:
      cpu: 200m
      memory: 64Mi
    defaultRequest:
      cpu: 100m
      memory: 32Mi
    max:
      memory: 128Mi
---
apiVersion: v1
kind: ResourceQuota
metadata:
  name: compute-quota
spec:
  hard:
    requests.memory: 64Mi
    pods: "5"
YAML
kd-res wait --namespace res-policy resourcequota/compute-quota --timeout=60s --for=jsonpath='{.status.hard.pods}'=5
kd-res run defaulted --namespace res-policy --restart=Never \
  --image=busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec -- sleep 3600
