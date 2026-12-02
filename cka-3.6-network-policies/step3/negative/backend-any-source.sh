#!/bin/bash
# Leaves only backend-from-frontend-only unmet: the database policy is right,
# but the backend's rule has an empty peer list (from: []), which matches every
# source, so the database can reach the backend too (module Card C).
set -euo pipefail
backend_ip=$(kubectl -n netpol-lab get pod backend -o jsonpath='{.status.podIP}')
database_ip=$(kubectl -n netpol-lab get pod database -o jsonpath='{.status.podIP}')
[ -n "$backend_ip" ] && [ -n "$database_ip" ]
kubectl -n netpol-lab apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-frontend-to-backend
spec:
  podSelector:
    matchLabels:
      tier: backend
  policyTypes:
  - Ingress
  ingress:
  - from: []
    ports:
    - protocol: TCP
      port: 80
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-backend-to-database
spec:
  podSelector:
    matchLabels:
      tier: database
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          tier: backend
    ports:
    - protocol: TCP
      port: 80
EOF
kd-wait kd-expect succeeds database wget -q -O /dev/null -T 2 "http://$backend_ip/"
kd-wait kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$backend_ip/"
kd-wait kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$database_ip/"
