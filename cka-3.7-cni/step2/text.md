## Step 2: Read the Pod and Service Ranges From Cluster State

Read the address plan from the objects that hold it: each node's allocation, the kubeadm configuration, the controller manager's flags and the ServiceCIDR object. Never assume a default.

```bash
kubectl get nodes -o custom-columns='NAME:.metadata.name,PODCIDRS:.spec.podCIDRs,INTERNAL-IP:.status.addresses[?(@.type=="InternalIP")].address'
KUBEADM_CFG=$(kubectl -n kube-system get configmap kubeadm-config -o jsonpath='{.data.ClusterConfiguration}') && grep -E '^apiVersion:|podSubnet:|serviceSubnet:' <<<"$KUBEADM_CFG"
KCM=$(kubectl -n kube-system get pods -l component=kube-controller-manager -o jsonpath='{.items[0].spec.containers[0].command}') && grep -oE -- '--(allocate-node-cidrs|cluster-cidr|service-cluster-ip-range)=[^"]*' <<<"$KCM"
kubectl get servicecidrs
```

Expected on the module's kind cluster: the node shows one `/24` inside `10.244.0.0/16`, such as `[10.244.0.0/24]`, and its InternalIP. kubeadm's configuration prints `apiVersion: kubeadm.k8s.io/v1beta4`, `podSubnet: 10.244.0.0/16` and `serviceSubnet: 10.96.0.0/16`. The controller manager prints `--allocate-node-cidrs=true`, `--cluster-cidr=10.244.0.0/16` and `--service-cluster-ip-range=10.96.0.0/16`. `get servicecidrs` shows the ServiceCIDR `kubernetes` with `CIDRS` `10.96.0.0/16`.

Your cluster's values may differ, and that is the point. kind uses a `/16` Service range where plain kubeadm defaults to `10.96.0.0/12`. If `podSubnet` or `--cluster-cidr` is missing, the controller manager allocates no node ranges and the node shows `<none>`: some plugins, such as Calico with its own IPAM, assign Pod addresses from their own pools instead. If `get servicecidrs` reports that the server does not have the resource type, the cluster is older than Kubernetes 1.33, where ServiceCIDR became GA: read the range from the `--service-cluster-ip-range` flag instead.

The same Pod range appears in kubeadm's recorded plan, in the controller manager that allocates node slices from it, and in the plugin's configuration from step 1, which uses this node's slice. The Service range is separate: the API server allocates ClusterIPs from it, and the `kubernetes` ServiceCIDR object publishes it.

### Your task

Record this node's Pod ranges (or `none`) and the cluster's Service ranges in `cni-facts`:

```bash
NODE=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}') && echo "$NODE"
NODE_CIDRS=$(kubectl get node "$NODE" -o jsonpath='{.spec.podCIDRs[*]}') && echo "${NODE_CIDRS:-none}"
SVC_CIDRS=$(kubectl get servicecidr kubernetes -o jsonpath='{.spec.cidrs[*]}') && [ -n "$SVC_CIDRS" ] && echo "$SVC_CIDRS"
kubectl -n cni-lab patch configmap cni-facts --type=merge -p "{\"data\":{\"nodePodCIDRs\":\"${NODE_CIDRS:-none}\",\"serviceCIDRs\":\"$SVC_CIDRS\"}}"
```

Expected: the node name, its Pod range (`10.244.0.0/24` on kind), the Service range (`10.96.0.0/16` on kind) and `configmap/cni-facts patched`. On a cluster without ServiceCIDR, set `SVC_CIDRS` to the flag's value with commas replaced by spaces before the last line. The check compares `serviceCIDRs` with the API server's own `--service-cluster-ip-range` flag, a second source for the same plan. Keep this terminal: later steps use `$NODE`.
