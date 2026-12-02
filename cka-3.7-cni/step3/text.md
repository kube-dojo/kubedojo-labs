## Step 3: Prove Pod-to-Pod Traffic by Pod IP

Create two web servers and a client, then prove the Pod IP path with requests whose exit status decides the result. The Pods use `nginx:1.30` as the web server, because it serves HTTP on port 80, and `busybox:1.36` as the client, because it ships `ip`, `wget`, `nslookup` and `timeout`. Both are pinned by tag; the tags are image releases, not Kubernetes versions.

```bash
kubectl -n cni-lab apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: web-1
  labels:
    app: web
spec:
  containers:
  - name: nginx
    image: nginx:1.30
    ports:
    - containerPort: 80
---
apiVersion: v1
kind: Pod
metadata:
  name: web-2
  labels:
    app: web
spec:
  containers:
  - name: nginx
    image: nginx:1.30
    ports:
    - containerPort: 80
---
apiVersion: v1
kind: Pod
metadata:
  name: client
spec:
  containers:
  - name: busybox
    image: busybox:1.36
    command: ["sleep", "86400"]
EOF
kubectl -n cni-lab wait --for=condition=Ready pod/web-1 pod/web-2 pod/client --timeout=100s
kubectl -n cni-lab get pods -o wide
kubectl -n cni-lab exec client -- ip addr show eth0
kubectl -n cni-lab exec client -- ip route
```

Expected: three `created` lines and three `condition met` lines. `get pods -o wide` shows all three Pods `Running` on the one node, with addresses the plugin assigned (on kind, from the node's `10.244.0.0/24`). Inside `client`, `eth0` holds the client's Pod IP, and the route table has a `default via <gateway> dev eth0` line; with kindnet's `ptp` plugin the gateway is the first address of the node's range, `10.244.0.1`. Other plugins choose differently (Calico, for example, uses a link-local gateway `169.254.1.1`). If a wait times out, run `kubectl -n cni-lab describe pod <name>`; an image pull failure is an environment problem, not part of the exercise.

### Your task

Prove both Pod IP paths from the client. Each test passes only when `wget` inside the Pod exits 0 within its 10-second limit:

```bash
WEB1_IP=$(kubectl -n cni-lab get pod web-1 -o jsonpath='{.status.podIP}') && WEB2_IP=$(kubectl -n cni-lab get pod web-2 -o jsonpath='{.status.podIP}') && echo "web-1=$WEB1_IP web-2=$WEB2_IP"
kd-ok kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$WEB1_IP/"
kd-ok kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$WEB2_IP/"
ip route
```

Expected: both Pod IPs, then two `PASS:` lines. The node's own route table (the last command runs on the node, in this terminal) holds the plugin's routes. With kindnet's `ptp` plugin there is one `<pod IP> dev veth... scope host` line per local Pod and no `cni0` bridge; a bridge plugin such as Flannel shows one `cni0` route for the whole node range instead, and Calico shows one `cali...` route per Pod.

The module's kind cluster has a second node, so it also proves the cross-node path: a request from the worker to a Pod on the control plane follows kindnet's route `<other node's Pod CIDR> via <other node's InternalIP>`, without NAT. This environment has one node, so every request here stays on one node; the cross-node path cannot be shown. If only a cross-node test fails, the missing piece is that node route or the network between the nodes; if both fail while the Pods have IPs, read the client's routes and any NetworkPolicy before suspecting the plugin.
