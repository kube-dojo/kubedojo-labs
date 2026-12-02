#!/bin/bash
# Leaves only legacy-mirrored unmet: the selectorless Service and the Endpoints
# object are correct, but the skip-mirror label stops the mirroring controller.
set -euo pipefail
ip=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{.items[0].status.podIP}')
[ -n "$ip" ]
kubectl -n endpoints-lab apply -f - <<YAML
apiVersion: v1
kind: Service
metadata:
  name: legacy-web
spec:
  ports:
  - name: http
    port: 80
---
apiVersion: v1
kind: Endpoints
metadata:
  name: legacy-web
  labels:
    endpointslice.kubernetes.io/skip-mirror: "true"
subsets:
- addresses:
  - ip: "$ip"
  ports:
  - name: http
    port: 80
YAML
