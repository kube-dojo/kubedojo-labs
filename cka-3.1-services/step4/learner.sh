#!/bin/bash
# expect-exit: 0
# expect-output: ^service/web-headless exposed$
kubectl -n services-lab expose deployment web --name=web-headless --cluster-ip=None --port=80 --target-port=http

# expect-exit: 0
# expect-output: ^web-headless\s+ClusterIP\s+None\s+<none>\s+80/TCP\s
kubectl -n services-lab get svc web-headless

# expect-exit: 0
# expect-output: ^PASS: web-headless has 2 ready endpoints$
kd-wait-ready web-headless 2

# expect-exit: 0
# expect-output: ^answers: 2$
kd-lookup web-headless.services-lab.svc.cluster.local

# expect-exit: 0
# expect-output: ^answers: 1$
kd-lookup web.services-lab.svc.cluster.local

# expect-exit: 0
# expect-output: ^web-\S+\s+1/1\s+Running\s
kubectl -n services-lab get pods -l app=web -o wide
