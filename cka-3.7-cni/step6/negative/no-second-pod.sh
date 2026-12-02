#!/bin/bash
# Leaves only port-conflict-pending unmet: host-web-1 serves on the node's
# address and the DNS Pods are created as the step asks, but host-web-2 was
# never started, so there is no Pending Pod to show the port conflict.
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
