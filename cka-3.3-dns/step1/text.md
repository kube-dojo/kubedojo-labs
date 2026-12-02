## Step 1: Read the Cluster DNS Baseline

CoreDNS is the cluster DNS server. kubeadm installs it as the Deployment `coredns` in `kube-system`, behind a Service still named `kube-dns` for compatibility, and configures it through the ConfigMap `coredns`.

### Your task

Read the DNS components and the Corefile:

```bash
kubectl -n kube-system rollout status deployment/coredns --timeout=90s
kubectl -n kube-system get service kube-dns
kubectl -n kube-system get endpointslices -l kubernetes.io/service-name=kube-dns
kubectl -n kube-system get deployment coredns \
  -o jsonpath='{.spec.replicas} {.spec.template.spec.containers[0].image} {.spec.template.spec.dnsPolicy}{"\n"}'
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}'
```

Expected on a kubeadm 1.37 cluster with the default Service range:

- `deployment "coredns" successfully rolled out`.
- `kube-dns` is a `ClusterIP` Service at `10.96.0.10` (kubeadm takes the tenth address of the Service range) with `PORT(S)` `53/UDP,53/TCP,9153/TCP`.
- One IPv4 EndpointSlice lists ports 53 and 9153 and one address per CoreDNS Pod.
- `2 registry.k8s.io/coredns/coredns:v1.14.6 Default`: two replicas, the CoreDNS version kubeadm 1.37 deploys, and `dnsPolicy: Default`, so CoreDNS itself uses the node's resolver for names it forwards.
- The Corefile kubeadm writes:

```text
.:53 {
    errors
    health {
       lameduck 5s
    }
    ready
    kubernetes cluster.local in-addr.arpa ip6.arpa {
       pods insecure
       fallthrough in-addr.arpa ip6.arpa
       ttl 30
    }
    prometheus :9153
    forward . /etc/resolv.conf {
       max_concurrent 1000
    }
    cache 30 {
       disable success cluster.local
       disable denial cluster.local
    }
    loop
    reload
    loadbalance
}
```

The `cache 30` block caches answers for up to 30 seconds, but kubeadm (since 1.32) disables both positive and negative caching for `cluster.local`: cluster names are answered from CoreDNS's live API watch, so a new or changed Service shows up in DNS at once. `reload` checks the Corefile every 30 seconds, plus or minus up to 15 seconds of jitter, and applies a changed file without a restart.

Now read a Pod's resolver file:

```bash
kubectl -n dns-lab exec client -- cat /etc/resolv.conf
```

Expected: `search dns-lab.svc.cluster.local svc.cluster.local cluster.local` (possibly followed by search domains the node passes on), `nameserver 10.96.0.10` and `options ndots:5`. The first search domain names the Pod's own namespace, which is what makes short names namespace-local.
