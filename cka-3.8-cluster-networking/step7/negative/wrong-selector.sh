#!/bin/bash
# Leaves only backend-cut-off unmet: a policy named deny-trace-backend exists,
# but it selects no backend Pod, so the Service still answers. The checker must
# fail on traffic, not accept the object's presence.
set -euo pipefail
kubectl -n trace-lab apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-trace-backend
spec:
  podSelector:
    matchLabels:
      app: not-trace-backend
  policyTypes:
  - Ingress
EOF
kd-http ok http://trace-svc
