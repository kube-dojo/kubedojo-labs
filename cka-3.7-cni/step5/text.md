## Step 5: Read the kube-proxy Mode From Its ConfigMap and From Node State

Read the mode where kubeadm stored it, then prove it from the rules kube-proxy wrote on this node for your Service. The log line is only a hint.

```bash
kubectl -n kube-system get daemonset kube-proxy
PROXY_CFG=$(kubectl -n kube-system get configmap kube-proxy -o jsonpath='{.data.config\.conf}') && grep -E '^(apiVersion|clusterCIDR|mode):' <<<"$PROXY_CFG"
kubectl -n kube-system logs daemonset/kube-proxy | grep -m1 'Proxier'
for tool in iptables-save nft; do command -v "$tool" || echo "$tool: not installed"; done
```

Expected on the module's kind cluster: the `kube-proxy` DaemonSet, then `apiVersion: kubeproxy.config.k8s.io/v1alpha1`, `clusterCIDR: 10.244.0.0/16` and `mode: iptables`, and a log line containing `Using iptables Proxier`. The loop prints the path of each node tool that is installed, so you know which proof below this node supports before you rely on it.

On your cluster the ConfigMap may read `mode: ""`: an empty mode means kube-proxy's default for the platform, which on Linux is `iptables`. It may also read `nftables` or `ipvs`. If there is no `kube-proxy` DaemonSet, the CNI plugin implements Services itself (for example Cilium's kube-proxy replacement), and the commands above fail with `NotFound`. Whatever the ConfigMap says, the proof is the node state:

```bash
sudo iptables-save -t nat | grep -F -- '"cni-lab/web:80-80 cluster IP"'
```

Expected in `iptables` mode: a rule like `-A KUBE-SERVICES -d <ClusterIP>/32 -p tcp -m comment --comment "cni-lab/web:80-80 cluster IP" -m tcp --dport 80 -j KUBE-SVC-...`, plus the matching rules of that `KUBE-SVC-...` chain. The `:80-80` is the Service port's name: `kubectl create service` names each port after its `--tcp` value, and kube-proxy writes `<namespace>/<service>:<port name>` into the comment. If `grep` prints nothing, this node is not in `iptables` mode. In `nftables` mode, look for the ClusterIP in `sudo nft list table ip kube-proxy` instead; in `ipvs` mode, `ip addr show kube-ipvs0` lists every ClusterIP, including web's.

### Your task

Record the mode the node state proved as `proxyMode` in `cni-facts`: `iptables`, `nftables` or `ipvs`, or `none` when no kube-proxy DaemonSet exists. On the module's kind cluster it is `iptables`:

```bash
kubectl -n cni-lab patch configmap cni-facts --type=merge -p '{"data":{"proxyMode":"iptables"}}'
```

Expected: `configmap/cni-facts patched`. The check reads this node's nat table, kube-proxy's nftables table and the `kube-ipvs0` interface itself, so it holds for whichever mode the cluster runs.
