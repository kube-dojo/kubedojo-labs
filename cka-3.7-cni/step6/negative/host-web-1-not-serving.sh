#!/bin/bash
# Leaves only host-network-serves unmet: host-web-1 is a Ready host-network Pod
# that declares port 80 (so host-web-2 still stays Pending on the port), but
# its container listens on nothing, so a request to the node's address fails.
# The DNS Pods are created as the step asks.
set -euo pipefail
kubectl -n cni-lab apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: host-web-1
spec:
  hostNetwork: true
  containers:
  - name: busybox
    image: busybox:1.36
    command: ["sleep", "86400"]
    ports:
    - containerPort: 80
EOF
kubectl -n cni-lab wait --for=condition=Ready pod/host-web-1 --timeout=100s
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
