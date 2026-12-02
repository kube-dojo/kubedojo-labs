#!/bin/bash
# expect-exit: 0
# expect-output: ^client: 10\.244\.\d+\.\d+$
CLIENT_IP=$(kubectl -n trace-lab get pod client -o jsonpath='{.status.podIP}') && [ -n "$CLIENT_IP" ] && echo "client: $CLIENT_IP"

# expect-exit: 0
# expect-output: ^node: \S+-control-plane$
NODE=$(kubectl -n trace-lab get pod client -o jsonpath='{.spec.nodeName}') && [ -n "$NODE" ] && echo "node: $NODE"

# expect-exit: 0
# expect-output: ^pod/node-capture created$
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

# expect-exit: 0
# expect-output: ^PASS log: node-capture shows 'listening on'$
kd-wait-log node-capture 'listening on'

# expect-exit: 0
# expect-output: ^PASS ok: http://trace-svc$
kd-http ok http://trace-svc

# expect-exit: 0
# expect-output: ^PASS log: node-capture shows '10\.96\.\d+\.\d+\.80 > 10\.244\.\d+\.\d+\.'$
kd-wait-log node-capture "$SVC_IP.80 > $CLIENT_IP."

# expect-exit: 0
# expect-output: IP 10\.244\.\d+\.\d+\.\d+ > 10\.96\.\d+\.\d+\.80: Flags \[S\]
# expect-output: IP 10\.244\.\d+\.\d+\.\d+ > 10\.244\.\d+\.\d+\.80: Flags \[S\]
kubectl -n trace-lab logs node-capture | grep -F 'Flags [S]'

# expect-exit: 0
# expect-output: ^pod "node-capture" deleted
kubectl -n trace-lab delete pod node-capture --grace-period=1
