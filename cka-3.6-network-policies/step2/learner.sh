#!/bin/bash
# expect-exit: 0
# expect-output: ^networkpolicy\.networking\.k8s\.io/deny-all-ingress created$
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

# expect-exit: 0
# expect-output: ^PASS fails: frontend: wget
kd-wait kd-expect fails frontend wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"

# expect-exit: 0
# expect-output: ^PASS fails: backend: wget
kd-expect fails backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"

# expect-exit: 0
# expect-output: ^PASS succeeds: backend: wget -q -O /dev/null -T 2 http://127\.0\.0\.1/$
kd-expect succeeds backend wget -q -O /dev/null -T 2 http://127.0.0.1/

# expect-exit: 0
# expect-output: ^PASS succeeds: database: wget -q -O /dev/null -T 2 http://127\.0\.0\.1/$
kd-expect succeeds database wget -q -O /dev/null -T 2 http://127.0.0.1/

# expect-exit: 0
# expect-output: ^PASS succeeds: backend: nslookup database\.netpol-lab\.svc\.cluster\.local$
kd-dns succeeds backend database.netpol-lab.svc.cluster.local
