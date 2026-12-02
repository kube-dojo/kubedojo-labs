#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/host-web-1 created$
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

# expect-exit: 0
# expect-output: ^pod/host-web-1 condition met$
kubectl -n cni-lab wait --for=condition=Ready pod/host-web-1 --timeout=100s

# expect-exit: 0
# expect-output: ^\d+\.\d+\.\d+\.\d+ hostPort=80$
kubectl -n cni-lab get pod host-web-1 -o jsonpath='{.status.podIP}{" hostPort="}{.spec.containers[0].ports[0].hostPort}{"\n"}'

# expect-exit: 0
# expect-output: ^\d+\.\d+\.\d+\.\d+$
NODE_IP=$(kubectl get node "$NODE" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}') && echo "$NODE_IP"

# expect-exit: 0
# expect-output: ^PASS: kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null http://\d+\.\d+\.\d+\.\d+/$
kd-ok kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$NODE_IP/"

# expect-exit: 0
# expect-output: ^pod/host-web-2 created$
kubectl -n cni-lab run host-web-2 --image=nginx:1.30 --port=80 --overrides='{"apiVersion":"v1","spec":{"hostNetwork":true}}'

# expect-exit: 0
# expect-output: ^pod/host-web-2 condition met$
kubectl -n cni-lab wait --for=condition=PodScheduled=False pod/host-web-2 --timeout=60s

# expect-exit: 0
# expect-output: ^Pending: 0/1 nodes are available: 1 node\(s\) didn't have free ports for the requested pod ports
kubectl -n cni-lab get pod host-web-2 -o jsonpath='{.status.phase}{": "}{.status.conditions[?(@.type=="PodScheduled")].message}{"\n"}'

# expect-exit: 0
# expect-output: ^pod/host-dns-clusterfirstwithhostnet created$
# expect-output: ^pod/host-dns-clusterfirst created$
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

# expect-exit: 0
# expect-output: ^pod/host-dns-clusterfirstwithhostnet condition met$
# expect-output: ^pod/host-dns-clusterfirst condition met$
kubectl -n cni-lab wait --for=condition=Ready pod/host-dns-clusterfirstwithhostnet pod/host-dns-clusterfirst --timeout=100s

# expect-exit: 0
# expect-output: \Anameserver 10\.96\.0\.10\n\Z
kubectl -n cni-lab exec host-dns-clusterfirstwithhostnet -- grep nameserver /etc/resolv.conf

# expect-exit: 0
# expect-output: ^Name:\s+kubernetes\.default\.svc\.cluster\.local$
# expect-output: ^Address:\s+10\.96\.0\.1$
kubectl -n cni-lab exec host-dns-clusterfirstwithhostnet -- nslookup kubernetes.default.svc.cluster.local | grep -A1 '^Name:'

# expect-exit: 0
# expect-output: ^nameserver (?!10\.96\.0\.10$)\S+$
kubectl -n cni-lab exec host-dns-clusterfirst -- grep nameserver /etc/resolv.conf

# expect-exit: 0
# expect-output: ^(?:resolvConf: /\S+|resolvConf is not set: the kubelet reads /etc/resolv\.conf, its default)$
sudo grep '^resolvConf:' /var/lib/kubelet/config.yaml || echo 'resolvConf is not set: the kubelet reads /etc/resolv.conf, its default'
