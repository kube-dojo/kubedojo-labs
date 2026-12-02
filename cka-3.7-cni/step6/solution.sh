#!/bin/bash
set -euo pipefail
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
node=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
node_ip=$(kubectl get node "$node" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')
[ -n "$node_ip" ]
kd-ok kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$node_ip/"
kubectl -n cni-lab run host-web-2 --image=nginx:1.30 --port=80 --overrides='{"apiVersion":"v1","spec":{"hostNetwork":true}}'
kubectl -n cni-lab wait --for=condition=PodScheduled=False pod/host-web-2 --timeout=60s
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
