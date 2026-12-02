#!/bin/bash
# expect-exit: 0
# expect-output: ^httproute\.gateway\.networking\.k8s\.io/catalog created$
kubectl apply -n team-a -f - <<'EOF'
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
EOF

# expect-exit: 0
# expect-output: ^PASS team-a/catalog Accepted: True Accepted$
kd-route team-a catalog Accepted True Accepted

# expect-exit: 0
# expect-output: ^PASS team-a/catalog ResolvedRefs: False RefNotPermitted$
kd-route team-a catalog ResolvedRefs False RefNotPermitted

# expect-exit: 0
# expect-output: ^Failed to process route rule 0 backendRef 0: Backend ref to Service team-b/catalog not permitted by any ReferenceGrant\.$
kubectl get httproute catalog -n team-a -o jsonpath='{.status.parents[0].conditions[?(@.type=="ResolvedRefs")].message}{"\n"}'

# expect-exit: 0
# expect-output: ^PASS catalog\.example\.com / -o /dev/null:  \[500\]$
kd-http ' [500]' catalog.example.com / -o /dev/null

# expect-exit: 0
# expect-output: ^referencegrant\.gateway\.networking\.k8s\.io/team-a-routes-to-catalog created$
kubectl apply -n team-b -f - <<'EOF'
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
EOF

# expect-exit: 0
# expect-output: ^PASS team-a/catalog ResolvedRefs: True ResolvedRefs$
kd-route team-a catalog ResolvedRefs True ResolvedRefs

# expect-exit: 0
# expect-output: ^PASS catalog\.example\.com /: catalog \[200\]$
kd-http 'catalog [200]' catalog.example.com /

# expect-exit: 0
# expect-output: \A3\n?\Z
kubectl get gateway web-gw -n infra -o jsonpath='{.status.listeners[0].attachedRoutes}{"\n"}'
