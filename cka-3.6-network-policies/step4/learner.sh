#!/bin/bash
# expect-exit: 0
# expect-output: ^networkpolicy\.networking\.k8s\.io/backend-deny-egress created$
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
EOF

# expect-exit: 0
# expect-output: ^PASS fails: backend: nslookup database\.netpol-lab\.svc\.cluster\.local$
kd-wait kd-dns fails backend database.netpol-lab.svc.cluster.local

# expect-exit: 0
# expect-output: ^PASS succeeds: frontend: nslookup database\.netpol-lab\.svc\.cluster\.local$
kd-dns succeeds frontend database.netpol-lab.svc.cluster.local

# expect-exit: 0
# expect-output: ^PASS fails: backend: wget
kd-expect fails backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"

# expect-exit: 0
# expect-output: ^PASS succeeds: database: wget -q -O /dev/null -T 2 http://127\.0\.0\.1/$
kd-expect succeeds database wget -q -O /dev/null -T 2 http://127.0.0.1/

# expect-exit: 0
# expect-output: ^PASS succeeds: frontend: wget
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"

# expect-exit: 0
# expect-output: ^networkpolicy\.networking\.k8s\.io/backend-allow-dns created$
kubectl -n netpol-lab apply -f - <<'EOF'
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

# expect-exit: 0
# expect-output: ^PASS succeeds: backend: nslookup database\.netpol-lab\.svc\.cluster\.local$
kd-wait kd-dns succeeds backend database.netpol-lab.svc.cluster.local

# expect-exit: 0
# expect-output: ^PASS fails: backend: wget
kd-expect fails backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"

# expect-exit: 0
# expect-output: ^PASS succeeds: database: wget -q -O /dev/null -T 2 http://127\.0\.0\.1/$
kd-expect succeeds database wget -q -O /dev/null -T 2 http://127.0.0.1/

# expect-exit: 0
# expect-output: ^coredns=10\.244\.\d+\.\d+$
COREDNS_IP=$(kubectl -n kube-system get pods -l k8s-app=kube-dns --field-selector=status.phase=Running -o jsonpath='{.items[0].status.podIP}') &&
  [ -n "$COREDNS_IP" ] && echo "coredns=$COREDNS_IP"

# expect-exit: 0
# expect-output: ^PASS succeeds: frontend: wget -q -O /dev/null -T 2 http://10\.244\.\d+\.\d+:9153/metrics$
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$COREDNS_IP:9153/metrics"

# expect-exit: 0
# expect-output: ^PASS fails: backend: wget -q -O /dev/null -T 2 http://10\.244\.\d+\.\d+:9153/metrics$
kd-expect fails backend wget -q -O /dev/null -T 2 "http://$COREDNS_IP:9153/metrics"

# expect-exit: 0
# expect-output: ^networkpolicy\.networking\.k8s\.io/backend-allow-database created$
kubectl -n netpol-lab apply -f - <<'EOF'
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

# expect-exit: 0
# expect-output: ^PASS succeeds: backend: wget
kd-wait kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"

# expect-exit: 0
# expect-output: ^PASS succeeds: backend: wget -q -O /dev/null -T 2 http://database\.netpol-lab\.svc\.cluster\.local/$
kd-expect succeeds backend wget -q -O /dev/null -T 2 http://database.netpol-lab.svc.cluster.local/

# expect-exit: 0
# expect-output: ^PASS fails: frontend: wget
kd-expect fails frontend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
