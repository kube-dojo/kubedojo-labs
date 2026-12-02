## Lab Complete

You moved a three-tier namespace from default reachability to explicit tier-to-tier access and proved every transition with traffic.

### What you practised

- Looking for evidence that the network plugin enforces NetworkPolicy, then proving it: a path that worked before a deny-all policy and failed after it, while its loopback control still succeeded.
- A namespace-wide deny-all ingress baseline with `podSelector: {}` and no `ingress` rules.
- Additive allow policies: frontend to backend and backend to database, each paired with a source that must stay blocked.
- Egress isolation breaking DNS first, a DNS-only rule to the CoreDNS Pods (one peer, AND logic, port 53 only), and a separate rule for the database path.
- Reading policies with `kubectl describe networkpolicy` as an audit view.

### Optional drills

These are unchecked; run them in `netpol-lab`, and pair every `fails` result with a positive control as the steps did.

1. Rewrite `allow-frontend-to-backend` so its one peer has both a `namespaceSelector` (`kubernetes.io/metadata.name: netpol-lab`) and a `podSelector` (`tier: frontend`). Then split them into two peers and test from `database`: why does the split form admit the database?
2. Add an `ipBlock` egress rule for the backend to the database Pod's `/32` and remove `backend-allow-database`. Does it work on this plugin (the API leaves `ipBlock` matching of Pod IPs to the implementation), and what happens when the database Pod is recreated with a new IP?
3. Predict, then test, each card from the module: `policyTypes: [Ingress]` with no rules, `ingress: [{}]`, `from: []`, and `from: - podSelector: {}`.

To start over, delete the namespace's policies with `kubectl -n netpol-lab delete networkpolicy --all`.

### Next steps

- **Next lab**: [CNI](https://killercoda.com/kubedojo/scenario/cka-3.7-cni)
- **Theory**: [Read the full module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.6-network-policies/) on KubeDojo
- **Track progress**: Mark this lab complete on your [KubeDojo dashboard](https://kube-dojo.github.io/)
