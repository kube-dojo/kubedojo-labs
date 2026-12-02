#!/bin/bash
# expect-exit: 0
# expect-output: ^httproute\.gateway\.networking\.k8s\.io/shop created$
kubectl apply -n team-a -f - <<'EOF'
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
EOF

# expect-exit: 0
# expect-output: ^PASS team-a/shop Accepted: False NotAllowedByListeners$
kd-route team-a shop Accepted False NotAllowedByListeners

# expect-exit: 0
# expect-output: ^No listeners included by this parent ref allowed this attachment\.$
kubectl get httproute shop -n team-a -o jsonpath='{.status.parents[0].conditions[?(@.type=="Accepted")].message}{"\n"}'

# expect-exit: 0
# expect-output: ^namespace/team-a labeled$
kubectl label namespace team-a gateway-access=true

# expect-exit: 0
# expect-output: ^PASS team-a/shop Accepted: True Accepted$
kd-route team-a shop Accepted True Accepted

# expect-exit: 0
# expect-output: ^PASS team-a/shop ResolvedRefs: True ResolvedRefs$
kd-route team-a shop ResolvedRefs True ResolvedRefs

# expect-exit: 0
# expect-output: ^PASS shop\.example\.com /api/orders: api-v1 \[200\]$
kd-http 'api-v1 [200]' shop.example.com /api/orders

# expect-exit: 0
# expect-output: ^PASS shop\.example\.com /api/orders -H X-Version: v2: api-v2 \[200\]$
kd-http 'api-v2 [200]' shop.example.com /api/orders -H 'X-Version: v2'

# expect-exit: 0
# expect-output: ^PASS shop\.example\.com /: web \[200\]$
kd-http 'web [200]' shop.example.com /

# expect-exit: 0
# expect-output: ^PASS shop\.example\.com /apiary: web \[200\]$
kd-http 'web [200]' shop.example.com /apiary

# expect-exit: 0
# expect-output: ^PASS unknown\.example\.com / -o /dev/null:  \[404\]$
kd-http ' [404]' unknown.example.com / -o /dev/null
