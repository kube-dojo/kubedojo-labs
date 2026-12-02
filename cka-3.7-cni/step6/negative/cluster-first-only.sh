#!/bin/bash
# Leaves only hostnet-cluster-dns unmet: host-web-1 serves and host-web-2 is
# Pending on the port, but the Pod named host-dns-clusterfirstwithhostnet runs
# with dnsPolicy ClusterFirst, so with host networking it uses the node's
# resolver instead of the cluster DNS Service.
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
kubectl -n cni-lab run host-web-2 --image=nginx:1.30 --port=80 --overrides='{"apiVersion":"v1","spec":{"hostNetwork":true}}'
kubectl -n cni-lab wait --for=condition=PodScheduled=False pod/host-web-2 --timeout=60s
for name in host-dns-clusterfirstwithhostnet host-dns-clusterfirst; do
  kubectl -n cni-lab apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: $name
spec:
  hostNetwork: true
  dnsPolicy: ClusterFirst
  containers:
  - name: busybox
    image: busybox:1.36
    command: ["sleep", "86400"]
EOF
done
kubectl -n cni-lab wait --for=condition=Ready pod/host-dns-clusterfirstwithhostnet pod/host-dns-clusterfirst --timeout=100s
