#!/bin/bash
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
kubectl label namespace team-a gateway-access=true --overwrite
kd-route team-a shop Accepted True Accepted
kd-http 'api-v1 [200]' shop.example.com /api/orders
kd-http 'api-v2 [200]' shop.example.com /api/orders -H 'X-Version: v2'
kd-http 'web [200]' shop.example.com /apiary
