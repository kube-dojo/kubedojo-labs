## Step 6: Host Networking, Port Ownership and DNS Policy

Run nginx with `hostNetwork: true`, try to start a second copy on the same node, and compare the DNS configuration of two host-networked BusyBox Pods. Before you run it, predict the second nginx Pod's phase.

### Your task

Start the first host-networked nginx and prove it answers on the node's own address. This uses `$NODE` from step 2; if you lost the terminal, run `NODE=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')` first.

```bash
kubectl -n cni-lab apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: host-web-1
spec:
  hostNetwork: true
  containers:
  - name: nginx
    image: nginx:1.30
    ports:
    - containerPort: 80
EOF
kubectl -n cni-lab wait --for=condition=Ready pod/host-web-1 --timeout=100s
kubectl -n cni-lab get pod host-web-1 -o jsonpath='{.status.podIP}{" hostPort="}{.spec.containers[0].ports[0].hostPort}{"\n"}'
NODE_IP=$(kubectl get node "$NODE" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}') && echo "$NODE_IP"
kd-ok kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$NODE_IP/"
```

Expected: `pod/host-web-1 created` and `condition met`. `host-web-1` reports the node's InternalIP as its Pod IP and `hostPort=80`, which the API server filled in from `containerPort`; the next line prints the same InternalIP. The request from `client` to that address on port 80 prints a `PASS:` line, because nginx now listens in the node's own network namespace.

Now start a second copy with the same declared port. `--overrides` merges the JSON into the Pod that `kubectl run` generates:

```bash
kubectl -n cni-lab run host-web-2 --image=nginx:1.30 --port=80 --overrides='{"apiVersion":"v1","spec":{"hostNetwork":true}}'
kubectl -n cni-lab wait --for=condition=PodScheduled=False pod/host-web-2 --timeout=60s
kubectl -n cni-lab get pod host-web-2 -o jsonpath='{.status.phase}{": "}{.status.conditions[?(@.type=="PodScheduled")].message}{"\n"}'
```

Expected: `pod/host-web-2 created`, then `condition met` once the scheduler has set `PodScheduled` to `False`, and a line reading `Pending: 0/1 nodes are available: 1 node(s) didn't have free ports for the requested pod ports...`. The module's two-node cluster prints `0/2` with the control plane's taint as the second reason. Host networking gives a Pod the node's address and the node's ports: because `host-web-1` declared port 80, the scheduler keeps `host-web-2` off the node instead of letting a second nginx fail to bind. A Pod that declared no port would be scheduled and then crash.

Finally compare DNS policy for host-networked Pods:

```bash
for policy in ClusterFirstWithHostNet ClusterFirst; do
  kubectl -n cni-lab apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: host-dns-$(printf %s "$policy" | tr '[:upper:]' '[:lower:]')
spec:
  hostNetwork: true
  dnsPolicy: $policy
  containers:
  - name: busybox
    image: busybox:1.36
    command: ["sleep", "86400"]
EOF
done
kubectl -n cni-lab wait --for=condition=Ready pod/host-dns-clusterfirstwithhostnet pod/host-dns-clusterfirst --timeout=100s
kubectl -n cni-lab exec host-dns-clusterfirstwithhostnet -- grep nameserver /etc/resolv.conf
kubectl -n cni-lab exec host-dns-clusterfirstwithhostnet -- nslookup kubernetes.default.svc.cluster.local | grep -A1 '^Name:'
kubectl -n cni-lab exec host-dns-clusterfirst -- grep nameserver /etc/resolv.conf
sudo grep '^resolvConf:' /var/lib/kubelet/config.yaml || echo 'resolvConf is not set: the kubelet reads /etc/resolv.conf, its default'
```

Expected: two `created` lines and two `condition met` lines. The `ClusterFirstWithHostNet` Pod's resolver uses the cluster DNS Service (`nameserver 10.96.0.10` on kind), and its lookup answers with the `kubernetes` Service's ClusterIP (`10.96.0.1` on kind). The `ClusterFirst` Pod shows a different `nameserver`, copied from the resolver file the kubelet reads on the node. The last command prints that file's path from the kubelet configuration's `resolvConf:` field, or says the field is not set, in which case the kubelet reads its default, `/etc/resolv.conf`; kubeadm sets the field to the systemd-resolved file on hosts that run systemd-resolved. With host networking, `ClusterFirst` falls back to the node's resolver configuration and cannot resolve cluster Service names; that is why `ClusterFirstWithHostNet` exists.

The check proves all three outcomes: `host-web-1` answers on the node's address, `host-web-2` is Pending on the port, and the `ClusterFirstWithHostNet` Pod uses cluster DNS and resolves a Service name.
