## Step 5: Observe a Packet Capture

Capture the client's HTTP traffic in the node's network namespace, where the same connection is visible before and after DNAT. Many nodes have no `tcpdump` (Step 4 showed whether yours does), so the capture runs in a Pod: `hostNetwork: true` puts it in the node's network namespace, `nodeName` places it on the client's node, and it asks for the `NET_ADMIN` and `NET_RAW` capabilities explicitly, the same pair `kubectl debug --profile=netadmin` adds. Its `tcpdump` writes to the Pod log.

```bash
CLIENT_IP=$(kubectl -n trace-lab get pod client -o jsonpath='{.status.podIP}') && [ -n "$CLIENT_IP" ] && echo "client: $CLIENT_IP"
NODE=$(kubectl -n trace-lab get pod client -o jsonpath='{.spec.nodeName}') && [ -n "$NODE" ] && echo "node: $NODE"
kubectl -n trace-lab apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: node-capture
spec:
  nodeName: $NODE
  hostNetwork: true
  restartPolicy: Never
  containers:
  - name: tcpdump
    image: nicolaka/netshoot:v0.17
    command: ["tcpdump", "-i", "any", "-nn", "-l", "tcp port 80 and host $CLIENT_IP"]
    securityContext:
      capabilities:
        add: ["NET_ADMIN", "NET_RAW"]
EOF
```

Expected: `client:` with its Pod IP, `node:` with the node name, and `pod/node-capture created`.

Wait until `tcpdump` reports that it is listening, so an empty capture cannot be mistaken for "no traffic". Then send one request and wait for the reply the client receives from the ClusterIP, which can only exist after the request reached a backend:

```bash
kd-wait-log node-capture 'listening on'
kd-http ok http://trace-svc
kd-wait-log node-capture "$SVC_IP.80 > $CLIENT_IP."
kubectl -n trace-lab logs node-capture | grep -F 'Flags [S]'
kubectl -n trace-lab delete pod node-capture --grace-period=1
```

Expected: `PASS log: node-capture shows 'listening on'`, `PASS ok: http://trace-svc`, and a second `PASS log:` line. The SYN lines (each starts with a timestamp, an interface name and `In` or `Out`) show the same client port twice:

- once as `<client IP>.<port> > <ClusterIP>.80: Flags [S]` on the client's interface, addressed to the ClusterIP;
- once as `<client IP>.<port> > <Pod IP>.80: Flags [S]` on a backend's interface, addressed to a Pod IP after DNAT.

That pair is the packet walk: the client only ever addresses the ClusterIP, and the node rewrites the destination. The last line is `pod "node-capture" deleted` (kubectl 1.37 adds `from trace-lab namespace`).

If the first wait fails, the capture never started: read `kubectl -n trace-lab describe pod node-capture` and `kubectl -n trace-lab logs node-capture`, then delete the Pod and run this step again. On a cluster whose network plugin translates Service addresses in eBPF before the packet leaves the client's socket, the capture can show only the Pod IP: that difference is the evidence of where translation happens there.
