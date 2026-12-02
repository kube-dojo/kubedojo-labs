## Lab Complete

You read the cluster DNS baseline, proved how names expand, read every record type the module covers, replaced a Pod's resolver, and changed and restored the Corefile with proof from every CoreDNS replica.

### What you practised

- CoreDNS behind the `kube-dns` Service, and the kubeadm Corefile: `kubernetes` with `pods insecure` and `ttl 30`, `forward`, and `cache 30` with success and denial caching disabled for `cluster.local`.
- Short, namespace-qualified and full names, `ndots:5`, and same-name shadowing across namespaces.
- Headless A records, SRV records for a ClusterIP and a headless Service, Pod records, and ExternalName CNAMEs.
- `dnsPolicy: None` with `dnsConfig`: the search list, not the Pod's namespace, decides the expansion.
- A safe Corefile change: save, minimal `hosts` block with `fallthrough`, per-replica proof that **every** replica reloaded, and a practised, verified restore.

### Optional speed drills

```bash
# CoreDNS health in one pass.
kubectl -n kube-system get pods -l k8s-app=kube-dns -o wide
kubectl -n kube-system get endpointslices -l kubernetes.io/service-name=kube-dns
kubectl -n kube-system logs -l k8s-app=kube-dns --tail=10 --prefix

# The Corefile lines that matter; no hosts line after the restore.
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}' | grep -nE 'kubernetes|forward|cache|hosts'

# A throwaway lookup from a fresh Pod in another namespace.
kubectl -n dns-other run probe --rm -i --restart=Never \
  --image=registry.k8s.io/e2e-test-images/agnhost:2.39 --command -- \
  sh -c 'cat /etc/resolv.conf; dig +short +search web; dig +short +search web.dns-lab'
```

### Next steps

- **Next lab**: [Ingress Controllers and Rules](https://killercoda.com/kubedojo/scenario/cka-3.4-ingress)
- **Theory**: [Read the full module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.3-dns/) on KubeDojo
- **Track progress**: Mark this lab complete on your [KubeDojo dashboard](https://kube-dojo.github.io/)
