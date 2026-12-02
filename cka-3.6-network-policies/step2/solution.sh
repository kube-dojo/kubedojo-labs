#!/bin/bash
set -euo pipefail
backend_ip=$(kubectl -n netpol-lab get pod backend -o jsonpath='{.status.podIP}')
[ -n "$backend_ip" ]
kubectl -n netpol-lab apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all-ingress
spec:
  podSelector: {}
  policyTypes:
  - Ingress
EOF
kd-wait kd-expect fails frontend wget -q -O /dev/null -T 2 "http://$backend_ip/"
