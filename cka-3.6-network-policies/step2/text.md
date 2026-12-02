## Step 2: Deny All Ingress and Prove Enforcement

An empty root `podSelector` selects every Pod in the namespace, and `policyTypes: [Ingress]` with no `ingress` rules leaves them no allowed inbound source. Predict what happens to the frontend's request to the backend, and to the backend's DNS lookup, before you run the block.

### Your task

Apply a namespace-wide deny-all ingress policy named `deny-all-ingress` and prove it blocks traffic while the servers keep running:

```bash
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
kd-wait kd-expect fails frontend wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"
kd-expect fails backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
kd-expect succeeds backend wget -q -O /dev/null -T 2 http://127.0.0.1/
kd-expect succeeds database wget -q -O /dev/null -T 2 http://127.0.0.1/
kd-dns succeeds backend database.netpol-lab.svc.cluster.local
```

Expected: `networkpolicy.networking.k8s.io/deny-all-ingress created`, then `PASS fails` for both connections, `PASS succeeds` for both loopback controls, and `PASS succeeds` for the DNS lookup. Each blocked check takes a few seconds, because the policy drops packets silently and the client waits for its timeout instead of receiving a refusal.

The loopback controls show that nginx is still serving in the backend and database Pods: a Pod's traffic to itself over loopback is outside what NetworkPolicy can block, so the two failures come from the policy, not from a stopped server. DNS still works because the policy does not touch egress and does not select CoreDNS in `kube-system`; the reply from CoreDNS belongs to a connection the backend opened, so it needs no ingress rule.

**If the first check prints `FAIL: expected fails, got ... 'succeeds'`** while the loopback controls pass, the network plugin on this cluster is not enforcing NetworkPolicy: the API stored the policy and nothing filters the traffic. The rest of this lab cannot be demonstrated on such a cluster, and the step's check will not pass; do not rewrite the policy to chase it. Step 1 shows which plugin runs here.

The step's check repeats this proof for every tier: connections into the frontend, backend and database Pods fail, each next to that Pod's loopback control.
