#!/bin/bash
# expect-exit: 0
# expect-output: ^trace-svc ClusterIP: 10\.96\.\d+\.\d+$
SVC_IP=$(kubectl -n trace-lab get service trace-svc -o jsonpath='{.spec.clusterIP}') && [ -n "$SVC_IP" ] && echo "trace-svc ClusterIP: $SVC_IP"

# expect-exit: 0
# expect-output: ^nameserver 10\.96\.0\.10$
# expect-output: ^search trace-lab\.svc\.cluster\.local svc\.cluster\.local cluster\.local( |$)
# expect-output: ^options ndots:5$
kubectl -n trace-lab exec client -- cat /etc/resolv.conf

# expect-exit: 0
# expect-output: ^kube-dns\s+ClusterIP\s+10\.96\.0\.10\s+<none>\s+53/UDP,53/TCP,9153/TCP\s
kubectl -n kube-system get service kube-dns

# expect-exit: 0
# expect-output: ^PASS dns: trace-svc -> 10\.96\.\d+\.\d+$
kd-dns trace-svc "$SVC_IP"

# expect-exit: 0
# expect-output: ^PASS dns: trace-svc\.trace-lab\.svc\.cluster\.local\. -> 10\.96\.\d+\.\d+$
kd-dns trace-svc.trace-lab.svc.cluster.local. "$SVC_IP"
