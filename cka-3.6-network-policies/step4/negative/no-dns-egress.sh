#!/bin/bash
# Leaves only dns-egress unmet: the backend is egress-isolated and may reach
# the database, but no rule lets it reach CoreDNS, so its lookups fail.
set -euo pipefail
database_ip=$(kubectl -n netpol-lab get pod database -o jsonpath='{.status.podIP}')
[ -n "$database_ip" ]
kubectl -n netpol-lab apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-deny-egress
spec:
  podSelector:
    matchLabels:
      tier: backend
  policyTypes:
  - Egress
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-allow-database
spec:
  podSelector:
    matchLabels:
      tier: backend
  policyTypes:
  - Egress
  egress:
  - to:
    - podSelector:
        matchLabels:
          tier: database
    ports:
    - protocol: TCP
      port: 80
EOF
kd-wait kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$database_ip/"
kd-wait kd-dns fails backend database.netpol-lab.svc.cluster.local
