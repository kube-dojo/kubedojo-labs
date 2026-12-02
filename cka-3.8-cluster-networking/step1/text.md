## Step 1: Test DNS Before Transport

Start at the name, because real applications usually start there. Record the Service ClusterIP, look at the resolver file the kubelet wrote into the client Pod, then resolve the short name through the search list and the fully qualified name with a trailing dot, which bypasses the search list.

```bash
SVC_IP=$(kubectl -n trace-lab get service trace-svc -o jsonpath='{.spec.clusterIP}') && [ -n "$SVC_IP" ] && echo "trace-svc ClusterIP: $SVC_IP"
kubectl -n trace-lab exec client -- cat /etc/resolv.conf
kubectl -n kube-system get service kube-dns
kd-dns trace-svc "$SVC_IP"
kd-dns trace-svc.trace-lab.svc.cluster.local. "$SVC_IP"
```

Expected:

- `trace-svc ClusterIP:` and an address from the cluster's Service range (`10.96.x.y` on the module's kind cluster).
- `resolv.conf` shows one `nameserver` line, a `search` line starting `trace-lab.svc.cluster.local svc.cluster.local cluster.local` (the node's own search domains may follow), and `options ndots:5`.
- The `kube-dns` Service's `CLUSTER-IP` is the same address as that `nameserver` (`10.96.0.10` on kind), with ports `53/UDP,53/TCP,9153/TCP`.
- Two `PASS dns: ... -> <ClusterIP>` lines: the short name worked because `dig +search` appended the first search domain, and the trailing-dot name worked without any search domain.

A successful lookup proves only that the client reached cluster DNS and that CoreDNS knows the Service. It says nothing yet about whether the Service has backends or whether a connection to it works.

Keep this terminal: later steps use `$SVC_IP`. If you lose it, run the first line of this step again.
