#!/bin/bash
# Leaves only database-egress unmet: the backend is egress-isolated and may
# reach CoreDNS on port 53, but no rule lets it reach the database.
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
  name: backend-allow-dns
spec:
  podSelector:
    matchLabels:
      tier: backend
  policyTypes:
  - Egress
  egress:
  - to:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: kube-system
      podSelector:
        matchLabels:
          k8s-app: kube-dns
    ports:
    - protocol: UDP
      port: 53
    - protocol: TCP
      port: 53
EOF
kd-wait kd-dns succeeds backend database.netpol-lab.svc.cluster.local
kd-wait kd-expect fails backend wget -q -O /dev/null -T 2 "http://$database_ip/"
