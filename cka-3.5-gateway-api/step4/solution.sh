#!/bin/bash
set -euo pipefail
kubectl apply -n team-a -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: canary
spec:
  parentRefs:
  - name: web-gw
    namespace: infra
  hostnames:
  - canary.example.com
  rules:
  - backendRefs:
    - name: api-v1
      port: 80
      weight: 80
    - name: api-v2
      port: 80
      weight: 20
YAML
kd-route team-a canary Accepted True Accepted
kd-http 'api-v1 [200]' canary.example.com /
