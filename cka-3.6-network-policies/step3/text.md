## Step 3: Allow Frontend to Backend and Backend to Database

Policies are additive: a new policy never removes the deny-all baseline, it adds one allowed path for the Pods it selects. A policy is not validated just because the allowed client works: each allow below is paired with a request from a source that must stay blocked.

### Your task

First let the frontend reach the backend on HTTP, and only the frontend:

```bash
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
kd-wait kd-expect succeeds frontend wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"
kd-expect fails database wget -q -O /dev/null -T 2 "http://$BACKEND_IP/"
```

Expected: `networkpolicy.networking.k8s.io/allow-frontend-to-backend created`, `PASS succeeds` for frontend to backend, and `PASS fails` for database to backend. The first result is also the positive control for the second: the backend is serving, so the database's failure comes from the policy.

Then let the backend reach the database, and only the backend:

```bash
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
kd-wait kd-expect succeeds backend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
kd-expect fails frontend wget -q -O /dev/null -T 2 "http://$DATABASE_IP/"
```

Expected: `networkpolicy.networking.k8s.io/allow-backend-to-database created`, `PASS succeeds` for backend to database, and `PASS fails` for frontend to database. The database policy never mentions the frontend: the frontend reaches the backend, the backend reaches the database, and the database stays unreachable from the frontend unless you add that path. The example uses port 80 because the lab Pod is nginx; a real database would use its own port, such as 5432 for PostgreSQL.

Two rule shapes would quietly reopen these paths, and the step's check catches both: `from: []` (an empty peer list matches every source) and `- podSelector: {}` as a peer (an empty selector matches every Pod in the namespace, not only unlabelled ones).
