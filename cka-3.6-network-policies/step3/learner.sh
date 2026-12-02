#!/bin/bash
# expect-exit: 0
# expect-output: ^networkpolicy\.networking\.k8s\.io/allow-frontend-to-backend created$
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
  - from:
    - podSelector:
        matchLabels:
          tier: frontend
    ports:
    - protocol: TCP
      port: 80
EOF

# expect-exit: 0
# expect-output: ^PASS succeeds: frontend: wget
kd-wait kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"

# expect-exit: 0
# expect-output: ^PASS fails: database: wget
kd-expect fails database wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"

# expect-exit: 0
# expect-output: ^networkpolicy\.networking\.k8s\.io/allow-backend-to-database created$
kubectl -n netpol-lab apply -f - <<'EOF'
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

# expect-exit: 0
# expect-output: ^PASS succeeds: backend: wget
kd-wait kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"

# expect-exit: 0
# expect-output: ^PASS fails: frontend: wget
kd-expect fails frontend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
