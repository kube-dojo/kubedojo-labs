#!/bin/bash
# Leaves only selectorless-service unmet: the manual slice is correct, but the
# Service carries a selector, so the controller would also manage its endpoints.
set -euo pipefail
ip=$(kubectl -n endpoints-lab get pods -l app=web -o jsonpath='{.items[0].status.podIP}')
[ -n "$ip" ]
kubectl -n endpoints-lab apply -f - <<YAML
apiVersion: v1
kind: Service
metadata:
  name: external-web
spec:
  selector:
    app: web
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
  - "$ip"
  conditions:
    ready: true
YAML
