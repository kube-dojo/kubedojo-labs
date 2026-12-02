#!/bin/bash
# Leaves only weighted-split unmet in its weight assertion: route canary is
# accepted, serves both backends and every request succeeds, but at 50:50.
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
      weight: 50
    - name: api-v2
      port: 80
      weight: 50
YAML
kd-route team-a canary Accepted True Accepted
kd-http 'api-v1 [200]' canary.example.com /
