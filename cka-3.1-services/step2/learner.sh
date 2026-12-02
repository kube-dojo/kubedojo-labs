#!/bin/bash
# expect-exit: 0
# expect-output: ^service/web-broken created$
kubectl -n services-lab create service clusterip web-broken --tcp=80:80

# expect-exit: 0
# expect-output: ^\{"app":"web-broken"\}$
kubectl -n services-lab get svc web-broken -o jsonpath='{.spec.selector}{"\n"}'

# expect-exit: 0
# expect-output: ^PASS: web-broken has 0 ready endpoints$
kd-wait-ready web-broken 0

# expect-exit: 0
# expect-output: ^web-broken-\S+\s+IPv4\s+\S+\s+<unset>\s
kubectl -n services-lab get endpointslices -l kubernetes.io/service-name=web-broken

# expect-exit: 0
# expect-output: ^Selector:\s+app=web-broken$
kubectl -n services-lab describe svc web-broken

# expect-exit: 1
# expect-output: Connection refused
kubectl -n services-lab exec client -- wget -qO- -T 3 http://web-broken

# expect-exit: 0
# expect-output: ^service/web-broken selector updated$
kubectl -n services-lab set selector service web-broken app=web

# expect-exit: 0
# expect-output: ^PASS: web-broken has 2 ready endpoints$
kd-wait-ready web-broken 2

# expect-exit: 0
# expect-output: ^<title>Welcome to nginx!</title>$
kd-title http://web-broken
