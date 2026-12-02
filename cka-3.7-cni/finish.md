## Lab Complete

You identified this cluster's network plugin and proved each layer of the network with checks whose exit status decided the result.

### What you practised

- Identifying the CNI from the API (its DaemonSet, in any namespace) and from the configuration file the runtime loads: the first `.conf`, `.conflist` or `.json` file in `/etc/cni/net.d/`.
- Reading the address plan from the objects that hold it: the node's `podCIDRs`, kubeadm's `podSubnet` and `serviceSubnet`, the controller manager's flags and the `kubernetes` ServiceCIDR, instead of assuming a default.
- Proving the Pod IP path, then the Service and DNS path on top of it, with bounded requests whose exit status counts.
- Reading the kube-proxy mode from its ConfigMap and proving it from the rule kube-proxy programmed for your Service; the log line is only a hint.
- `hostNetwork: true`: the Pod takes the node's address and ports, a second Pod declaring the same port stays `Pending`, and only `ClusterFirstWithHostNet` keeps cluster DNS.

`host-web-1` still holds port 80 on the node. To remove everything this lab created, run `kubectl delete namespace cni-lab`.

### Optional timed drills

These repeat the investigation moves at exam speed. They are not checked.

1. (1 minute) Name the plugin and its configuration file: `kubectl get daemonsets -A` and `sudo ls /etc/cni/net.d/`.
2. (1 minute) The Pod CIDR the node received and the Service range: `kubectl get nodes -o custom-columns='NAME:.metadata.name,PODCIDRS:.spec.podCIDRs'` and `kubectl get servicecidrs`.
3. (1 minute) The kube-proxy mode: the `mode:` line of the `kube-proxy` ConfigMap, then the node state that proves it.
4. (2 minutes) A Pod's network view: `kubectl -n cni-lab run drill-net --image=busybox:1.36 --restart=Never -- sleep 3600`, wait for it, read `ip route` and `/etc/resolv.conf` inside it, then delete it.

### Optional challenge

Without looking at the module's solution, in `cni-lab`: create a server Pod (`nginx:1.30`) and a client Pod (`busybox:1.36`), record both Pod IPs and their node, prove client-to-server HTTP by Pod IP with the exit status checked, create a Service for the server and prove HTTP by its full DNS name, name the installed CNI and its configuration file, then delete what you created. The module's version places the two Pods on different nodes; this environment has one.

### Next steps

- **Next lab**: [Cluster Networking Data Path](https://killercoda.com/kubedojo/scenario/cka-3.8-cluster-networking)
- **Theory**: [Read the full module](https://kube-dojo.github.io/k8s/cka/part3-services-networking/module-3.7-cni/) on KubeDojo
- **Track progress**: Mark this lab complete on your [KubeDojo dashboard](https://kube-dojo.github.io/)
