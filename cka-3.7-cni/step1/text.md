## Step 1: Identify the Installed CNI From the API and the Node

Discover the plugin from both sides. The API view tells you which node agents should exist; the node view tells you what the container runtime loads when it creates a Pod sandbox.

```bash
kubectl get daemonsets -A
sudo ls /etc/cni/net.d/ /opt/cni/bin/
```

Expected on the module's kind cluster: two DaemonSets in `kube-system`, `kindnet` and `kube-proxy` (here with `DESIRED` and `READY` of 1, because this environment has one node). `/etc/cni/net.d/` holds `10-kindnet.conflist`, and `/opt/cni/bin/` holds plugin binaries such as `host-local`, `loopback`, `ptp` and `portmap`.

Your cluster may differ: look for a DaemonSet named after a network plugin beside `kube-proxy`, for example `calico-node`, `cilium`, `kube-flannel-ds` or `canal`. Some plugins run their agent outside `kube-system` (for example in `calico-system` or `kube-flannel`), which is why the command reads every namespace. If there is no `kube-proxy` DaemonSet at all, the plugin may replace kube-proxy; step 5 comes back to that.

Now read the file the runtime actually loads. containerd and CRI-O load the configuration file whose name sorts first among the `.conf`, `.conflist` and `.json` files in `/etc/cni/net.d/`, and ignore the rest:

```bash
CNI_CONF=$(sudo ls /etc/cni/net.d/ | grep -E '\.(conf|conflist|json)$' | LC_ALL=C sort | head -n 1) && [ -n "$CNI_CONF" ] && echo "$CNI_CONF"
sudo cat "/etc/cni/net.d/$CNI_CONF"
```

Expected on kind: `10-kindnet.conflist`, then a configuration list with `"name": "kindnet"` and two plugins: `ptp`, whose `ipam` block of type `host-local` holds this node's Pod CIDR in `ranges`, and `portmap` with `"portMappings": true`. Whatever your plugin, the top-level `name` is the network name and each entry under `plugins` names a binary in `/opt/cni/bin/` by its `type`.

The DaemonSet says the plugin's agent should run on every node; the file says what the runtime loads on this node. kindnet's agent writes its file after it learns the node's Pod CIDR. If the directory were empty on one node only, that node's agent would be the first suspect; if it were empty everywhere, the plugin was never installed.

### Your task

Record the name of the file the runtime loads in the ConfigMap `cni-facts`:

```bash
kubectl -n cni-lab patch configmap cni-facts --type=merge -p "{\"data\":{\"cniConfig\":\"$CNI_CONF\"}}"
kubectl -n cni-lab get configmap cni-facts -o jsonpath='{.data.cniConfig}{"\n"}'
```

Expected: `configmap/cni-facts patched`, then the file name. The check lists `/etc/cni/net.d/` on this node itself and compares.
