#!/bin/bash
set -euo pipefail
kubectl -n trace-lab apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-trace-backend
spec:
  podSelector:
    matchLabels:
      app: trace-backend
  policyTypes:
  - Ingress
EOF
kd-wait-http timeout http://trace-svc
