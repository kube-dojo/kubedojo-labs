## Step 4: Lock Down Backend Egress, Then Allow DNS and the Database

Isolate the backend for egress with no egress rules. Predict three results before you run the block: the backend's DNS lookup, the backend's connection to the database IP, and the frontend's connection to the backend.

```bash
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
kd-wait kd-dns fails backend database.netpol-lab.svc.cluster.local
kd-dns succeeds frontend database.netpol-lab.svc.cluster.local
kd-expect fails backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
kd-expect succeeds database wget -q -O /dev/null -T 2 http://127.0.0.1/
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"
```

Expected: `networkpolicy.networking.k8s.io/backend-deny-egress created`, then `PASS fails` for the backend's lookup, `PASS succeeds` for the same lookup from the frontend, `PASS fails` for backend to database, `PASS succeeds` for the database loopback control, and `PASS succeeds` for frontend to backend.

Egress isolation breaks name resolution first: the backend can no longer send its query to CoreDNS, although CoreDNS is healthy (the frontend's lookup is the positive control). Step 3's database ingress policy no longer helps, because the backend's own egress now blocks the connection. Frontend to backend still works: egress isolation on the backend does not stop replies on a connection the frontend opened and the backend's ingress policy allowed. Each direction is decided by its own policies.

### Your task

Restore name resolution, and nothing else, with a DNS-only egress rule to the CoreDNS Pods:

```bash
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
kd-wait kd-dns succeeds backend database.netpol-lab.svc.cluster.local
kd-expect fails backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
kd-expect succeeds database wget -q -O /dev/null -T 2 http://127.0.0.1/
```

Expected: `networkpolicy.networking.k8s.io/backend-allow-dns created`, `PASS succeeds` for the lookup, still `PASS fails` for backend to database, and `PASS succeeds` for the database loopback control. The namespace and Pod selectors sit in **one** `to` peer, so they combine with AND: CoreDNS Pods in `kube-system`. The lookup goes to the `kube-dns` Service IP and still matches a rule that names Pods, because kind's kindnet checks packets after the Service address has been translated to a CoreDNS Pod; other plugins may order this differently, so test the pattern there rather than assume it.

The rule opens port 53 only. Prove it against another port the CoreDNS Pods serve, the metrics port 9153, from the frontend (no egress policy, the positive control) and from the backend:

```bash
COREDNS_IP=$(kubectl -n kube-system get pods -l k8s-app=kube-dns --field-selector=status.phase=Running -o jsonpath='{.items[0].status.podIP}') &&
  [ -n "$COREDNS_IP" ] && echo "coredns=$COREDNS_IP"
kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$COREDNS_IP:9153/metrics"
kd-expect fails backend wget -q -O /dev/null -T 2 "http://$COREDNS_IP:9153/metrics"
```

Expected: one `coredns=...` line, `PASS succeeds` from the frontend and `PASS fails` from the backend.

Finally allow the backend's egress to the database:

```bash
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
kd-wait kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
kd-expect succeeds backend wget -q -O /dev/null -T 2 http://database.netpol-lab.svc.cluster.local/
kd-expect fails frontend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
```

Expected: `networkpolicy.networking.k8s.io/backend-allow-database created`, `PASS succeeds` for the database IP and for the Service name, and `PASS fails` for frontend to database: opening the backend's egress changed nothing for the database's ingress. The full path now has every permission it needs: backend egress to DNS, backend egress to the database, and database ingress from the backend.

The step's check proves the end state with traffic: the backend resolves the database name and reaches the database, and it still cannot reach CoreDNS on port 9153 while the frontend can.
