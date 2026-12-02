#!/bin/bash
# Leaves only egress-limited unmet: DNS and the database work, but the DNS
# rule names no ports, so the backend may reach every port of the CoreDNS
# Pods, including the metrics port 9153.
set -euo pipefail
database_ip=$(kubectl -n netpol-lab get pod database -o jsonpath='{.status.podIP}')
[ -n "$database_ip" ]
coredns_ip=$(kubectl -n kube-system get pods -l k8s-app=kube-dns --field-selector=status.phase=Running -o jsonpath='{.items[0].status.podIP}')
[ -n "$coredns_ip" ]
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
kd-wait kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$coredns_ip:9153/metrics"
kd-wait kd-dns succeeds backend database.netpol-lab.svc.cluster.local
kd-wait kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$database_ip/"
