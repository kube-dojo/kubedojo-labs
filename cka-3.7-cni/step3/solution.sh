#!/bin/bash
set -euo pipefail
for name in web-1 web-2; do
  kubectl -n cni-lab apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: $name
  labels:
    app: web
spec:
  containers:
  - name: nginx
    image: nginx:1.30
    ports:
    - containerPort: 80
EOF
done
kubectl -n cni-lab apply -f - <<'EOF'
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
for name in web-1 web-2; do
  ip=$(kubectl -n cni-lab get pod "$name" -o jsonpath='{.status.podIP}')
  [ -n "$ip" ]
  kd-ok kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$ip/"
done
