#!/bin/bash
# expect-exit: 0
# expect-output: ^service/web-lb exposed$
kubectl -n services-lab expose deployment web --type=LoadBalancer --name=web-lb --port=80 --target-port=http

# expect-exit: 0
# expect-output: ^web-lb\s+LoadBalancer\s+\S+\s+<pending>\s+80:\d+/TCP\s
kubectl -n services-lab get svc web-lb

# expect-exit: 0
# expect-output: ^class= ingress=$
kubectl -n services-lab get svc web-lb -o jsonpath='class={.spec.loadBalancerClass} ingress={.status.loadBalancer.ingress}{"\n"}'

# expect-exit: 0
# expect-output: ^service "web-lb" deleted
kubectl -n services-lab delete svc web-lb

# expect-exit: 1
# expect-output: ^Error from server \(NotFound\): services "web-lb" not found$
kubectl -n services-lab get svc web-lb
