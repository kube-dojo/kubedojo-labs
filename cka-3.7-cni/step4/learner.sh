#!/bin/bash
# expect-exit: 0
# expect-output: ^service/web created$
kubectl -n cni-lab create service clusterip web --tcp=80:80

# expect-exit: 0
# expect-output: ^PASS: kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null http://web/$
kd-retry kubectl -n cni-lab exec client -- timeout 10 wget -q -O /dev/null http://web/

# expect-exit: 0
# expect-output: ^web\s+ClusterIP\s+10\.96\.\d+\.\d+\s+<none>\s+80/TCP\s
kubectl -n cni-lab get service web

# expect-exit: 0
# expect-output: ^web-\S+\s+IPv4\s+80\s+10\.244\.\d+\.\d+,10\.244\.\d+\.\d+\s
kubectl -n cni-lab get endpointslices -l kubernetes.io/service-name=web

# expect-exit: 0
# expect-output: ^Name:\s+web\.cni-lab\.svc\.cluster\.local$
# expect-output: ^Address:\s+10\.96\.\d+\.\d+$
kubectl -n cni-lab exec client -- nslookup web.cni-lab.svc.cluster.local | grep -A1 '^Name:'

# expect-exit: 0
# expect-output: ^nameserver 10\.96\.0\.10$
# expect-output: ^search cni-lab\.svc\.cluster\.local svc\.cluster\.local cluster\.local( |$)
# expect-output: ^options ndots:5$
kubectl -n cni-lab exec client -- cat /etc/resolv.conf
