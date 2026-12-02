#!/bin/bash
# Leaves only pod-ip-traffic unmet: all three Pods exist and are Ready, but
# web-2 runs a container that listens on no port, so a request to its Pod IP
# is refused. A check of Pod state alone would pass here; only traffic fails.
set -euo pipefail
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
  - name: busybox
    image: busybox:1.36
    command: ["sleep", "86400"]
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
