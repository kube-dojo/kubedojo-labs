#!/bin/bash
# Leaves only manual-slice unmet: the selectorless Service is correct, but the
# slice's one endpoint is a documentation address, not the chosen web Pod.
set -euo pipefail
kubectl -n endpoints-lab apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: external-web
spec:
  ports:
  - name: http
    port: 80
    targetPort: 80
---
apiVersion: discovery.k8s.io/v1
kind: EndpointSlice
metadata:
  name: external-web-1
  labels:
    kubernetes.io/service-name: external-web
    endpointslice.kubernetes.io/managed-by: staff
addressType: IPv4
ports:
- name: http
  protocol: TCP
  port: 80
endpoints:
- addresses:
  - "192.0.2.10"
  conditions:
    ready: true
YAML
