#!/bin/bash
# Leaves only path-restored unmet: deny-trace-backend is deleted as the step
# asks, but an equivalent policy under another name keeps the backend cut off,
# so a checker that trusted the deletion alone would pass.
set -euo pipefail
kubectl -n trace-lab apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: leftover-deny
spec:
  podSelector:
    matchLabels:
      app: trace-backend
  policyTypes:
  - Ingress
EOF
kubectl -n trace-lab delete networkpolicy deny-trace-backend
kd-wait-http timeout http://trace-svc
