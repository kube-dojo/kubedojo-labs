#!/bin/bash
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
subsets:
- addresses:
  - ip: "$ip"
  ports:
  - name: http
    port: 80
YAML
kd-wait endpointslicemirroring-controller.k8s.io kubectl -n endpoints-lab get endpointslices -l kubernetes.io/service-name=legacy-web \
  -o jsonpath='{.items[*].metadata.labels.endpointslice\.kubernetes\.io/managed-by}'
