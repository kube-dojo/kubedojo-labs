#!/bin/bash
# Leaves only route-admitted-and-matching unmet: route shop exists exactly as
# the step writes it, but team-a never gets the gateway-access=true label, so
# the listener refuses the route with NotAllowedByListeners.
set -euo pipefail
kubectl apply -n team-a -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: shop
spec:
  parentRefs:
  - name: web-gw
    namespace: infra
  hostnames:
  - shop.example.com
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /api
      headers:
      - name: X-Version
        value: v2
    backendRefs:
    - name: api-v2
      port: 80
  - matches:
    - path:
        type: PathPrefix
        value: /api
    backendRefs:
    - name: api-v1
      port: 80
  - backendRefs:
    - name: web
      port: 80
YAML
kd-route team-a shop Accepted False NotAllowedByListeners
