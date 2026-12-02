#!/bin/bash
# expect-exit: 0
# expect-output: ^service/web patched$
kubectl -n services-lab patch svc web -p '{"spec":{"internalTrafficPolicy":"Local"}}'

# expect-exit: 0
# expect-output: ^int=Local$
kubectl -n services-lab get svc web -o jsonpath='int={.spec.internalTrafficPolicy}{"\n"}'

# expect-exit: 0
# expect-output: ^client\s+1/1\s+Running\s
kubectl -n services-lab get pods -o wide

# expect-exit: 0
# expect-output: ^<title>Welcome to nginx!</title>$
kd-title http://web

# expect-exit: 0
# expect-output: ^service/web patched$
kubectl -n services-lab patch svc web -p '{"spec":{"internalTrafficPolicy":"Cluster"}}'

# expect-exit: 0
# expect-output: ^int=Cluster$
kubectl -n services-lab get svc web -o jsonpath='int={.spec.internalTrafficPolicy}{"\n"}'

# expect-exit: 0
# expect-output: ^<title>Welcome to nginx!</title>$
kd-title http://web
