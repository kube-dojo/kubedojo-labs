#!/bin/bash
# expect-exit: 0
# expect-output: ^pod/web-1 created$
# expect-output: ^pod/web-2 created$
# expect-output: ^pod/client created$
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

# expect-exit: 0
# expect-output: ^pod/web-1 condition met$
# expect-output: ^pod/web-2 condition met$
# expect-output: ^pod/client condition met$
kubectl -n cni-lab wait --for=condition=Ready pod/web-1 pod/web-2 pod/client --timeout=100s

# expect-exit: 0
# expect-output: ^web-1\s+1/1\s+Running\s+0\s+\S+\s+10\.244\.\d+\.\d+\s
# expect-output: ^client\s+1/1\s+Running\s+0\s+\S+\s+10\.244\.\d+\.\d+\s
kubectl -n cni-lab get pods -o wide

# expect-exit: 0
# expect-output: inet 10\.244\.\d+\.\d+/\d+
kubectl -n cni-lab exec client -- ip addr show eth0

# expect-exit: 0
# expect-output: ^default via 10\.244\.\d+\.1 dev eth0
kubectl -n cni-lab exec client -- ip route

# expect-exit: 0
# expect-output: ^web-1=10\.244\.\d+\.\d+ web-2=10\.244\.\d+\.\d+$
WEB1_IP=$(kubectl -n cni-lab get pod web-1 -o jsonpath='{.status.podIP}') && WEB2_IP=$(kubectl -n cni-lab get pod web-2 -o jsonpath='{.status.podIP}') && echo "web-1=$WEB1_IP web-2=$WEB2_IP"

# expect-exit: 0
# expect-output: ^PASS: kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null http://10\.244\.\d+\.\d+/$
kd-ok kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$WEB1_IP/"

# expect-exit: 0
# expect-output: ^PASS: kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null http://10\.244\.\d+\.\d+/$
kd-ok kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null "http://$WEB2_IP/"

# expect-exit: 0
# expect-output: ^10\.244\.\d+\.\d+ dev veth\S+ scope host
ip route
