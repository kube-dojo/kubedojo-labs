#!/bin/bash
set -euo pipefail
kubectl apply -n team-a -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: catalog
spec:
  parentRefs:
  - name: web-gw
    namespace: infra
  hostnames:
  - catalog.example.com
  rules:
  - backendRefs:
    - name: catalog
      namespace: team-b
      port: 80
YAML
kubectl apply -n team-b -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: ReferenceGrant
metadata:
  name: team-a-routes-to-catalog
spec:
  from:
  - group: gateway.networking.k8s.io
    kind: HTTPRoute
    namespace: team-a
  to:
  - group: ""
    kind: Service
    name: catalog
YAML
kd-route team-a catalog ResolvedRefs True ResolvedRefs
kd-http 'catalog [200]' catalog.example.com /
