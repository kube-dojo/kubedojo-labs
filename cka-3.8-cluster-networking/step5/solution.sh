#!/bin/bash
# Read-only step with a temporary capture Pod: the author path captures one
# request before and after DNAT, then removes the capture Pod.
set -euo pipefail
svc_ip=$(kubectl -n trace-lab get service trace-svc -o jsonpath='{.spec.clusterIP}')
client_ip=$(kubectl -n trace-lab get pod client -o jsonpath='{.status.podIP}')
node=$(kubectl -n trace-lab get pod client -o jsonpath='{.spec.nodeName}')
[ -n "$svc_ip" ] && [ -n "$client_ip" ] && [ -n "$node" ]
kubectl -n trace-lab apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: node-capture
spec:
  nodeName: $node
  hostNetwork: true
  restartPolicy: Never
  containers:
  - name: tcpdump
    image: nicolaka/netshoot:v0.17
    command: ["tcpdump", "-i", "any", "-nn", "-l", "tcp port 80 and host $client_ip"]
    securityContext:
      capabilities:
        add: ["NET_ADMIN", "NET_RAW"]
EOF
kd-wait-log node-capture 'listening on'
kd-http ok http://trace-svc
kd-wait-log node-capture "$svc_ip.80 > $client_ip."
kubectl -n trace-lab logs node-capture | grep -F "> $svc_ip.80: Flags [S]"
kubectl -n trace-lab delete pod node-capture --grace-period=1
