#!/bin/bash
# Leaves only namespace-ingress-denied unmet: a policy named deny-all-ingress
# exists, but its single empty rule (ingress: [{}]) allows every source, so the
# requests still succeed (module Card B).
set -euo pipefail
kubectl -n netpol-lab apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all-ingress
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  ingress:
  - {}
EOF
backend_ip=$(kubectl -n netpol-lab get pod backend -o jsonpath='{.status.podIP}')
[ -n "$backend_ip" ]
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$backend_ip/"
