## Step 4: Replace a Pod's Resolver With dnsPolicy None

With `dnsPolicy: None` the kubelet ignores the namespace, cluster and node settings and writes only what `dnsConfig` supplies; at least one nameserver is then required.

### Your task

Create a Pod `custom-dns` in `dns-lab` (image `registry.k8s.io/e2e-test-images/agnhost:2.39`) with `dnsPolicy: None` and a `dnsConfig` that uses:

- the cluster DNS server, the `kube-dns` ClusterIP, as its only nameserver,
- the single search domain `dns-other.svc.cluster.local`, not the Pod's own namespace,
- the option `ndots` set to `2`.

The block reads the `kube-dns` ClusterIP into a variable first; the heredoc is unquoted so the shell fills it in, and `:?` stops the command if the variable is empty.

```bash
DNS_IP=$(kubectl -n kube-system get service kube-dns -o jsonpath='{.spec.clusterIP}') && echo "kube-dns ClusterIP: $DNS_IP"
kubectl -n dns-lab apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: custom-dns
spec:
  dnsPolicy: None
  dnsConfig:
    nameservers:
    - ${DNS_IP:?read the kube-dns ClusterIP first}
    searches:
    - dns-other.svc.cluster.local
    options:
    - name: ndots
      value: "2"
  containers:
  - name: client
    image: registry.k8s.io/e2e-test-images/agnhost:2.39
EOF
kubectl -n dns-lab wait --for=condition=Ready pod/custom-dns --timeout=90s
kubectl -n dns-lab exec custom-dns -- cat /etc/resolv.conf
test "$(kubectl -n dns-lab exec custom-dns -- dig +short +search web)" = "$OTHER_IP" && echo 'web resolves to the dns-other Service'
test "$(kubectl -n dns-lab exec custom-dns -- dig +short web.dns-lab.svc.cluster.local)" = "$WEB_IP" && echo 'the full name still resolves to the dns-lab Service'
```

Expected: `kube-dns ClusterIP: 10.96.0.10` (on a kind or default kubeadm cluster), `pod/custom-dns created` and `pod/custom-dns condition met`. The resolver file holds exactly `search dns-other.svc.cluster.local`, `nameserver <kube-dns IP>` and `options ndots:2`: nothing from the namespace, the cluster or the node is added. Although this Pod runs in `dns-lab`, `web` now resolves to the `dns-other` Service, because the search list, not the Pod's namespace, decides the expansion. The full name still resolves to the `dns-lab` Service, because the nameserver is still CoreDNS. Replace the nameserver with a public resolver and the full name would fail as well.

<details>
<summary>The other DNS policies</summary>

`ClusterFirst` (the default) uses CoreDNS with the namespace search list. `Default` inherits the node's resolver and does **not** reach Service names. A Pod with `hostNetwork: true` and `ClusterFirst` falls back to `Default`; it needs `ClusterFirstWithHostNet` to use CoreDNS.

</details>
