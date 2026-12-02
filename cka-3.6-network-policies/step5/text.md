## Step 5: Review the Active Policies

`kubectl describe` is your audit view: it shows which Pods each policy selects, which directions it affects, and how the API server stored each rule.

```bash
kubectl -n netpol-lab get networkpolicy
kubectl -n netpol-lab describe networkpolicy deny-all-ingress backend-allow-dns
```

Expected: six policies, `allow-backend-to-database`, `allow-frontend-to-backend`, `backend-allow-database`, `backend-allow-dns`, `backend-deny-egress` and `deny-all-ingress`, with `POD-SELECTOR` `<none>` for `deny-all-ingress` and a `tier=...` label for the others.

In `describe`, `deny-all-ingress` shows `PodSelector: <none> (Allowing the specific traffic to all pods in this namespace)`, then `Allowing ingress traffic:` followed by `<none> (Selected pods are isolated for ingress connectivity)`, `Not affecting egress traffic`, and `Policy Types: Ingress`. `backend-allow-dns` shows `To Port: 53/UDP` and `To Port: 53/TCP`, and one `To:` peer with both `NamespaceSelector: kubernetes.io/metadata.name=kube-system` and `PodSelector: k8s-app=kube-dns`: both selectors under one peer is how you confirm AND logic without re-reading YAML indentation.

Compare the output with the intended traffic matrix rather than treating the existence of policy objects as proof of safety: the traffic tests in steps 2 to 4 were the proof.
